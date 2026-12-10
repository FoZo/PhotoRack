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

/// Default of "Include subfolders": on when any selected folder has subfolders.
bool defaultIncludeSubfolders(List<Folder> folders) => folders.any((f) => f.folderCount > 0);

/// What the album sheet returned: an existing [album] or null for "new album",
/// plus how folders are added (linked or snapshot) and whether subfolders count.
class AlbumPick {
  const AlbumPick({this.album, this.link = true, this.recursive = false});
  final Album? album;
  final bool link;
  final bool recursive;
}

Future<void> addMediaToAlbum(BuildContext context, WidgetRef ref, List<int> mediaIds) => addToAlbum(context, ref, mediaIds: mediaIds);

/// Bottom sheet listing albums the caller can add to, plus "new album". When
/// [folders] are involved it first asks whether to link them or add only their
/// current photos. Media in [mediaIds] are always added as explicit items.
Future<void> addToAlbum(BuildContext context, WidgetRef ref, {List<int> mediaIds = const [], List<Folder> folders = const []}) async {
  if (mediaIds.isEmpty && folders.isEmpty) return;
  final l = context.l;
  final api = ref.read(apiProvider)!;
  List<Album> albums;
  try {
    // Most recently changed first: the album being filled now is usually on top.
    albums = (await api.albums()).where((a) => a.canWrite).toList()..sort((a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)));
  } catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (!context.mounted) return;
  final picked = await showModalBottomSheet<AlbumPick>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => _AlbumPickerSheet(albums: albums, hasFolders: folders.isNotEmpty, folderCount: folders.length, defaultRecursive: defaultIncludeSubfolders(folders)),
  );
  if (picked == null || !context.mounted) return;
  try {
    var added = 0;
    var linked = 0;
    Album album;
    if (picked.album == null) {
      final created = await createAlbumDialog(context, ref, mediaIds: mediaIds);
      if (created == null) return;
      album = created;
      added = mediaIds.length;
    } else {
      album = picked.album!;
      if (mediaIds.isNotEmpty) added = await api.addToAlbum(album.id, mediaIds);
    }
    try {
      if (folders.isNotEmpty) {
        if (picked.link) {
          for (final f in folders) {
            await api.addAlbumFolder(album.id, f.path, recursive: picked.recursive);
            linked++;
          }
        } else {
          added += await api.addFolderItems(album.id, [for (final f in folders) f.path], recursive: picked.recursive);
        }
      }
    } finally {
      ref.read(libraryRevisionProvider.notifier).bump();
    }
    if (context.mounted) {
      showSnack(context, [if (linked > 0) l.folderLinkedToAlbum(linked), if (added > 0 || linked == 0) l.addedToAlbum(added)].join('. '));
    }
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

class _AlbumPickerSheet extends StatefulWidget {
  const _AlbumPickerSheet({required this.albums, required this.hasFolders, required this.folderCount, required this.defaultRecursive});
  final List<Album> albums;
  final bool hasFolders;
  final int folderCount;
  final bool defaultRecursive;
  @override
  State<_AlbumPickerSheet> createState() => _AlbumPickerSheetState();
}

class _AlbumPickerSheetState extends State<_AlbumPickerSheet> {
  bool _link = true;
  late bool _recursive = widget.defaultRecursive;
  String _filter = '';

  @override
  Widget build(BuildContext c) {
    final l = c.l;
    AlbumPick pick(Album? a) => AlbumPick(album: a, link: _link, recursive: _recursive);
    final needle = _filter.trim().toLowerCase();
    final shown = widget.albums.where((a) => a.name.toLowerCase().contains(needle));
    // The bottom padding keeps the list above the keyboard while searching.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.85),
        child: ListView(shrinkWrap: true, children: [
          ListTile(title: Text(l.chooseAlbum, style: c.tt.titleMedium)),
          if (widget.hasFolders) ...[
            RadioGroup<bool>(
              groupValue: _link,
              onChanged: (v) => setState(() => _link = v ?? true),
              child: Column(children: [
                RadioListTile<bool>(value: true, title: Text(l.albumFolderLink)),
                RadioListTile<bool>(value: false, title: Text(l.albumFolderSnapshot)),
              ]),
            ),
            SwitchListTile(title: Text(l.albumIncludeSubfolders), value: _recursive, onChanged: (v) => setState(() => _recursive = v)),
            const Divider(height: 1),
          ],
          if (widget.albums.length > 6)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.findAlbum, isDense: true, border: const OutlineInputBorder()),
                onChanged: (v) => setState(() => _filter = v),
              ),
            ),
          ListTile(leading: const Icon(Icons.add_circle_outline), title: Text(l.newAlbum), onTap: () => Navigator.pop(c, pick(null))),
          for (final a in shown)
            ListTile(
              leading: const Icon(Icons.photo_album_outlined),
              title: Text(a.name),
              subtitle: Text(l.itemsCount(a.itemCount)),
              onTap: () => Navigator.pop(c, pick(a)),
            ),
        ]),
      ),
      ),
    );
  }
}

/// Removes a linked folder from an album after confirmation. Returns true on success.
Future<bool> removeAlbumFolderLink(BuildContext context, WidgetRef ref, int albumId, AlbumFolder f) async {
  final l = context.l;
  if (!await confirm(context, l.removeLink, body: l.removeLinkConfirm, action: l.removeLink)) return false;
  if (!context.mounted) return false;
  try {
    await ref.read(apiProvider)!.removeAlbumFolder(albumId, f.id);
    ref.read(libraryRevisionProvider.notifier).bump();
    if (context.mounted) showSnack(context, l.linkRemoved);
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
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
