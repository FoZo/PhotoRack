// Live vault + sessions + mixed-selection suite.
//   PHOTORACK_LIVE_URL=http://localhost:18100 flutter test test_live/live_vault_test.dart
// Optional: PHOTORACK_LIVE_DATA=<server data dir> enables the "plaintext found" case.
@Timeout(Duration(minutes: 10))
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/api/upload.dart';
import 'package:photorack/vault/vault_logic.dart';

final String? liveUrl = Platform.environment['PHOTORACK_LIVE_URL'];
final String adminUser = Platform.environment['PHOTORACK_LIVE_ADMIN'] ?? 'admin';
final String adminPass = Platform.environment['PHOTORACK_LIVE_ADMIN_PASSWORD'] ?? 'admin-password-123';
final String? dataDir = Platform.environment['PHOTORACK_LIVE_DATA'];

const vaultPw = 'correct horse battery 1';
const vaultPw2 = 'another long password 22';

/// The server rate limits secret checks per vault (burst 5, then 1 per 5 s); the suite waits instead of failing.
Future<T> _patient<T>(Future<T> Function() f) async {
  for (var i = 0; i < 40; i++) {
    try {
      return await f();
    } on ApiException catch (e) {
      if (e.code != 'too_many_requests' && e.status != 429) rethrow;
      await Future<void>.delayed(Duration(seconds: (e.retryAfter ?? 5).clamp(1, 30)));
    }
  }
  throw StateError('still rate limited');
}

class LiveClient extends ApiClient {
  LiveClient({required super.serverUrl, super.token, super.onVaultLocked});
  @override
  Future<Vault> unlockVault(int id, {String? password, String? recoveryKey, String? deviceId, String? deviceKey, String? pin}) =>
      _patient(() => super.unlockVault(id, password: password, recoveryKey: recoveryKey, deviceId: deviceId, deviceKey: deviceKey, pin: pin));
  @override
  Future<void> changeVaultPassword(int id, String newPassword, {String? currentPassword, String? recoveryKey}) =>
      _patient(() => super.changeVaultPassword(id, newPassword, currentPassword: currentPassword, recoveryKey: recoveryKey));
  @override
  Future<void> revokeVaultDevice(int id, String deviceId, {String? password}) => _patient(() => super.revokeVaultDevice(id, deviceId, password: password));
  @override
  Future<VaultDeviceKey> enrollVaultDevice(int id, String name, String password, {String? pin}) => _patient(() => super.enrollVaultDevice(id, name, password, pin: pin));
  @override
  Future<String> rotateVaultRecoveryKey(int id, String password) => _patient(() => super.rotateVaultRecoveryKey(id, password));
  @override
  Future<Vault> decryptVault(int id, String password) => _patient(() => super.decryptVault(id, password));
  @override
  Future<void> deleteVault(int id, String password) => _patient(() => super.deleteVault(id, password));
}

/// Distinct tiny PNGs (1x1 with a different pixel value each).
Uint8List png(int n) {
  final b = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');
  // Changing the file tail (after IEND) keeps it decodable but unique.
  return Uint8List.fromList([...b, ...List.filled(8 + n, n & 0xff)]);
}

void main() {
  final skip = liveUrl == null ? 'set PHOTORACK_LIVE_URL to run the live suite' : null;
  late String url;
  late ApiClient api;
  late ApiClient api2; // second session of the same user
  late Directory tmp;
  final stamp = DateTime.now().millisecondsSinceEpoch;
  late String vpath; // /personal/QV<stamp>
  late int vid;
  late Vault vault;
  var recovery = '';
  var deviceId = '';
  var deviceKey = '';
  late Media item;

  Future<File> tmpFile(String name, List<int> bytes) async => File('${tmp.path}/$name')..writeAsBytesSync(bytes);

  Future<Media?> upload(ApiClient c, String dir, String name, int n) async {
    final f = await tmpFile(name, png(n));
    final out = await ChunkedUploader(c).upload(file: f, directory: dir, filename: name, conflict: 'rename');
    return out.media;
  }

  Future<void> waitJob(int id) async {
    for (var i = 0; i < 120; i++) {
      final v = (await api.vaults()).where((x) => x.id == id).firstOrNull;
      if (v == null || v.job == null) return;
      if (v.job!.failed) fail('job failed: ${v.job!.error}');
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    fail('job timeout');
  }

  setUpAll(() async {
    if (skip != null) return;
    url = liveUrl!;
    tmp = await Directory.systemTemp.createTemp('photorack_vault_');
    final r = await LiveClient(serverUrl: url).login(adminUser, adminPass, 'QA vault phone');
    api = LiveClient(serverUrl: url, token: r.token);
    final r2 = await LiveClient(serverUrl: url).login(adminUser, adminPass, 'QA second phone');
    api2 = LiveClient(serverUrl: url, token: r2.token);
    vpath = '/personal/QV$stamp';
  });

  tearDownAll(() async {
    if (skip != null) return;
    try {
      await tmp.delete(recursive: true);
    } catch (_) {}
  });

  group('vault lifecycle', skip: skip, () {
    test('create: password rules, existing content is encrypted, recovery key returned once', () async {
      await api.mkdir(vpath);
      final pre = await upload(api, vpath, 'pre.png', 1);
      expect(pre, isNotNull);
      await expectLater(api.createVault(vpath, 'short'), throwsA(isA<ApiException>().having((e) => e.status, 'status', 400)));
      final c = await api.createVault(vpath, vaultPw, autoLockMinutes: 5);
      vault = c.vault;
      vid = vault.id;
      recovery = c.recoveryKey;
      expect(recovery, matches(RegExp(r'^[A-Z2-7]{4,8}(-[A-Z2-7]{4,8}){3,}$')));
      expect(vault.path, vpath);
      expect(vault.autoLockMinutes, 5);
      await waitJob(vid);
      final list = await api.vaults();
      expect(list.where((v) => v.id == vid), isNotEmpty);
      expect(list.firstWhere((v) => v.id == vid).devices, isEmpty);
    });

    test('folder listing marks the vault root; normal browse of the vault is redirected or locked', () async {
      await api.lockVault(vid);
      final r = await api.browse('/personal');
      final f = r.folders.firstWhere((f) => f.path == vpath);
      expect(f.isVault, isTrue);
      expect(f.vault!.id, vid);
      expect(f.vault!.locked, isTrue);
      await expectLater(api.browse(vpath), throwsA(isA<ApiException>().having((e) => e.isVaultLocked, 'locked', isTrue)));
    });

    test('423 while locked fires the app callback; wrong password is vault_bad_secret', () async {
      final seen = <String>[];
      final c = LiveClient(serverUrl: url, token: api.token, onVaultLocked: seen.add);
      await expectLater(c.vaultBrowse(vid, '/'), throwsA(isA<ApiException>().having((e) => e.isVaultLocked, 'locked', isTrue)));
      expect(seen.single, contains('/vaults/$vid/browse'));
      expect(vaultIdFromPath(seen.single), vid);
      await expectLater(api.unlockVault(vid, password: 'nope nope nope nope'), throwsA(isA<ApiException>().having((e) => e.isBadSecret, 'bad secret', isTrue)));
    });

    test('unlock with password; browse shows the encrypted pre-existing item with a string id', () async {
      final v = await api.unlockVault(vid, password: vaultPw);
      expect(v.locked, isFalse);
      final b = await api.vaultBrowse(vid, '/');
      expect(b.media, hasLength(1));
      item = b.media.single;
      expect(item.isVault, isTrue);
      expect(item.itemId, isNotEmpty);
      expect(item.name, 'pre.png');
      expect(item.path, isNot(contains('.pfv')));
      final d = await api.vaultItemDetail(item);
      expect(d.media.name, 'pre.png');
    });

    test('thumb is no-store, original returns the exact plaintext and supports Range', () async {
      final t = await api.dio.get<List<int>>(api.thumbUrlFor(item), options: Options(responseType: ResponseType.bytes));
      expect(t.headers.value('cache-control'), contains('no-store'));
      expect(t.data, isNotEmpty);
      final o = await api.dio.get<List<int>>(api.originalUrlFor(item), options: Options(responseType: ResponseType.bytes));
      expect(o.data, png(1));
      expect(o.headers.value('cache-control'), contains('no-store'));
      final rng = await api.dio.get<List<int>>(api.originalUrlFor(item),
          options: Options(responseType: ResponseType.bytes, headers: {'Range': 'bytes=0-7'}, validateStatus: (s) => s == 206));
      expect(rng.data, png(1).sublist(0, 8));
    });

    test('upload into a subfolder of the vault via the chunked uploader returns a vault item', () async {
      await api.vaultMkdir(vid, '/Trip');
      final m = await upload(api, '$vpath/Trip', 'up.png', 2);
      expect(m, isNotNull);
      expect(m!.isVault, isTrue);
      expect(m.vaultId, vid);
      final b = await api.vaultBrowse(vid, '/Trip');
      expect(b.media.map((e) => e.name), contains('up.png'));
      final root = await api.vaultBrowse(vid, '/');
      expect(root.folders.map((f) => f.name), contains('Trip'));
      expect(root.folders.firstWhere((f) => f.name == 'Trip').itemCount, 1);
    });

    test('vault fs: mkdir, rename, move, delete (permanent)', () async {
      await api.vaultMkdir(vid, '/Other');
      final np = await api.vaultRename(vid, '/Other', 'Renamed');
      expect(np, '/Renamed');
      final up = (await api.vaultBrowse(vid, '/Trip')).media.firstWhere((e) => e.name == 'up.png');
      final res = await api.vaultMove(vid, [up.path], '/Renamed');
      expect(res.where((r) => r['error'] != null), isEmpty);
      expect((await api.vaultBrowse(vid, '/Renamed')).media.map((e) => e.name), contains('up.png'));
      // mixed folder + item delete
      final moved = (await api.vaultBrowse(vid, '/Renamed')).media.first;
      await api.vaultDelete(vid, ['/Trip', moved.path]);
      final root = await api.vaultBrowse(vid, '/');
      expect(root.folders.map((f) => f.name), isNot(contains('Trip')));
      expect((await api.vaultBrowse(vid, '/Renamed')).media, isEmpty);
    });

    test('vault fs: mixed copy (documented gap if unsupported)', () async {
      await api.vaultMkdir(vid, '/CopyDst');
      await api.vaultMkdir(vid, '/CopySrc');
      try {
        final res = await api.vaultCopy(vid, ['/CopySrc'], '/CopyDst');
        expect(res.where((r) => r['error'] != null), isEmpty);
        expect((await api.vaultBrowse(vid, '/CopyDst')).folders.map((f) => f.name), contains('CopySrc'));
      } on ApiException catch (e) {
        // Contract gap: docs/API.md lists mkdir|rename|move|delete only.
        printOnFailure('vault fs/copy not supported: ${e.code} ${e.status}');
        expect(e.status, anyOf(404, 405, 400));
      }
    });

    test('import from the library (move) and export out (copy)', () async {
      await api.mkdir('$vpath-lib');
      await upload(api, '$vpath-lib', 'imp1.png', 3);
      await upload(api, '$vpath-lib', 'imp2.png', 4);
      final res = await api.vaultImport(vid, ['$vpath-lib/imp1.png', '$vpath-lib/imp2.png'], mode: 'move');
      expect(res, hasLength(2));
      expect(res.where((r) => r['error'] != null), isEmpty);
      expect((await api.browse('$vpath-lib')).media, isEmpty);
      final names = (await api.vaultBrowse(vid, '/')).media.map((m) => m.name).toList();
      expect(names, containsAll(['imp1.png', 'imp2.png']));
      await api.mkdir('$vpath-out');
      final imp1 = (await api.vaultBrowse(vid, '/')).media.firstWhere((m) => m.name == 'imp1.png');
      final ex = await api.vaultExport(vid, [imp1.itemId!], '$vpath-out', mode: 'copy');
      expect(ex.where((r) => r['error'] != null), isEmpty);
      final out = await api.browse('$vpath-out');
      expect(out.media.map((m) => m.name), contains('imp1.png'));
      final bytes = await api.dio.get<List<int>>(api.originalUrlFor(out.media.first), options: Options(responseType: ResponseType.bytes));
      expect(bytes.data, png(3));
      expect((await api.vaultBrowse(vid, '/')).media.map((m) => m.name), contains('imp1.png')); // copy keeps it
    });

    test('devices: enroll, unlock with device key, revoke makes the key useless', () async {
      final k = await api.enrollVaultDevice(vid, 'QA Pixel', vaultPw);
      deviceId = k.deviceId;
      deviceKey = k.deviceKey;
      expect(deviceId, isNotEmpty);
      expect(deviceKey, isNotEmpty);
      var v = (await api.vaults()).firstWhere((x) => x.id == vid);
      expect(v.devices.map((d) => d.id), contains(deviceId));
      expect(v.devices.firstWhere((d) => d.id == deviceId).name, 'QA Pixel');
      await api.lockVault(vid);
      final u = await api.unlockVault(vid, deviceId: deviceId, deviceKey: deviceKey);
      expect(u.locked, isFalse);
      await api.lockVault(vid);
      await api.unlockVault(vid, password: vaultPw);
      await api.revokeVaultDevice(vid, deviceId);
      v = (await api.vaults()).firstWhere((x) => x.id == vid);
      expect(v.devices, isEmpty);
      await api.lockVault(vid);
      await expectLater(api.unlockVault(vid, deviceId: deviceId, deviceKey: deviceKey), throwsA(isA<ApiException>()));
    });

    test('devices: revoking while locked needs the password (423 without)', () async {
      await api.unlockVault(vid, password: vaultPw);
      final k = await api.enrollVaultDevice(vid, 'QA Locked', vaultPw);
      await api.lockVault(vid);
      await expectLater(api.revokeVaultDevice(vid, k.deviceId), throwsA(isA<ApiException>().having((e) => e.isVaultLocked, 'locked', isTrue)));
      await expectLater(api.revokeVaultDevice(vid, k.deviceId, password: 'wrong wrong wrong'), throwsA(isA<ApiException>()));
      await api.revokeVaultDevice(vid, k.deviceId, password: vaultPw);
      await api.unlockVault(vid, password: vaultPw);
      expect((await api.vaults()).firstWhere((x) => x.id == vid).devices, isEmpty);
    });

    test('auto-lock minutes, settings patch', () async {
      await api.unlockVault(vid, password: vaultPw);
      final v = await api.updateVault(vid, autoLockMinutes: 15);
      expect(v.autoLockMinutes, 15);
      expect((await api.vaults()).firstWhere((x) => x.id == vid).autoLockMinutes, 15);
    });

    test('recovery key unlock, change password (current and via recovery key), rotate recovery key', () async {
      await api.lockVault(vid);
      expect((await api.unlockVault(vid, recoveryKey: recovery)).locked, isFalse);
      await api.changeVaultPassword(vid, vaultPw2, currentPassword: vaultPw);
      await api.lockVault(vid);
      await expectLater(api.unlockVault(vid, password: vaultPw), throwsA(isA<ApiException>().having((e) => e.isBadSecret, 'bad', isTrue)));
      await api.unlockVault(vid, password: vaultPw2);
      await api.changeVaultPassword(vid, vaultPw, recoveryKey: recovery);
      final newKey = await api.rotateVaultRecoveryKey(vid, vaultPw);
      expect(newKey, isNot(recovery));
      await api.lockVault(vid);
      await expectLater(api.unlockVault(vid, recoveryKey: recovery), throwsA(isA<ApiException>().having((e) => e.isBadSecret, 'bad', isTrue)));
      await api.unlockVault(vid, recoveryKey: newKey);
      recovery = newKey;
    });

    test('unlock is bound to the session: another session of the same user still sees 423', () async {
      await api.unlockVault(vid, password: vaultPw);
      await expectLater(api2.vaultBrowse(vid, '/'), throwsA(isA<ApiException>().having((e) => e.isVaultLocked, 'locked', isTrue)));
      await api.lockVault(vid);
    });

    test('plaintext dropped into the vault directory is reported and can be encrypted', () async {
      if (dataDir == null) {
        printOnFailure('PHOTORACK_LIVE_DATA not set: plaintext-found case skipped');
        return;
      }
      await api.unlockVault(vid, password: vaultPw);
      final dir = Directory('$dataDir/users/$adminUser/${vpath.split('/').last}');
      expect(dir.existsSync(), isTrue);
      File('${dir.path}/dropped.png').writeAsBytesSync(png(9));
      Vault v = vault;
      for (var i = 0; i < 60; i++) {
        v = (await api.vaults()).firstWhere((x) => x.id == vid);
        if (v.plaintextFound > 0) break;
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      expect(v.plaintextFound, greaterThan(0));
      await api.encryptPlaintext(vid);
      await waitJob(vid);
      expect((await api.vaultBrowse(vid, '/')).media.map((m) => m.name), contains('dropped.png'));
      expect((await api.vaults()).firstWhere((x) => x.id == vid).plaintextFound, 0);
    });

    test('non-owner: no vaults listed, vault endpoints are 404', () async {
      final a = api.dio;
      final uname = 'qav$stamp'.substring(0, 12);
      await a.post<dynamic>('/admin/users', data: {'username': uname, 'password': 'user-password-123', 'isAdmin': false});
      final r = await LiveClient(serverUrl: url).login(uname, 'user-password-123', 'QA other');
      final other = LiveClient(serverUrl: url, token: r.token);
      expect(await other.vaults(), isEmpty);
      await expectLater(other.unlockVault(vid, password: vaultPw), throwsA(isA<ApiException>().having((e) => e.isNotFound, 'notFound', isTrue)));
      await expectLater(other.vaultBrowse(vid, '/'), throwsA(isA<ApiException>().having((e) => e.isNotFound, 'notFound', isTrue)));
      await a.delete<dynamic>('/admin/users/${(r.user!.id)}');
    });

    test('backup guard: a backup folder inside a vault is detected', () async {
      final vaults = await api.vaults();
      expect(isInsideVault('$vpath/Pixel', vaults), isTrue);
      expect(isInsideVault('/personal/Backup', vaults), isFalse);
    });

    test('decrypt back to a normal folder (job), content readable via the normal API', () async {
      await api.unlockVault(vid, password: vaultPw);
      await expectLater(api.decryptVault(vid, 'wrong password here'), throwsA(isA<ApiException>()));
      await api.decryptVault(vid, vaultPw);
      await waitJob(vid);
      expect((await api.vaults()).where((v) => v.id == vid), isEmpty);
      final r = await api.browse(vpath);
      expect(r.media.map((m) => m.name), contains('pre.png'));
      expect((await api.browse('/personal')).folders.firstWhere((f) => f.path == vpath).isVault, isFalse);
    });

    test('delete permanently needs the password and removes everything', () async {
      await upload(api, vpath, 'again.png', 5);
      final c = await api.createVault(vpath, vaultPw);
      await waitJob(c.vault.id);
      await api.unlockVault(c.vault.id, password: vaultPw);
      await expectLater(api.deleteVault(c.vault.id, 'wrong password here'), throwsA(isA<ApiException>()));
      await api.deleteVault(c.vault.id, vaultPw);
      expect((await api.vaults()).where((v) => v.id == c.vault.id), isEmpty);
      await expectLater(api.browse(vpath), throwsA(isA<ApiException>().having((e) => e.isNotFound, 'notFound', isTrue)));
    });
  });

  group('sessions', skip: skip, () {
    test('session list carries userAgent/client/deviceName, current first; revoke-others signs out the rest', () async {
      final raw = (await api.dio.get<dynamic>('/auth/sessions')).data as List;
      expect(raw.first['current'], isTrue);
      expect((raw.first as Map).containsKey('userAgent'), isTrue);
      final list = await api.sessions();
      expect(list.firstWhere((s) => s.current).client, 'mobile');
      expect(list.where((s) => !s.current), isNotEmpty);
      expect(list.any((s) => s.deviceName == 'QA second phone'), isTrue);
      final n = await api.revokeOtherSessions();
      expect(n, greaterThanOrEqualTo(1));
      await expectLater(api2.me(), throwsA(isA<ApiException>().having((e) => e.isUnauthorized, 'unauth', isTrue)));
      expect((await api.me()).user.username, adminUser);
      expect((await api.sessions()).where((s) => !s.current), isEmpty);
      expect(await api.revokeOtherSessions(), 0);
    });

    test('logout locks vaults of that session (new session sees 423)', () async {
      final a = LiveClient(serverUrl: url, token: (await LiveClient(serverUrl: url).login(adminUser, adminPass, 'QA tmp')).token);
      await api.mkdir(vpath);
      await upload(api, vpath, 'lg.png', 6);
      final c = await api.createVault(vpath, vaultPw);
      await waitJob(c.vault.id);
      await a.unlockVault(c.vault.id, password: vaultPw);
      expect((await a.vaultBrowse(c.vault.id, '/')).media, isNotEmpty);
      await a.logout();
      final b = LiveClient(serverUrl: url, token: (await LiveClient(serverUrl: url).login(adminUser, adminPass, 'QA tmp2')).token);
      await expectLater(b.vaultBrowse(c.vault.id, '/'), throwsA(isA<ApiException>().having((e) => e.isVaultLocked, 'locked', isTrue)));
      await b.unlockVault(c.vault.id, password: vaultPw);
      await b.deleteVault(c.vault.id, vaultPw);
      await b.logout();
    });
  });

  group('mixed folder + photo selection (normal library)', skip: skip, () {
    late String base;
    setUpAll(() async {
      if (skip != null) return;
      base = '/personal/QM$stamp';
      await api.mkdir(base);
      await api.mkdir('$base/F1');
      await api.mkdir('$base/F2');
      await api.mkdir('$base/dst');
      await api.mkdir('$base/dst2');
      await upload(api, '$base/F1', 'a.png', 10);
      await upload(api, '$base/F2', 'b.png', 11);
      for (var i = 0; i < 3; i++) {
        await upload(api, base, 'p$i.png', 20 + i);
      }
    });

    test('copy 2 folders + 3 photos, then move them, then delete and restore from trash', () async {
      final sel = ['$base/F1', '$base/F2', '$base/p0.png', '$base/p1.png', '$base/p2.png'];
      final cp = await api.copy(sel, '$base/dst');
      expect(cp.where((r) => r['error'] != null), isEmpty);
      var d = await api.browse('$base/dst');
      expect(d.folders.map((f) => f.name), containsAll(['F1', 'F2']));
      expect(d.media.map((m) => m.name), containsAll(['p0.png', 'p1.png', 'p2.png']));
      // originals still there after copy
      expect((await api.browse(base)).media, hasLength(3));

      final dsel = ['$base/dst/F1', '$base/dst/F2', ...d.media.map((m) => m.path)];
      final mv = await api.move(dsel, '$base/dst2');
      expect(mv.where((r) => r['error'] != null), isEmpty);
      d = await api.browse('$base/dst');
      expect(d.folders, isEmpty);
      expect(d.media, isEmpty);
      final d2 = await api.browse('$base/dst2');
      expect(d2.folders, hasLength(2));
      expect(d2.media, hasLength(3));

      final trashed = await api.delete([...d2.folders.map((f) => f.path), ...d2.media.map((m) => m.path)]);
      expect(trashed, greaterThanOrEqualTo(2));
      expect((await api.browse('$base/dst2')).folders, isEmpty);
      final tr = await api.trash();
      expect(tr, isNotEmpty);
      final restored = await api.restoreTrash(tr.map((t) => t.id).toList());
      expect(restored, greaterThanOrEqualTo(2));
      final back = await api.browse('$base/dst2');
      expect(back.folders.length + back.media.length, 5);
    });

    test('rename a single folder and cleanup', () async {
      final np = await api.rename('$base/F1', 'F1x');
      expect(np, '$base/F1x');
      await api.delete([base, '$vpath-lib', '$vpath-out']);
      await api.purgeTrash([]);
    });
  });
}
