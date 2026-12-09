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
                  data: (list) => list.isEmpty
                      ? EmptyView(icon: Icons.photo_album_outlined, title: l.albumsEmpty, subtitle: _scope == 'mine' ? l.albumsEmptyHint : null)
                      : RefreshIndicator(
                          onRefresh: () async => ref.invalidate(albumsProvider(_scope)),
                          child: GridView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.9),
                            itemCount: list.length,
                            itemBuilder: (c, i) => AlbumCard(api: api, album: list[i], onTap: () => context.push('/more/albums/${list[i].id}')),
                          ),
                        ),
                ),
        ),
      ]),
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
