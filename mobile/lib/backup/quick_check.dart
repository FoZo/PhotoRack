import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/storage.dart';

/// Tells cheaply whether a backup would find anything to do. A backup looks at every photo of the
/// chosen albums and talks to the server; every hour and whenever the app is opened that costs
/// battery, mostly for nothing. After a backup that left nothing open, what the albums looked like
/// is kept, and the automatic backups are skipped until that changes.
class QuickCheck {
  QuickCheck(this.prefs, this.dbName);
  final SharedPreferences prefs;

  /// The backup state of the account the backup goes to (Account.backupDb).
  final String dbName;

  static const _look = 'bk_done_look', _at = 'bk_done_ms', _total = 'bk_done_total';

  /// A whole backup runs at least this often: for changes the look of the albums does not show
  /// (one photo swapped for an older one), and so that the server sees the phone is fine.
  static const maxAge = Duration(hours: 24);

  /// How many photos the last complete backup covered.
  int get total => prefs.getInt(_total) ?? 0;

  bool isCurrent(String? look, {DateTime? now}) {
    if (look == null || prefs.getString(_look) != look) return false;
    final age = (now ?? DateTime.now()).millisecondsSinceEpoch - (prefs.getInt(_at) ?? 0);
    return age >= 0 && age < maxAge.inMilliseconds;
  }

  /// [look] is from before the backup: a photo taken while it ran is then found the next time.
  Future<void> done(String? look, int total, {DateTime? now}) async {
    if (look == null) return clear();
    await prefs.setString(_look, look);
    await prefs.setInt(_total, total);
    await prefs.setInt(_at, (now ?? DateTime.now()).millisecondsSinceEpoch);
  }

  Future<void> clear() => prefs.remove(_look);

  /// The number of photos in each chosen album and when the newest change was; null when unknown.
  Future<String?> look(BackupConfig cfg) async {
    try {
      final paths = await PhotoManager.getAssetPathList(
        type: cfg.includeVideos ? RequestType.common : RequestType.image,
        hasAll: true,
        filterOption: FilterOptionGroup(containsPathModified: true),
      );
      final wanted = cfg.albumIds.toSet();
      // "All photos" comes without a date of its own: that of the album changed last.
      DateTime? newest;
      for (final p in paths) {
        final m = p.isAll ? null : p.lastModified;
        if (m != null && (newest == null || m.isAfter(newest))) newest = m;
      }
      return describe(cfg, dbName, [
        for (final p in paths)
          if (wanted.contains(p.id)) (id: p.id, count: await p.assetCountAsync, modified: p.isAll ? newest : p.lastModified),
      ]);
    } catch (_) {
      return null;
    }
  }

  static String? describe(BackupConfig cfg, String dbName, List<({String id, int count, DateTime? modified})> albums) {
    // An album that is not empty has a newest change; without it nothing can be told.
    if (albums.any((a) => a.count > 0 && a.modified == null)) return null;
    final parts = [for (final a in albums) '${a.id}:${a.count}:${a.modified?.millisecondsSinceEpoch ?? 0}']..sort();
    return [dbName, cfg.includeVideos, (cfg.albumIds.toList()..sort()).join(','), ...parts].join('|');
  }
}
