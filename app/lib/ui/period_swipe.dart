import 'package:flutter/material.dart';

/// Moves one period on a horizontal swipe: left goes forward, right goes back. The new
/// period slides in from the side it comes from; with reduced motion it shows at once.
/// Vertical scrolling inside [child] wins when the finger first moves vertically.
class PeriodSwipe extends StatefulWidget {
  const PeriodSwipe({
    super.key,
    required this.period,
    required this.onNext,
    required this.onPrevious,
    required this.child,
  });

  /// The first day of the shown period; a change of it slides the new child in.
  final DateTime period;
  final VoidCallback onNext, onPrevious;
  final Widget child;

  @override
  State<PeriodSwipe> createState() => _PeriodSwipeState();
}

class _PeriodSwipeState extends State<PeriodSwipe> {
  static const _distance = 64.0, _speed = 300.0;
  static const _slide = Duration(milliseconds: 200);

  double _dx = 0;

  /// 1 when the new period lies ahead (it enters from the right), -1 when behind.
  int _direction = 1;

  @override
  void didUpdateWidget(PeriodSwipe old) {
    super.didUpdateWidget(old);
    if (widget.period != old.period) {
      _direction = widget.period.isAfter(old.period) ? 1 : -1;
    }
  }

  void _end(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final travel = _dx.abs() >= _distance
        ? _dx
        : velocity.abs() >= _speed
        ? velocity
        : 0.0;
    if (travel < 0) widget.onNext();
    if (travel > 0) widget.onPrevious();
  }

  @override
  Widget build(BuildContext context) {
    final key = ValueKey(widget.period);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _dx = 0,
      onHorizontalDragUpdate: (details) => _dx += details.primaryDelta ?? 0,
      onHorizontalDragEnd: _end,
      child: ClipRect(
        child: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : _slide,
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeOut,
          // Periods differ in height (a month grows a lane per overlapping bar), so
          // both align at the top; centred, the shorter one would drop, then jump up.
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, ?current],
          ),
          // The outgoing child runs its animation backwards, so it leaves to the
          // opposite side of the one the new child enters from.
          transitionBuilder: (child, animation) => SlideTransition(
            position: Tween(
              begin: Offset(
                child.key == key
                    ? _direction.toDouble()
                    : -_direction.toDouble(),
                0,
              ),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
          child: KeyedSubtree(key: key, child: widget.child),
        ),
      ),
    );
  }
}
