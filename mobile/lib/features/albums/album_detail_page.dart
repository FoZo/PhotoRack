import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';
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
    if (mounted && (_album == null || _album!.name != p.album.name || _album!.permission != p.album.permission || _album!.itemCount != p.album.itemCount)) {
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

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final a = _album;
    return PagedMediaScaffold(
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
