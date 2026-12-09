import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../ui/common.dart';
import '../timeline/timeline_controller.dart';
import '../viewer/viewer_page.dart';

class MemoriesPage extends ConsumerWidget {
  const MemoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final api = ref.watch(apiProvider);
    final mem = ref.watch(memoriesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.memories)),
      body: api == null
          ? const LoadingView()
          : mem.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(memoriesProvider)),
              data: (list) => list.isEmpty
                  ? EmptyView(icon: Icons.auto_awesome_outlined, title: l.memoriesEmpty, subtitle: l.memoriesEmptyHint)
                  : RefreshIndicator(
                      onRefresh: () async => ref.invalidate(memoriesProvider),
                      child: ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (c, i) {
                          final m = list[i];
                          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                              child: Text(l.yearsAgo(m.yearsAgo), style: c.tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                            ),
                            SizedBox(
                              height: 150,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                itemCount: m.media.length,
                                separatorBuilder: (_, _) => const SizedBox(width: 6),
                                itemBuilder: (c, j) => AspectRatio(
                                  aspectRatio: 1,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: MediaTile(api: api, media: m.media[j], onTap: () => openViewer(context, items: m.media, index: j)),
                                  ),
                                ),
                              ),
                            ),
                          ]);
                        },
                      ),
                    ),
            ),
    );
  }
}
