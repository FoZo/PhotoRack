import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';

/// The most items the server returns for one page.
const _maxPage = 1000;

/// The size of the first page when a list is loaded again: as much as it already shows (up to
/// the server's limit), at least one normal page.
int firstPageLimit(int loaded, int pageSize) => loaded.clamp(pageSize, _maxPage);

/// Fetches further pages after [first] until the list is as long as it was ([want]). Loading a
/// long list again with only its first page would throw the reader back to its start.
Future<List<T>> fillUp<T>(List<T> first, {required int want, required int total, required Future<List<T>> Function(int offset, int limit) fetch}) async {
  final all = [...first];
  final end = want < total ? want : total;
  while (all.length < end) {
    final next = await fetch(all.length, (end - all.length).clamp(1, _maxPage));
    if (next.isEmpty) break;
    all.addAll(next);
  }
  return all;
}

/// Where a [MediaSliverGrid] lies in its scroll view: known for every grid that was laid out,
/// also for those far outside the screen.
class _GridPlace {
  _GridPlace(this.grid, SliverConstraints c)
      : top = c.precedingScrollExtent,
        stride = (c.crossAxisExtent - grid.gap * (grid.columns - 1)) / grid.columns + grid.gap;
  final MediaSliverGrid grid;
  final double top;

  /// Height of a row with the gap below it.
  final double stride;

  double rowTop(int index) => top + (index ~/ grid.columns) * stride;
}

List<_GridPlace> _places(ScrollController c) {
  final out = <_GridPlace>[];
  if (!c.hasClients || c.positions.length != 1) return out;
  void visit(Element e) {
    final w = e.widget;
    if (w is! MediaSliverGrid) return e.visitChildren(visit);
    final r = e.findRenderObject();
    if (w.items.isNotEmpty && r is RenderSliver && r.attached && r.geometry != null) out.add(_GridPlace(w, r.constraints));
  }

  final root = c.position.context.notificationContext;
  // visitChildren: KeepPlace looks during the layout too, before anything below it has changed.
  if (root is Element && root.mounted) root.visitChildren(visit);
  return out;
}

void _jumpTo(ScrollController c, double offset) => c.jumpTo(offset.clamp(c.position.minScrollExtent, c.position.maxScrollExtent));

/// The offset that shows the row at [top] in the middle, or null when all of it is on screen.
double? revealOffset(ScrollPosition p, double top, double height) {
  if (top >= p.pixels && top + height <= p.pixels + p.viewportDimension) return null;
  return top - (p.viewportDimension - height) / 2;
}

/// Scrolls the grids of [c] to the photo with [Media.key] [key], unless it is on screen. In
/// several groups at once (the albums of a person) the nearest one counts.
void revealMedia(ScrollController c, String key) {
  double? best, height;
  for (final g in _places(c)) {
    final i = g.grid.items.indexWhere((m) => m.key == key);
    if (i < 0) continue;
    final top = g.rowTop(i);
    if (best == null || (top - c.offset).abs() < (best - c.offset).abs()) {
      best = top;
      height = g.stride;
    }
  }
  if (best == null) return;
  final to = revealOffset(c.position, best, height!);
  if (to != null) _jumpTo(c, to);
}

/// Waits until the page below the closed viewer is laid out again, then shows the photo that was
/// open last in the viewer ([last], null when unknown).
Future<void> afterViewer(ScrollController c, String? last) async {
  if (last == null) return;
  await WidgetsBinding.instance.endOfFrame;
  if (c.hasClients) revealMedia(c, last);
}

/// Keeps the photo at the top of the screen there when the width changes (the phone is turned):
/// the rows get another height, so the same scroll offset would show quite another place.
class KeepPlace extends StatefulWidget {
  const KeepPlace({super.key, required this.controller, required this.child});
  final ScrollController controller;
  final Widget child;

  @override
  State<KeepPlace> createState() => _KeepPlaceState();
}

class _KeepPlaceState extends State<KeepPlace> {
  double? _width;

  /// The first photo on screen; read before the new layout, so with the old rows.
  String? _topMedia() {
    final c = widget.controller;
    for (final g in _places(c)) {
      final row = c.offset <= g.top ? 0 : ((c.offset - g.top) / g.stride).floor();
      final i = row * g.grid.columns;
      if (i >= g.grid.items.length) continue;
      // Still above the first photos (folders, a header): the offset stays as it is.
      if (g.top >= c.offset + c.position.viewportDimension) return null;
      return g.grid.items[i].key;
    }
    return null;
  }

  void _restore(String key) {
    final c = widget.controller;
    if (!mounted || !c.hasClients) return;
    for (final g in _places(c)) {
      final i = g.grid.items.indexWhere((m) => m.key == key);
      if (i >= 0) return _jumpTo(c, g.rowTop(i));
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final old = _width;
          _width = box.maxWidth;
          if (old != null && old != box.maxWidth && widget.controller.hasClients && widget.controller.offset > 0) {
            final key = _topMedia();
            if (key != null) WidgetsBinding.instance.addPostFrameCallback((_) => _restore(key));
          }
          return widget.child;
        },
      );
}
