import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/backup/backup_logic.dart';
import 'package:photorack/backup/backup_notifications.dart' show isTemporaryFailure;

void main() {
  AssetRecord rec(String id, {int modified = 100, String? sha1 = 'h', bool uploaded = false}) =>
      AssetRecord(id: id, modified: modified, size: 1, sha1: sha1, uploaded: uploaded);

  test('hash is reused only while the asset is unchanged', () {
    expect(needsHash(null, 100), true);
    expect(needsHash(rec('a'), 100), false);
    expect(needsHash(rec('a'), 101), true);
    expect(needsHash(rec('a', sha1: null), 100), true);
    expect(needsHash(rec('a', sha1: ''), 100), true);
  });

  test('isDone requires uploaded and unchanged', () {
    expect(isDone(rec('a', uploaded: true), 100), true);
    expect(isDone(rec('a', uploaded: true), 200), false);
    expect(isDone(rec('a'), 100), false);
    expect(isDone(null, 100), false);
  });

  test('selectAssets dedupes across albums and filters videos', () {
    final all = [const AssetInfo('1', 1, false), const AssetInfo('2', 1, true), const AssetInfo('1', 1, false), const AssetInfo('3', 1, false)];
    expect(selectAssets(all, includeVideos: true).map((a) => a.id), ['1', '2', '3']);
    expect(selectAssets(all, includeVideos: false).map((a) => a.id), ['1', '3']);
  });

  test('batches', () {
    expect(batches([1, 2, 3, 4, 5], 2), [[1, 2], [3, 4], [5]]);
    expect(batches(<int>[], 3), isEmpty);
    expect(() => batches([1], 0), throwsArgumentError);
  });

  test('diffWithServer partitions by existing sha1', () {
    final d = diffWithServer([rec('a', sha1: 's1'), rec('b', sha1: 's2'), rec('c', sha1: null)], {'s2'});
    expect(d.alreadyOnServer.map((r) => r.id), ['b']);
    expect(d.toUpload.map((r) => r.id), ['a']);
  });

  test('computeCounts', () {
    const assets = [AssetInfo('a', 1, false), AssetInfo('b', 1, false), AssetInfo('c', 1, false)];
    final c = computeCounts(assets, {'a': rec('a', modified: 1, uploaded: true), 'b': rec('b', modified: 2, uploaded: true)});
    expect(c.total, 3);
    expect(c.backedUp, 1);
    expect(c.remaining, 2);
    expect(c.fraction, closeTo(1 / 3, 1e-9));
    expect(computeCounts(const [], {}).fraction, 1);
  });

  test('server path layout', () {
    expect(backupRelativePath('Pixel 8', DateTime(2024, 7, 1), 'IMG_1.HEIC'), 'Pixel 8/2024/07/IMG_1.HEIC');
    expect(backupRelativePath('Pixel 8', DateTime(2024, 7, 1), 'IMG_1.HEIC', layout: BackupLayout.year), 'Pixel 8/2024/IMG_1.HEIC');
    expect(backupRelativePath('Pixel 8', DateTime(2024, 7, 1), 'IMG_1.HEIC', layout: BackupLayout.none), 'Pixel 8/IMG_1.HEIC');
    expect(BackupLayout.valid('bogus'), BackupLayout.yearMonth);
    expect(backupDirectory('Mobile Backup'), '/personal/Mobile Backup');
    expect(backupDirectory('/A//B/'), '/personal/A/B');
    expect(backupDirectory(''), '/personal');
  });

  test('ensureFilename keeps originals and adds extension when missing', () {
    expect(ensureFilename('IMG_1.HEIC', 'x'), 'IMG_1.HEIC');
    expect(ensureFilename('IMG_2', 'x', mime: 'image/png'), 'IMG_2.png');
    expect(ensureFilename(null, 'a/b', isVideo: true), 'a_b.mp4');
    expect(ensureFilename('a/b.jpg', 'x'), 'a_b.jpg');
  });

  test('camera albums are recognised by name', () {
    for (final n in ['Camera', 'camera', ' DCIM ', 'Camera Roll', 'Камера']) {
      expect(isCameraAlbumName(n), isTrue, reason: n);
    }
    for (final n in ['Viber', 'Screenshots', 'Recent', 'WhatsApp Images']) {
      expect(isCameraAlbumName(n), isFalse, reason: n);
    }
  });

  test('backup albums: camera first, then by size, all photos last', () {
    final albums = [
      (name: 'Recent', all: true, n: 900),
      (name: 'Viber', all: false, n: 40),
      (name: 'Screenshots', all: false, n: 300),
      (name: 'Camera', all: false, n: 500),
      (name: 'Download', all: false, n: 40),
    ];
    final ordered = orderBackupAlbums(albums, name: (a) => a.name, isAll: (a) => a.all, count: (a) => a.n);
    expect(ordered.map((a) => a.name), ['Camera', 'Screenshots', 'Viber', 'Download', 'Recent']);
  });

  test('a background run that cannot reach the server is silent; a lasting problem is not', () {
    for (final c in ['network', 'ip_not_allowed', 'ip_blocked', 'too_many_requests']) {
      expect(isTemporaryFailure(c), isTrue, reason: c);
    }
    for (final c in ['unauthorized', 'quota_exceeded', 'insufficient_storage', 'permission', null]) {
      expect(isTemporaryFailure(c), isFalse, reason: '$c');
    }
  });
}
