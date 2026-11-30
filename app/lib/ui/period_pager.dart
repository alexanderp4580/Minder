import 'dart:ui' show PointerDeviceKind, lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../domain/calendar_period.dart';

/// The shown period and the ones beside it as pages: a drag moves them under the finger
/// and a release snaps to one. A settled page names its period through [onPage]; a new
/// [anchor] from elsewhere (arrows, Today) slides to its page, at once with reduced
/// motion.
class PeriodPager extends StatefulWidget {
  const PeriodPager({
    super.key,
    required this.view,
    required this.anchor,
    required this.onPage,
    required this.builder,
    this.fitHeight = false,
  });
  final CalendarView view;

  /// The day that names the shown period.
  final DateTime anchor;
  final ValueChanged<DateTime> onPage;

  /// Builds the page of the period that holds the given day.
  final Widget Function(BuildContext context, DateTime anchor) builder;

  /// True when the pager sits in a scrolling column (the month): it takes the height
  /// of its pages, blended between two while a drag shows both. Otherwise it fills
  /// the space it gets.
  final bool fitHeight;

  @override
  State<PeriodPager> createState() => _PeriodPagerState();
}

class _PeriodPagerState extends State<PeriodPager> {
  /// Far from page 0, so the owner can page back as far as forward.
  static const _origin = 100000;
  static const _slide = Duration(milliseconds: 300);

  late final DateTime _base = widget.anchor;
  final _pages = PageController(initialPage: _origin);
  final _heights = <int, double>{};

  int _pageOf(DateTime anchor) =>
      _origin + periodOffset(widget.view, _base, anchor);

  int get _shown => _pageOf(widget.anchor);

  /// Steps from the shown day, so the selected weekday survives paging.
  DateTime _anchorOf(int page) =>
      stepSelected(widget.view, widget.anchor, page - _shown);

  @override
  void didUpdateWidget(PeriodPager old) {
    super.didUpdateWidget(old);
    final target = _shown;
    if (!_pages.hasClients || _pages.page == null) return;
    if (_pages.page!.round() == target) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pages.hasClients) return;
      final from = _pages.page!.round();
      if (from == target) return;
      if (MediaQuery.disableAnimationsOf(context) ||
          (from - target).abs() > 1) {
        _pages.jumpToPage(target);
      } else {
        _pages.animateToPage(target, duration: _slide, curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _setHeight(int page, double height) {
    if (!mounted || _heights[page] == height) return;
    setState(() => _heights[page] = height);
  }

  void _settled(int page) {
    // Arrows and Today land on the page of a period the controller already shows.
    if (page != _shown) widget.onPage(_anchorOf(page));
  }

  Widget _page(BuildContext context, int page) {
    final child = widget.builder(context, _anchorOf(page));
    if (!widget.fitHeight) return child;
    return OverflowBox(
      alignment: Alignment.topCenter,
      minHeight: 0,
      maxHeight: double.infinity,
      child: _ReportHeight(
        onHeight: (height) => _setHeight(page, height),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pager = PageView.builder(
      controller: _pages,
      // A mouse drag pages too, as a finger does; Flutter leaves mice out by default.
      scrollBehavior: ScrollConfiguration.of(context)
          .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      onPageChanged: _settled,
      itemBuilder: _page,
    );
    if (!widget.fitHeight) return pager;
    return AnimatedBuilder(
      animation: _pages,
      builder: (context, child) {
        final position = _pages.hasClients && _pages.position.haveDimensions
            ? _pages.page!
            : _shown.toDouble();
        final low = position.floor(), high = position.ceil();
        final fallback = _heights[_shown] ?? _heights[low] ?? _heights[high];
        final height = lerpDouble(
          _heights[low] ?? fallback,
          _heights[high] ?? fallback,
          position - low,
        );
        // The first frame measures the shown page before the pager takes its height.
        if (height == null) {
          return _ReportHeight(
            onHeight: (h) => _setHeight(_shown, h),
            child: widget.builder(context, widget.anchor),
          );
        }
        return SizedBox(
          key: const ValueKey('period-pager'),
          height: height,
          child: child,
        );
      },
      child: pager,
    );
  }
}

/// Reports its child's height after layout.
class _ReportHeight extends SingleChildRenderObjectWidget {
  const _ReportHeight({required this.onHeight, required super.child});
  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReportHeight(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderReportHeight renderObject,
  ) => renderObject.onHeight = onHeight;
}

class _RenderReportHeight extends RenderProxyBox {
  _RenderReportHeight(this.onHeight);
  ValueChanged<double> onHeight;
  double? _reported;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _reported) return;
    _reported = height;
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
  }
}
