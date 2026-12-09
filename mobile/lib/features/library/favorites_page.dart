import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../ui/common.dart';
import 'paged_media.dart';

class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.watch(apiProvider);
    final l = context.l;
    return PagedMediaScaffold(
      title: l.favorites,
      fetchKey: 'fav',
      fetch: (o, n) => api!.favorites(offset: o, limit: n),
      emptyIcon: Icons.favorite_border,
      emptyTitle: l.favoritesEmpty,
      emptySubtitle: l.favoritesEmptyHint,
    );
  }
}
