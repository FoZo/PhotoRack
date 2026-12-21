import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api_client.dart';
import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';
import '../../ui/folder_tile.dart';
import '../../ui/type_filter.dart';
import '../albums/album_actions.dart';
import '../../vault/vault_actions.dart';
import '../upload/upload_flow.dart';
import '../viewer/viewer_page.dart';
import 'folder_actions.dart';

const _pageSize = 200;

/// True when the server can list a whole folder tree (`/browse?recursive=true`, from 1.11.0).
final folderRecursiveProvider = FutureProvider<bool>((ref) async {
  final api = ref.watch(apiProvider);
  if (api == null) return false;
  try {
    return (await api.info()).folderRecursive;
  } catch (_) {
    return false;
  }
});

/// The browse route for [path] in the tab the caller is in: folders opened from "Shared with me"
/// stay in the More tab, so back returns there.
String folderBrowseUri(BuildContext context, String path) {
  final inMore = GoRouterState.of(context).matchedLocation.startsWith('/more/');
  return Uri(path: inMore ? '/more/shared/browse' : '/folders/browse', queryParameters: {'path': path}).toString();
}

class FoldersPage extends ConsumerStatefulWidget {
  const FoldersPage({super.key, required this.path});
  final String path;

  @override
  ConsumerState<FoldersPage> createState() => _FoldersPageState();
}

class _FoldersPageState extends ConsumerState<FoldersPage> {
  final _scroll = ScrollController();
  final _selection = SelectionController();
  BrowseResult? _result;
  final List<Media> _media = [];
  Object? _error;
  bool _loading = true;
  bool _loadingMore = false;
  late String _sort = ref.read(localPrefsProvider).folderSort;
  late String _order = ref.read(localPrefsProvider).folderOrder;
  late String? _type = _typeOrNull(ref.read(localPrefsProvider).folderType);
  late bool _subfolders = ref.read(localPrefsProvider).folderSubfolders;

  bool get _isRoot => widget.path == '/';

  /// The root lists only the virtual top folders: there is no tree to flatten. A server without
  /// the option ignores the flag and lists the folder's own files.
  bool get _recursive => _subfolders && !_isRoot;

  static String? _typeOrNull(String v) => v == 'image' || v == 'video' ? v : null;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) _loadMore();
    });
    ref.listenManual(libraryRevisionProvider, (_, _) => _load(silent: true));
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _selection.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final r = await ref.read(apiProvider)!.browse(widget.path, sort: _sort, order: _order, type: _type, recursive: _recursive, limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _result = r;
        _media
          ..clear()
          ..addAll(r.media);
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (e is ApiException && (e.isUseVaultApi || e.isVaultLocked) && await redirectIntoVault(context, ref, widget.path, e)) return;
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<List<Media>> _loadMore() async {
    final r = _result;
    if (r == null || _loadingMore || _media.length >= r.total) return const [];
    _loadingMore = true;
    try {
      final next = await ref.read(apiProvider)!.browse(widget.path, sort: _sort, order: _order, type: _type, recursive: _recursive, offset: _media.length, limit: _pageSize);
      if (!mounted) return const [];
      setState(() => _media.addAll(next.media));
      return next.media;
    } catch (_) {
      return const [];
    } finally {
      _loadingMore = false;
    }
  }

  void _setSort(String sort, String order) {
    final p = ref.read(localPrefsProvider);
    p.folderSort = sort;
    p.folderOrder = order;
    _sort = sort;
    _order = order;
    _load();
  }

  void _setType(String? type) {
    ref.read(localPrefsProvider).folderType = type ?? '';
    _type = type;
    _load();
  }

  void _setSubfolders(bool on) {
    ref.read(localPrefsProvider).folderSubfolders = on;
    _subfolders = on;
    _load();
  }

  Future<void> _newFolder() async {
    final name = await promptText(context, context.l.newFolder, hint: context.l.folderName, validator: (v) => validateName(context, v));
    if (name == null || name.isEmpty || !mounted) return;
    try {
      await ref.read(apiProvider)!.mkdir('${widget.path}/$name');
      ref.read(libraryRevisionProvider.notifier).bump();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _renameFolder(Folder f) async {
    final name = await promptText(context, context.l.rename, initial: f.name, validator: (v) => validateName(context, v));
    if (name == null || name == f.name || !mounted) return;
    try {
      await ref.read(apiProvider)!.rename(f.path, name);
      ref.read(libraryRevisionProvider.notifier).bump();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _folderMenu(Folder f) async {
    final l = context.l;
    final personal = f.path.startsWith('/personal/');
    final fr = f.rights;
    final editable = !isShareRoot(f.path);
    if (f.isVault) {
      if (isOwnPersonalPath(f.path)) await openVaultFromTile(context, ref, f);
      return;
    }
    final v = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: Text(f.name, style: c.tt.titleMedium)),
            if (folderCanFavorite(f)) ListTile(leading: Icon(f.favorite ? Icons.favorite : Icons.favorite_border), title: Text(f.favorite ? l.removeFromFavorites : l.addToFavorites), onTap: () => Navigator.pop(c, 'favorite')),
            if (folderCanAlbum(f)) ListTile(leading: const Icon(Icons.photo_album_outlined), title: Text(l.addToAlbum), onTap: () => Navigator.pop(c, 'album')),
            if (f.coverCustom && fr.edit) ListTile(leading: const Icon(Icons.auto_awesome_outlined), title: Text(l.folderCoverReset), onTap: () => Navigator.pop(c, 'cover')),
            if (isOwnPersonalPath(f.path) && editable) ListTile(leading: const Icon(Icons.lock_outline), title: Text(l.lockThisFolder), onTap: () => Navigator.pop(c, 'vault')),
            if (editable && fr.move) ListTile(leading: const Icon(Icons.drive_file_rename_outline), title: Text(l.rename), onTap: () => Navigator.pop(c, 'rename')),
            if (editable && fr.move) ListTile(leading: const Icon(Icons.drive_file_move_outline), title: Text(l.moveTo), onTap: () => Navigator.pop(c, 'move')),
            if (fr.read) ListTile(leading: const Icon(Icons.copy_outlined), title: Text(l.copyTo), onTap: () => Navigator.pop(c, 'copy')),
            if (personal && editable) ListTile(leading: const Icon(Icons.person_add_alt_outlined), title: Text(l.shareWithUser), onTap: () => Navigator.pop(c, 'share')),
            if (fr.share) ListTile(leading: const Icon(Icons.link), title: Text(l.createLink), onTap: () => Navigator.pop(c, 'link')),
            if (fr.share) ListTile(leading: const Icon(Icons.link_outlined), title: Text(l.manageLinks), onTap: () => Navigator.pop(c, 'links')),
            if (fr.read) ListTile(leading: const Icon(Icons.folder_zip_outlined), title: Text(l.downloadZip), onTap: () => Navigator.pop(c, 'zip')),
            if (editable && fr.delete) ListTile(leading: Icon(Icons.delete_outline, color: c.cs.error), title: Text(l.delete), onTap: () => Navigator.pop(c, 'delete')),
          ]),
        ),
      ),
    );
    if (v == null || !mounted) return;
    switch (v) {
      case 'favorite':
        await setFavorites(context, ref, const [], !f.favorite, folders: [f]);
      case 'album':
        await addToAlbum(context, ref, folders: [f]);
      case 'cover':
        try {
          await ref.read(apiProvider)!.clearFolderCover(f.path);
          ref.read(libraryRevisionProvider.notifier).bump();
          if (mounted) showSnack(context, l.folderCoverResetDone(f.name));
        } catch (e) {
          if (mounted) showError(context, e);
        }
      case 'vault':
        await startLockFolder(context, ref, f.path, f.name);
      case 'rename':
        await _renameFolder(f);
      case 'move':
        await transferPaths(context, ref, [f.path], copy: false);
      case 'copy':
        await transferPaths(context, ref, [f.path], copy: true);
      case 'share':
        await shareFolderWithUser(context, ref, f.path);
      case 'link':
        await createPublicLink(context, ref, f.path);
      case 'links':
        await manageLinks(context, ref, f.path);
      case 'zip':
        await downloadZip(context, ref, [f.path], f.name);
      case 'delete':
        await deletePaths(context, ref, [f.path], what: l.confirmDeleteOne(f.name));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(apiProvider);
    if (api == null) return const LoadingView();
    final cols = ref.watch(columnsProvider);
    final compact = ref.watch(compactProvider);
    final r = _result;
    final rights = r?.rights ?? Rights.none;
    final canCreate = rights.create;
    final traverse = r?.traverseOnly ?? false;
    final canRecurse = ref.watch(folderRecursiveProvider).value ?? false;

    return ListenableBuilder(
      listenable: _selection,
      builder: (context, _) => PopScope(
        canPop: !_selection.active,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _selection.clear();
        },
        child: Scaffold(
          appBar: _selection.active
              ? SelectionBar(selection: _selection)
              : AppBar(
                  automaticallyImplyLeading: !_isRoot,
                  title: Text(_isRoot ? l.navFolders : localFolderName(context, widget.path, r?.name ?? widget.path.split('/').last)),
                  actions: [
                    if (!_isRoot)
                      TypeFilterButton(
                        type: _type,
                        onType: _setType,
                        subfolders: canRecurse ? _subfolders : null,
                        onSubfolders: _setSubfolders,
                      ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.sort),
                      tooltip: l.sort,
                      onSelected: (v) {
                        final p = v.split(':');
                        _setSort(p[0], p[1]);
                      },
                      itemBuilder: (_) => [
                        for (final s in [('date', l.sortDate), ('name', l.sortName), ('size', l.sortSize)])
                          for (final o in ['desc', 'asc'])
                            CheckedPopupMenuItem(
                              value: '${s.$1}:$o',
                              checked: _sort == s.$1 && _order == o,
                              child: Text('${s.$2} ${o == 'desc' ? '(${l.descending})' : '(${l.ascending})'}'),
                            ),
                      ],
                    ),
                    if (!_isRoot && !traverse)
                      PopupMenuButton<String>(
                        onSelected: (v) async {
                          switch (v) {
                            case 'new':
                              await _newFolder();
                            case 'upload':
                              await startUploadFlow(context, ref, widget.path);
                            case 'select':
                              final sel = _result?.folders.where((f) => !f.isVault && !f.traverseOnly).firstOrNull;
                              if (_media.isNotEmpty) {
                                _selection.toggle(_media.first);
                              } else if (sel != null) {
                                _selection.toggleFolder(sel);
                              }
                            case 'share':
                              await shareFolderWithUser(context, ref, widget.path);
                            case 'link':
                              await createPublicLink(context, ref, widget.path);
                            case 'zip':
                              await downloadZip(context, ref, [widget.path], r?.name ?? 'folder');
                          }
                        },
                        itemBuilder: (_) => [
                          if (canCreate) PopupMenuItem(value: 'new', child: Text(l.newFolder)),
                          if (canCreate) PopupMenuItem(value: 'upload', child: Text(l.uploadHere)),
                          PopupMenuItem(value: 'select', enabled: _media.isNotEmpty || (_result?.folders.isNotEmpty ?? false), child: Text(l.select)),
                          if (widget.path.startsWith('/personal/')) PopupMenuItem(value: 'share', child: Text(l.shareWithUser)),
                          if (rights.share) PopupMenuItem(value: 'link', child: Text(l.createLink)),
                          if (rights.read) PopupMenuItem(value: 'zip', child: Text(l.downloadZip)),
                        ],
                      ),
                  ],
                ),
          floatingActionButton: !_isRoot && canCreate && !_selection.active
              ? FloatingActionButton.extended(
                  onPressed: () => startUploadFlow(context, ref, widget.path),
                  icon: const Icon(Icons.upload),
                  label: Text(l.upload),
                )
              : null,
          body: _body(api, cols, compact),
        ),
      ),
    );
  }

  Widget _body(ApiClient api, int cols, bool compact) {
    final l = context.l;
    if (_loading) return const LoadingView();
    if (_error != null && _result == null) return ErrorView(error: _error!, onRetry: _load);
    final r = _result!;
    final crumbs = r.breadcrumbs;
    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (crumbs.isNotEmpty)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    Center(child: ActionChip(avatar: const Icon(Icons.home_outlined, size: 18), label: Text(l.navFolders), onPressed: () => context.go('/folders'))),
                    for (final b in crumbs)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Center(
                          child: ActionChip(
                            label: Text(localFolderName(context, b.path, b.name)),
                            onPressed: b.path == widget.path ? null : () => context.push(folderBrowseUri(context, b.path)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (inOtherUsersSpace(widget.path, ref.read(authProvider).user?.username))
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Row(children: [
                  Icon(Icons.admin_panel_settings_outlined, size: 18, color: context.cs.tertiary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l.privateSpaceBanner, style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant))),
                ]),
              ),
            ),
          if (r.traverseOnly && r.folders.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Row(children: [
                  Icon(Icons.lock_outline, size: 18, color: context.cs.outline),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l.traverseOnlyHint, style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant))),
                ]),
              ),
            ),
          if (r.folders.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.all(compact ? 6 : 12),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: compact ? 150 : 200, mainAxisSpacing: compact ? 4 : 10, crossAxisSpacing: compact ? 4 : 10, childAspectRatio: 1.05),
                delegate: SliverChildBuilderDelegate(
                  (c, i) {
                    final f = r.folders[i];
                    final selectable = !_isRoot && !f.traverseOnly && !f.isVault && !isShareRoot(f.path);
                    return FolderTile(
                      api: api,
                      folder: f,
                      selecting: _selection.active,
                      selected: _selection.hasFolder(f.path),
                      onTap: () {
                        if (_selection.active && selectable) {
                          _selection.toggleFolder(f);
                        } else if (f.isVault) {
                          openVaultFromTile(context, ref, f);
                        } else if (!_selection.active) {
                          context.push(folderBrowseUri(context, f.path));
                        }
                      },
                      onLongPress: selectable ? () => _selection.toggleFolder(f) : null,
                      onMenu: _isRoot || f.traverseOnly || _selection.active ? null : () => _folderMenu(f),
                    );
                  },
                  childCount: r.folders.length,
                ),
              ),
            ),
          // sorted by date: a heading per day, as in the timeline
          if (_media.isNotEmpty && _sort == 'date')
            ...mediaGroupSlivers(
              context,
              api: api,
              groups: dayGroups(_media, (d) => formatDay(context, d)),
              columns: cols,
              gap: compact ? 1 : 2,
              selection: _selection,
              onOpen: (i) => openViewer(context, items: List.of(_media), index: i, loadMore: _loadMore, total: r.total),
            )
          else if (_media.isNotEmpty)
            MediaSliverGrid(
              api: api,
              items: _media,
              columns: cols,
              gap: compact ? 1 : 2,
              selection: _selection,
              onOpen: (i) => openViewer(context, items: List.of(_media), index: i, loadMore: _loadMore, total: r.total),
            ),
          if (_media.isEmpty && r.folders.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: r.traverseOnly
                  ? EmptyView(icon: Icons.lock_outline, title: l.traverseOnlyTitle, subtitle: l.traverseOnlyHint)
                  : EmptyView(icon: Icons.folder_open, title: l.folderEmpty, subtitle: r.rights.create ? l.folderEmptyHint : null),
            ),
          if (_media.length < r.total) const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))),
          const SliverToBoxAdapter(child: SizedBox(height: 88)),
        ],
      ),
    );
  }
}

bool isShareRoot(String path) => isVirtualRoot(path);
