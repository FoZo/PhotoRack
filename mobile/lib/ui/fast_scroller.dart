import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Gives the label shown next to the fast scroll thumb while it is dragged (a month, a group),
/// for the scroll views below it. [offset] and [max] are the scroll position and its maximum.
class FastScrollLabel extends InheritedWidget {
  const FastScrollLabel({super.key, required this.labelAt, required super.child});
  final String Function(double offset, double max) labelAt;

  static String Function(double, double)? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FastScrollLabel>()?.labelAt;

  @override
  bool updateShouldNotify(FastScrollLabel old) => old.labelAt != labelAt;
}

/// Every long vertical list or grid of the app gets a thumb to drag through it quickly.
class FastScrollBehavior extends MaterialScrollBehavior {
  const FastScrollBehavior();

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) {
    final controller = details.controller;
    if (axisDirectionToAxis(details.direction) != Axis.vertical || controller == null) {
      return super.buildScrollbar(context, child, details);
    }
    return FastScroller(controller: controller, labelAt: FastScrollLabel.maybeOf(context), child: child);
  }
}

/// A draggable thumb on the right of [child], shown while it scrolls and only when the content
/// is several screens long. Dragging jumps through the whole content; [labelAt] names where.
class FastScroller extends StatefulWidget {
  const FastScroller({super.key, required this.controller, required this.child, this.labelAt});
  final ScrollController controller;
  final Widget child;
  final String Function(double offset, double max)? labelAt;

  @override
  State<FastScroller> createState() => _FastScrollerState();
}

class _FastScrollerState extends State<FastScroller> {
  static const _thumbH = 56.0;

  /// Content shorter than this many screens scrolls well enough by hand.
  static const _minScreens = 3.0;

  bool _drag = false;
  bool _visible = false;
  double _offset = 0;
  double _max = 0;
  double _viewport = 0;
  Timer? _hide;

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    // Content that got shorter (a turned phone) moves the list during the layout: too late to build.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      final m = n.metrics.copyWith();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _update(n, m);
      });
      return false;
    }
    _update(n, n.metrics);
    return false;
  }

  void _update(ScrollNotification n, ScrollMetrics m) {
    if (!m.hasContentDimensions) return;
    final long = m.maxScrollExtent > m.viewportDimension * _minScreens;
    final show = long && (n is ScrollUpdateNotification || _drag);
    setState(() {
      _offset = m.pixels;
      _max = m.maxScrollExtent;
      _viewport = m.viewportDimension;
      if (show) _visible = true;
    });
    if (show) {
      _hide?.cancel();
      _hide = Timer(const Duration(milliseconds: 1500), () {
        if (mounted && !_drag) setState(() => _visible = false);
      });
    }
  }

  ScrollPosition? get _position => widget.controller.hasClients && widget.controller.positions.length == 1 ? widget.controller.position : null;

  void _jump(double dy, double track) {
    final p = _position;
    if (p == null || _max <= 0) return;
    final f = ((dy - _thumbH / 2) / track).clamp(0.0, 1.0);
    p.jumpTo(f * _max);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final long = _max > _viewport * _minScreens;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Stack(children: [
        widget.child,
        if (long)
          Positioned.fill(
            child: LayoutBuilder(builder: (context, box) {
              final track = (box.maxHeight - _thumbH).clamp(1.0, double.infinity);
              final top = (_offset / _max).clamp(0.0, 1.0) * track;
              final label = _drag ? widget.labelAt?.call(_offset, _max) ?? '' : '';
              return Stack(children: [
                Positioned(
                  right: 0,
                  top: top,
                  child: IgnorePointer(
                    ignoring: !_visible && !_drag,
                    child: AnimatedOpacity(
                      opacity: _visible || _drag ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Row(children: [
                        if (label.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(color: cs.inverseSurface, borderRadius: BorderRadius.circular(16)),
                            child: Text(label, style: TextStyle(color: cs.onInverseSurface, fontWeight: FontWeight.w600)),
                          ),
                        Semantics(
                          label: AppLocalizations.of(context).fastScroller,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onVerticalDragStart: (d) {
                              _hide?.cancel();
                              setState(() => _drag = true);
                            },
                            onVerticalDragUpdate: (d) {
                              final rb = context.findRenderObject() as RenderBox?;
                              if (rb != null) _jump(rb.globalToLocal(d.globalPosition).dy, track);
                            },
                            onVerticalDragEnd: (_) {
                              setState(() => _drag = false);
                              _hide = Timer(const Duration(milliseconds: 1500), () {
                                if (mounted) setState(() => _visible = false);
                              });
                            },
                            child: Container(
                              width: 28,
                              height: _thumbH,
                              margin: const EdgeInsets.only(right: 2),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerHighest.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
                              ),
                              child: Icon(Icons.unfold_more, size: 18, color: cs.onSurfaceVariant),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ]);
            }),
          ),
      ]),
    );
  }
}
