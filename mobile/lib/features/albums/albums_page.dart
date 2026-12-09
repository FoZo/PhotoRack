import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api_client.dart';
import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';
import 'album_actions.dart';

class AlbumsPage extends ConsumerStatefulWidget {
  const AlbumsPage({super.key});

  @override
  ConsumerState<AlbumsPage> createState() => _AlbumsPageState();
}

/// Summary of the favorites for the pinned card: count of media plus folders, newest favorite media as cover.
class FavoritesSummary {
  const FavoritesSummary({this.count = 0, this.cover});
  final int count;
  final Media? cover;
  factory FavoritesSummary.of(MediaPage p) => FavoritesSummary(count: p.total + p.folders.length, cover: p.media.firstOrNull);
}

final favoritesSummaryProvider = FutureProvider.autoDispose<FavoritesSummary>((ref) async {
  ref.watch(libraryRevisionProvider);
  final api = ref.watch(apiProvider);
  if (api == null) return const FavoritesSummary();
  return FavoritesSummary.of(await api.favorites(limit: 1));
});

class _AlbumsPageState extends ConsumerState<AlbumsPage> {
  String _scope = 'mine';

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(apiProvider);
    final albums = ref.watch(albumsProvider(_scope));
    return Scaffold(
      appBar: AppBar(title: Text(l.albums)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final a = await createAlbumDialog(context, ref);
          if (a != null && context.mounted) context.push('/more/albums/${a.id}');
        },
        icon: const Icon(Icons.add),
        label: Text(l.newAlbum),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<String>(
            segments: [ButtonSegment(value: 'mine', label: Text(l.albumsMine)), ButtonSegment(value: 'shared', label: Text(l.albumsShared))],
            selected: {_scope},
            onSelectionChanged: (s) => setState(() => _scope = s.first),
          ),
        ),
        Expanded(
          child: api == null
              ? const LoadingView()
              : albums.when(
                  loading: () => const LoadingView(),
                  error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(albumsProvider(_scope))),
                  data: (list) {
                    final showFav = _scope == 'mine';
                    final fav = showFav ? ref.watch(favoritesSummaryProvider).value : null;
                    if (list.isEmpty && !showFav) return EmptyView(icon: Icons.photo_album_outlined, title: l.albumsEmpty, subtitle: null);
                    return RefreshIndicator(
                          onRefresh: () async => ref.invalidate(albumsProvider(_scope)),
                          child: GridView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.9),
                            itemCount: list.length + (showFav ? 1 : 0),
                            itemBuilder: (c, i) {
                              if (showFav && i == 0) return FavoritesCard(api: api, summary: fav, onTap: () => context.push('/more/favorites'));
                              final a = list[i - (showFav ? 1 : 0)];
                              return AlbumCard(api: api, album: a, onTap: () => context.push('/more/albums/${a.id}'));
                            },
                          ),
                        );
                  },
                ),
        ),
      ]),
    );
  }
}

/// Pinned first card of "My albums": the favorites (not an album, so never editable, shareable or deletable).
class FavoritesCard extends StatelessWidget {
  const FavoritesCard({super.key, required this.api, required this.summary, required this.onTap});
  final ApiClient api;
  final FavoritesSummary? summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final cover = summary?.cover;
    return Semantics(
      button: true,
      label: context.l.favorites,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(fit: StackFit.expand, children: [
            ColoredBox(color: cs.surfaceContainerHighest),
            if (cover != null)
              PhotoThumb(api: api, id: cover.id, version: cover.thumbVersion, cacheWidth: 400)
            else
              Center(child: Icon(Icons.favorite_rounded, size: 52, color: cs.primary.withValues(alpha: 0.6))),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
            const Positioned(top: 8, left: 8, child: Icon(Icons.favorite, size: 20, color: Colors.redAccent)),
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(context.l.favorites, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                Text(summary == null ? '' : context.l.itemsCount(summary!.count), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class AlbumCard extends StatelessWidget {
  const AlbumCard({super.key, required this.api, required this.album, required this.onTap});
  final ApiClient api;
  final Album album;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Semantics(
      button: true,
      label: album.name,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(fit: StackFit.expand, children: [
            ColoredBox(color: cs.surfaceContainerHighest),
            if (album.coverId != null)
              PhotoThumb(api: api, id: album.coverId!, version: album.coverThumbVersion, cacheWidth: 400)
            else
              Center(child: Icon(Icons.photo_album_rounded, size: 52, color: cs.primary.withValues(alpha: 0.6))),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
            if (album.shared) const Positioned(top: 8, left: 8, child: Icon(Icons.people_alt, size: 18, color: Colors.white)),
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(album.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                Text(albumSubtitle(context, album), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
