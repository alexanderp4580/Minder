import 'package:flutter/material.dart';

import '../domain/calendar_period.dart';

/// Zooms between the week and the day: the day grows out of its column in the week,
/// and the week shrinks back around the day. With reduced motion the view shows at once.
class ViewZoom extends StatelessWidget {
  const ViewZoom({
    super.key,
    required this.view,
    required this.focus,
    required this.child,
  });

  /// The shown view; a change of it zooms.
  final CalendarView view;

  /// Where the zoom centres: the selected day's column.
  final Alignment focus;
  final Widget child;

  static const _zoom = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final key = ValueKey(view);
    final toDay = view == CalendarView.day;
    return ClipRect(
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : _zoom,
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeOut,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [...previous, ?current],
        ),
        // The outgoing child runs its animation backwards: zooming in, the week grows
        // away as the day grows into place; zooming out, the day shrinks away.
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            alignment: focus,
            scale: Tween(
              begin: (child.key == key) == toDay ? .85 : 1.15,
              end: 1.0,
            ).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: key, child: child),
      ),
    );
  }
}
