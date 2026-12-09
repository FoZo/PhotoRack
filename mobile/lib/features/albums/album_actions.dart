import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';
import '../../ui/rights_widgets.dart';
import '../folders/folder_actions.dart';

final albumsProvider = FutureProvider.autoDispose.family<List<Album>, String>((ref, scope) async {
  ref.watch(libraryRevisionProvider);
  final api = ref.watch(apiProvider);
  if (api == null) return const [];
  return api.albums(scope: scope);
});

/// Asks for a name and creates an album. Returns it, or null when cancelled.
Future<Album?> createAlbumDialog(BuildContext context, WidgetRef ref, {List<int>? mediaIds}) async {
  final l = context.l;
  final name = await promptText(context, l.newAlbum, hint: l.albumName, validator: (v) => v.isEmpty ? l.errInvalidName : null);
  if (name == null || name.isEmpty || !context.mounted) return null;
  try {
    final a = await ref.read(apiProvider)!.createAlbum(name, mediaIds: mediaIds);
    ref.read(libraryRevisionProvider.notifier).bump();
    if (context.mounted) showSnack(context, l.albumCreated);
    return a;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return null;
  }
}

/// Bottom sheet listing albums the caller can add to, plus "new album".
/// Returns an existing album, or null when cancelled / a new album was created
/// through [onCreate].
Future<void> addMediaToAlbum(BuildContext context, WidgetRef ref, List<int> mediaIds) async {
  if (mediaIds.isEmpty) return;
  final l = context.l;
  final api = ref.read(apiProvider)!;
  List<Album> albums;
  try {
    albums = (await api.albums()).where((a) => a.canWrite).toList();
  } catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (!context.mounted) return;
  final picked = await showModalBottomSheet<Object>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.7),
        child: ListView(shrinkWrap: true, children: [
          ListTile(title: Text(l.chooseAlbum, style: c.tt.titleMedium)),
          ListTile(leading: const Icon(Icons.add_circle_outline), title: Text(l.newAlbum), onTap: () => Navigator.pop(c, 'new')),
          for (final a in albums)
            ListTile(
              leading: const Icon(Icons.photo_album_outlined),
              title: Text(a.name),
              subtitle: Text(l.itemsCount(a.itemCount)),
              onTap: () => Navigator.pop(c, a),
            ),
        ]),
      ),
    ),
  );
  if (picked == null || !context.mounted) return;
  try {
    if (picked == 'new') {
      final created = await createAlbumDialog(context, ref, mediaIds: mediaIds);
      if (created != null && context.mounted) showSnack(context, l.addedToAlbum(mediaIds.length));
    } else {
      final a = picked as Album;
      final n = await api.addToAlbum(a.id, mediaIds);
      ref.read(libraryRevisionProvider.notifier).bump();
      if (context.mounted) showSnack(context, l.addedToAlbum(n));
    }
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Removes items from an album after confirmation. Returns true on success.
Future<bool> removeFromAlbum(BuildContext context, WidgetRef ref, int albumId, List<int> mediaIds) async {
  final l = context.l;
  if (!await confirm(context, l.removeFromAlbum, body: l.removeFromAlbumConfirm, action: l.removeFromAlbum)) return false;
  if (!context.mounted) return false;
  try {
    final n = await ref.read(apiProvider)!.removeFromAlbum(albumId, mediaIds);
    ref.read(libraryRevisionProvider.notifier).bump();
    if (context.mounted) showSnack(context, l.removedFromAlbum(n));
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

/// Sharing sheet of an album (owner only): users/groups with view or write, plus public link.
Future<void> shareAlbumSheet(BuildContext context, WidgetRef ref, Album album) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _AlbumShareSheet(album: album),
    ),
  );
}

class _AlbumShareSheet extends ConsumerStatefulWidget {
  const _AlbumShareSheet({required this.album});
  final Album album;
  @override
  ConsumerState<_AlbumShareSheet> createState() => _AlbumShareSheetState();
}

class _AlbumShareSheetState extends ConsumerState<_AlbumShareSheet> {
  List<AlbumShare> _shares = const [];
  String _permission = 'read';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await ref.read(apiProvider)!.albumShares(widget.album.id);
      if (mounted) setState(() => _shares = s);
    } catch (_) {}
  }

  Future<void> _add({UserRef? user, GroupRef? group}) async {
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider)!.createAlbumShare(widget.album.id, _permission, username: user?.username, groupId: group?.id);
      ref.read(libraryRevisionProvider.notifier).bump();
      if (mounted) {
        showSnack(context, context.l.sharedWith(user?.displayName ?? group?.name ?? ''));
        await _load();
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.read(apiProvider)!;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          Text(l.shareAlbum, style: context.tt.titleLarge),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: [ButtonSegment(value: 'read', label: Text(l.albumPermView)), ButtonSegment(value: 'write', label: Text(l.albumPermWrite))],
            selected: {_permission},
            onSelectionChanged: (s) => setState(() => _permission = s.first),
          ),
          const SizedBox(height: 12),
          GranteePicker(busy: _busy, onUser: (u) => _add(user: u), onGroup: (g) => _add(group: g)),
          if (_shares.isNotEmpty) ...[
            const Divider(),
            Text(l.alreadySharedWith, style: context.tt.labelLarge),
            for (final s in _shares)
              ListTile(
                leading: Icon(s.granteeGroup != null ? Icons.groups_outlined : Icons.person_outline),
                title: Text(s.granteeName),
                subtitle: Text(s.permission == 'write' ? l.albumPermWrite : l.albumPermView),
                onTap: () async {
                  try {
                    await api.updateAlbumShare(widget.album.id, s.id, s.permission == 'write' ? 'read' : 'write');
                    await _load();
                  } catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                },
                trailing: IconButton(
                  icon: const Icon(Icons.person_remove_outlined),
                  tooltip: l.stopSharing,
                  onPressed: () async {
                    try {
                      await api.deleteAlbumShare(widget.album.id, s.id);
                      ref.read(libraryRevisionProvider.notifier).bump();
                      await _load();
                    } catch (e) {
                      if (context.mounted) showError(context, e);
                    }
                  },
                ),
              ),
          ],
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.link),
            title: Text(l.albumPublicLink),
            onTap: () => createPublicLink(context, ref, null, albumId: widget.album.id),
            trailing: IconButton(icon: const Icon(Icons.link_outlined), tooltip: l.manageLinks, onPressed: () => manageLinks(context, ref, null, albumId: widget.album.id)),
          ),
        ]),
      ),
    );
  }
}

/// Short summary used for album cards.
String albumSubtitle(BuildContext context, Album a) {
  final l = context.l;
  final parts = <String>[l.itemsCount(a.itemCount)];
  if (!a.isOwner && a.owner != null) parts.add(l.albumOwnerLabel(a.owner!.displayName));
  return parts.join('  -  ');
}
