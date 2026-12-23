import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';

/// Unread notifications of the account (the badge on More). Refreshed when the library changes
/// (also by the server's live updates) and when the inbox page reads them.
final inboxUnreadProvider = FutureProvider<int>((ref) async {
  ref.watch(libraryRevisionProvider);
  final api = ref.watch(apiProvider);
  if (api == null) return 0;
  try {
    return await api.inboxUnread();
  } catch (_) {
    return 0;
  }
});

/// The text of a notification.
String inboxText(BuildContext context, InboxItem it) {
  final l = context.l;
  final by = '${it.data['by'] ?? ''}';
  final name = '${it.data['name'] ?? ''}';
  return switch (it.kind) {
    'share' => l.inboxShare(by, name),
    'album_share' => l.inboxAlbumShare(by, name),
    'new_people' => l.inboxNewPeople,
    'shared_add' => l.inboxSharedAdd(by, name),
    'link_opened' => l.inboxLinkOpened(name),
    'backup_failed' => l.inboxBackupFailed(name),
    _ => it.kind,
  };
}

/// Where a notification leads.
String inboxTarget(InboxItem it) => switch (it.kind) {
      'album_share' => '/albums/${it.data['albumId']}',
      'new_people' => '/more/people',
      'backup_failed' => '/more',
      'shared_add' => '/folders/browse?path=${Uri.encodeQueryComponent('/${it.data['path'] ?? 'shared'}')}',
      _ => '/more/shared',
    };

class InboxPage extends ConsumerStatefulWidget {
  const InboxPage({super.key});

  @override
  ConsumerState<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends ConsumerState<InboxPage> {
  List<InboxItem>? _items;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await ref.read(apiProvider)!.inbox();
      if (mounted) {
        setState(() {
          _items = items;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _changed() async {
    ref.invalidate(inboxUnreadProvider);
    await _load();
  }

  Future<void> _open(InboxItem it) async {
    final api = ref.read(apiProvider)!;
    if (!it.read) {
      try {
        await api.inboxRead(ids: [it.id]);
      } catch (_) {}
    }
    await _changed();
    if (mounted) context.push(inboxTarget(it));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final items = _items;
    final api = ref.watch(apiProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.inboxTitle),
        actions: [
          IconButton(
            tooltip: l.inboxMarkAll,
            icon: const Icon(Icons.done_all),
            onPressed: items == null || items.every((i) => i.read)
                ? null
                : () async {
                    await api?.inboxRead(all: true);
                    await _changed();
                  },
          ),
          IconButton(
            tooltip: l.inboxClear,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: items == null || items.isEmpty
                ? null
                : () async {
                    await api?.inboxClear();
                    await _changed();
                  },
          ),
        ],
      ),
      body: _error != null && items == null
          ? ErrorView(error: _error!, onRetry: _load)
          : items == null
              ? const LoadingView()
              : items.isEmpty
                  ? EmptyView(icon: Icons.notifications_none, title: l.inboxEmpty)
                  : RefreshIndicator(
                      onRefresh: _changed,
                      child: ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (c, i) {
                          final it = items[i];
                          return ListTile(
                            leading: Icon(switch (it.kind) {
                              'share' || 'album_share' => Icons.folder_shared_outlined,
                              'new_people' => Icons.face_outlined,
                              'shared_add' => Icons.add_photo_alternate_outlined,
                              'link_opened' => Icons.link,
                              'backup_failed' => Icons.warning_amber,
                              _ => Icons.notifications_none,
                            }),
                            title: Text(inboxText(c, it), style: it.read ? null : const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(formatDateTime(c, it.updatedAt)),
                            trailing: it.count > 1 ? Badge(label: Text('${it.count}'), backgroundColor: c.cs.secondaryContainer, textColor: c.cs.onSecondaryContainer) : null,
                            onTap: () => _open(it),
                          );
                        },
                      ),
                    ),
    );
  }
}
