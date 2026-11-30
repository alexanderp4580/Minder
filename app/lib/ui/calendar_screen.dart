import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../application/calendar_controller.dart';
import '../domain/calendar_layout.dart';
import '../domain/calendar_period.dart';
import '../domain/capture_repository.dart';
import '../domain/item.dart';
import '../domain/link_launcher.dart';
import 'bottom_nav.dart';
import 'calendar_day_view.dart';
import 'calendar_item_sheet.dart';
import 'calendar_month_view.dart';
import 'calendar_time_grid.dart';
import 'calendar_view_bar.dart';
import 'calendar_week_view.dart';
import 'format.dart';
import 'orbital_background.dart';
import 'period_pager.dart';
import 'screen_header.dart';
import 'tokens.dart';
import 'view_zoom.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.controller,
    this.sourceRepository,
    this.linkLauncher,
    this.onSelect,
  });

  /// Switches screens. Without it the bar returns to the previous screen.
  final ValueChanged<NavDestination>? onSelect;
  final CaptureRepository? sourceRepository;
  final LinkLauncher? linkLauncher;
  final CalendarController controller;
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  CalendarController get c => widget.controller;

  /// Where the day and week grids open, in minutes from 00:00 (1 px a minute).
  double _gridOffset = 0;

  /// Set when the grid should open afresh once the period's items have loaded:
  /// on opening the screen, on a view change and on Today.
  bool _placeGrid = true;
  int _placements = 0;
  late CalendarView _view;

  /// Where the week was scrolled when a day opened from it; Back returns there.
  double _weekOffset = 0;
  bool _back = false;

  @override
  void initState() {
    super.initState();
    _view = c.view;
    c.addListener(_changed);
    _place();
  }

  void _changed() {
    if (c.view != _view) {
      if (c.returnsToWeek) _weekOffset = _gridOffset;
      _view = c.view;
      if (_back) {
        _gridOffset = _weekOffset;
      } else {
        _placeGrid = true;
      }
      _back = false;
    }
    _place();
    if (mounted) setState(() {});
  }

  void _place() {
    if (!_placeGrid || c.loading) return;
    _placeGrid = false;
    _gridOffset = openingMinute(c.periodDays, c.now, c.items).toDouble();
    _placements++;
  }

  void _today() {
    _placeGrid = true;
    unawaited(c.goToday());
  }

  Key _gridKey(DateTime anchor) => ValueKey(
    'grid-${c.view.name}-${isoDate(periodDays(c.view, anchor).first)}-$_placements',
  );

  void _openItem(Item item) => showCalendarItemSheet(
    context,
    controller: c,
    itemId: item.id,
    sourceRepository: widget.sourceRepository,
    linkLauncher: widget.linkLauncher,
  );

  @override
  void dispose() {
    c.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !c.returnsToWeek,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) return;
      _back = true;
      unawaited(c.setView(CalendarView.week));
    },
    child: _scaffold(context),
  );

  Widget _scaffold(BuildContext context) => Scaffold(
    bottomNavigationBar: BottomNav(
      current: NavDestination.calendar,
      onSelect: widget.onSelect ?? (_) => Navigator.of(context).maybePop(),
    ),
    body: OrbitalBackground(
      scene: OrbitScene.calendar,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = math.min(
              constraints.maxWidth,
              CalendarTokens.maxWidth,
            );
            // Gutters shrink first so seven day columns keep 44 px targets.
            final columns = c.view == CalendarView.week
                ? hourColumnWidth(context) + 7 * Tokens.minTarget
                : 7 * Tokens.minTarget;
            final gutter = math.min(
              CalendarTokens.gutter,
              math.max(0.0, (width - columns) / 2),
            );
            return c.view == CalendarView.month
                ? _month(width, gutter)
                : _timed(width, gutter);
          },
        ),
      ),
    ),
  );

  Widget _controls() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CalendarViewRow(view: c.view, onView: c.setView, onToday: _today),
      const SizedBox(height: Tokens.relatedGap),
      CalendarPeriodBar(
        view: c.view,
        selected: c.view == CalendarView.month ? c.month : c.selected,
        onPrevious: c.previous,
        onNext: c.next,
      ),
    ],
  );

  Widget _column(double width, double gutter, Widget child) => Center(
    child: SizedBox(
      width: width,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: gutter),
        child: child,
      ),
    ),
  );

  Widget _month(double width, double gutter) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ScreenHeader(title: 'CALENDAR'),
        _column(
          width,
          gutter,
          Padding(
            padding: const EdgeInsets.only(
              top: Tokens.relatedGap,
              bottom: Tokens.blockGap,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _controls(),
                const SizedBox(height: Tokens.sectionGap),
                PeriodPager(
                  key: const ValueKey('pager-month'),
                  view: CalendarView.month,
                  anchor: c.month,
                  onPage: c.showPeriod,
                  fitHeight: true,
                  builder: (context, month) =>
                      CalendarMonthGrid(controller: c, month: month),
                ),
                const SizedBox(height: Tokens.blockGap),
                CalendarAgenda(
                  controller: c,
                  sourceRepository: widget.sourceRepository,
                  linkLauncher: widget.linkLauncher,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _timed(double width, double gutter) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ScreenHeader(title: 'CALENDAR'),
      _column(
        width,
        gutter,
        Padding(
          padding: const EdgeInsets.only(top: Tokens.relatedGap),
          child: _controls(),
        ),
      ),
      Expanded(
        child: Center(
          child: SizedBox(
            width: width,
            child: ViewZoom(
              view: c.view,
              focus: _dayFocus(width, gutter),
              child: PeriodPager(
                key: ValueKey('pager-${c.view.name}'),
                view: c.view,
                anchor: c.anchor,
                onPage: c.showPeriod,
                builder: (context, anchor) => c.view == CalendarView.day
                    ? CalendarDayView(
                        controller: c,
                        day: anchor,
                        gutter: gutter,
                        gridKey: _gridKey(anchor),
                        initialOffset: _gridOffset,
                        onScroll: (offset) => _gridOffset = offset,
                        onItem: _openItem,
                      )
                    : CalendarWeekView(
                        controller: c,
                        anchor: anchor,
                        gutter: gutter,
                        gridKey: _gridKey(anchor),
                        initialOffset: _gridOffset,
                        onScroll: (offset) => _gridOffset = offset,
                      ),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  /// The centre of the selected day's week column, where the week and day zoom.
  Alignment _dayFocus(double width, double gutter) {
    final hours = hourColumnWidth(context);
    final column = (width - 2 * gutter - hours) / 7;
    final x = gutter + hours + (c.selected.weekday - .5) * column;
    return Alignment(x / width * 2 - 1, 0);
  }
}
