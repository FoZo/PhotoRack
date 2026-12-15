import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api_client.dart';
import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';
import '../../ui/scope_menu.dart';
import '../viewer/viewer_page.dart';
import 'timeline_controller.dart';
import 'timeline_layout.dart';

class TimelinePage extends ConsumerStatefulWidget {
  const TimelinePage({super.key});

  @override
  ConsumerState<TimelinePage> createState() => _TimelinePageState();
}

class _TimelinePageState extends ConsumerState<TimelinePage> with AutomaticKeepAliveClientMixin {
  final _scroll = ScrollController();
  final _selection = SelectionController();
  final _pointers = <int, Offset>{};
  double _pinchBase = 0;
  bool _pinching = false;
  late TimelineZoom _zoom = TimelineZoom.parse(ref.read(localPrefsProvider).timelineZoom);
  RowLayout? _layout;
  int _layoutKey = -1;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _scroll.dispose();
    _selection.dispose();
    super.dispose();
  }

  void _pointerChanged() {
    if (_pointers.length == 2) {
      final pts = _pointers.values.toList();
      final d = (pts[0] - pts[1]).distance;
      if (_pinchBase == 0) {
        _pinchBase = d;
        setState(() => _pinching = true);
        return;
      }
      final ratio = d / _pinchBase;
      if (ratio > 1.3) {
        _setZoom(nextZoom(_zoom, -1));
        _pinchBase = d;
      } else if (ratio < 0.75) {
        _setZoom(nextZoom(_zoom, 1));
        _pinchBase = d;
      }
    }
  }

  void _setZoom(TimelineZoom z) {
    if (z == _zoom) return;
    ref.read(localPrefsProvider).timelineZoom = z.name;
    setState(() => _zoom = z);
  }

  void _pointerEnded(int id) {
    _pointers.remove(id);
    if (_pointers.length < 2) {
      _pinchBase = 0;
      if (_pinching) setState(() => _pinching = false);
    }
  }

  Future<void> _open(Media m) async {
    final st = ref.read(timelineProvider);
    final flat = <Media>[
      for (final b in st.buckets) ...?st.months[b.month],
    ];
    final idx = flat.indexWhere((e) => e.id == m.id);
    final loaded = {for (final b in st.buckets) if (st.months.containsKey(b.month)) b.month};
    final pending = [for (final b in st.buckets) if (!loaded.contains(b.month)) b.month];
    var next = 0;
    await openViewer(
      context,
      items: flat,
      index: idx < 0 ? 0 : idx,
      loadMore: () async {
        // Append the next month that is not loaded yet (older than the last loaded one).
        while (next < pending.length) {
          final month = pending[next++];
          await ref.read(timelineProvider.notifier).ensureMonth(month);
          final items = ref.read(timelineProvider).months[month];
          if (items != null && items.isNotEmpty) return items;
        }
        return const [];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = context.l;
    final st = ref.watch(timelineProvider);
    final cols = columnsForZoom(_zoom, ref.watch(columnsProvider));
    final api = ref.watch(apiProvider);
    final memories = ref.watch(memoriesProvider).value ?? const [];
    final ctrl = ref.read(timelineProvider.notifier);
    if (api == null) return const LoadingView();

    return ListenableBuilder(
      listenable: _selection,
      builder: (context, _) => Scaffold(
        appBar: _selection.active
            ? SelectionBar(selection: _selection)
            : AppBar(
                title: Text(l.navTimeline),
                actions: [
                  const ScopeMenuButton(),
                  PopupMenuButton<TimelineZoom>(
                    icon: const Icon(Icons.zoom_in_map),
                    tooltip: l.timelineZoom,
                    initialValue: _zoom,
                    onSelected: _setZoom,
                    itemBuilder: (_) => [
                      CheckedPopupMenuItem(value: TimelineZoom.years, checked: _zoom == TimelineZoom.years, child: Text(l.zoomYears)),
                      CheckedPopupMenuItem(value: TimelineZoom.months, checked: _zoom == TimelineZoom.months, child: Text(l.zoomMonths)),
                      CheckedPopupMenuItem(value: TimelineZoom.days, checked: _zoom == TimelineZoom.days, child: Text(l.zoomDays)),
                    ],
                  ),
                  IconButton(icon: const Icon(Icons.search), tooltip: l.search, onPressed: () => context.push('/timeline/search')),
                ],
              ),
        body: LayoutBuilder(builder: (context, box) {
          if (st.loading) return const LoadingView();
          if (st.error != null && st.buckets.isEmpty) return ErrorView(error: st.error!, onRetry: () => ctrl.reload(full: true));
          if (st.buckets.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => ctrl.reload(full: true),
              child: ListView(children: [SizedBox(height: box.maxHeight * 0.7, child: EmptyView(icon: Icons.photo_library_outlined, title: l.timelineEmpty, subtitle: l.timelineEmptyHint))]),
            );
          }
          final cell = (box.maxWidth - (cols - 1) * 2) / cols;
          final key = Object.hash(st.version, cols, box.maxWidth, memories.length, _zoom);
          if (_layout == null || _layoutKey != key) {
            _layout = buildLayout(buckets: st.buckets, months: st.months, columns: cols, cell: cell, memories: memories.isNotEmpty, zoom: _zoom);
            _layoutKey = key;
          }
          final layout = _layout!;
          final cw = (cell * MediaQuery.devicePixelRatioOf(context)).round().clamp(120, 600);
          return Listener(
            onPointerDown: (e) {
              _pointers[e.pointer] = e.position;
              _pointerChanged();
            },
            onPointerMove: (e) {
              if (_pointers.containsKey(e.pointer)) {
                _pointers[e.pointer] = e.position;
                _pointerChanged();
              }
            },
            onPointerUp: (e) => _pointerEnded(e.pointer),
            onPointerCancel: (e) => _pointerEnded(e.pointer),
            child: Stack(children: [
              RefreshIndicator(
                onRefresh: () => ctrl.reload(full: true),
                child: ListView.builder(
                  controller: _scroll,
                  physics: _pinching ? const NeverScrollableScrollPhysics() : const AlwaysScrollableScrollPhysics(),
                  itemCount: layout.rows.length,
                  itemExtentBuilder: (i, _) => layout.heights[i],
                  itemBuilder: (context, i) => _buildRow(context, layout.rows[i], api, cell, cw, memories, st),
                ),
              ),
              _FastScroller(controller: _scroll, layout: layout),
            ]),
          );
        }),
      ),
    );
  }

  Widget _buildRow(BuildContext context, TimelineRow row, ApiClient api, double cell, int cw, List<Memory> memories, TimelineState st) {
    switch (row) {
      case MemoriesRow():
        return MemoriesStrip(memories: memories, api: api);
      case YearHeaderRow():
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Text('${row.year}  -  ${context.l.mapPhotosHere(row.count)}', style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          ),
        );
      case MonthHeaderRow():
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Text(formatMonth(context, row.month), style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          ),
        );
      case DayHeaderRow():
        final allSel = row.items.every((m) => _selection.contains(m.id));
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
          child: Row(children: [
            Expanded(child: Text(formatDate(context, row.day), style: context.tt.labelLarge?.copyWith(color: context.cs.onSurfaceVariant))),
            if (_selection.active)
              IconButton(
                icon: Icon(allSel ? Icons.check_circle : Icons.radio_button_unchecked),
                tooltip: context.l.selectAll,
                onPressed: () {
                  if (allSel) {
                    for (final m in row.items) {
                      _selection.toggle(m);
                    }
                  } else {
                    _selection.addAll(row.items);
                  }
                },
              ),
          ]),
        );
      case PlaceholderRow():
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) ref.read(timelineProvider.notifier).ensureMonth(row.month);
        });
        return const SizedBox.shrink();
      case MediaRowData():
        if (st.stale.contains(row.month)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) ref.read(timelineProvider.notifier).ensureMonth(row.month);
          });
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Row(children: [
            for (var i = 0; i < row.items.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              SizedBox(
                width: cell,
                height: cell,
                child: MediaTile(
                  key: ValueKey(row.items[i].id),
                  api: api,
                  media: row.items[i],
                  cacheWidth: cw,
                  selecting: _selection.active,
                  selected: _selection.contains(row.items[i].id),
                  onTap: () => _selection.active ? _selection.toggle(row.items[i]) : _open(row.items[i]),
                  onLongPress: () => _selection.toggle(row.items[i]),
                ),
              ),
            ],
          ]),
        );
    }
  }
}

/// Draggable scroll thumb with a month label bubble.
class _FastScroller extends StatefulWidget {
  const _FastScroller({required this.controller, required this.layout});
  final ScrollController controller;
  final RowLayout layout;

  @override
  State<_FastScroller> createState() => _FastScrollerState();
}

class _FastScrollerState extends State<_FastScroller> {
  bool _drag = false;
  bool _visible = false;
  double _offset = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (!widget.controller.hasClients) return;
    setState(() {
      _offset = widget.controller.offset;
      _visible = true;
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && !_drag) setState(() => _visible = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.controller.hasClients || !widget.controller.position.hasContentDimensions) return const SizedBox.shrink();
    final max = widget.controller.position.maxScrollExtent;
    if (max <= 0) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, box) {
      const thumbH = 56.0;
      final track = box.maxHeight - thumbH;
      final frac = (_offset / max).clamp(0.0, 1.0);
      final top = frac * track;
      void dragTo(double dy) {
        final f = ((dy - thumbH / 2) / track).clamp(0.0, 1.0);
        widget.controller.jumpTo(f * max);
      }

      final month = widget.layout.monthAt(_offset);
      return Stack(children: [
        Positioned(
          right: 0,
          top: top,
          child: AnimatedOpacity(
            opacity: _visible || _drag ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Row(children: [
              if (_drag && month.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: context.cs.inverseSurface, borderRadius: BorderRadius.circular(16)),
                  child: Text(formatMonth(context, month), style: TextStyle(color: context.cs.onInverseSurface, fontWeight: FontWeight.w600)),
                ),
              Semantics(
                label: context.l.fastScroller,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: (d) {
                    setState(() => _drag = true);
                    dragTo(top + d.localPosition.dy);
                  },
                  onVerticalDragUpdate: (d) {
                    final box = context.findRenderObject() as RenderBox;
                    dragTo(box.globalToLocal(d.globalPosition).dy);
                  },
                  onVerticalDragEnd: (_) => setState(() => _drag = false),
                  child: Container(
                    width: 28,
                    height: thumbH,
                    margin: const EdgeInsets.only(right: 2),
                    decoration: BoxDecoration(color: context.cs.surfaceContainerHighest.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)]),
                    child: Icon(Icons.unfold_more, size: 18, color: context.cs.onSurfaceVariant),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]);
    });
  }
}

class MemoriesStrip extends StatelessWidget {
  const MemoriesStrip({super.key, required this.memories, required this.api});
  final List<Memory> memories;
  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: memories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) => MemoryCard(memory: memories[i], api: api),
      ),
    );
  }
}

class MemoryCard extends StatelessWidget {
  const MemoryCard({super.key, required this.memory, required this.api, this.width = 120});
  final Memory memory;
  final ApiClient api;
  final double width;

  @override
  Widget build(BuildContext context) {
    final cover = memory.media.isEmpty ? null : memory.media.first;
    return GestureDetector(
      onTap: () {
        if (memory.media.isNotEmpty) openViewer(context, items: memory.media, index: 0);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: width,
          child: Stack(fit: StackFit.expand, children: [
            if (cover != null) PhotoThumb(api: api, id: cover.id, version: cover.thumbVersion, cacheWidth: 360),
            const DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87])),
            ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Text(context.l.yearsAgo(memory.yearsAgo), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ]),
        ),
      ),
    );
  }
}
