import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../core/providers.dart';
import '../features/upload/upload_flow.dart';
import '../features/viewer/viewer_page.dart';
import '../ui/actions.dart';
import '../ui/common.dart';
import '../ui/folder_picker.dart';
import '../ui/keep_place.dart';
import '../ui/type_filter.dart';
import 'secure_scope.dart';
import 'vault_actions.dart';
import 'vault_logic.dart';
import 'vault_session.dart';
import 'vault_settings_page.dart';

const _pageSize = 200;

/// Browser for the inside of an unlocked vault.
class VaultPage extends ConsumerStatefulWidget {
  const VaultPage({super.key, required this.vaultId, required this.name, required this.path});
  final int vaultId;
  final String name;
  final String path; // vault-relative

  @override
  ConsumerState<VaultPage> createState() => _VaultPageState();
}

class _VaultPageState extends ConsumerState<VaultPage> {
  final _scroll = ScrollController();
  final _selection = SelectionController();
  Vault? _vault;
  VaultBrowse? _result;
  final List<Media> _media = [];
  Object? _error;
  bool _loading = true;
  bool _loadingMore = false;
  bool _prompting = false;
  bool _gone = false;
  Timer? _jobPoll;
  late String _sort = ref.read(localPrefsProvider).vaultSort;
  late String _order = ref.read(localPrefsProvider).vaultOrder;
  late String? _type = ref.read(localPrefsProvider).vaultType.isEmpty ? null : ref.read(localPrefsProvider).vaultType;

  bool get _isRoot => widget.path == '/';
  bool get _unlocked => ref.read(vaultSessionsProvider).isUnlocked(widget.vaultId);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) _loadMore();
    });
    // A lock (idle timeout, background, 423 anywhere) wipes the content and asks for the unlock again.
    ref.listenManual(vaultSessionsProvider.select((s) => s.isUnlocked(widget.vaultId)), (prev, now) {
      if (!now && prev == true) _onLocked();
    });
    ref.listenManual(libraryRevisionProvider, (_, _) => _unlocked ? _load(silent: true) : null);
    _start();
  }

  @override
  void dispose() {
    _jobPoll?.cancel();
    _scroll.dispose();
    _selection.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final api = ref.read(apiProvider)!;
      final list = await api.vaults();
      final v = list.where((x) => x.id == widget.vaultId).firstOrNull;
      if (v == null) throw ApiException('not_found', 'vault', status: 404);
      _vault = v;
      if (v.locked) {
        ref.read(vaultSessionsProvider.notifier).markLocked(v.id);
        await _promptUnlock();
      } else {
        ref.read(vaultSessionsProvider.notifier).markUnlocked(v);
        await _load();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  void _onLocked() {
    if (!mounted) return;
    _selection.clear();
    setState(() {
      _result = null;
      _media.clear();
      _loading = true;
    });
    _promptUnlock();
  }

  Future<void> _promptUnlock() async {
    if (_prompting || !mounted) return;
    _prompting = true;
    final ok = await showUnlockSheet(context, ref, vaultId: widget.vaultId, name: widget.name);
    _prompting = false;
    if (!mounted) return;
    if (ok) {
      await _load();
    } else if (!_gone) {
      _gone = true;
      if (context.canPop()) context.pop();
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loading = true);
    try {
      final api = ref.read(apiProvider)!;
      final vaults = await api.vaults();
      final v = vaults.where((x) => x.id == widget.vaultId).firstOrNull;
      if (v == null) {
        // Decrypted or deleted elsewhere.
        if (mounted && context.canPop()) context.pop();
        return;
      }
      _vault = v;
      if (v.locked) return; // the lock listener handles the prompt
      // Refreshed in the background: as long as it was, so that the place in the list stays.
      final want = silent ? _media.length : 0;
      final r = await api.vaultBrowse(widget.vaultId, widget.path, sort: _sort, order: _order, type: _type, limit: firstPageLimit(want, _pageSize));
      if (!mounted) return;
      final media = await fillUp(
        r.media,
        want: want,
        total: r.total,
        fetch: (o, n) async => (await api.vaultBrowse(widget.vaultId, widget.path, sort: _sort, order: _order, type: _type, offset: o, limit: n)).media,
      );
      if (!mounted || !_unlocked) return;
      setState(() {
        _result = r;
        _media
          ..clear()
          ..addAll(media);
        _error = null;
        _loading = false;
      });
      _pollJob();
    } on ApiException catch (e) {
      if (e.isVaultLocked) return; // 423: the session notifier already marked it locked and the sheet reopens
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  void _pollJob() {
    _jobPoll?.cancel();
    if (_vault?.job == null || _vault!.job!.failed) return;
    _jobPoll = Timer.periodic(const Duration(seconds: 2), (t) async {
      if (!mounted) return t.cancel();
      try {
        final list = await ref.read(apiProvider)!.vaults();
        final v = list.where((x) => x.id == widget.vaultId).firstOrNull;
        if (!mounted) return;
        if (v?.job == null) {
          t.cancel();
          _load(silent: true);
        } else {
          setState(() => _vault = v);
        }
      } catch (_) {}
    });
  }

  Future<void> _open(int index, int total) async {
    final last = await openViewer(context, items: List.of(_media), index: index, loadMore: _loadMore, total: total);
    if (mounted) await afterViewer(_scroll, last);
  }

  Future<List<Media>> _loadMore() async {
    final r = _result;
    if (r == null || _loadingMore || _media.length >= r.total) return const [];
    _loadingMore = true;
    final from = _media.length;
    try {
      final next = await ref
          .read(apiProvider)!
          .vaultBrowse(widget.vaultId, widget.path, sort: _sort, order: _order, type: _type, offset: from, limit: _pageSize);
      // The list was loaded again (or locked) meanwhile: this page may no longer follow it.
      if (!mounted || from != _media.length) return const [];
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
    p.vaultSort = sort;
    p.vaultOrder = order;
    _sort = sort;
    _order = order;
    _load(silent: true);
  }

  void _setType(String? type) {
    ref.read(localPrefsProvider).vaultType = type ?? '';
    _type = type;
    _load(silent: true);
  }

  void _openFolder(String path) =>
      context.push(Uri(path: '/folders/vault/${widget.vaultId}', queryParameters: {'name': widget.name, 'path': path}).toString());

  Future<void> _newFolder() async {
    final name = await promptText(context, context.l.newFolder, hint: context.l.folderName, validator: (v) => validateName(context, v));
    if (name == null || name.isEmpty || !mounted) return;
    try {
      await ref.read(apiProvider)!.vaultMkdir(widget.vaultId, vaultJoin(widget.path, name));
      await _load(silent: true);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _upload() async {
    final notifier = ref.read(vaultSessionsProvider.notifier);
    await notifier.withExternalUi(() => startUploadFlow(context, ref, vaultVirtualPath(widget.path)));
    if (mounted) await _load(silent: true);
  }

  String vaultVirtualPath(String rel) {
    final base = _vault?.path ?? '';
    return rel == '/' ? base : '$base$rel';
  }

  Future<void> _import() async {
    final l = context.l;
    final picked = await Navigator.of(context, rootNavigator: true).push<List<String>>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const LibraryItemsPicker()));
    if (picked == null || picked.isEmpty || !mounted) return;
    final mode = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(l.vaultImportTitle(picked.length), style: c.tt.titleMedium)),
          ListTile(leading: const Icon(Icons.drive_file_move_outline), title: Text(l.vaultImportMove), subtitle: Text(l.vaultImportMoveHint), onTap: () => Navigator.pop(c, 'move')),
          ListTile(leading: const Icon(Icons.copy_outlined), title: Text(l.vaultImportCopy), subtitle: Text(l.vaultImportCopyHint), onTap: () => Navigator.pop(c, 'copy')),
        ]),
      ),
    );
    if (mode == null || !mounted) return;
    final res = await runWithProgress<List<Map<String, dynamic>>>(
      context,
      l.vaultImporting,
      (_, _) => ref.read(apiProvider)!.vaultImport(widget.vaultId, picked, mode: mode, into: _isRoot ? null : widget.path),
    );
    if (res == null || !mounted) return;
    final failed = res.where((r) => r['error'] != null).length;
    ref.read(libraryRevisionProvider.notifier).bump();
    showSnack(context, failed == 0 ? l.vaultImported(res.length) : l.someFailed(failed), error: failed > 0);
  }

  Future<void> _exportSelection() async {
    final l = context.l;
    final items = _selection.items;
    final folders = _selection.folders;
    final dest = await pickFolder(context, title: l.vaultExportTo, confirmLabel: l.vaultExportHere);
    if (dest == null || !mounted) return;
    final mode = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.leavesVaultTitle),
        content: Text(l.vaultExportBody(selectionSummary(l, folders.length, items.length), dest)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancel)),
          OutlinedButton(onPressed: () => Navigator.pop(c, 'copy'), child: Text(l.vaultExportCopy)),
          FilledButton(onPressed: () => Navigator.pop(c, 'move'), child: Text(l.vaultExportMove)),
        ],
      ),
    );
    if (mode == null || !mounted) return;
    final paths = [...folders.map((f) => f.path), ...items.map((m) => m.itemId ?? m.path)];
    final res = await runWithProgress<List<Map<String, dynamic>>>(context, l.vaultExporting, (_, _) => ref.read(apiProvider)!.vaultExport(widget.vaultId, paths, dest, mode: mode));
    if (res == null || !mounted) return;
    final failed = res.where((r) => r['error'] != null).length;
    ref.read(libraryRevisionProvider.notifier).bump();
    if (failed < res.length) _selection.clear();
    await _load(silent: true);
    if (mounted) showSnack(context, failed == 0 ? l.vaultExported(res.length) : l.someFailed(failed), error: failed > 0);
  }

  Future<void> _moveOrCopy({required bool copy}) async {
    final l = context.l;
    final items = _selection.items;
    final folders = _selection.folders;
    final dest = await pickVaultFolder(context,
        vaultId: widget.vaultId, title: copy ? l.copyTo : l.moveTo, confirmLabel: copy ? l.copyHere : l.moveHere, exclude: {for (final f in folders) f.path});
    if (dest == null || !mounted) return;
    final paths = [...folders.map((f) => f.path), ...items.map((m) => m.path)];
    try {
      final api = ref.read(apiProvider)!;
      final res = copy ? await api.vaultCopy(widget.vaultId, paths, dest) : await api.vaultMove(widget.vaultId, paths, dest);
      final failed = res.where((r) => r['error'] != null).length;
      if (failed < paths.length) _selection.clear();
      await _load(silent: true);
      if (mounted) showSnack(context, failed > 0 ? l.someFailed(failed) : (copy ? l.copiedItems(paths.length) : l.movedItems(paths.length)), error: failed > 0);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _rename() async {
    final f = _selection.folders.firstOrNull;
    final m = _selection.items.firstOrNull;
    final old = f?.name ?? m!.name;
    final path = f?.path ?? m!.path;
    final name = await promptText(context, context.l.rename, initial: old, validator: (v) => validateName(context, v));
    if (name == null || name == old || !mounted) return;
    try {
      await ref.read(apiProvider)!.vaultRename(widget.vaultId, path, name);
      _selection.clear();
      await _load(silent: true);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _delete() async {
    if (await deleteVaultEntries(context, ref, widget.vaultId, _selection.folders, _selection.items)) {
      _selection.clear();
      await _load(silent: true);
    }
  }

  Future<void> _encryptPlaintext() async {
    final l = context.l;
    try {
      final v = await ref.read(apiProvider)!.encryptPlaintext(widget.vaultId);
      if (!mounted) return;
      setState(() => _vault = v);
      await showVaultJobDialog(context, ref, widget.vaultId, title: l.vaultEncrypting);
      await _load(silent: true);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _openSettings() async {
    final v = _vault;
    if (v == null) return;
    await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => VaultSettingsPage(vaultId: v.id)));
    if (mounted) await _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(apiProvider);
    if (api == null) return const LoadingView();
    final compact = ref.watch(compactProvider);
    final r = _result;
    final busy = _vault?.job != null && !(_vault!.job!.failed);
    return SecureScope(
      child: ListenableBuilder(
        listenable: _selection,
        builder: (context, _) => PopScope(
          canPop: !_selection.active,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _selection.clear();
          },
          child: Scaffold(
            appBar: _selection.active ? _selectionBar(l) : _appBar(l, busy),
            floatingActionButton: !_selection.active && r != null && !busy
                ? FloatingActionButton.extended(onPressed: _upload, icon: const Icon(Icons.upload), label: Text(l.upload))
                : null,
            body: _body(api, ref.watch(columnsProvider), compact, busy),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _appBar(dynamic l, bool busy) => AppBar(
        title: Row(children: [
          const Icon(Icons.lock_open_rounded, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(_isRoot ? widget.name : widget.path.split('/').last, overflow: TextOverflow.ellipsis)),
        ]),
        actions: [
          _IdleChip(vaultId: widget.vaultId),
          TypeFilterButton(type: _type, onType: _setType),
          SortButton(sort: _sort, order: _order, onSort: _setSort),
          IconButton(
            icon: const Icon(Icons.lock),
            tooltip: l.vaultLockNow,
            onPressed: () async {
              await ref.read(vaultSessionsProvider.notifier).lock(widget.vaultId);
            },
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              switch (v) {
                case 'new':
                  await _newFolder();
                case 'upload':
                  await _upload();
                case 'import':
                  await _import();
                case 'select':
                  final f = _result?.folders.firstOrNull;
                  if (_media.isNotEmpty) {
                    _selection.toggle(_media.first);
                  } else if (f != null) {
                    _selection.toggleFolder(_asFolder(f));
                  }
                case 'settings':
                  await _openSettings();
              }
            },
            itemBuilder: (_) => [
              if (!busy) PopupMenuItem(value: 'new', child: Text(l.newFolder)),
              if (!busy) PopupMenuItem(value: 'upload', child: Text(l.uploadHere)),
              if (!busy) PopupMenuItem(value: 'import', child: Text(l.vaultImportFromLibrary)),
              PopupMenuItem(value: 'select', enabled: _media.isNotEmpty || (_result?.folders.isNotEmpty ?? false), child: Text(l.select)),
              PopupMenuItem(value: 'settings', child: Text(l.vaultSettings)),
            ],
          ),
        ],
      );

  Folder _asFolder(VaultFolder f) => Folder(path: f.path, name: f.name, itemCount: f.itemCount, rights: Rights.all, permission: 'write');

  PreferredSizeWidget _selectionBar(dynamic l) {
    final items = _selection.items;
    final canRename = _selection.count == 1;
    return AppBar(
      leading: IconButton(icon: const Icon(Icons.close), tooltip: l.cancel, onPressed: _selection.clear),
      title: Text(l.selectedCount(_selection.count)),
      actions: [
        IconButton(icon: const Icon(Icons.copy_outlined), tooltip: l.copyTo, onPressed: () => _moveOrCopy(copy: true)),
        IconButton(icon: const Icon(Icons.drive_file_move_outline), tooltip: l.moveTo, onPressed: () => _moveOrCopy(copy: false)),
        IconButton(icon: const Icon(Icons.delete_forever_outlined), tooltip: l.deletePermanently, onPressed: _delete),
        PopupMenuButton<String>(
          onSelected: (v) async {
            switch (v) {
              case 'rename':
                await _rename();
              case 'export':
                await _exportSelection();
              case 'save':
                await saveVaultItemsToDevice(context, ref, items);
              case 'share':
                await shareVaultItems(context, ref, items);
            }
          },
          itemBuilder: (_) => [
            if (canRename) PopupMenuItem(value: 'rename', child: Text(l.rename)),
            PopupMenuItem(value: 'export', child: Text(l.vaultExportOut)),
            if (items.isNotEmpty && _selection.folders.isEmpty) PopupMenuItem(value: 'save', child: Text(l.vaultExportToDevice)),
            if (items.isNotEmpty && _selection.folders.isEmpty) PopupMenuItem(value: 'share', child: Text(l.share)),
          ],
        ),
      ],
    );
  }

  Widget _body(ApiClient api, int cols, bool compact, bool busy) {
    final l = context.l;
    if (_loading) return const LoadingView();
    if (_error != null && _result == null) return ErrorView(error: _error!, onRetry: _start);
    final r = _result;
    if (r == null) return const LoadingView();
    final vault = _vault;
    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: KeepPlace(controller: _scroll, child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  Center(child: ActionChip(avatar: const Icon(Icons.home_outlined, size: 18), label: Text(l.navFolders), onPressed: () => context.go('/folders'))),
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Center(child: ActionChip(avatar: const Icon(Icons.lock_open, size: 16), label: Text(widget.name), onPressed: _isRoot ? null : () => _openFolder('/'))),
                  ),
                  for (final b in r.breadcrumbs.where((b) => b.path != '/' && b.path.isNotEmpty))
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Center(child: ActionChip(label: Text(b.name), onPressed: b.path == widget.path ? null : () => _openFolder(b.path))),
                    ),
                ],
              ),
            ),
          ),
          if (vault != null && vault.job != null)
            SliverToBoxAdapter(
              child: Card(
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: vault.job!.failed
                      ? Row(children: [Icon(Icons.error_outline, color: context.cs.error), const SizedBox(width: 8), Expanded(child: Text('${l.vaultJobFailed}: ${vault.job!.error}'))])
                      : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(vault.job!.type == 'decrypt' ? l.vaultDecrypting : l.vaultEncrypting, style: context.tt.titleSmall),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(value: vault.job!.progress),
                          const SizedBox(height: 4),
                          Text(l.vaultReadOnlyDuringJob, style: context.tt.bodySmall),
                        ]),
                ),
              ),
            ),
          if (vault != null && vault.plaintextFound > 0 && vault.job == null)
            SliverToBoxAdapter(
              child: Card(
                color: context.cs.tertiaryContainer,
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Icon(Icons.warning_amber_rounded, color: context.cs.onTertiaryContainer),
                    const SizedBox(width: 12),
                    Expanded(child: Text(l.vaultPlaintextFound(vault.plaintextFound), style: TextStyle(color: context.cs.onTertiaryContainer))),
                    FilledButton(onPressed: _encryptPlaintext, child: Text(l.encryptNow)),
                  ]),
                ),
              ),
            ),
          if (r.folders.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.all(compact ? 6 : 12),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: compact ? 150 : 200, mainAxisSpacing: compact ? 4 : 10, crossAxisSpacing: compact ? 4 : 10, childAspectRatio: 1.05),
                delegate: SliverChildBuilderDelegate((c, i) {
                  final f = r.folders[i];
                  final folder = _asFolder(f);
                  return _VaultFolderTile(
                    api: api,
                    vaultId: widget.vaultId,
                    folder: f,
                    selecting: _selection.active,
                    selected: _selection.hasFolder(f.path),
                    onTap: () => _selection.active ? _selection.toggleFolder(folder) : _openFolder(f.path),
                    onLongPress: () => _selection.toggleFolder(folder),
                  );
                }, childCount: r.folders.length),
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
              onOpen: (i) => _open(i, r.total),
            )
          else if (_media.isNotEmpty)
            MediaSliverGrid(
              api: api,
              items: _media,
              columns: cols,
              gap: compact ? 1 : 2,
              selection: _selection,
              onOpen: (i) => _open(i, r.total),
            ),
          if (_media.isEmpty && r.folders.isEmpty)
            SliverFillRemaining(hasScrollBody: false, child: EmptyView(icon: Icons.lock_open_outlined, title: l.vaultEmpty, subtitle: l.vaultEmptyHint)),
          if (_media.length < r.total) const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))),
          const SliverToBoxAdapter(child: SizedBox(height: 88)),
        ],
      )),
    );
  }
}

/// Auto-lock countdown for the vault.
class _IdleChip extends ConsumerStatefulWidget {
  const _IdleChip({required this.vaultId});
  final int vaultId;
  @override
  ConsumerState<_IdleChip> createState() => _IdleChipState();
}

class _IdleChipState extends ConsumerState<_IdleChip> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(vaultSessionsProvider).unlocked[widget.vaultId];
    if (s == null) return const SizedBox.shrink();
    if (s.vault.autoLockMinutes == 0) {
      return Tooltip(
        message: context.l.vaultLocksOnLeave,
        child: const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.lock_clock_outlined, size: 18)),
      );
    }
    final left = s.clock.remaining(DateTime.now());
    final low = left < const Duration(seconds: 30);
    return Tooltip(
      message: context.l.vaultAutoLockIn(VaultIdleClock.format(left)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: low ? context.cs.errorContainer : context.cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.timer_outlined, size: 14, color: low ? context.cs.onErrorContainer : null),
              const SizedBox(width: 4),
              Text(VaultIdleClock.format(left), style: TextStyle(fontSize: 12, fontFeatures: const [], color: low ? context.cs.onErrorContainer : null)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _VaultFolderTile extends StatelessWidget {
  const _VaultFolderTile({required this.api, required this.vaultId, required this.folder, required this.onTap, required this.onLongPress, this.selecting = false, this.selected = false});
  final ApiClient api;
  final int vaultId;
  final VaultFolder folder;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final bool selecting;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final cover = folder.coverId;
    return Semantics(
      button: true,
      label: folder.name,
      child: KeyboardActivatable(
        onActivate: onTap,
        onLongPress: onLongPress,
        radius: 18,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(fit: StackFit.expand, children: [
            ColoredBox(color: cs.surfaceContainerHighest),
            if (cover != null)
              VaultThumb(api: api, url: '${api.origin}/api/v1/vaults/$vaultId/items/${Uri.encodeComponent(cover)}/thumb/sm${folder.coverThumbVersion.isEmpty ? '' : '?v=${folder.coverThumbVersion}'}', cacheWidth: 400)
            else
              Center(child: Icon(Icons.folder_rounded, size: 56, color: cs.primary.withValues(alpha: 0.6))),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
            if (selecting)
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? cs.primary : Colors.black26, border: Border.all(color: Colors.white, width: 1.5)),
                  child: selected ? Icon(Icons.check, size: 15, color: cs.onPrimary) : null,
                ),
              ),
            if (selected) Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: cs.primary, width: 3)))),
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(folder.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                Text(context.l.itemsCount(folder.itemCount), maxLines: 1, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Browses the normal library and returns the virtual paths of the selected folders and media
/// (used to import into a vault). Vault roots are not selectable.
class LibraryItemsPicker extends ConsumerStatefulWidget {
  const LibraryItemsPicker({super.key});
  @override
  ConsumerState<LibraryItemsPicker> createState() => _LibraryItemsPickerState();
}

class _LibraryItemsPickerState extends ConsumerState<LibraryItemsPicker> {
  String _path = '/';
  final Set<String> _sel = {};
  late Future<BrowseResult> _future = _load();

  Future<BrowseResult> _load() => ref.read(apiProvider)!.browse(_path, limit: 500);

  void _go(String path) => setState(() {
        _path = path;
        _future = _load();
      });

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(apiProvider)!;
    return PopScope(
      canPop: _path == '/',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(vaultParent(_path));
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.vaultImportFromLibrary),
          leading: IconButton(icon: Icon(_path == '/' ? Icons.close : Icons.arrow_back), onPressed: () => _path == '/' ? Navigator.pop(context) : _go(vaultParent(_path))),
          actions: [TextButton(onPressed: _sel.isEmpty ? null : () => Navigator.pop(context, _sel.toList()), child: Text(l.importCount(_sel.length)))],
        ),
        body: FutureBuilder<BrowseResult>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const LoadingView();
            if (snap.hasError) return ErrorView(error: snap.error!, onRetry: () => setState(() => _future = _load()));
            final r = snap.data!;
            final folders = r.folders.where((f) => !f.isVault && !f.traverseOnly).toList();
            final media = r.media.where((m) => m.hasPath && m.rights.move).toList();
            return ListView(children: [
              for (final f in folders)
                ListTile(
                  leading: Checkbox(
                    value: _sel.contains(f.path),
                    onChanged: _path == '/' || isVirtualRoot(f.path) ? null : (v) => setState(() => v == true ? _sel.add(f.path) : _sel.remove(f.path)),
                  ),
                  title: Text(localFolderName(context, f.path, f.name)),
                  subtitle: Text(l.itemsCount(f.itemCount)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _go(f.path),
                ),
              for (final m in media)
                CheckboxListTile(
                  value: _sel.contains(m.path),
                  onChanged: (v) => setState(() => v == true ? _sel.add(m.path) : _sel.remove(m.path)),
                  secondary: SizedBox(width: 48, height: 48, child: ClipRRect(borderRadius: BorderRadius.circular(6), child: PhotoThumb.media(api: api, media: m, cacheWidth: 120))),
                  title: Text(m.name, overflow: TextOverflow.ellipsis),
                  subtitle: Text(formatBytes(m.size)),
                ),
              if (folders.isEmpty && media.isEmpty) EmptyView(icon: Icons.folder_open, title: l.folderEmpty),
            ]);
          },
        ),
      ),
    );
  }
}
