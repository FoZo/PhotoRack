import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';
import '../../ui/folder_tile.dart';
import '../../vault/vault_actions.dart';
import '../albums/album_actions.dart';
import 'paged_media.dart';

/// Opens a folder from a tile: vault roots through the vault flow, everything else in the browser.
void openFolderFromTile(BuildContext context, WidgetRef ref, Folder f) {
  if (f.isVault) {
    openVaultFromTile(context, ref, f);
  } else {
    // The browser lives in the Folders tab; switch there first so back leads to the folder list.
    final router = GoRouter.of(context);
    router.go('/folders');
    router.push(Uri(path: '/folders/browse', queryParameters: {'path': f.path}).toString());
  }
}

class FavoritesPage extends ConsumerStatefulWidget {
  const FavoritesPage({super.key});

  @override
  ConsumerState<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends ConsumerState<FavoritesPage> {
  List<Folder> _folders = const [];

  Future<MediaPage> _fetch(int offset, int limit) async {
    final p = await ref.read(apiProvider)!.favorites(offset: offset, limit: limit);
    if (offset == 0 && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _folders = p.folders);
      });
    }
    return p;
  }

  Future<void> _menu(Folder f) async {
    final l = context.l;
    final v = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(f.name, style: c.tt.titleMedium)),
          ListTile(leading: const Icon(Icons.favorite), title: Text(l.removeFromFavorites), onTap: () => Navigator.pop(c, 'unfav')),
          if (folderCanAlbum(f)) ListTile(leading: const Icon(Icons.photo_album_outlined), title: Text(l.addToAlbum), onTap: () => Navigator.pop(c, 'album')),
        ]),
      ),
    );
    if (v == null || !mounted) return;
    if (v == 'unfav') {
      await setFavorites(context, ref, const [], false, folders: [f]);
    } else {
      await addToAlbum(context, ref, folders: [f]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(apiProvider);
    final compact = ref.watch(compactProvider);
    return PagedMediaScaffold(
      title: l.favorites,
      fetchKey: 'fav',
      fetch: _fetch,
      emptyIcon: Icons.favorite_border,
      emptyTitle: l.favoritesEmpty,
      emptySubtitle: l.favoritesEmptyHint,
      hideEmpty: true,
      sliverHeader: api == null || _folders.isEmpty
          ? null
          : FolderSection(
              title: l.favoritesFolders,
              compact: compact,
              tiles: [
                for (final f in _folders)
                  FolderTile(api: api, folder: f, onTap: () => openFolderFromTile(context, ref, f), onMenu: () => _menu(f)),
              ],
            ),
    );
  }
}
