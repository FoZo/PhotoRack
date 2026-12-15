import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'backup_logic.dart';

/// Local backup state: asset id -> sha1 / uploaded flag.
class BackupDb {
  BackupDb._(this._db);
  final Database _db;

  static BackupDb? _instance;

  static Future<BackupDb> open() async {
    if (_instance != null) return _instance!;
    final path = p.join(await getDatabasesPath(), 'backup_state.db');
    final db = await openDatabase(path, version: 1, onCreate: (db, v) async {
      await db.execute('''CREATE TABLE assets(
        id TEXT PRIMARY KEY,
        modified INTEGER NOT NULL,
        size INTEGER NOT NULL DEFAULT 0,
        sha1 TEXT,
        uploaded INTEGER NOT NULL DEFAULT 0,
        upload_id TEXT,
        error TEXT,
        updated INTEGER NOT NULL DEFAULT 0)''');
      await db.execute('CREATE INDEX idx_assets_uploaded ON assets(uploaded)');
    });
    return _instance = BackupDb._(db);
  }

  static AssetRecord _row(Map<String, Object?> r) => AssetRecord(
        id: r['id'] as String,
        modified: (r['modified'] as num).toInt(),
        size: (r['size'] as num?)?.toInt() ?? 0,
        sha1: r['sha1'] as String?,
        uploaded: (r['uploaded'] as num?) == 1,
        uploadId: r['upload_id'] as String?,
        error: r['error'] as String?,
      );

  /// Loads the records for [ids] (chunked to stay under SQLite's variable limit).
  Future<Map<String, AssetRecord>> getMany(Iterable<String> ids) async {
    final out = <String, AssetRecord>{};
    for (final chunk in batches(ids.toList(), 500)) {
      final rows = await _db.query('assets', where: 'id IN (${List.filled(chunk.length, '?').join(',')})', whereArgs: chunk);
      for (final r in rows) {
        final rec = _row(r);
        out[rec.id] = rec;
      }
    }
    return out;
  }

  Future<AssetRecord?> get(String id) async {
    final rows = await _db.query('assets', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : _row(rows.first);
  }

  Future<void> put(AssetRecord r) => _db.insert(
        'assets',
        {
          'id': r.id,
          'modified': r.modified,
          'size': r.size,
          'sha1': r.sha1,
          'uploaded': r.uploaded ? 1 : 0,
          'upload_id': r.uploadId,
          'error': r.error,
          'updated': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<void> putAll(Iterable<AssetRecord> records) async {
    final b = _db.batch();
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final r in records) {
      b.insert(
        'assets',
        {
          'id': r.id,
          'modified': r.modified,
          'size': r.size,
          'sha1': r.sha1,
          'uploaded': r.uploaded ? 1 : 0,
          'upload_id': r.uploadId,
          'error': r.error,
          'updated': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await b.commit(noResult: true);
  }

  Future<void> setUploadId(String id, String? uploadId) =>
      _db.update('assets', {'upload_id': uploadId}, where: 'id = ?', whereArgs: [id]);

  /// Forgets everything (used when the user changes server/account).
  Future<void> clear() => _db.delete('assets');

  /// Whether anything was ever backed up from this phone.
  Future<bool> anyUploaded() async => (await _db.query('assets', columns: ['id'], where: 'uploaded = 1', limit: 1)).isNotEmpty;

  /// Clears error flags so that failed assets are retried.
  Future<void> clearErrors() => _db.update('assets', {'error': null}, where: 'error IS NOT NULL');
}
