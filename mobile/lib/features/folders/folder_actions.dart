import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';
import '../../ui/rights_widgets.dart';

/// Shares a personal folder with a user or a group, with a rights set.
Future<void> shareFolderWithUser(BuildContext context, WidgetRef ref, String path) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _ShareSheet(path: path),
    ),
  );
}

class _ShareSheet extends ConsumerStatefulWidget {
  const _ShareSheet({required this.path});
  final String path;
  @override
  ConsumerState<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends ConsumerState<_ShareSheet> {
  List<ShareInfo> _existing = const [];
  Rights _rights = RightsPreset.viewer.rights;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    try {
      final all = await ref.read(apiProvider)!.shares();
      if (mounted) setState(() => _existing = all.where((s) => s.path == widget.path).toList());
    } catch (_) {}
  }

  Future<void> _share({UserRef? user, GroupRef? group}) async {
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider)!.createShare(widget.path, _rights, username: user?.username, groupId: group?.id);
      ref.read(libraryRevisionProvider.notifier).bump();
      if (mounted) {
        showSnack(context, context.l.sharedWith(user?.displayName ?? group?.name ?? ''));
        await _loadExisting();
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editRights(ShareInfo s) async {
    var r = s.rights;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) => AlertDialog(
          title: Text(s.granteeName),
          content: SingleChildScrollView(child: RightsPicker(value: r, onChanged: (v) => setState(() => r = v))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.l.cancel)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.l.save)),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(apiProvider)!.updateShare(s.id, r);
      ref.read(libraryRevisionProvider.notifier).bump();
      if (mounted) {
        showSnack(context, context.l.shareRightsUpdated);
        await _loadExisting();
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          Text(l.shareFolderTitle, style: context.tt.titleLarge),
          const SizedBox(height: 12),
          RightsPicker(value: _rights, onChanged: (r) => setState(() => _rights = r)),
          const SizedBox(height: 8),
          GranteePicker(busy: _busy, onUser: (u) => _share(user: u), onGroup: (g) => _share(group: g)),
          if (_existing.isNotEmpty) ...[
            const Divider(),
            Text(l.alreadySharedWith, style: context.tt.labelLarge),
            for (final s in _existing)
              ListTile(
                leading: Icon(s.isGroup ? Icons.groups_outlined : Icons.person_outline),
                title: Text(s.granteeName),
                subtitle: Text(rightsSummary(context, s.rights)),
                onTap: () => _editRights(s),
                trailing: IconButton(
                  icon: const Icon(Icons.person_remove_outlined),
                  tooltip: l.stopSharing,
                  onPressed: () async {
                    try {
                      await ref.read(apiProvider)!.deleteShare(s.id);
                      ref.read(libraryRevisionProvider.notifier).bump();
                      await _loadExisting();
                    } catch (e) {
                      if (context.mounted) showError(context, e);
                    }
                  },
                ),
              ),
          ],
        ]),
      ),
    );
  }
}

/// Creates a public link for a folder path or an album and offers copy / share of the URL.
Future<void> createPublicLink(BuildContext context, WidgetRef ref, String? path, {int? albumId}) async {
  final l = context.l;
  var allowDownload = true;
  var days = 0;
  final pass = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        title: Text(albumId != null ? l.albumPublicLink : l.createLink),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(l.allowDownload), value: allowDownload, onChanged: (v) => setState(() => allowDownload = v)),
          DropdownButtonFormField<int>(
            initialValue: days,
            decoration: InputDecoration(labelText: l.linkExpires),
            items: [
              DropdownMenuItem(value: 0, child: Text(l.never)),
              DropdownMenuItem(value: 1, child: Text(l.daysCount(1))),
              DropdownMenuItem(value: 7, child: Text(l.daysCount(7))),
              DropdownMenuItem(value: 30, child: Text(l.daysCount(30))),
            ],
            onChanged: (v) => setState(() => days = v ?? 0),
          ),
          const SizedBox(height: 8),
          TextField(controller: pass, obscureText: true, decoration: InputDecoration(labelText: l.linkPasswordOptional)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.create)),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    final link = await ref.read(apiProvider)!.createLink(path,
        albumId: albumId, allowDownload: allowDownload, password: pass.text, expiresAt: days == 0 ? null : DateTime.now().add(Duration(days: days)));
    ref.read(libraryRevisionProvider.notifier).bump();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.linkCreated),
        content: SelectableText(link.url),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: link.url));
              if (c.mounted) showSnack(c, l.copied);
            },
            child: Text(l.copy),
          ),
          FilledButton(onPressed: () => shareText(c, link.url), child: Text(l.share)),
        ],
      ),
    );
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Manages existing links for a folder path or album (list + delete).
Future<void> manageLinks(BuildContext context, WidgetRef ref, String? path, {int? albumId}) async {
  final api = ref.read(apiProvider)!;
  try {
    final links = (await api.links()).where((x) => albumId != null ? x.albumId == albumId : x.path == path).toList();
    if (!context.mounted) return;
    if (links.isEmpty) {
      showSnack(context, context.l.noLinks);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final k in links)
            ListTile(
              leading: const Icon(Icons.link),
              title: Text(k.url, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(k.hasPassword ? c.l.passwordProtected : ''),
              onTap: () => shareText(c, k.url),
              trailing: IconButton(
                icon: const Icon(Icons.link_off),
                tooltip: c.l.delete,
                onPressed: () async {
                  await api.deleteLink(k.id);
                  ref.read(libraryRevisionProvider.notifier).bump();
                  if (c.mounted) Navigator.pop(c);
                },
              ),
            ),
        ]),
      ),
    );
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
