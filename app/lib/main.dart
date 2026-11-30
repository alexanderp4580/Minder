import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'application/background_action.dart';
import 'application/board_chat_sync.dart';
import 'application/board_controller.dart';
import 'application/calendar_controller.dart';
import 'application/chat_controller.dart';
import 'application/notifications.dart';
import 'data/access_auth.dart';
import 'data/board_api.dart';
import 'data/chat_api.dart';
import 'data/url_link_launcher.dart';
import 'data/notification_device.dart';
import 'ui/board_screen.dart';
import 'ui/bottom_nav.dart';
import 'ui/calendar_screen.dart';
import 'ui/chat_screen.dart';
import 'ui/tokens.dart';

const configuredBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://minder.liveleds.io',
);
const localAuth = bool.fromEnvironment('LOCAL_AUTH', defaultValue: false);
final authProvider = Provider<AccessAuth>((ref) {
  final auth = AccessAuth(configuredBase);
  ref.onDispose(auth.close);
  return auth;
});
final apiProvider = Provider<ChatApi>((ref) {
  final auth = ref.watch(authProvider);
  final api = ChatApi(
    kIsWeb ? '' : configuredBase,
    authorization: kIsWeb || localAuth ? null : auth.headers,
  );
  ref.onDispose(api.close);
  return api;
});
final chatProvider = Provider<ChatController>((ref) {
  final controller = ChatController(ref.watch(apiProvider));
  ref.onDispose(controller.dispose);
  unawaited(controller.start());
  return controller;
});
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MinderApp()));
}

/// Entry point for a notification button pressed while no screen is open.
/// Android starts a headless engine here, then reads the result on the same channel.
@pragma('vm:entry-point')
Future<void> notificationAction() async {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AccessAuth(configuredBase);
  final api = ChatApi(
    configuredBase,
    authorization: localAuth ? null : auth.headers,
  );
  var ok = false;
  try {
    ok = await performNotificationAction(
      AndroidNotificationDevice(),
      api,
    ).timeout(const Duration(seconds: 8), onTimeout: () => false);
  } finally {
    api.close();
    auth.close();
    await const MethodChannel('minder/notifications')
        .invokeMethod<void>('backgroundFinished', {'ok': ok});
  }
}

final calendarProvider = Provider<CalendarController>((ref) {
  final controller = CalendarController(ref.watch(apiProvider));
  ref.onDispose(controller.dispose);
  return controller;
});
final boardProvider = Provider<BoardController>((ref) {
  final api = ref.watch(apiProvider);
  final controller = BoardController(BoardApi(api.request, api));
  final chat = ref.watch(chatProvider);
  final sync = BoardChatSync(
    source: chat,
    cursor: () => chat.cursor,
    board: controller,
  );
  ref.onDispose(() {
    sync.dispose();
    controller.dispose();
  });
  return controller;
});
final notificationProvider = Provider<NotificationController>((ref) {
  final api = ref.watch(apiProvider);
  final controller = NotificationController(
    api,
    api,
    device: AndroidNotificationDevice(),
    onSync: () => ref.read(chatProvider).sync(),
  );
  ref.onDispose(controller.dispose);
  return controller;
});

class MinderApp extends ConsumerStatefulWidget {
  const MinderApp({super.key});
  @override
  ConsumerState<MinderApp> createState() => _MinderAppState();
}

class _MinderAppState extends ConsumerState<MinderApp>
    with WidgetsBindingObserver {
  bool get nativeAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (nativeAndroid) unawaited(ref.read(notificationProvider).resume());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && nativeAndroid) {
      unawaited(ref.read(notificationProvider).resume());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Chat is the root screen. Board and Calendar replace each other above it,
  /// so Back always returns to Chat.
  void _navigate(BuildContext context, NavDestination from, NavDestination to) {
    if (from == to) return;
    final navigator = Navigator.of(context);
    if (to == NavDestination.chat) {
      navigator.popUntil((route) => route.isFirst);
      return;
    }
    void onSelect(BuildContext screen, NavDestination next) =>
        _navigate(screen, to, next);
    final MaterialPageRoute<void> route;
    if (to == NavDestination.board) {
      final board = ref.read(boardProvider);
      unawaited(board.load());
      route = MaterialPageRoute<void>(
        builder: (screen) => BoardScreen(
          controller: board,
          linkLauncher: UrlLinkLauncher(),
          onSelect: (next) => onSelect(screen, next),
        ),
      );
    } else {
      final calendar = ref.read(calendarProvider);
      unawaited(calendar.openPage());
      route = MaterialPageRoute<void>(
        builder: (screen) => CalendarScreen(
          controller: calendar,
          sourceRepository: ref.read(apiProvider),
          linkLauncher: UrlLinkLauncher(),
          onSelect: (next) => onSelect(screen, next),
        ),
      );
    }
    if (from == NavDestination.chat) {
      navigator.push(route);
    } else {
      navigator.pushReplacement(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = nativeAndroid
        ? ref.watch(notificationProvider)
        : null;
    return ListenableBuilder(
      listenable: notifications ?? const AlwaysStoppedAnimation(0),
      builder: (context, _) => MaterialApp(
        title: 'Minder',
        debugShowCheckedModeBanner: false,
        theme: Tokens.theme,
        home: Builder(
          builder: (context) => ChatScreen(
            controller: ref.watch(chatProvider),
            linkLauncher: UrlLinkLauncher(),
            onNavigate: (to) => _navigate(context, NavDestination.chat, to),
            signIn: () async {
              if (kIsWeb) {
                await ref.read(authProvider).webSignIn();
              } else {
                await ref.read(authProvider).signIn();
                if (nativeAndroid) await notifications!.resume();
              }
            },
            enableNotifications: notifications?.enabled == true
                ? null
                : notifications?.enable,
            notificationStatus: notifications?.enabled == true
                ? null
                : notifications?.status,
            notificationsBusy: notifications?.busy ?? false,
          ),
        ),
      ),
    );
  }
}
