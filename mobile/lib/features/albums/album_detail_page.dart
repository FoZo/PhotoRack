import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';
import '../../ui/folder_tile.dart';
import '../library/favorites_page.dart';
import '../library/paged_media.dart';
import 'album_actions.dart';

class AlbumDetailPage extends ConsumerStatefulWidget {
  const AlbumDetailPage({super.key, required this.albumId});
  final int albumId;

  @override
  ConsumerState<AlbumDetailPage> createState() => _AlbumDetailPageState();
}

class _AlbumDetailPageState extends ConsumerState<AlbumDetailPage> {
  Album? _album;

  Future<MediaPage> _fetch(int offset, int limit) async {
    final p = await ref.read(apiProvider)!.album(widget.albumId, offset: offset, limit: limit);
    if (mounted && offset == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _album = p.album);
      });
    }
    return MediaPage(p.media, p.total);
  }

  Future<void> _rename(Album a) async {
    final l = context.l;
    final name = await promptText(context, l.renameAlbum, initial: a.name, validator: (v) => v.isEmpty ? l.errInvalidName : null);
    if (name == null || name == a.name || !mounted) return;
    try {
      await ref.read(apiProvider)!.updateAlbum(a.id, name: name);
      ref.read(libraryRevisionProvider.notifier).bump();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _delete(Album a) async {
    final l = context.l;
    if (!await confirm(context, l.deleteAlbumConfirm(a.name), action: l.delete, danger: true) || !mounted) return;
    try {
      await ref.read(apiProvider)!.deleteAlbum(a.id);
      ref.read(libraryRevisionProvider.notifier).bump();
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _linkMenu(Album a, AlbumFolder f) async {
    final l = context.l;
    final v = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(f.name, style: c.tt.titleMedium)),
          ListTile(leading: Icon(Icons.link_off, color: c.cs.error), title: Text(l.removeLink), onTap: () => Navigator.pop(c, 'remove')),
        ]),
      ),
    );
    if (v == 'remove' && mounted) await removeAlbumFolderLink(context, ref, a.id, f);
  }

  Widget? _linkedFolders(Album? a) {
    final api = ref.watch(apiProvider);
    if (a == null || api == null || a.folders.isEmpty) return null;
    return FolderSection(
      title: context.l.linkedFolders,
      compact: ref.watch(compactProvider),
      tiles: [
        for (final f in a.folders)
          if (f.missing || f.folder == null)
            MissingFolderTile(name: f.name, onMenu: a.canWrite ? () => _linkMenu(a, f) : null)
          else
            FolderTile(
              api: api,
              folder: f.folder!,
              linked: true,
              onTap: () => openFolderFromTile(context, ref, f.folder!),
              onMenu: a.canWrite ? () => _linkMenu(a, f) : null,
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final a = _album;
    return PagedMediaScaffold(
      sliverHeader: _linkedFolders(a),
      title: a?.name ?? l.albums,
      fetch: _fetch,
      fetchKey: widget.albumId,
      emptyIcon: Icons.photo_album_outlined,
      emptyTitle: l.albumEmpty,
      emptySubtitle: l.albumEmptyHint,
      albumId: widget.albumId,
      albumCanWrite: a?.canWrite ?? false,
      appBarActions: [
        if (a != null)
          PopupMenuButton<String>(
            onSelected: (v) async {
              switch (v) {
                case 'rename':
                  await _rename(a);
                case 'share':
                  await shareAlbumSheet(context, ref, a);
                case 'zip':
                  await downloadZip(context, ref, const [], a.name, albumId: a.id);
                case 'delete':
                  await _delete(a);
              }
            },
            itemBuilder: (_) => [
              if (a.canWrite) PopupMenuItem(value: 'rename', child: Text(l.renameAlbum)),
              if (a.isOwner) PopupMenuItem(value: 'share', child: Text(l.shareAlbum)),
              PopupMenuItem(value: 'zip', child: Text(l.albumDownload)),
              if (a.isOwner) PopupMenuItem(value: 'delete', child: Text(l.deleteAlbum)),
            ],
          ),
      ],
    );
  }
}
