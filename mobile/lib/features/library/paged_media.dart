import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api_client.dart';
import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';
import '../../ui/fast_scroller.dart';
import '../viewer/viewer_page.dart';

typedef MediaFetcher = Future<MediaPage> Function(int offset, int limit);

/// Splits the loaded photos into titled groups; set, every page is loaded first.
typedef MediaGrouper = List<({String title, List<Media> items})> Function(List<Media> items);

/// Paged grid over a [MediaFetcher] (favorites, search). Rebuild with a new
/// [fetchKey] to restart from the first page.
class PagedMediaScaffold extends ConsumerStatefulWidget {
  const PagedMediaScaffold({
    super.key,
    required this.title,
    required this.fetch,
    required this.fetchKey,
    required this.emptyIcon,
    required this.emptyTitle,
    this.emptySubtitle,
    this.header,
    this.sliverHeader,
    this.hideEmpty = false,
    this.appBarActions = const [],
    this.waiting = false,
    this.albumId,
    this.albumCanWrite = false,
    this.groups,
    this.groupsLoadAll = true,
  });
  final int? albumId;
  final bool albumCanWrite;
  final String title;
  final MediaFetcher fetch;
  final Object fetchKey;
  final IconData emptyIcon;
  final String emptyTitle;
  final String? emptySubtitle;
  final Widget? header;

  /// Scrolls with the grid (folder rows). When there are no media it is shown on its own
  /// above the empty state, or without it when [hideEmpty] is set.
  final Widget? sliverHeader;
  final bool hideEmpty;
  final List<Widget> appBarActions;

  /// When true nothing is fetched and the empty state is replaced by a hint (search without query).
  final bool waiting;

  /// Shows the photos in titled groups instead of one grid.
  final MediaGrouper? groups;

  /// Whether [groups] need every page first. Not for groups that follow the order of the pages
  /// (months of a date order): a later page only adds to the last group, so paging goes on.
  final bool groupsLoadAll;

  @override
  ConsumerState<PagedMediaScaffold> createState() => _PagedMediaScaffoldState();
}

class _PagedMediaScaffoldState extends ConsumerState<PagedMediaScaffold> {
  final _scroll = ScrollController();
  final _selection = SelectionController();
  final List<Media> _items = [];
  int _total = 0;
  bool _loading = true;
  bool _busy = false;
  Object? _error;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) _more();
    });
    ref.listenManual(libraryRevisionProvider, (_, _) => _reload());
    _reload();
  }

  @override
  void didUpdateWidget(covariant PagedMediaScaffold old) {
    super.didUpdateWidget(old);
    if (old.fetchKey != widget.fetchKey) _reload();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _selection.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final gen = ++_gen;
    if (widget.waiting) {
      setState(() {
        _items.clear();
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() => _loading = _items.isEmpty);
    try {
      final p = await widget.fetch(0, 200);
      if (!mounted || gen != _gen) return;
      final all = [...p.media];
      final loadAll = widget.groups != null && widget.groupsLoadAll;
      if (loadAll) {
        // Groups need every photo: a later page may add one to the first group.
        while (all.length < p.total) {
          final n = await widget.fetch(all.length, 500);
          if (!mounted || gen != _gen) return;
          if (n.media.isEmpty) break;
          all.addAll(n.media);
        }
      }
      setState(() {
        _items
          ..clear()
          ..addAll(all);
        _total = loadAll ? all.length : p.total;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted && gen == _gen) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<List<Media>> _more() async {
    if (_busy || _items.length >= _total) return const [];
    _busy = true;
    final gen = _gen;
    try {
      final p = await widget.fetch(_items.length, 200);
      if (!mounted || gen != _gen) return const [];
      setState(() => _items.addAll(p.media));
      return p.media;
    } catch (_) {
      return const [];
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = ref.watch(apiProvider);
    final cols = ref.watch(columnsProvider);
    if (api == null) return const LoadingView();
    return ListenableBuilder(
      listenable: _selection,
      builder: (context, _) => PopScope(
        canPop: !_selection.active,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _selection.clear();
        },
        child: Scaffold(
          appBar: _selection.active ? SelectionBar(selection: _selection, albumId: widget.albumId, albumCanWrite: widget.albumCanWrite) : AppBar(title: Text(widget.title), actions: widget.appBarActions),
          body: Column(children: [
            if (widget.header != null) widget.header!,
            Expanded(
              child: _loading
                  ? const LoadingView()
                  : _error != null && _items.isEmpty
                      ? ErrorView(error: _error!, onRetry: _reload)
                      : _items.isEmpty && widget.sliverHeader == null
                          ? EmptyView(icon: widget.emptyIcon, title: widget.emptyTitle, subtitle: widget.emptySubtitle)
                          : FastScrollLabel(
                              labelAt: _labelAt,
                              child: RefreshIndicator(
                              onRefresh: _reload,
                              child: CustomScrollView(controller: _scroll, physics: const AlwaysScrollableScrollPhysics(), slivers: [
                                if (widget.sliverHeader != null) SliverToBoxAdapter(child: widget.sliverHeader),
                                if (_items.isEmpty && !widget.hideEmpty)
                                  SliverFillRemaining(hasScrollBody: false, child: EmptyView(icon: widget.emptyIcon, title: widget.emptyTitle, subtitle: widget.emptySubtitle))
                                else if (widget.groups != null)
                                  ..._grouped(api, cols)
                                else
                                  MediaSliverGrid(
                                  api: api,
                                  items: _items,
                                  columns: cols,
                                  gap: ref.watch(compactProvider) ? 1 : 2,
                                  selection: _selection,
                                  onOpen: (i) => openViewer(context, items: List.of(_items), index: i, loadMore: _more, total: _total),
                                ),
                                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                              ]),
                            ),
                            ),
            ),
          ]),
        ),
      ),
    );
  }

  /// What the fast scroll thumb shows while dragged: the group, else the month of the photo
  /// at that place (by its share of the loaded photos).
  String _labelAt(double offset, double max) {
    final groups = widget.groups?.call(_items);
    final list = groups == null ? _items : [for (final g in groups) ...g.items];
    if (list.isEmpty || max <= 0) return '';
    var i = ((offset / max) * (list.length - 1)).round().clamp(0, list.length - 1);
    if (groups != null) {
      for (final g in groups) {
        if (i < g.items.length) return g.title;
        i -= g.items.length;
      }
      return '';
    }
    final d = list[i].takenAt ?? list[i].modifiedAt;
    if (d == null) return '';
    final l = d.toLocal();
    return formatMonth(context, '${l.year}-${l.month.toString().padLeft(2, '0')}');
  }

  /// A heading and a grid per group; the viewer swipes through all groups in order.
  List<Widget> _grouped(ApiClient api, int cols) {
    final groups = widget.groups!(_items);
    final all = [for (final g in groups) ...g.items];
    final out = <Widget>[];
    var start = 0;
    for (final g in groups) {
      final offset = start;
      out
        ..add(
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(g.title, style: Theme.of(context).textTheme.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                  Text('${g.items.length}', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
        )
        ..add(
          MediaSliverGrid(
            api: api,
            items: g.items,
            columns: cols,
            gap: ref.watch(compactProvider) ? 1 : 2,
            selection: _selection,
            onOpen: (i) => openViewer(context, items: all, index: offset + i, total: all.length),
          ),
        );
      start += g.items.length;
    }
    return out;
  }
}
