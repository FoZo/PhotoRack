// Live folder favorites + album folder sources suite.
//   PHOTORACK_LIVE_URL=http://127.0.0.1:18150 flutter test test_live/live_albums_test.dart
@Timeout(Duration(minutes: 5))
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/api/upload.dart';

final String? liveUrl = Platform.environment['PHOTORACK_LIVE_URL'];
final String adminUser = Platform.environment['PHOTORACK_LIVE_ADMIN'] ?? 'admin';
final String adminPass = Platform.environment['PHOTORACK_LIVE_ADMIN_PASSWORD'] ?? 'admin-password-123';

Uint8List png(int n) {
  final b = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');
  return Uint8List.fromList([...b, ...List.filled(8 + n, n & 0xff)]);
}

void main() {
  final skip = liveUrl == null ? 'set PHOTORACK_LIVE_URL to run the live suite' : null;
  late ApiClient api;
  late Directory tmp;
  final stamp = DateTime.now().millisecondsSinceEpoch;
  late String root;
  var seed = stamp % 100000;

  Future<Media> upload(String dir, String name) async {
    seed++;
    final f = File('${tmp.path}/$name')..writeAsBytesSync(png(seed));
    final out = await ChunkedUploader(api).upload(file: f, directory: dir, filename: name, conflict: 'rename');
    return out.media!;
  }

  setUpAll(() async {
    if (skip != null) return;
    tmp = await Directory.systemTemp.createTemp('photorack_albums_');
    final r = await ApiClient(serverUrl: liveUrl!).login(adminUser, adminPass, 'QA albums phone');
    api = ApiClient(serverUrl: liveUrl!, token: r.token);
    root = '/personal/QF$stamp';
    await api.mkdir(root);
  });

  tearDownAll(() async {
    if (skip != null) return;
    try {
      await api.delete([root]);
    } catch (_) {}
    try {
      await tmp.delete(recursive: true);
    } catch (_) {}
  });

  group('live folders+albums', skip: skip, () {
    test('folder favorite toggle shows in browse and GET /favorites folders', () async {
      final dir = '$root/Fav';
      await api.mkdir(dir);
      await upload(dir, 'f1.png');
      Future<Folder> listed() async => (await api.browse(root)).folders.firstWhere((f) => f.path == dir);

      expect((await listed()).favorite, isFalse);
      await api.setFolderFavorite(dir, true);
      await api.setFolderFavorite(dir, true); // idempotent
      expect((await listed()).favorite, isTrue);
      final favs = await api.favorites(limit: 1);
      expect(favs.folders.map((f) => f.path), contains(dir));
      expect(favs.folders.firstWhere((f) => f.path == dir).favorite, isTrue);

      // Virtual nodes are refused.
      await expectLater(api.setFolderFavorite('/with-me', true), throwsA(isA<ApiException>().having((e) => e.status, 'status', 400)));

      await api.setFolderFavorite(dir, false);
      await api.setFolderFavorite(dir, false);
      expect((await listed()).favorite, isFalse);
      expect((await api.favorites(limit: 1)).folders.map((f) => f.path), isNot(contains(dir)));
    });

    test('linked folder: add, list, follow new photos, update flag, remove', () async {
      final dir = '$root/Link';
      await api.mkdir(dir);
      await api.mkdir('$dir/Sub');
      final m1 = await upload(dir, 'l1.png');
      final m2 = await upload('$dir/Sub', 'l2.png');
      final album = await api.createAlbum('QA linked $stamp');
      expect(album.folders, isEmpty);

      final src = await api.addAlbumFolder(album.id, dir);
      expect(src.path, dir);
      expect(src.recursive, isFalse);
      expect(src.missing, isFalse);
      var page = await api.album(album.id);
      expect(page.media.map((m) => m.id), [m1.id]);
      expect(page.album.folders.single.id, src.id);
      expect(page.album.folders.single.folder, isNotNull);
      expect(page.album.folders.single.folder!.path, dir);

      // Same folder again updates the flag (no second source).
      final again = await api.addAlbumFolder(album.id, dir, recursive: true);
      expect(again.id, src.id);
      expect(again.recursive, isTrue);
      page = await api.album(album.id);
      expect(page.album.folders.length, 1);
      expect(page.media.map((m) => m.id).toSet(), {m1.id, m2.id});

      // New photos in the linked folder appear without touching the album.
      final m3 = await upload(dir, 'l3.png');
      page = await api.album(album.id);
      expect(page.media.map((m) => m.id), contains(m3.id));
      expect((await api.albums()).firstWhere((a) => a.id == album.id).folders.single.folder, isNull);

      await api.removeAlbumFolder(album.id, src.id);
      page = await api.album(album.id);
      expect(page.album.folders, isEmpty);
      expect(page.total, 0);
      await api.deleteAlbum(album.id);
    });

    test('snapshot adds explicit items and does not follow later changes', () async {
      final dir = '$root/Snap';
      await api.mkdir(dir);
      await api.mkdir('$dir/Sub');
      final s1 = await upload(dir, 's1.png');
      final s2 = await upload('$dir/Sub', 's2.png');
      final album = await api.createAlbum('QA snapshot $stamp');
      expect(await api.addFolderItems(album.id, [dir]), 1);
      expect(await api.addFolderItems(album.id, [dir], recursive: true), 1); // s1 already in, s2 new
      await upload(dir, 's3.png');
      final page = await api.album(album.id);
      expect(page.media.map((m) => m.id).toSet(), {s1.id, s2.id});
      expect(page.album.folders, isEmpty);
      await api.deleteAlbum(album.id);
    });

    test('mixed: media items plus linked folder, and missing sources', () async {
      final dir = '$root/Mixed';
      final gone = '$root/Gone';
      await api.mkdir(dir);
      await api.mkdir(gone);
      final a = await upload(dir, 'm1.png');
      final b = await upload(root, 'loose.png');
      final album = await api.createAlbum('QA mixed $stamp', mediaIds: [b.id]);
      await api.addAlbumFolder(album.id, dir);
      await api.addAlbumFolder(album.id, gone);
      var page = await api.album(album.id);
      expect(page.media.map((m) => m.id).toSet(), {a.id, b.id});
      await api.delete([gone]);
      page = await api.album(album.id);
      final missing = page.album.folders.firstWhere((f) => f.path == gone);
      expect(missing.missing, isTrue);
      expect(missing.folder, isNull);
      await api.removeAlbumFolder(album.id, missing.id);
      expect((await api.album(album.id)).album.folders.length, 1);
      await api.deleteAlbum(album.id);
    });

    test('vault folders cannot be linked', () async {
      final dir = '$root/Vault';
      await api.mkdir(dir);
      await upload(dir, 'v1.png');
      final album = await api.createAlbum('QA vault link $stamp');
      final c = await api.createVault(dir, 'correct horse battery 1');
      try {
        await expectLater(api.addAlbumFolder(album.id, dir), throwsA(isA<ApiException>().having((e) => e.status, 'status', 403)));
        expect(await api.addFolderItems(album.id, [dir]), 0);
        await expectLater(api.setFolderFavorite(dir, true), completes); // a vault root is allowed for its owner
        await api.setFolderFavorite(dir, false);
      } finally {
        await api.deleteAlbum(album.id);
        for (var i = 0; i < 60; i++) {
          final v = (await api.vaults()).where((x) => x.id == c.vault.id).firstOrNull;
          if (v == null || v.job == null) break;
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
        try {
          await api.unlockVault(c.vault.id, password: 'correct horse battery 1');
          await api.deleteVault(c.vault.id, 'correct horse battery 1');
        } catch (_) {}
      }
    });
  });
}
