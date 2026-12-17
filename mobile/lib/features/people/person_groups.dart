import '../../api/models.dart';

/// How the photos of a person are shown.
const personSorts = ['newest', 'oldest', 'album', 'folder'];

/// How the albums or folders are ordered.
const groupOrders = ['name', 'newest', 'oldest', 'count'];

/// A heading with its photos.
class MediaGroup {
  MediaGroup(this.key, this.title, this.items);
  final String key;

  /// Empty for the photos in no album or folder; the page shows its own text.
  final String title;
  final List<Media> items;
}

/// The photos by month, in the order they come (a date order). Keys are YYYY-MM; [title] names
/// a month.
List<MediaGroup> groupByMonth(List<Media> items, String Function(String month) title) {
  final out = <MediaGroup>[];
  for (final m in items) {
    final d = (m.takenAt ?? m.modifiedAt)?.toLocal();
    final key = d == null ? '' : '${d.year}-${d.month.toString().padLeft(2, '0')}';
    if (out.isEmpty || out.last.key != key) out.add(MediaGroup(key, key.isEmpty ? '' : title(key), []));
    out.last.items.add(m);
  }
  return out;
}

/// Orders the groups (ties by title); with 'oldest' also the photos in each group.
List<MediaGroup> _ordered(List<MediaGroup> groups, String order) {
  DateTime date(Media m) => m.takenAt ?? m.modifiedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  final zero = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime newest(MediaGroup g) => g.items.isEmpty ? zero : date(g.items.first);
  DateTime oldest(MediaGroup g) => g.items.isEmpty ? zero : date(g.items.last);
  int byOrder(MediaGroup a, MediaGroup b) => switch (order) {
        'newest' => newest(b).compareTo(newest(a)),
        'oldest' => oldest(a).compareTo(oldest(b)),
        'count' => b.items.length - a.items.length,
        _ => 0,
      };
  final out = [...groups]..sort((a, b) {
      final c = byOrder(a, b);
      if (c != 0) return c;
      final t = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      return t != 0 ? t : a.key.compareTo(b.key);
    });
  return order == 'oldest' ? [for (final g in out) MediaGroup(g.key, g.title, g.items.reversed.toList())] : out;
}

List<MediaGroup> _withLoose(List<MediaGroup> groups, List<Media> loose, String order) => [
      ..._ordered(groups, order),
      if (loose.isNotEmpty) MediaGroup('none', '', order == 'oldest' ? loose.reversed.toList() : loose),
    ];

/// One group per album (`media` newest first); a photo in two albums is in both. Photos in no
/// album come last, in a group with an empty title.
List<MediaGroup> groupByAlbum(List<Media> media, Map<int, List<AlbumRef>> albums, String order) {
  final groups = <int, MediaGroup>{};
  final loose = <Media>[];
  for (final m in media) {
    final in_ = albums[m.id] ?? const [];
    if (in_.isEmpty) loose.add(m);
    for (final a in in_) {
      groups.putIfAbsent(a.id, () => MediaGroup('a${a.id}', a.name, [])).items.add(m);
    }
  }
  return _withLoose(groups.values.toList(), loose, order);
}

/// One group per folder (`media` newest first). Photos reachable only through an album come
/// last, in a group with an empty title.
List<MediaGroup> groupByFolder(List<Media> media, String order) {
  final groups = <String, MediaGroup>{};
  final loose = <Media>[];
  for (final m in media) {
    if (m.path.isEmpty) {
      loose.add(m);
      continue;
    }
    final i = m.path.lastIndexOf('/');
    final dir = i > 0 ? m.path.substring(0, i) : '/';
    groups.putIfAbsent(dir, () => MediaGroup('f$dir', dir, [])).items.add(m);
  }
  return _withLoose(groups.values.toList(), loose, order);
}
