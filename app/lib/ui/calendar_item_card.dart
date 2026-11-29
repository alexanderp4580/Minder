import 'package:flutter/material.dart';

import '../application/calendar_controller.dart';
import '../domain/capture_repository.dart';
import '../domain/item.dart';
import '../domain/link_launcher.dart';
import 'calendar_item_details.dart';
import 'carbon_icon.dart';
import 'content_action.dart';
import 'format.dart';
import 'item_colours.dart';
import 'item_delete_dialog.dart';
import 'item_sources.dart';
import 'tokens.dart';

String _duration(int minutes) {
  if (minutes < 60) return '$minutes min';
  final h = minutes ~/ 60, m = minutes % 60;
  return m == 0 ? '$h h' : '$h h $m min';
}

/// One item as the agenda and the item sheet show it: time, title, Delete, tags and
/// expandable details with the colour editor.
class CalendarItemCard extends StatefulWidget {
  const CalendarItemCard({
    super.key,
    required this.item,
    required this.controller,
    this.sourceRepository,
    this.linkLauncher,
    this.initiallyExpanded = false,
  });
  final Item item;
  final CalendarController controller;
  final CaptureRepository? sourceRepository;
  final LinkLauncher? linkLauncher;
  final bool initiallyExpanded;

  @override
  State<CalendarItemCard> createState() => _CalendarItemCardState();
}

class _CalendarItemCardState extends State<CalendarItemCard> {
  late bool _expanded = widget.initiallyExpanded;

  void _toggle() => setState(() => _expanded = !_expanded);

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final at = item.placedAt!;
    final time = item.startDate != null
        ? 'All day'
        : item.dueDate != null
        ? 'Due today'
        : item.startAt != null
        ? clock(at)
        : 'Due ${clock(at)}';
    // Departs and Arrives suit a trip across zones; an appointment starts and ends.
    final trip =
        item.startTimezone.isNotEmpty &&
        item.endTimezone.isNotEmpty &&
        item.startTimezone != item.endTimezone;
    final expanded = _expanded;
    final chips = [
      if (!expanded && trip && item.startLocal.isNotEmpty)
        'Departs ${item.startLocal.replaceFirst('T', ' ')} ${item.startTimezone}',
      if (!expanded && trip && item.endLocal.isNotEmpty)
        'Arrives ${item.endLocal.replaceFirst('T', ' ')} ${item.endTimezone}',
      if (item.endDate != null)
        '${item.dateEnd == 'checkout' ? 'Checkout' : 'Ends'} ${item.endDate!.year}-${item.endDate!.month.toString().padLeft(2, '0')}-${item.endDate!.day.toString().padLeft(2, '0')}',
      if (!expanded && item.durationMinutes > 0)
        _duration(item.durationMinutes),
      if (item.status == 'in_progress') 'In progress',
      if (item.priority > 0) 'P${item.priority}',
      if (!expanded && item.location.isNotEmpty) item.location,
      if (item.list.isNotEmpty) item.list,
      if (item.repeat.isNotEmpty) item.repeat,
    ];
    return GestureDetector(
      onTap: _toggle,
      child: Container(
        margin: const EdgeInsets.only(bottom: Tokens.relatedGap),
        padding: const EdgeInsets.all(CalendarTokens.cardPadding),
        decoration: BoxDecoration(
          color: Tokens.panel,
          border: Border(
            top: const BorderSide(color: Tokens.line),
            right: const BorderSide(color: Tokens.line),
            bottom: const BorderSide(color: Tokens.line),
            left: BorderSide(color: itemColour(item.color), width: 3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    time,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Tokens.muted,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () => showDialog<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => ItemDeleteDialog(
                      controller: widget.controller,
                      item: item,
                    ),
                  ),
                  constraints: const BoxConstraints.tightFor(
                    width: Tokens.minTarget,
                    height: Tokens.minTarget,
                  ),
                  icon: const CarbonIcon(
                    CarbonGlyph.delete,
                    color: Tokens.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Tokens.gap),
            Text(
              item.title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: item.done ? Tokens.dim : Tokens.text,
                decoration: item.done ? TextDecoration.lineThrough : null,
              ),
            ),
            if (item.sourceIds.isNotEmpty && widget.sourceRepository != null)
              ContentAction(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => ItemSources(
                    repository: widget.sourceRepository!,
                    sourceIds: item.sourceIds,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text('Email and attachments')),
                    SizedBox(width: 8),
                    Icon(Icons.chevron_right, size: 16),
                  ],
                ),
              ),
            if (chips.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final chip in chips)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Tokens.line),
                      ),
                      child: Text(
                        chip,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Tokens.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 16),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Tokens.line)),
              ),
              child: Semantics(
                expanded: expanded,
                child: ContentAction(
                  onPressed: _toggle,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(expanded ? 'Hide details' : 'Details'),
                        ),
                        const SizedBox(width: 12),
                        CarbonIcon(
                          CarbonGlyph.down,
                          turns: expanded ? 2 : 0,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (expanded)
              CalendarItemDetails(item: item, launcher: widget.linkLauncher),
            if (expanded)
              ItemColourEditor(
                key: ValueKey('item-colour-${item.id}'),
                value: item.color,
                onApply: (color) => widget.controller.changeColor(item, color),
              ),
          ],
        ),
      ),
    );
  }
}
