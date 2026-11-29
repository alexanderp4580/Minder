import 'package:flutter/material.dart';

import '../application/calendar_controller.dart';
import '../domain/capture_repository.dart';
import '../domain/link_launcher.dart';
import 'calendar_item_card.dart';
import 'tokens.dart';

/// Shows one item's agenda card, expanded, in a bottom sheet. The sheet follows the
/// controller, so a colour change shows at once and a deleted item closes it.
Future<void> showCalendarItemSheet(
  BuildContext context, {
  required CalendarController controller,
  required String itemId,
  CaptureRepository? sourceRepository,
  LinkLauncher? linkLauncher,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Tokens.voidColor,
  shape: const Border(top: BorderSide(color: Tokens.edge)),
  builder: (sheet) => ListenableBuilder(
    listenable: controller,
    builder: (sheet, _) {
      final item = controller.items.where((i) => i.id == itemId).firstOrNull;
      if (item == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (sheet.mounted) Navigator.of(sheet).maybePop();
        });
        return const SizedBox.shrink();
      }
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * .85,
          ),
          child: SingleChildScrollView(
            key: const ValueKey('item-sheet'),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: CalendarItemCard(
              key: ValueKey('sheet-card-${item.id}'),
              item: item,
              controller: controller,
              sourceRepository: sourceRepository,
              linkLauncher: linkLauncher,
              initiallyExpanded: true,
            ),
          ),
        ),
      );
    },
  ),
);
