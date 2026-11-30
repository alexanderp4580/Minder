import 'package:flutter/material.dart';

import '../domain/calendar_layout.dart';
import 'item_colours.dart';
import 'tokens.dart';

/// The height of a named bar: 20 px, growing with enlarged text.
double spanBarHeight(BuildContext context) =>
    (MediaQuery.textScalerOf(context).scale(12) * 1.4 + 4).clamp(20, 1000);

/// A named, coloured bar for one item across day columns. Angled ends show that the item
/// continues before or after the visible columns. It takes no taps: the day under it does.
class CalendarSpanBar extends StatelessWidget {
  const CalendarSpanBar({super.key, required this.span});
  final LaneSpan span;

  @override
  Widget build(BuildContext context) {
    final item = span.item;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ClipPath(
          clipper: _Continuation(span.before, span.after),
          child: Container(
            alignment: Alignment.centerLeft,
            padding: EdgeInsets.only(left: span.before ? 6 : 4, right: 4),
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                itemColour(item.color).withValues(alpha: .28),
                Tokens.panel,
              ),
              border: Border(
                left: BorderSide(width: 2, color: itemColour(item.color)),
              ),
            ),
            child: Text(
              item.title,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.clip,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: item.done ? Tokens.muted : Tokens.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Continuation extends CustomClipper<Path> {
  const _Continuation(this.before, this.after);
  final bool before, after;
  @override
  Path getClip(Size s) => Path()
    ..moveTo(before ? 4 : 0, 0)
    ..lineTo(after ? s.width - 4 : s.width, 0)
    ..lineTo(s.width, after ? s.height / 2 : 0)
    ..lineTo(after ? s.width - 4 : s.width, s.height)
    ..lineTo(before ? 4 : 0, s.height)
    ..lineTo(0, before ? s.height / 2 : s.height)
    ..close();
  @override
  bool shouldReclip(_Continuation old) =>
      before != old.before || after != old.after;
}
