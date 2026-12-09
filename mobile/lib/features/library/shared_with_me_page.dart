import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';
import '../../ui/rights_widgets.dart';

final _receivedProvider = FutureProvider.autoDispose<List<ReceivedShare>>((ref) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(apiProvider)!.receivedShares();
});

final _mySharesProvider = FutureProvider.autoDispose<List<ShareInfo>>((ref) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(apiProvider)!.shares();
});

class SharedWithMePage extends ConsumerWidget {
  const SharedWithMePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final received = ref.watch(_receivedProvider);
    final mine = ref.watch(_mySharesProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l.sharedWithMe)),
      body: received.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(_receivedProvider)),
        data: (list) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(_receivedProvider);
            ref.invalidate(_mySharesProvider);
          },
          child: list.isEmpty && mine.isEmpty
              ? ListView(children: [SizedBox(height: 400, child: EmptyView(icon: Icons.people_outline, title: l.sharedEmpty, subtitle: l.sharedEmptyHint))])
              : ListView(children: [
                  for (final s in list)
                    ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.folder_shared_outlined)),
                      title: Text(s.name),
                      subtitle: Text([
                        s.owner?.displayName ?? '',
                        rightsSummary(context, s.rights),
                        if (s.viaGroup != null) l.viaGroup(s.viaGroup!.name),
                      ].where((e) => e.isNotEmpty).join('  -  ')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(Uri(path: '/folders/browse', queryParameters: {'path': s.path}).toString()),
                    ),
                  if (mine.isNotEmpty) ...[
                    Padding(padding: const EdgeInsets.fromLTRB(16, 24, 16, 4), child: Text(l.sharedByMe, style: context.tt.titleSmall)),
                    for (final s in mine)
                      ListTile(
                        leading: CircleAvatar(child: Icon(s.isGroup ? Icons.groups_outlined : Icons.share_outlined)),
                        title: Text(s.path.split('/').last),
                        subtitle: Text('${s.granteeName}  -  ${rightsSummary(context, s.rights)}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.person_remove_outlined),
                          tooltip: l.stopSharing,
                          onPressed: () async {
                            try {
                              await ref.read(apiProvider)!.deleteShare(s.id);
                              ref.read(libraryRevisionProvider.notifier).bump();
                            } catch (e) {
                              if (context.mounted) showError(context, e);
                            }
                          },
                        ),
                      ),
                  ],
                ]),
        ),
      ),
    );
  }
}
