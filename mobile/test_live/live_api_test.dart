// Live integration suite: drives the app's own ApiClient / ChunkedUploader /
// backup logic / models against a real PhotoRack server.
//
// Run with:
//   PHOTORACK_LIVE_URL=http://localhost:18082 flutter test test_live/
// Optional: PHOTORACK_LIVE_ADMIN (default "admin"), PHOTORACK_LIVE_ADMIN_PASSWORD
// (default "admin-password-123"). The directory is not part of the normal
// `flutter test` run (which only looks at test/). No TestWidgetsFlutterBinding
// is initialised here, so real sockets are allowed.
@Timeout(Duration(minutes: 10))
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/api/upload.dart';
import 'package:photorack/backup/backup_logic.dart';

final String? liveUrl = Platform.environment['PHOTORACK_LIVE_URL'];
final String adminUser = Platform.environment['PHOTORACK_LIVE_ADMIN'] ?? 'admin';
final String adminPass = Platform.environment['PHOTORACK_LIVE_ADMIN_PASSWORD'] ?? 'admin-password-123';

// ---- RFC 6238 ---------------------------------------------------------------
Uint8List base32Decode(String s) {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  final clean = s.toUpperCase().replaceAll(RegExp(r'[=\s]'), '');
  var bits = 0, value = 0;
  final out = <int>[];
  for (final c in clean.split('')) {
    value = (value << 5) | alphabet.indexOf(c);
    bits += 5;
    if (bits >= 8) {
      out.add((value >> (bits - 8)) & 0xff);
      bits -= 8;
    }
  }
  return Uint8List.fromList(out);
}

String totpCode(String secret, {int? step, DateTime? at}) {
  final counter = step ?? ((at ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000 ~/ 30);
  final msg = ByteData(8)..setUint64(0, counter);
  final h = Hmac(sha1, base32Decode(secret)).convert(msg.buffer.asUint8List()).bytes;
  final o = h.last & 0x0f;
  final bin = ((h[o] & 0x7f) << 24) | (h[o + 1] << 16) | (h[o + 2] << 8) | h[o + 3];
  return (bin % 1000000).toString().padLeft(6, '0');
}

int currentStep() => DateTime.now().millisecondsSinceEpoch ~/ 1000 ~/ 30;

/// Waits for a TOTP step newer than [last] (the server rejects code replay).
Future<String> freshCode(String secret, int last) async {
  while (currentStep() <= last) {
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  return totpCode(secret);
}

// ---- helpers ----------------------------------------------------------------
late ApiClient api;
late Directory tmp;

Future<dynamic> raw(ApiClient c, String path, {Map<String, dynamic>? query}) async =>
    (await c.dio.get<dynamic>(path, queryParameters: query)).data;

void expectKeys(Map m, List<String> keys, String what) {
  for (final k in keys) {
    expect(m.containsKey(k), isTrue, reason: '$what is missing documented key "$k": ${m.keys.toList()}');
  }
}

const mediaKeys = [
  'id', 'path', 'name', 'type', 'ext', 'category', 'mime', 'size', 'width', 'height', 'durationMs', 'takenAt',
  'modifiedAt', 'favorite', 'hasRaw', 'rawId', 'thumbVersion', 'permission', 'rights'
];
const folderKeys = ['path', 'name', 'itemCount', 'folderCount', 'coverId', 'coverThumbVersion', 'modifiedAt', 'permission', 'shared', 'rights'];

/// Cross-checks a parsed Media against the raw JSON it came from.
void expectMediaMatchesRaw(Media m, Map r) {
  expectKeys(r, mediaKeys, 'Media');
  expect(m.id, r['id']);
  expect(m.path, r['path']);
  expect(m.name, r['name']);
  expect(m.type, r['type']);
  expect(m.ext, r['ext']);
  expect(m.category, r['category']);
  expect(m.mime, r['mime']);
  expect(m.size, r['size']);
  expect(m.width, r['width']);
  expect(m.height, r['height']);
  expect(m.durationMs, r['durationMs']);
  expect(m.takenAt, r['takenAt'] == null ? isNull : DateTime.parse(r['takenAt'] as String));
  expect(m.modifiedAt, r['modifiedAt'] == null ? isNull : DateTime.parse(r['modifiedAt'] as String));
  expect(m.favorite, r['favorite']);
  expect(m.hasRaw, r['hasRaw']);
  expect(m.rawId, r['rawId']);
  expect(m.thumbVersion, r['thumbVersion']);
  expect(m.permission, r['permission']);
  expect(m.type, anyOf('image', 'video'));
  expect(m.permission, anyOf('read', 'write'));
  expect(m.rights.read, isTrue);
  expect(m.ext, isNotEmpty);
  expect(m.mime, isNotEmpty);
  expect(m.size, greaterThan(0));
  expect(m.thumbVersion, isNotEmpty);
  expect(m.path, startsWith('/'));
}

Future<File> writeTemp(String name, List<int> bytes) async {
  final f = File('${tmp.path}/$name');
  await f.writeAsBytes(bytes);
  return f;
}

Future<String> sha1Hex(File f) async => (await sha1.bind(f.openRead()).first).toString();

Future<Media> waitForMedia(int id, bool Function(MediaDetail) ok, {int seconds = 60}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (true) {
    final d = await api.mediaDetail(id);
    if (ok(d)) return d.media;
    if (DateTime.now().isAfter(end)) fail('timeout waiting for media $id');
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}

void main() {
  final skip = liveUrl == null ? 'set PHOTORACK_LIVE_URL to run the live suite' : null;
  late String url;
  late String qa; // virtual folder for this run
  final stamp = DateTime.now().millisecondsSinceEpoch;

  late Media jpg; // library image used as source
  late Media mp4;
  late Media mkv;
  late File jpgFile;
  late File mp4File;

  late String totpSecret;
  var lastStep = 0;
  late List<String> recovery;

  setUpAll(() async {
    if (skip != null) return;
    url = liveUrl!;
    tmp = await Directory.systemTemp.createTemp('photorack_live_');
    api = ApiClient(serverUrl: url);
    qa = '/personal/QA$stamp';
  });

  tearDownAll(() async {
    if (skip != null) return;
    try {
      await tmp.delete(recursive: true);
    } catch (_) {}
  });

  group('live', skip: skip, () {
    test('meta/info and formats', () async {
      final r = await raw(api, '/meta/info') as Map;
      expectKeys(r, ['name', 'version', 'require2fa'], 'info');
      final info = await api.info();
      expect(info.name, 'PhotoRack');
      expect(info.version, r['version']);
      expect(info.require2fa, r['require2fa']);
      final f = await api.formats();
      expect(f.map((c) => c.key), containsAll(['image', 'raw', 'video']));
      expect(f.firstWhere((c) => c.key == 'image').extensions, contains('jpg'));
      expect(f.firstWhere((c) => c.key == 'video').extensions, contains('mp4'));
    });

    test('login without token fails, wrong password gives unauthorized', () async {
      await expectLater(
          api.login(adminUser, 'definitely-wrong', 'QA'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'unauthorized')));
      await expectLater(api.me(), throwsA(isA<ApiException>().having((e) => e.isUnauthorized, 'unauth', isTrue)));
    });

    test('mobile login returns bearer token and /auth/me works', () async {
      final r = await api.login(adminUser, adminPass, 'QA Phone');
      expect(r.mfaRequired, isFalse);
      expect(r.token, isNotNull);
      expect(r.token, isNotEmpty);
      expect(r.enrollmentRequired, isFalse);
      expect(r.user!.username, adminUser);
      expect(r.user!.isAdmin, isTrue);
      expect(r.user!.id, greaterThan(0));
      api = ApiClient(serverUrl: url, token: r.token);

      final rawMe = await raw(api, '/auth/me') as Map;
      expectKeys(rawMe, ['user', 'enrollmentRequired', 'settings'], 'me');
      expectKeys(rawMe['user'] as Map, ['id', 'username', 'displayName', 'isAdmin', 'totpEnabled', 'disabled', 'createdAt', 'quotaBytes', 'usedBytes'], 'User');
      final me = await api.me();
      expect(me.user.username, adminUser);
      expect(me.user.displayName, rawMe['user']['displayName']);
      expect(me.user.totpEnabled, isFalse);
      expect(me.user.usedBytes, rawMe['user']['usedBytes']);
      expect(me.user.quotaBytes, isNull);
      expect(me.enrollmentRequired, isFalse);
      expect(me.settings.language, anyOf('bg', 'en'));
    });

    test('settings get/put round trip', () async {
      final rawS = await raw(api, '/me/settings') as Map;
      expectKeys(rawS, ['visibleExtensions', 'hideRawDuplicates', 'language', 'backupFolder', 'defaultView'], 'Settings');
      final orig = await api.settings();
      expect(orig.backupFolder, rawS['backupFolder']);
      expect(orig.visibleExtensions, isNull);

      final changed = orig.copyWith(
          visibleExtensions: ['jpg', 'jpeg', 'mp4', 'mkv', 'png'],
          rawPairs: orig.rawPairs == 'raw' ? 'both' : 'raw',
          language: orig.language == 'en' ? 'bg' : 'en',
          backupFolder: 'QA Backup $stamp',
          defaultView: 'folders');
      final saved = await api.updateSettings(changed);
      expect(saved.visibleExtensions, ['jpg', 'jpeg', 'mp4', 'mkv', 'png']);
      expect(saved.rawPairs, changed.rawPairs);
      expect(saved.language, changed.language);
      expect(saved.backupFolder, 'QA Backup $stamp');
      expect(saved.defaultView, 'folders');
      final again = await api.settings();
      expect(again.backupFolder, 'QA Backup $stamp');
      expect((await api.me()).settings.defaultView, 'folders');

      // "all extensions" is expressed by null and must round-trip through the app's toJson.
      final cleared = await api.updateSettings(again.copyWith(clearExtensions: true));
      expect(cleared.visibleExtensions, isNull);

      // restore, keep backup folder for the backup test
      await api.updateSettings(orig.copyWith(backupFolder: 'QA Backup $stamp'));
    });

    test('browse root, personal, folders with paging', () async {
      final rawRoot = await raw(api, '/browse', query: {'path': '/'}) as Map;
      expectKeys(rawRoot, ['path', 'name', 'permission', 'rights', 'breadcrumbs', 'folders', 'media', 'total'], 'Browse');
      final root = await api.browse('/');
      expect(root.path, '/');
      expect(root.media, isEmpty);
      expect(root.folders.map((f) => f.path), containsAll(['/personal', '/shared']));
      for (final f in rawRoot['folders'] as List) {
        expectKeys(f as Map, folderKeys, 'Folder');
      }
      final pers = root.folders.firstWhere((f) => f.path == '/personal');
      expect(pers.name, 'Personal');
      expect(pers.rights, Rights.all);
      expect(pers.traverseOnly, isFalse);
      expect(pers.folderCount, greaterThan(0));
      expect(pers.coverId, isNotNull);
      expect(pers.coverThumbVersion, isNotEmpty);
      expect(pers.modifiedAt, isNotNull);

      final personal = await api.browse('/personal');
      expect(personal.breadcrumbs.map((b) => b.path), ['/personal']);
      expect(personal.folders.map((f) => f.name), containsAll(['Pets', 'Family', 'Trips']));
      final trips = personal.folders.firstWhere((f) => f.name == 'Trips');
      expect(trips.path, '/personal/Trips');
      expect(trips.folderCount, greaterThanOrEqualTo(2));
      expect(trips.shared, isFalse);

      // paging over /personal/Pets
      final first = await api.browse('/personal/Pets', limit: 5);
      expect(first.total, greaterThan(10));
      expect(first.media, hasLength(5));
      final ids = <int>{...first.media.map((m) => m.id)};
      for (var off = 5; off < first.total; off += 5) {
        final p = await api.browse('/personal/Pets', offset: off, limit: 5);
        expect(p.total, first.total);
        ids.addAll(p.media.map((m) => m.id));
      }
      expect(ids.length, first.total);
      expect(first.breadcrumbs.map((b) => b.name), ['Personal', 'Pets']);

      // sort + order + type filter
      final byName = await api.browse('/personal/Pets', sort: 'name', order: 'asc', limit: 1000);
      final names = byName.media.map((m) => m.name.toLowerCase()).toList();
      expect([...names]..sort(), names, reason: 'case-insensitive name order');
      final vids = await api.browse('/personal/Pets', type: 'video');
      expect(vids.media, isNotEmpty);
      expect(vids.media.every((m) => m.isVideo), isTrue);

      final rawPets = await raw(api, '/browse', query: {'path': '/personal/Pets', 'limit': 3}) as Map;
      final pm = (await api.browse('/personal/Pets', limit: 3)).media;
      for (var i = 0; i < pm.length; i++) {
        expectMediaMatchesRaw(pm[i], (rawPets['media'] as List)[i] as Map);
      }
      final fam = await api.browse('/personal/Family', limit: 50);
      jpg = fam.media.firstWhere((m) => m.ext == 'jpg' && !m.isVideo);
      mkv = (await api.browse('/personal/Pets', type: 'video')).media.firstWhere((m) => m.ext == 'mkv');
      mp4 = (await api.browse('/personal/Trips/Alps 2023')).media.firstWhere((m) => m.ext == 'mp4');
      expect(mp4.isVideo, isTrue);
      expect(mp4.category, 'video');
    });

    test('media detail', () async {
      final r = await raw(api, '/media/${jpg.id}') as Map;
      expectKeys(r, [...mediaKeys, 'exif', 'folderPath'], 'MediaDetail');
      expectKeys(r['exif'] as Map, ['make', 'model', 'lens', 'iso', 'exposureTime', 'fNumber', 'focalLength', 'latitude', 'longitude', 'videoCodec', 'orientation'], 'exif');
      final d = await api.mediaDetail(jpg.id);
      expectMediaMatchesRaw(d.media, r);
      expect(d.folderPath, '/personal/Family');
      expect(d.exif, isA<Map<String, dynamic>>());
      expect(d.media.permission, 'write');
      final vd = await api.mediaDetail(mp4.id);
      expect(vd.media.isVideo, isTrue);
      await expectLater(api.mediaDetail(99999999), throwsA(isA<ApiException>().having((e) => e.isNotFound, 'nf', isTrue)));
    });

    test('thumbnail and original download with bearer auth', () async {
      for (final size in ['sm', 'md', 'lg']) {
        final res = await api.dio.get<List<int>>(api.thumbUrl(jpg.id, jpg.thumbVersion, size: size),
            options: Options(responseType: ResponseType.bytes, headers: api.authHeaders));
        expect(res.statusCode, 200);
        expect(res.headers.value('content-type'), contains('image/webp'));
        final b = res.data!;
        expect(String.fromCharCodes(b.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(b.sublist(8, 12)), 'WEBP');
        if (size == 'sm') {
          expect(res.headers.value('cache-control'), contains('immutable'));
        }
      }
      // unauthenticated thumb is refused
      final anon = Dio(BaseOptions(validateStatus: (_) => true));
      expect((await anon.get<dynamic>(api.thumbUrl(jpg.id, jpg.thumbVersion))).statusCode, 401);

      jpgFile = File('${tmp.path}/source.jpg');
      await api.downloadOriginal(jpg.id, jpgFile.path);
      expect(await jpgFile.length(), jpg.size);
      mp4File = File('${tmp.path}/source.mp4');
      await api.downloadOriginal(mp4.id, mp4File.path);
      expect(await mp4File.length(), mp4.size);

      // Range request, as the video player issues it.
      final rng = await api.dio.get<List<int>>(api.originalUrl(mp4.id),
          options: Options(responseType: ResponseType.bytes, headers: {...api.authHeaders, 'Range': 'bytes=0-99'}));
      expect(rng.statusCode, 206);
      expect(rng.data, hasLength(100));
    });

    test('timeline buckets and month', () async {
      final r = await raw(api, '/timeline/buckets') as Map;
      expectKeys(r, ['buckets'], 'buckets');
      final b = await api.timelineBuckets();
      expect(b, isNotEmpty);
      for (final x in b) {
        expect(x.month, matches(RegExp(r'^\d{4}-\d{2}$')));
        expect(x.count, greaterThan(0));
      }
      final months = b.map((e) => e.month).toList();
      expect([...months]..sort((a, c) => c.compareTo(a)), months, reason: 'newest first');
      final month = await api.timelineMonth(b.first.month);
      expect(month.length, b.first.count);
      final rawM = await raw(api, '/timeline', query: {'month': b.first.month}) as Map;
      expectMediaMatchesRaw(month.first, (rawM['media'] as List).first as Map);
      final times = month.map((m) => m.displayDate).toList();
      for (var i = 1; i < times.length; i++) {
        expect(times[i - 1].isBefore(times[i]), isFalse, reason: 'sorted by takenAt desc');
      }
      expect((await api.timelineBuckets(scope: 'personal')), isNotEmpty);
      final vids = await api.timelineMonth(b.first.month, type: 'video');
      expect(vids.every((m) => m.isVideo), isTrue);
      expect((await api.timelineBuckets(scope: 'shared')), isNotEmpty);
    });

    test('search and favorites', () async {
      final s = await api.search(q: jpg.name.split('.').first);
      expect(s.media.map((m) => m.id), contains(jpg.id));
      expect(s.total, greaterThanOrEqualTo(1));
      expect(s.media.first.name.toLowerCase(), contains(jpg.name.split('.').first.toLowerCase()));
      final none = await api.search(q: 'zzz-no-such-file-zzz');
      expect(none.media, isEmpty);
      expect(none.total, 0);
      final vids = await api.search(type: 'video');
      expect(vids.media, isNotEmpty);
      final dated = await api.search(from: '2000-01-01', to: '2099-01-01', limit: 5);
      expect(dated.media, hasLength(5));
      expect(dated.total, greaterThan(5));
      final page2 = await api.search(from: '2000-01-01', to: '2099-01-01', limit: 5, offset: 5);
      expect(page2.media.map((m) => m.id).toSet().intersection(dated.media.map((m) => m.id).toSet()), isEmpty);

      // favorite toggle
      expect((await api.favorites()).media.where((m) => m.id == jpg.id), isEmpty);
      await api.setFavorite(jpg.id, true);
      expect((await api.mediaDetail(jpg.id)).media.favorite, isTrue);
      final fav = await api.favorites();
      expect(fav.media.map((m) => m.id), contains(jpg.id));
      expect(fav.media.every((m) => m.favorite), isTrue);
      expect(fav.total, fav.media.length);
      final favSearch = await api.search(favoriteOnly: true);
      expect(favSearch.media.map((m) => m.id), contains(jpg.id));
      final rawFav = await raw(api, '/favorites') as Map;
      expectMediaMatchesRaw(fav.media.first, (rawFav['media'] as List).first as Map);
      await api.setFavorite(jpg.id, false);
      expect((await api.mediaDetail(jpg.id)).media.favorite, isFalse);
      expect((await api.favorites()).media, isEmpty);
    });

    test('video playback: mp4 direct, mkv transcode', () async {
      final p = await api.playback(mp4.id);
      expect(p.status, 'ready');
      expect(p.ready, isTrue);
      expect(p.mime, isNotEmpty);
      final res = await api.dio.get<List<int>>(api.absoluteUrl(p.url!),
          options: Options(responseType: ResponseType.bytes, headers: {...api.authHeaders, 'Range': 'bytes=0-15'}));
      expect(res.statusCode, 206);

      var info = await api.playback(mkv.id);
      final end = DateTime.now().add(const Duration(minutes: 3));
      while (info.processing) {
        expect(info.progress, inInclusiveRange(0, 1));
        if (DateTime.now().isAfter(end)) fail('mkv transcode did not finish');
        await Future<void>.delayed(const Duration(seconds: 1));
        info = await api.playback(mkv.id);
      }
      expect(info.status, 'ready');
      expect(info.url, isNotNull);
      expect(info.mime, 'video/mp4');
      final tr = await api.dio.get<List<int>>(api.absoluteUrl(info.url!),
          options: Options(responseType: ResponseType.bytes, headers: {...api.authHeaders, 'Range': 'bytes=0-15'}));
      expect(tr.statusCode, 206);
      // ISO base media files carry an ftyp box at offset 4
      expect(String.fromCharCodes(tr.data!.sublist(4, 8)), 'ftyp');
    });

    test('mkdir, rename, move, copy, delete, trash restore and purge', () async {
      final base = await api.mkdir(qa);
      expectKeys(await raw(api, '/browse', query: {'path': qa}) as Map, ['breadcrumbs'], 'browse');
      expect(base.path, qa);
      expect(base.name, qa.split('/').last);
      expect(base.rights, Rights.all);
      expect(base.itemCount, 0);
      await expectLater(api.mkdir(qa), throwsA(isA<ApiException>().having((e) => e.status, 'status', 409)));

      final a = await api.mkdir('$qa/A');
      final b = await api.mkdir('$qa/B');
      expect(b.path, '$qa/B');
      expect(a.path, '$qa/A');

      // put a file into A through the uploader
      final up = await ChunkedUploader(api).upload(file: jpgFile, directory: '$qa/A', filename: 'one.jpg');
      expect(up.status, 'done');
      final one = up.media!;
      expect(one.path, '$qa/A/one.jpg');
      final rawUp = await raw(api, '/media/${one.id}') as Map;
      expectMediaMatchesRaw(one, rawUp);

      final renamed = await api.rename('$qa/A/one.jpg', 'two.jpg');
      expect(renamed, '$qa/A/two.jpg');
      final folderRenamed = await api.rename('$qa/B', 'B2');
      expect(folderRenamed, '$qa/B2');

      final moved = await api.move(['$qa/A/two.jpg'], '$qa/B2');
      expect(moved, hasLength(1));
      expect(moved.first['path'], '$qa/A/two.jpg');
      expect(moved.first['newPath'], '$qa/B2/two.jpg');
      expect(moved.first['error'], isNull);
      expect((await api.mediaDetail(one.id)).media.path, '$qa/B2/two.jpg');

      final copied = await api.copy(['$qa/B2/two.jpg'], '$qa/A');
      expect(copied.first['newPath'], '$qa/A/two.jpg');
      final dup = await api.copy(['$qa/B2/two.jpg'], '$qa/A');
      expect(dup.first['newPath'], '$qa/A/two (1).jpg', reason: 'conflict=rename');
      final skipped = await api.copy(['$qa/B2/two.jpg'], '$qa/A', conflict: 'skip');
      expect(skipped.first['error'] ?? skipped.first['newPath'], anything);

      final listing = await api.browse('$qa/A');
      expect(listing.media.map((m) => m.name), containsAll(['two.jpg', 'two (1).jpg']));
      expect((await api.browse(qa)).folders.map((f) => f.name), containsAll(['A', 'B2']));

      // delete -> trash -> restore -> delete -> purge
      expect(await api.delete(['$qa/A/two (1).jpg']), 1);
      var t = await api.trash();
      final item = t.firstWhere((x) => x.originalPath == '$qa/A/two (1).jpg');
      final rawT = (await raw(api, '/trash') as Map)['items'] as List;
      expectKeys(rawT.first as Map, ['id', 'name', 'originalPath', 'isDir', 'size', 'deletedAt', 'mediaType'], 'TrashItem');
      expect(item.name, 'two (1).jpg');
      expect(item.isDir, isFalse);
      expect(item.size, greaterThan(0));
      expect(item.deletedAt, isNotNull);
      expect(item.mediaType, 'image');
      expect(item.id, isNotEmpty);
      final th = await api.dio.get<List<int>>(api.trashThumbUrl(item.id),
          options: Options(responseType: ResponseType.bytes, headers: api.authHeaders));
      expect(String.fromCharCodes(th.data!.sublist(8, 12)), 'WEBP');

      expect(await api.restoreTrash([item.id]), 1);
      expect((await api.browse('$qa/A')).media.map((m) => m.name), contains('two (1).jpg'));
      expect((await api.trash()).where((x) => x.id == item.id), isEmpty);

      expect(await api.delete(['$qa/A/two (1).jpg']), 1);
      t = await api.trash();
      final item2 = t.firstWhere((x) => x.originalPath == '$qa/A/two (1).jpg');
      expect(await api.purgeTrash([item2.id]), 1);
      expect((await api.trash()).where((x) => x.id == item2.id), isEmpty);

      // folders can be trashed too
      expect(await api.delete(['$qa/B2']), 1);
      final tf = (await api.trash()).firstWhere((x) => x.originalPath == '$qa/B2');
      expect(tf.isDir, isTrue);
      expect(tf.mediaType, isNull);
      expect(await api.restoreTrash([tf.id]), 1);

      // zip download preparation
      final dl = await api.prepareDownload(['$qa/A']);
      expect(dl, startsWith('$url/api/v1/fs/download/'));
      final z = await api.dio.get<List<int>>(dl, options: Options(responseType: ResponseType.bytes, headers: api.authHeaders));
      expect(z.data!.sublist(0, 2), [0x50, 0x4b]);
    });

    test('chunked upload with resume after interruption, sha1 and modifiedAt', () async {
      final rnd = Random(7);
      final jpgBytes = await jpgFile.readAsBytes();
      // a valid JPEG followed by ~17 MiB of trailing bytes -> 3 chunks of 8 MiB
      final padding = Uint8List.fromList(List<int>.generate(17 * 1024 * 1024, (_) => rnd.nextInt(256)));
      final big = await writeTemp('big.jpg', [...jpgBytes, ...padding]);
      final size = await big.length();
      final hash = await sha1Hex(big);
      final when = DateTime.utc(2021, 3, 4, 5, 6, 7);
      await api.mkdir('$qa/Up');

      final uploader = ChunkedUploader(api);
      String? uploadId;
      var cancelled = false;
      await expectLater(
        uploader.upload(
          file: big,
          directory: '$qa/Up',
          filename: 'big.jpg',
          sha1: hash,
          modifiedAt: when,
          onUploadId: (id) => uploadId = id,
          onProgress: (sent, total) => cancelled = sent > 0, // "connection drops" after the first chunk
          isCancelled: () => cancelled,
        ),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'cancelled')),
      );
      expect(uploadId, isNotNull);
      final off = await api.uploadOffset(uploadId!);
      expect(off, 8 * 1024 * 1024, reason: 'server kept the first chunk');
      final rawSt = await raw(api, '/uploads/$uploadId') as Map;
      expect(rawSt['size'], size);

      // resume
      final progress = <int>[];
      final out = await uploader.upload(
        file: big,
        directory: '$qa/Up',
        filename: 'big.jpg',
        sha1: hash,
        modifiedAt: when,
        existingUploadId: uploadId,
        onProgress: (s, t) => progress.add(s),
      );
      expect(out.status, 'done');
      expect(out.uploadId, uploadId);
      expect(progress.first, greaterThan(off), reason: 'did not restart from zero');
      expect(out.media!.size, size);
      expect(out.media!.path, '$qa/Up/big.jpg');
      expect(out.media!.modifiedAt!.toUtc(), when, reason: 'modifiedAt is applied as mtime');
      final dl = File('${tmp.path}/big.dl.jpg');
      await api.downloadOriginal(out.media!.id, dl.path);
      expect(await sha1Hex(dl), hash);

      // resume with an expired / unknown id falls back to a fresh upload
      final small = await writeTemp('small.jpg', jpgBytes);
      final o2 = await uploader.upload(
          file: small, directory: '$qa/Up', filename: 'small.jpg', existingUploadId: 'u_doesnotexist');
      expect(o2.status, 'done');

      // 409 offset mismatch carries the offset and the helper parses it
      final init = await api.uploadInit(directory: '$qa/Up', filename: 'conf.jpg', size: jpgBytes.length);
      await expectLater(
          api.uploadChunk(init.uploadId!, Uint8List.fromList([1, 2, 3]), 5, jpgBytes.length),
          throwsA(isA<ApiException>().having((e) => e.status, 'status', 409).having((e) => offsetFromConflict(e), 'offset', 0)));
      await api.uploadAbort(init.uploadId!);
      await expectLater(api.uploadOffset(init.uploadId!), throwsA(isA<ApiException>().having((e) => e.isNotFound, 'nf', isTrue)));

      // conflict skip
      final sk = await uploader.upload(file: small, directory: '$qa/Up', filename: 'small.jpg', conflict: 'skip');
      expect(sk.status, 'skipped');
      final rn = await uploader.upload(file: small, directory: '$qa/Up', filename: 'small.jpg');
      expect(rn.media!.name, 'small (1).jpg');
    });

    test('backup check and backup upload path logic with dedupe', () async {
      final settings = await api.settings();
      expect(settings.backupFolder, 'QA Backup $stamp');
      final dir = backupDirectory(settings.backupFolder);
      expect(dir, '/personal/QA Backup $stamp');
      final created = DateTime(2022, 8, 15, 12, 30);
      final name = ensureFilename('BK_$stamp.JPG', 'asset1');
      final rel = backupRelativePath('QA Phone', created, name);
      expect(rel, 'QA Phone/2022/08/$name');

      // unique content so the library does not already contain it
      final bytes = [...await jpgFile.readAsBytes(), ...utf8.encode('backup-$stamp')];
      final f = await writeTemp(name, bytes);
      final hash = await sha1Hex(f);
      expect(await api.backupCheck([hash]), isEmpty);
      // the upload endpoint needs an existing directory; the engine creates it first
      await expectLater(
          ChunkedUploader(api).upload(file: f, directory: dir, filename: name, relativePath: rel),
          throwsA(isA<ApiException>().having((e) => e.isNotFound, 'nf', isTrue)));
      await api.ensureFolder(dir);
      await api.ensureFolder(dir);

      final up = ChunkedUploader(api);
      final r1 = await up.upload(
          file: f, directory: dir, filename: name, relativePath: rel, sha1: hash, modifiedAt: created, dedupe: true, conflict: 'rename');
      expect(r1.status, 'done');
      expect(r1.media!.path, '$dir/$rel');
      expect(r1.media!.modifiedAt!.toUtc(), created.toUtc());

      // the target folders were created and browseable
      final b = await api.browse('$dir/QA Phone/2022/08');
      expect(b.media.map((m) => m.name), contains(name));

      expect(await api.backupCheck([hash, 'f' * 40]), {hash});

      final r2 = await up.upload(
          file: f, directory: dir, filename: name, relativePath: rel, sha1: hash, modifiedAt: created, dedupe: true, conflict: 'rename');
      expect(r2.status, 'exists');
      expect(r2.media, isNotNull);
      expect(r2.media!.id, r1.media!.id);
      // same content from a different device folder is still deduplicated
      final r3 = await up.upload(
          file: f,
          directory: dir,
          filename: name,
          relativePath: backupRelativePath('Other', created, name),
          sha1: hash,
          dedupe: true);
      expect(r3.status, 'exists');

      // diff logic against the real answer
      final recs = [AssetRecord(id: 'a', modified: 1, size: 1, sha1: hash), AssetRecord(id: 'b', modified: 1, size: 1, sha1: 'f' * 40)];
      final diff = diffWithServer(recs, (await api.backupCheck(recs.map((e) => e.sha1!).toList())).existing);
      expect(diff.alreadyOnServer.map((e) => e.id), ['a']);
      expect(diff.toUpload.map((e) => e.id), ['b']);

      await api.delete(['$dir/QA Phone']);
    });

    test('image edit rotate and crop, patch takenAt', () async {
      await api.mkdir('$qa/Edit');
      final up = await ChunkedUploader(api).upload(file: jpgFile, directory: '$qa/Edit', filename: 'e.jpg');
      final src = await waitForMedia(up.media!.id, (d) => d.media.width != null && d.media.height != null);
      expect(src.width, isNotNull);

      final rot = await api.editMedia(src.id, [
        {'op': 'rotate', 'degrees': 90}
      ], saveMode: 'copy');
      expect(rot.id, isNot(src.id));
      expect(rot.name, 'e_edited.jpg');
      expect(rot.width, src.height);
      expect(rot.height, src.width);
      expectMediaMatchesRaw(rot, await raw(api, '/media/${rot.id}') as Map);

      final crop = await api.editMedia(rot.id, [
        {'op': 'crop', 'x': 0.1, 'y': 0.1, 'width': 0.5, 'height': 0.5}
      ], saveMode: 'overwrite');
      expect(crop.width, closeTo(rot.width! * 0.5, 2));
      expect(crop.height, closeTo(rot.height! * 0.5, 2));
      expect(crop.path, rot.path);
      expect(crop.thumbVersion, isNot(rot.thumbVersion), reason: 'thumbVersion changes with content');
      // overwrite sends the original to trash
      expect((await api.trash()).where((t) => t.originalPath == rot.path), isNotEmpty);

      // combined ops
      final multi = await api.editMedia(src.id, [
        {'op': 'flip', 'direction': 'horizontal'},
        {'op': 'adjust', 'brightness': 10, 'contrast': 5, 'saturation': 5},
        {'op': 'resize', 'maxEdge': 64},
      ], saveMode: 'copy');
      expect(max(multi.width!, multi.height!), 64);

      // patch takenAt
      final at = DateTime.utc(2020, 5, 17, 12, 0, 0);
      final patched = await api.setTakenAt(src.id, at);
      expect(patched.takenAt!.toUtc(), at);
      expect((await api.mediaDetail(src.id)).media.takenAt!.toUtc(), at);
      final tl = await api.timelineMonth('2020-05');
      expect(tl.map((m) => m.id), contains(src.id));

      // memories: same day a few years ago
      final now = DateTime.now().toUtc();
      final mem = DateTime.utc(now.year - 2, now.month, now.day, 12);
      await api.setTakenAt(src.id, mem);
      final memories = await api.memories();
      final rawMem = (await raw(api, '/memories') as Map)['memories'] as List;
      expectKeys(rawMem.first as Map, ['yearsAgo', 'date', 'media'], 'Memory');
      final m2 = memories.firstWhere((m) => m.yearsAgo == 2);
      expect(m2.date, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      expect(m2.date, '${now.year - 2}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}');
      expect(m2.media.map((m) => m.id), contains(src.id));
    });

    test('video edit trim and mute', () async {
      await api.mkdir('$qa/Vid');
      final up = await ChunkedUploader(api).upload(file: mp4File, directory: '$qa/Vid', filename: 'v.mp4');
      final src = await waitForMedia(up.media!.id, (d) => d.media.durationMs != null, seconds: 90);
      expect(src.durationMs, greaterThan(1500));
      final t = await api.editMedia(src.id, [
        {'op': 'trim', 'startMs': 0, 'endMs': 1000},
        {'op': 'mute'},
      ], saveMode: 'copy');
      expect(t.isVideo, isTrue);
      expect(t.name, 'v_edited.mp4');
      final tm = await waitForMedia(t.id, (d) => d.media.durationMs != null, seconds: 90);
      expect(tm.durationMs, inInclusiveRange(600, 1600));
    });

    test('map points for geotagged media', () async {
      if (Process.runSync('which', ['exiftool']).exitCode != 0) {
        markTestSkipped('exiftool not installed');
        return;
      }
      final g = await writeTemp('geo.jpg', await jpgFile.readAsBytes());
      final r = Process.runSync('exiftool', ['-overwrite_original', '-GPSLatitude=42.6977', '-GPSLatitudeRef=N', '-GPSLongitude=23.3219', '-GPSLongitudeRef=E', g.path]);
      expect(r.exitCode, 0, reason: '${r.stderr}');
      await api.mkdir('$qa/Geo');
      final up = await ChunkedUploader(api).upload(file: g, directory: '$qa/Geo', filename: 'geo.jpg');
      final id = up.media!.id;
      final d = await waitForMedia(id, (d) => d.latitude != null, seconds: 60);
      expect(d.id, id);
      final detail = await api.mediaDetail(id);
      expect(detail.latitude, closeTo(42.6977, 0.001));
      expect(detail.longitude, closeTo(23.3219, 0.001));

      final rawMap = await raw(api, '/map') as Map;
      expectKeys((rawMap['points'] as List).first as Map, ['id', 'lat', 'lon', 'thumbVersion'], 'map point');
      final pts = await api.mapPoints();
      final p = pts.firstWhere((x) => x.id == id);
      expect(p.lat, closeTo(42.6977, 0.001));
      expect(p.lon, closeTo(23.3219, 0.001));
      expect(p.thumbVersion, isNotEmpty);
    });

    test('shares with a second user and public links', () async {
      final uname = 'qa${stamp % 1000000}';
      final created = await api.dio.post<dynamic>('/admin/users',
          data: {'username': uname, 'password': 'maria-password-123', 'displayName': 'QA Maria', 'isAdmin': false});
      final uid = (created.data as Map)['id'] as int;

      await api.mkdir('$qa/Shared1');
      final up = await ChunkedUploader(api).upload(file: jpgFile, directory: '$qa/Shared1', filename: 's.jpg');

      final found = await api.lookupUsers(uname.substring(0, 4));
      expect(found.map((u) => u.username), contains(uname));
      expect(found.firstWhere((u) => u.username == uname).displayName, 'QA Maria');
      expect(found.firstWhere((u) => u.username == uname).id, uid);

      final share = await api.createShare('$qa/Shared1', RightsPreset.viewer.rights, username: uname);
      expect(share.id, greaterThan(0));
      expect(share.path, '$qa/Shared1');
      expect(share.rights.toList(), ['read']);
      expect(share.isGroup, isFalse);
      expect(share.grantee!.username, uname);
      expect(share.grantee!.id, uid);
      final rawShares = await raw(api, '/shares') as List;
      expectKeys(rawShares.first as Map, ['id', 'path', 'grantee', 'rights', 'granteeType', 'granteeGroup', 'createdAt'], 'share');
      expect((await api.shares()).map((s) => s.id), contains(share.id));
      expect((await api.browse('/personal')).folders.firstWhere((f) => f.name == qa.split('/').last).shared, isFalse,
          reason: 'only the shared folder is flagged, not its parent');
      expect((await api.browse(qa)).folders.firstWhere((f) => f.name == 'Shared1').shared, isTrue);

      // second user
      final api2 = ApiClient(serverUrl: url);
      final l2 = await api2.login(uname, 'maria-password-123', 'Maria phone');
      api2.token = l2.token;
      expect(l2.user!.username, uname);
      final rec = await api2.receivedShares();
      final rawRec = await raw(api2, '/shares/received') as List;
      expectKeys(rawRec.first as Map, ['id', 'name', 'owner', 'rights', 'permission', 'path', 'viaGroup'], 'received');
      final mine = rec.firstWhere((r) => r.name.startsWith('Shared1'));
      expect(mine.permission, 'read');
      expect(mine.rights, Rights.readOnly);
      expect(mine.viaGroup, isNull);
      expect(mine.owner!.username, adminUser);
      expect(mine.path, '/with-me/${mine.id}');
      expect(mine.name, 'Shared1');
      final root2 = await api2.browse('/');
      expect(root2.folders.map((f) => f.path), contains(mine.path));
      expect(root2.folders.firstWhere((f) => f.path == mine.path).name, 'Shared1 ($adminUser)');
      final wm = await api2.browse('/with-me');
      expect(wm.folders.map((f) => f.path), contains(mine.path));
      final bro = await api2.browse(mine.path);
      expect(bro.media.map((m) => m.name), ['s.jpg']);
      expect(bro.permission, 'read');
      expect(bro.media.first.permission, 'read');
      // thumbnails are accessible to the grantee, writing is not
      final th = await api2.dio.get<List<int>>(api2.thumbUrl(bro.media.first.id, bro.media.first.thumbVersion),
          options: Options(responseType: ResponseType.bytes));
      expect(th.statusCode, 200);
      await expectLater(api2.mkdir('${mine.path}/nope'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'forbidden')));
      expect((await api2.timelineBuckets(scope: 'shared')), isA<List<TimelineBucket>>());
      expect((await api2.search(q: 's.jpg')).media.map((m) => m.id), contains(up.media!.id));

      // public link
      final link = await api.createLink('$qa/Shared1', allowDownload: true);
      expect(link.id, greaterThan(0));
      expect(link.token, isNotEmpty);
      expect(link.url, endsWith('/s/${link.token}'));
      expect(link.hasPassword, isFalse);
      expect(link.allowDownload, isTrue);
      expect(link.expiresAt, isNull);
      expect(link.path, '$qa/Shared1');
      final rawLinks = await raw(api, '/links') as List;
      expectKeys(rawLinks.first as Map, ['id', 'path', 'token', 'url', 'expiresAt', 'hasPassword', 'allowDownload', 'createdAt', 'views'], 'link');
      expect((await api.links()).map((l) => l.id), contains(link.id));
      final exp = DateTime.now().toUtc().add(const Duration(days: 3));
      final link2 = await api.createLink('$qa/Shared1', password: 'secret-pw', expiresAt: exp, allowDownload: false);
      expect(link2.hasPassword, isTrue);
      expect(link2.allowDownload, isFalse);
      expect(link2.expiresAt!.difference(exp).inSeconds.abs(), lessThan(2));

      final anon = Dio(BaseOptions(baseUrl: '$url/api/v1'));
      final pub = (await anon.get<dynamic>('/public/${link.token}')).data as Map;
      expect(pub['isFolder'], isTrue);
      expect(pub['requiresPassword'], isFalse);
      final pub2 = (await anon.get<dynamic>('/public/${link2.token}')).data as Map;
      expect(pub2['requiresPassword'], isTrue);

      await api.deleteLink(link.id);
      await api.deleteLink(link2.id);
      expect((await api.links()).where((l) => l.id == link.id || l.id == link2.id), isEmpty);
      await expectLater(anon.get<dynamic>('/public/${link.token}'), throwsA(isA<DioException>()));

      await api.deleteShare(share.id);
      expect((await api.shares()).where((s) => s.id == share.id), isEmpty);
      expect((await api2.receivedShares()).where((r) => r.id == mine.id), isEmpty);

      // write share allows the grantee to write
      final ws = await api.createShare('$qa/Shared1', RightsPreset.editor.rights, username: uname);
      final rec2 = (await api2.receivedShares()).firstWhere((r) => r.name.startsWith('Shared1'));
      expect(rec2.rights.edit, isTrue);
      expect(rec2.rights.delete, isFalse);
      final made = await api2.mkdir('${rec2.path}/fromMaria');
      expect(made.path, '${rec2.path}/fromMaria');
      expect(made.rights.create, isTrue);
      await api.deleteShare(ws.id);

      await api2.logout();
      await api.dio.delete<dynamic>('/admin/users/$uid');
    });


    test('app info (/meta/app) and server features', () async {
      final anon = ApiClient(serverUrl: url);
      final raw0 = (await anon.dio.get<dynamic>('/meta/app')).data as Map;
      expectKeys(raw0, ['android', 'ios'], 'app info');
      expectKeys(raw0['android'] as Map, ['available', 'version', 'versionCode', 'size', 'sha256', 'url'], 'app info android');
      final info = await anon.appInfo();
      if (info.androidAvailable) {
        expect(info.versionCode, greaterThan(0));
        expect(info.sha256, hasLength(64));
        final bytes = await anon.dio.get<List<int>>(anon.absoluteUrl(info.url), options: Options(responseType: ResponseType.bytes));
        expect(bytes.data!.length, info.size);
        expect(sha256.convert(bytes.data!).toString(), info.sha256);
      } else {
        expect(info.versionCode, 0);
        // The download endpoint answers 404 while no APK is published.
        final r = await anon.dio.get<dynamic>('${anon.origin}/download/photorack.apk', options: Options(validateStatus: (_) => true));
        expect(r.statusCode, 404);
      }
      final si = await anon.info();
      expect(si.faces, isA<bool>());
    });

    test('groups, group shares with rights sets, traverse-only folders', () async {
      final n1 = 'qg${stamp % 1000000}';
      final n2 = 'qh${stamp % 1000000}';
      final u1 = ((await api.dio.post<dynamic>('/admin/users', data: {'username': n1, 'password': 'group-password-123', 'displayName': 'QA Member'})).data as Map)['id'] as int;
      final u2 = ((await api.dio.post<dynamic>('/admin/users', data: {'username': n2, 'password': 'group-password-123', 'displayName': 'QA Outsider'})).data as Map)['id'] as int;
      final gname = 'QAGroup$stamp';
      final g = (await api.dio.post<dynamic>('/admin/groups', data: {'name': gname, 'memberIds': [u1]})).data as Map;
      final gid = g['id'] as int;

      final groups = await api.lookupGroups('');
      expect(groups.map((e) => e.name), contains(gname));
      expect(groups.map((e) => e.name.toLowerCase()), contains('everyone'));
      expect((await api.lookupGroups(gname.substring(0, 6))).map((e) => e.id), contains(gid));
      final rawGroups = await raw(api, '/groups/lookup', query: {'q': ''}) as List;
      expectKeys(rawGroups.first as Map, ['id', 'name'], 'group lookup');

      await api.mkdir('$qa/GS');
      final up = await ChunkedUploader(api).upload(file: jpgFile, directory: '$qa/GS', filename: 'g.jpg');
      final share = await api.createShare('$qa/GS', RightsPreset.contributor.rights, groupId: gid);
      expect(share.isGroup, isTrue);
      expect(share.granteeGroup!.name, gname);
      expect(share.grantee, isNull);
      expect(share.rights.toList(), ['read', 'create']);
      final rawShare = (await raw(api, '/shares') as List).cast<Map>().firstWhere((m) => m['id'] == share.id);
      expect(rawShare['granteeType'], 'group');
      expect(rawShare['rights'], ['read', 'create']);

      final a1 = ApiClient(serverUrl: url);
      a1.token = (await a1.login(n1, 'group-password-123', 'member phone')).token;
      final a2 = ApiClient(serverUrl: url);
      a2.token = (await a2.login(n2, 'group-password-123', 'outsider phone')).token;

      final rec = (await a1.receivedShares()).firstWhere((r) => r.name.startsWith('GS'));
      expect(rec.viaGroup, isNotNull);
      expect(rec.viaGroup!.name, gname);
      expect(rec.rights.create, isTrue);
      expect(rec.rights.edit, isFalse);
      expect(rec.rights.share, isFalse);
      expect((await a2.receivedShares()).where((r) => r.name.startsWith('GS')), isEmpty);

      final br = await a1.browse(rec.path);
      expect(br.rights.create, isTrue);
      expect(br.rights.delete, isFalse);
      expect(br.media.first.rights.create, isTrue);
      expect(br.media.first.rights.move, isFalse);
      await a1.mkdir('${rec.path}/fromGroupMember');
      await expectLater(a1.rename('${rec.path}/fromGroupMember', 'renamed'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'forbidden')));
      await expectLater(a1.delete(['${rec.path}/g.jpg']), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'forbidden')));

      // change the rights set: viewer cannot create any more
      final upd = await api.updateShare(share.id, RightsPreset.viewer.rights);
      expect(upd.rights.toList(), ['read']);
      await expectLater(a1.mkdir('${rec.path}/nope'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'forbidden')));
      final upd2 = await api.updateShare(share.id, RightsPreset.editor.rights);
      expect(upd2.rights.toList(), ['read', 'create', 'edit', 'move']);
      await a1.rename('${rec.path}/fromGroupMember', 'renamed');
      // share right is never grantable on personal shares
      await expectLater(
          api.dio.post<dynamic>('/shares', data: {'path': '$qa/GS', 'groupId': gid, 'rights': ['read', 'share']}), throwsA(isA<DioException>()));
      await api.deleteShare(share.id);
      expect((await a1.receivedShares()).where((r) => r.name.startsWith('GS')), isEmpty);

      // traverse-only: rights only below /shared/<top>/Deep
      final top = 'QAS$stamp';
      await api.mkdir('/shared/$top');
      await api.mkdir('/shared/$top/Deep');
      await api.dio.put<dynamic>('/admin/shared-acl/folder', data: {
        'path': '/shared/$top/Deep',
        'entries': [
          {'subject': {'type': 'user', 'id': u2}, 'rights': ['read']}
        ],
      });
      try {
        final t = await a2.browse('/shared/$top');
        expect(t.permission, 'none');
        expect(t.traverseOnly, isTrue);
        expect(t.rights.isNone, isTrue);
        expect(t.media, isEmpty);
        expect(t.folders.map((f) => f.name), ['Deep']);
        final deep = await a2.browse('/shared/$top/Deep');
        expect(deep.traverseOnly, isFalse);
        expect(deep.rights.read, isTrue);
        expect(deep.rights.create, isFalse);
        final rootFolders = await a2.browse('/shared');
        expect(rootFolders.folders.firstWhere((f) => f.name == top).traverseOnly, isTrue);
        await expectLater(a2.mkdir('/shared/$top/Deep/x'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'forbidden')));
      } finally {
        await api.dio.put<dynamic>('/admin/shared-acl/folder', data: {'path': '/shared/$top/Deep', 'entries': []});
        await api.delete(['/shared/$top']);
      }

      await a1.logout();
      await a2.logout();
      await api.dio.delete<dynamic>('/admin/groups/$gid');
      await api.dio.delete<dynamic>('/admin/users/$u1');
      await api.dio.delete<dynamic>('/admin/users/$u2');
      expect(up.media, isNotNull);
    });

    test('albums: create, items, share, public link, remove, delete', () async {
      final n = 'qa${stamp % 1000000}x';
      final uid = ((await api.dio.post<dynamic>('/admin/users', data: {'username': n, 'password': 'album-password-123', 'displayName': 'QA Album'})).data as Map)['id'] as int;
      final a2 = ApiClient(serverUrl: url);
      a2.token = (await a2.login(n, 'album-password-123', 'album phone')).token;

      await api.mkdir('$qa/Alb');
      final up = await ChunkedUploader(api).upload(file: jpgFile, directory: '$qa/Alb', filename: 'alb.jpg');
      final mid = up.media!.id;
      final album = await api.createAlbum('QA Album $stamp', description: 'live test');
      expectKeys((await raw(api, '/albums/${album.id}') as Map)['album'] as Map, ['id', 'name', 'description', 'owner', 'coverId', 'itemCount', 'permission', 'shared'], 'Album');
      expect(album.isOwner, isTrue);
      expect(album.itemCount, 0);
      expect(await api.addToAlbum(album.id, [mid]), 1);
      final page = await api.album(album.id);
      expect(page.total, 1);
      expect(page.media.single.id, mid);
      expect(page.album.itemCount, 1);
      expect((await api.albums(scope: 'mine')).map((a) => a.id), contains(album.id));
      expect((await api.albums(scope: 'shared')).map((a) => a.id), isNot(contains(album.id)));
      expect((await api.mediaDetail(mid)).albums.map((a) => a.id), contains(album.id));

      final created2 = await api.createAlbum('QA Album2 $stamp', mediaIds: [mid]);
      expect(created2.itemCount, 1);
      await api.deleteAlbum(created2.id);

      final renamed = await api.updateAlbum(album.id, name: 'QA Renamed $stamp');
      expect(renamed.name, 'QA Renamed $stamp');

      // share with a user (view): album-only access, no path
      final sh = await api.createAlbumShare(album.id, 'read', username: n);
      expect(sh.permission, 'read');
      expect(sh.grantee!.username, n);
      expect((await api.albumShares(album.id)).map((e) => e.id), contains(sh.id));
      final shared = (await a2.albums(scope: 'shared')).firstWhere((a) => a.id == album.id);
      expect(shared.permission, 'read');
      expect(shared.isOwner, isFalse);
      final view = await a2.album(album.id);
      expect(view.media.single.hasPath, isFalse);
      expect(view.media.single.rights, Rights.readOnly);
      final det = await a2.mediaDetail(mid);
      expect(det.folderPath, isNull);
      await expectLater(a2.addToAlbum(album.id, [mid]), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'forbidden')));
      final up2 = await api.updateAlbumShare(album.id, sh.id, 'write');
      expect(up2.permission, 'write');
      await api.deleteAlbumShare(album.id, sh.id);
      expect((await a2.albums(scope: 'shared')).where((a) => a.id == album.id), isEmpty);

      // group share
      final grp = (await api.lookupGroups('')).first;
      final gsh = await api.createAlbumShare(album.id, 'read', groupId: grp.id);
      expect(gsh.granteeGroup!.id, grp.id);
      await api.deleteAlbumShare(album.id, gsh.id);

      // public album link
      final link = await api.createLink(null, albumId: album.id, allowDownload: true);
      expect(link.albumId, album.id);
      final anon = Dio(BaseOptions(baseUrl: '$url/api/v1'));
      final pub = (await anon.get<dynamic>('/public/${link.token}')).data as Map;
      expect(pub['isAlbum'], isTrue);
      expect((await api.links()).firstWhere((l) => l.id == link.id).albumId, album.id);
      await api.deleteLink(link.id);

      // zip download of the album
      final zipUrl = await api.prepareDownload(const [], albumId: album.id);
      final zip = await api.dio.get<List<int>>(zipUrl, options: Options(responseType: ResponseType.bytes));
      expect(zip.statusCode, 200);
      expect(zip.data!.take(2), [0x50, 0x4b]);

      expect(await api.removeFromAlbum(album.id, [mid]), 1);
      expect((await api.album(album.id)).total, 0);
      await api.deleteAlbum(album.id);
      await expectLater(api.album(album.id), throwsA(isA<ApiException>().having((e) => e.isNotFound, 'not found', isTrue)));

      await a2.logout();
      await api.dio.delete<dynamic>('/admin/users/$uid');
    });

    test('places: countries, cities, search by place, place in detail', () async {
      final raw0 = await raw(api, '/places') as Map;
      expect(raw0.containsKey('countries'), isTrue);
      final countries = await api.places();
      expect(countries, isA<List<PlaceCountry>>());
      for (final c in countries) {
        expect(c.countryCode, isNotEmpty);
        expect(c.count, greaterThan(0));
      }
      final counts = countries.map((c) => c.count).toList();
      expect(counts, [...counts]..sort((a, b) => b.compareTo(a)), reason: 'sorted by count desc');
      if (countries.isNotEmpty) {
        final c = countries.first;
        final res = await api.search(countryCode: c.countryCode, limit: 5);
        expect(res.total, c.count);
        if (c.cities.isNotEmpty) {
          final city = c.cities.first;
          final r2 = await api.search(countryCode: c.countryCode, city: city.city, limit: 5);
          expect(r2.total, city.count);
          final d = await api.mediaDetail(r2.media.first.id);
          expect(d.place, isNotNull);
          expect(d.place!.city, city.city);
          expect(d.place!.countryCode, c.countryCode);
        }
      }
      final pts = await api.mapPoints();
      if (pts.isNotEmpty) {
        final d = await api.mediaDetail(pts.first.id);
        expect(d.hasGps, isTrue);
      }
    });

    test('people: disabled behaviour or full flow', () async {
      final info = await api.info();
      if (!info.faces) {
        await expectLater(api.people(), throwsA(isA<ApiException>().having((e) => e.isNotFound, 'not found', isTrue)));
        await expectLater(api.mediaFaces(jpg.id), throwsA(isA<ApiException>().having((e) => e.code, 'code', anyOf('not_found', 'forbidden'))));
        expect((await api.mediaDetail(jpg.id)).faces, isEmpty);
        return;
      }
      final people = await api.people(includeHidden: true);
      expect(people, isA<List<Person>>());
      if (people.isNotEmpty) {
        final p = people.first;
        final pg = await api.person(p.id, limit: 5);
        expect(pg.person.id, p.id);
        final orig = p.name;
        final renamed = await api.updatePerson(p.id, name: 'QA Person $stamp');
        expect(renamed.name, 'QA Person $stamp');
        expect((await api.search(personId: p.id, limit: 3)).total, pg.total);
        await api.updatePerson(p.id, name: orig);
      }
    });

    test('sessions list and revoke', () async {
      final other = ApiClient(serverUrl: url);
      final lr = await other.login(adminUser, adminPass, 'Second device');
      other.token = lr.token;
      final raws = await raw(api, '/auth/sessions') as List;
      expectKeys(raws.first as Map, ['id', 'client', 'deviceName', 'ip', 'userAgent', 'createdAt', 'lastSeenAt', 'current'], 'session');
      final list = await api.sessions();
      expect(list.where((s) => s.current), hasLength(1));
      final cur = list.firstWhere((s) => s.current);
      expect(cur.deviceName, 'QA Phone');
      expect(cur.client, 'mobile');
      expect(cur.createdAt, isNotNull);
      expect(cur.lastSeenAt, isNotNull);
      expect(cur.ip, isNotEmpty);
      final second = list.firstWhere((s) => s.deviceName == 'Second device');
      expect(second.current, isFalse);
      await api.revokeSession(second.id);
      expect((await api.sessions()).where((s) => s.id == second.id), isEmpty);
      await expectLater(other.me(), throwsA(isA<ApiException>().having((e) => e.isUnauthorized, 'unauthorized', isTrue)));
    });

    test('TOTP: setup, enable, login with code and recovery code, disable', () async {
      final setup = await api.totpSetup(adminPass);
      final rawKeys = setup;
      expect(rawKeys.secret, matches(RegExp(r'^[A-Z2-7]+=*$')));
      expect(setup.otpauthUrl, startsWith('otpauth://totp/'));
      expect(setup.qrPng, startsWith('data:image/png;base64,'));
      totpSecret = setup.secret;
      expect(base64Decode(setup.qrPng.split(',').last).sublist(1, 4), [0x50, 0x4e, 0x47]);

      // wrong code is rejected
      await expectLater(api.totpEnable('000000'), throwsA(isA<ApiException>()));
      lastStep = currentStep();
      recovery = await api.totpEnable(totpCode(totpSecret, step: lastStep));
      expect(recovery, hasLength(10));
      expect(recovery.every((c) => RegExp(r'^[a-z0-9]{5}-[a-z0-9]{5}$').hasMatch(c)), isTrue, reason: '$recovery');
      expect((await api.me()).user.totpEnabled, isTrue);

      // login now asks for the second factor
      final r1 = await api.login(adminUser, adminPass, 'TOTP phone');
      expect(r1.mfaRequired, isTrue);
      expect(r1.mfaToken, isNotEmpty);
      expect(r1.token, isNull);
      expect(r1.user, isNull);
      await expectLater(api.loginTotp(r1.mfaToken!, '000000'), throwsA(isA<ApiException>().having((e) => e.status, 'status', 401)));
      final code = await freshCode(totpSecret, lastStep);
      lastStep = currentStep();
      final r2 = await api.loginTotp(r1.mfaToken!, code);
      expect(r2.token, isNotEmpty);
      expect(r2.user!.totpEnabled, isTrue);
      final c2 = ApiClient(serverUrl: url, token: r2.token);
      expect((await c2.me()).user.username, adminUser);

      // recovery code login
      final r3 = await api.login(adminUser, adminPass, 'Recovery phone');
      final r4 = await api.loginTotp(r3.mfaToken!, recovery.first);
      expect(r4.token, isNotEmpty);

      // regenerate recovery codes, then disable
      final c = await freshCode(totpSecret, lastStep);
      lastStep = currentStep();
      final codes2 = await api.regenerateRecoveryCodes(adminPass, c);
      expect(codes2, hasLength(10));
      final c3 = await freshCode(totpSecret, lastStep);
      lastStep = currentStep();
      await api.totpDisable(adminPass, c3);
      expect((await api.me()).user.totpEnabled, isFalse);
      final r5 = await api.login(adminUser, adminPass, 'After disable');
      expect(r5.token, isNotEmpty);
      await ApiClient(serverUrl: url, token: r5.token).logout();
    });

    test('full access: dormant without 2FA, /users, library scope, privacy, PATCH rules', () async {
      // The bootstrap admin carries the flag, but it is dormant until 2FA is enabled.
      final me0 = (await api.me()).user;
      expect(me0.fullAccess, isTrue);
      expect(me0.fullAccessActive, isFalse);
      expect(me0.fullAccessDormant, isTrue);
      final rawMe = (await raw(api, '/auth/me') as Map)['user'] as Map;
      expectKeys(rawMe, ['fullAccess', 'fullAccessActive'], 'User');
      await expectLater(api.browse('/users'), throwsA(isA<ApiException>().having((e) => e.status, 'status', 404)));
      await expectLater(api.timelineBuckets(scope: 'library'), throwsA(isA<ApiException>().having((e) => e.status, 'status', 403)));
      expect((await api.browse('/')).folders.map((f) => f.path), isNot(contains('/users')));

      // A second user with one file in their personal space.
      final uname = 'fa${stamp % 1000000}';
      final created = await api.dio.post<dynamic>('/admin/users',
          data: {'username': uname, 'password': 'fa-password-123', 'displayName': 'FA User', 'isAdmin': false});
      final uid = (created.data as Map)['id'] as int;
      expectKeys(created.data as Map, ['fullAccess', 'fullAccessActive'], 'User');
      expect((created.data as Map)['fullAccess'], isFalse);
      final api2 = ApiClient(serverUrl: url);
      final l2 = await api2.login(uname, 'fa-password-123', 'FA phone');
      final c2 = ApiClient(serverUrl: url, token: l2.token);
      final fname = 'fa$stamp.jpg';
      // Distinct bytes so the file is not deduplicated against the library.
      final fa = await writeTemp(fname, [...await jpgFile.readAsBytes(), ...utf8.encode('fa$stamp')]);
      final up = await ChunkedUploader(c2).upload(file: fa, directory: '/personal', filename: fname);
      final fid = up.media!.id;

      // Privacy list is open to every authenticated user; the admin is dormant for now.
      final pv = await c2.privacy();
      expect(pv.map((u) => u.username), contains(adminUser));
      expect(pv.firstWhere((u) => u.username == adminUser).active, isFalse);
      await expectLater(ApiClient(serverUrl: url).privacy(), throwsA(isA<ApiException>().having((e) => e.isUnauthorized, 'unauth', isTrue)));
      expectKeys(((await raw(c2, '/meta/privacy')) as Map)['fullAccessUsers'][0] as Map, ['id', 'username', 'displayName', 'active'], 'privacy entry');

      // Enable 2FA: the flag becomes effective.
      final setup = await api.totpSetup(adminPass);
      lastStep = currentStep();
      await api.totpEnable(totpCode(setup.secret, step: lastStep));
      final me1 = (await api.me()).user;
      expect(me1.fullAccessActive, isTrue);
      expect(me1.fullAccessDormant, isFalse);
      expect((await api.privacy()).firstWhere((u) => u.username == adminUser).active, isTrue);

      final root = await api.browse('/');
      expect(root.folders.map((f) => f.path), contains('/users'));
      expect(root.folders.firstWhere((f) => f.path == '/users').rights.create, isFalse);
      final users = await api.browse('/users');
      expect(users.folders.map((f) => f.path), containsAll(['/users/$uname', '/users/$adminUser']));
      expect(users.folders.firstWhere((f) => f.path == '/users/$uname').name, 'FA User');
      expect(users.media, isEmpty);
      final space = await api.browse('/users/$uname');
      expect(space.rights, Rights.all);
      expect(space.breadcrumbs.map((b) => b.path), ['/users', '/users/$uname']);
      final foreign = space.media.firstWhere((m) => m.id == fid);
      expect(foreign.path, '/users/$uname/$fname');
      expect(foreign.rights, Rights.all);

      // Media-id access to someone else's file, and its virtual path in the detail.
      final d = await api.mediaDetail(fid);
      expect(d.media.path, '/users/$uname/$fname');
      expect(d.folderPath, '/users/$uname');
      final thumb = await api.dio.get<List<int>>(api.thumbUrl(fid, foreign.thumbVersion, size: 'md'), options: Options(responseType: ResponseType.bytes));
      expect(thumb.statusCode, 200);
      final orig = await api.dio.get<List<int>>(api.originalUrl(fid), options: Options(responseType: ResponseType.bytes));
      expect(orig.data!.length, await fa.length());
      // The own space stays /personal.
      expect((await api.browse('/personal')).path, '/personal');

      // File operations below /users: mkdir, copy in, rename, move, delete and restore from trash.
      final sub = '/users/$uname/Made$stamp';
      await api.mkdir(sub);
      final copied = await api.copy(['/users/$uname/$fname'], sub);
      expect(copied.single['newPath'], '$sub/$fname');
      final moved = await api.move(['$sub/$fname'], '/users/$uname', conflict: 'rename');
      expect(moved.single['newPath'], isNotNull);
      await api.delete([sub, moved.single['newPath'] as String]);
      final tr = await api.trash();
      expect(tr.any((t) => t.originalPath.startsWith('/users/$uname/')), isTrue);
      // The owner sees the same items in their own trash.
      expect((await c2.trash()).any((t) => t.originalPath.startsWith('/personal/')), isTrue);
      await api.purgeTrash(tr.where((t) => t.originalPath.startsWith('/users/$uname/')).map((t) => t.id).toList());

      // Whole-library scope for every listing, 403 for a plain user.
      final all = (await api.timelineBuckets(scope: 'all')).fold<int>(0, (a, b) => a + b.count);
      final lib = (await api.timelineBuckets(scope: 'library')).fold<int>(0, (a, b) => a + b.count);
      expect(lib, greaterThan(all));
      expect((await api.search(q: fname, scope: 'library')).media.map((m) => m.id), contains(fid));
      expect((await api.search(q: fname, scope: 'all')).media.map((m) => m.id), isNot(contains(fid)));
      expect((await api.timelineMonth(foreign.takenAt!.toUtc().toIso8601String().substring(0, 7), scope: 'library')).map((m) => m.id), contains(fid));
      await api.mapPoints(scope: 'library');
      await api.places(scope: 'library');
      for (final f in <Future<Object?>>[
        c2.timelineBuckets(scope: 'library'),
        c2.search(q: 'x', scope: 'library'),
        c2.mapPoints(scope: 'library'),
        c2.places(scope: 'library'),
      ]) {
        await expectLater(f, throwsA(isA<ApiException>().having((e) => e.status, 'status', 403)));
      }
      await expectLater(c2.browse('/users'), throwsA(isA<ApiException>().having((e) => e.status, 'status', 404)));
      await expectLater(c2.mediaDetail(jpg.id), throwsA(isA<ApiException>())); // admin's file stays private
      final info = await api.info();
      if (info.faces) {
        await api.people(scope: 'library');
        await expectLater(c2.people(scope: 'library'), throwsA(isA<ApiException>().having((e) => e.status, 'status', 403)));
      }

      // PATCH rules: only effective full access may change the flag; the last one stays.
      Future<Response<dynamic>> patch(ApiClient c, int id, bool v) =>
          c.dio.patch<dynamic>('/admin/users/$id', data: {'fullAccess': v}, options: Options(validateStatus: (_) => true));
      final granted = await patch(api, uid, true);
      expect(granted.statusCode, 200);
      expect((granted.data as Map)['fullAccess'], isTrue);
      expect((granted.data as Map)['fullAccessActive'], isFalse); // no 2FA for that user
      expect((await c2.me()).user.fullAccessDormant, isTrue);
      final revoked = await patch(api, uid, false);
      expect((revoked.data as Map)['fullAccess'], isFalse);
      final me = (await api.me()).user;
      expect((await patch(api, me.id, false)).statusCode, 409);
      // A non-admin cannot even reach the endpoint.
      expect((await patch(c2, me.id, false)).statusCode, 403);

      // Cleanup: remove the test user's file/trash, the user and 2FA again.
      await api.delete(['/users/$uname/$fname']);
      await api.purgeTrash((await api.trash()).where((t) => t.originalPath.contains('/$uname/')).map((t) => t.id).toList());
      await api.dio.delete<dynamic>('/admin/users/$uid', queryParameters: {'deleteFiles': 'true'});
      await api.purgeTrash([]);
      final code = await freshCode(setup.secret, lastStep);
      lastStep = currentStep();
      await api.totpDisable(adminPass, code);
      expect((await api.me()).user.fullAccessActive, isFalse);
    });

    test('change password round trip', () async {
      await api.changePassword(adminPass, 'admin-password-456');
      await expectLater(ApiClient(serverUrl: url).login(adminUser, adminPass, 'x'), throwsA(isA<ApiException>()));
      final r = await ApiClient(serverUrl: url).login(adminUser, 'admin-password-456', 'x');
      final c = ApiClient(serverUrl: url, token: r.token);
      await c.changePassword('admin-password-456', adminPass);
      api = c;
    });

    test('cleanup, 401 callback and logout', () async {
      await api.delete([qa]);
      expect((await api.browse('/personal')).folders.where((f) => f.path == qa), isEmpty);
      await api.purgeTrash([]);
      expect(await api.trash(), isEmpty);

      var called = 0;
      final r = await ApiClient(serverUrl: url).login(adminUser, adminPass, 'Logout phone');
      final c = ApiClient(serverUrl: url, token: r.token, onUnauthorized: () => called++);
      expect((await c.me()).user.username, adminUser);
      await c.logout();
      await expectLater(c.me(), throwsA(isA<ApiException>().having((e) => e.isUnauthorized, 'unauthorized', isTrue)));
      expect(called, 1);
    });
  });
}
