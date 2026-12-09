import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../core/providers.dart';
import 'common.dart';

String presetLabel(BuildContext context, String key) {
  final l = context.l;
  return switch (key) {
    'viewer' => l.presetViewer,
    'contributor' => l.presetContributor,
    'editor' => l.presetEditor,
    'manager' => l.presetManager,
    _ => l.presetCustom,
  };
}

/// Short human summary of a rights set ("Viewer", "Editor", or "Custom").
String rightsSummary(BuildContext context, Rights r) {
  final base = forPersonalShare(r);
  for (final p in RightsPreset.values) {
    if (forPersonalShare(p.rights) == base) return presetLabel(context, p.name);
  }
  return context.l.presetCustom;
}

/// Preset chips plus custom checkboxes for a rights set. `share` is hidden
/// because personal folder shares cannot grant it.
class RightsPicker extends StatelessWidget {
  const RightsPicker({super.key, required this.value, required this.onChanged, this.allowShare = false});
  final Rights value;
  final ValueChanged<Rights> onChanged;
  final bool allowShare;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final current = value.copyWith(share: allowShare ? value.share : false);
    final presetKey = RightsPreset.values
            .where((p) => (allowShare ? p.rights : forPersonalShare(p.rights)) == current)
            .map((p) => p.name)
            .firstOrNull ??
        'custom';
    Widget box(String label, bool v, Rights Function(bool) apply, {bool enabled = true}) => CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(label),
          value: v,
          onChanged: enabled ? (nv) => onChanged(apply(nv ?? false).normalized()) : null,
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(l.rightsTitle, style: context.tt.labelLarge),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final p in RightsPreset.values)
          ChoiceChip(
            label: Text(presetLabel(context, p.name)),
            selected: presetKey == p.name,
            onSelected: (_) => onChanged(allowShare ? p.rights : forPersonalShare(p.rights)),
          ),
        ChoiceChip(label: Text(l.presetCustom), selected: presetKey == 'custom', onSelected: (_) {}),
      ]),
      const SizedBox(height: 4),
      box(l.rightRead, current.read, (v) => current.copyWith(read: true), enabled: false),
      box(l.rightCreate, current.create, (v) => current.copyWith(create: v)),
      box(l.rightEdit, current.edit, (v) => current.copyWith(edit: v)),
      box(l.rightMove, current.move, (v) => current.copyWith(move: v)),
      box(l.rightDelete, current.delete, (v) => current.copyWith(delete: v)),
      if (allowShare) box(l.rightShare, current.share, (v) => current.copyWith(share: v)),
    ]);
  }
}

/// Search users (min 2 chars) or pick a group; calls back with the choice.
class GranteePicker extends ConsumerStatefulWidget {
  const GranteePicker({super.key, required this.onUser, required this.onGroup, this.busy = false});
  final void Function(UserRef) onUser;
  final void Function(GroupRef) onGroup;
  final bool busy;

  @override
  ConsumerState<GranteePicker> createState() => _GranteePickerState();
}

class _GranteePickerState extends ConsumerState<GranteePicker> {
  final _q = TextEditingController();
  bool _groups = false;
  List<UserRef> _users = const [];
  List<GroupRef> _groupList = const [];
  int _gen = 0;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final gen = ++_gen;
    final q = _q.text.trim();
    try {
      final api = ref.read(apiProvider)!;
      if (_groups) {
        final r = await api.lookupGroups(q);
        if (mounted && gen == _gen) setState(() => _groupList = r);
      } else if (q.length < 2) {
        if (mounted) setState(() => _users = const []);
      } else {
        final r = await api.lookupUsers(q);
        if (mounted && gen == _gen) setState(() => _users = r);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      SegmentedButton<bool>(
        segments: [
          ButtonSegment(value: false, icon: const Icon(Icons.person_outline), label: Text(l.shareWithUserTab)),
          ButtonSegment(value: true, icon: const Icon(Icons.groups_outlined), label: Text(l.shareWithGroupTab)),
        ],
        selected: {_groups},
        onSelectionChanged: (s) {
          setState(() => _groups = s.first);
          _search();
        },
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _q,
        autocorrect: false,
        decoration: InputDecoration(labelText: _groups ? l.searchGroups : l.searchUsers, prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder()),
        onChanged: (_) => _search(),
      ),
      if (!_groups)
        for (final u in _users)
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(u.displayName),
            subtitle: Text(u.username),
            enabled: !widget.busy,
            onTap: () => widget.onUser(u),
          )
      else ...[
        for (final g in _groupList.where((g) => _q.text.trim().isEmpty || g.name.toLowerCase().contains(_q.text.trim().toLowerCase())))
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.groups)),
            title: Text(g.name),
            enabled: !widget.busy,
            onTap: () => widget.onGroup(g),
          ),
        if (_groupList.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(l.noGroups, style: TextStyle(color: context.cs.outline))),
      ],
    ]);
  }
}
