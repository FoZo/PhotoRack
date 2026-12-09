// Granular rights (read/create/edit/move/delete/share) as described in docs/API.md.

/// Effective rights of the caller on a folder or media item.
class Rights {
  const Rights({
    this.read = false,
    this.create = false,
    this.edit = false,
    this.move = false,
    this.delete = false,
    this.share = false,
  });

  final bool read;
  final bool create;
  final bool edit;
  final bool move;
  final bool delete;
  final bool share;

  static const none = Rights();
  static const readOnly = Rights(read: true);
  static const all = Rights(read: true, create: true, edit: true, move: true, delete: true, share: true);

  bool get isNone => !read && !create && !edit && !move && !delete && !share;

  /// Builds rights from the `rights` object; falls back to the legacy
  /// `permission` summary ("none" | "read" | "write") when the object is absent.
  factory Rights.fromJson(Object? rights, [String? permission]) {
    if (rights is Map) {
      bool b(String k) => rights[k] == true;
      return Rights(read: b('read'), create: b('create'), edit: b('edit'), move: b('move'), delete: b('delete'), share: b('share'));
    }
    return Rights.fromPermission(permission);
  }

  factory Rights.fromPermission(String? permission) => switch (permission) {
        'none' => none,
        'write' => all,
        'owner' => all,
        _ => readOnly,
      };

  /// From the array form used in requests and share objects.
  factory Rights.fromList(Object? list) {
    final s = list is List ? list.whereType<String>().toSet() : <String>{};
    return Rights(
      read: s.contains('read'),
      create: s.contains('create'),
      edit: s.contains('edit'),
      move: s.contains('move'),
      delete: s.contains('delete'),
      share: s.contains('share'),
    );
  }

  List<String> toList() => [
        if (read) 'read',
        if (create) 'create',
        if (edit) 'edit',
        if (move) 'move',
        if (delete) 'delete',
        if (share) 'share',
      ];

  /// Every non-empty set implies read.
  Rights normalized() => isNone ? this : copyWith(read: true);

  Rights copyWith({bool? read, bool? create, bool? edit, bool? move, bool? delete, bool? share}) => Rights(
        read: read ?? this.read,
        create: create ?? this.create,
        edit: edit ?? this.edit,
        move: move ?? this.move,
        delete: delete ?? this.delete,
        share: share ?? this.share,
      );

  @override
  bool operator ==(Object other) => other is Rights && other.toList().join(',') == toList().join(',');

  @override
  int get hashCode => toList().join(',').hashCode;

  /// Preset key of this set, or "custom".
  String get presetKey {
    for (final e in RightsPreset.values) {
      if (e.rights == this) return e.name;
    }
    return 'custom';
  }
}

/// Share dialog presets (same as the web and ARCHITECTURE.md).
enum RightsPreset {
  viewer(Rights(read: true)),
  contributor(Rights(read: true, create: true)),
  editor(Rights(read: true, create: true, edit: true, move: true)),
  manager(Rights(read: true, create: true, edit: true, move: true, delete: true, share: true));

  const RightsPreset(this.rights);
  final Rights rights;
}

/// `share` is never grantable on shares of personal folders.
Rights forPersonalShare(Rights r) => r.copyWith(share: false);
