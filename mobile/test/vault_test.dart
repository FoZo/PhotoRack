import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/features/settings/session_names.dart';
import 'package:photorack/l10n/app_localizations_en.dart';
import 'package:photorack/ui/actions.dart';
import 'package:photorack/ui/common.dart';
import 'package:photorack/vault/vault_logic.dart';

class FakeStore implements BiometricKeyStore {
  final Map<String, DeviceCreds> data = {};
  BiometricReadFailure? failNextRead;
  bool failWrite = false;
  BiometricAvailability avail = BiometricAvailability.available;
  int reads = 0;

  @override
  Future<BiometricAvailability> availability() async => avail;
  @override
  Future<void> write(String slot, DeviceCreds creds) async {
    if (failWrite) throw StateError('write failed');
    data[slot] = creds;
  }

  @override
  Future<DeviceCreds?> read(String slot) async {
    reads++;
    final f = failNextRead;
    if (f != null) {
      failNextRead = null;
      throw BiometricReadException(f);
    }
    return data[slot];
  }

  @override
  Future<void> delete(String slot) async => data.remove(slot);
}

class FakeFlags implements BiometricFlags {
  final Map<String, String> m = {};
  @override
  String? deviceId(String slot) => m[slot];
  @override
  Future<void> setDeviceId(String slot, String? id) async => id == null ? m.remove(slot) : m[slot] = id;
}

/// Server fake for the device endpoints.
class FakeVaultServer implements HttpClientAdapter {
  final Set<String> devices = {};
  final List<String> log = [];
  int unlockStatus = 200;
  String nextDeviceId = 'd_1';
  bool locked = false;
  final List<Map<String, dynamic>> pages = [];
  final List<Map> loginBodies = [];
  bool captcha = false;

  ResponseBody _json(Object body, [int status = 200]) =>
      ResponseBody.fromString(jsonEncode(body), status, headers: {Headers.contentTypeHeader: ['application/json']});

  Map<String, dynamic> _vault() => {'id': 3, 'path': '/personal/P', 'name': 'P', 'locked': false, 'autoLockMinutes': 5};

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    log.add('${o.method} ${o.path}');
    if (o.method == 'POST' && o.path == '/vaults/3/devices') {
      if ((o.data as Map)['password'] != 'pw') return _json({'error': {'code': 'vault_bad_secret', 'message': 'bad'}}, 400);
      devices.add(nextDeviceId);
      return _json({'deviceId': nextDeviceId, 'deviceKey': 'S0VZ'});
    }
    if (o.method == 'DELETE' && o.path.startsWith('/vaults/3/devices/')) {
      final pw = o.data is Map ? (o.data as Map)['password'] : null;
      if (locked && pw != 'pw') return _json({'error': {'code': 'vault_locked', 'message': 'locked'}}, 423);
      devices.remove(o.path.split('/').last);
      return ResponseBody.fromString('', 204);
    }
    if (o.method == 'POST' && o.path == '/vaults/3/unlock') {
      final d = o.data as Map;
      if (unlockStatus != 200 || !devices.contains(d['deviceId'])) {
        return _json({'error': {'code': 'vault_bad_secret', 'message': 'bad'}}, 400);
      }
      return _json(_vault());
    }
    if (o.method == 'GET' && o.path == '/timeline') {
      final off = o.queryParameters['offset'] as int;
      return _json(pages[off ~/ 2]);
    }
    if (o.method == 'POST' && o.path.startsWith('/auth/login')) {
      loginBodies.add(o.data as Map);
      if (captcha && (o.data as Map)['captcha'] == null) {
        return _json({
          'error': {'code': 'captcha_required', 'message': 'solve'},
          'captcha': {'salt': 'photorack-vector', 'expires': 9, 'bits': 12, 'count': 3, 'sig': 's'},
        }, 428);
      }
      return _json({'user': {'id': 1, 'username': 'u', 'role': 'user'}, 'token': 'T', 'knownDevice': 'KD'});
    }
    return _json({'error': {'code': 'not_found', 'message': 'no'}}, 404);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('models', () {
    test('Vault parses job, devices and nullable itemCount', () {
      final v = Vault.fromJson({
        'id': 3,
        'path': '/personal/Private',
        'name': 'Private',
        'locked': true,
        'autoLockMinutes': 10,
        'itemCount': null,
        'job': {'type': 'encrypt', 'progress': 0.42, 'error': null},
        'plaintextFound': 2,
        'devices': [
          {'id': 'd_ab12', 'name': 'Pixel 8', 'createdAt': '2026-01-01T00:00:00Z', 'lastUsedAt': null},
        ],
      });
      expect(v.locked, isTrue);
      expect(v.itemCount, isNull);
      expect(v.job!.progress, 0.42);
      expect(v.busy, isTrue);
      expect(v.devices.single.id, 'd_ab12');
      expect(v.devices.single.lastUsedAt, isNull);
      expect(v.plaintextFound, 2);
    });

    test('failed job is not busy', () {
      final v = Vault.fromJson({'id': 1, 'job': {'type': 'decrypt', 'progress': 0.1, 'error': 'disk full'}});
      expect(v.busy, isFalse);
      expect(v.job!.failed, isTrue);
    });

    test('Folder.vault marks vault roots', () {
      final f = Folder.fromJson({'path': '/personal/P', 'name': 'P', 'vault': {'id': 3, 'locked': true}});
      expect(f.isVault, isTrue);
      expect(f.vault!.id, 3);
      expect(Folder.fromJson({'path': '/personal/Q', 'name': 'Q', 'vault': null}).isVault, isFalse);
    });

    test('VaultItem becomes a vault Media with a string id and unique key', () {
      final m = Media.fromVaultItem({'id': 'k3f9', 'vaultId': 3, 'path': '/a/IMG_1.jpg', 'name': 'IMG_1.jpg', 'type': 'image', 'size': 5, 'thumbVersion': 'v1'});
      expect(m.isVault, isTrue);
      expect(m.itemId, 'k3f9');
      expect(m.vaultId, 3);
      expect(m.key, 'v3:k3f9');
      expect(m.copyWith(name: 'x.jpg').itemId, 'k3f9');
      final normal = Media.fromJson({'id': 5, 'name': 'a', 'type': 'image'});
      expect(normal.key, '5');
    });

    test('VaultBrowse parses folders and items', () {
      final b = VaultBrowse.fromJson({
        'path': '/',
        'name': 'P',
        'breadcrumbs': [],
        'folders': [
          {'path': '/Trip', 'name': 'Trip', 'itemCount': 4, 'coverId': 'abc', 'coverThumbVersion': 'z'}
        ],
        'media': [
          {'id': 'x1', 'name': 'a.jpg', 'type': 'image', 'path': '/personal/P/a.jpg'}
        ],
        'total': 1,
      }, vaultId: 3);
      expect(b.folders.single.coverId, 'abc');
      expect(b.media.single.vaultId, 3);
      expect(b.media.single.path, '/a.jpg'); // vault-relative, rebuilt from the browsed folder
    });

    test('VaultCreated and device key', () {
      final c = VaultCreated.fromJson({'vault': {'id': 3, 'name': 'P'}, 'recoveryKey': 'AAAA-BBBB'});
      expect(c.recoveryKey, 'AAAA-BBBB');
      expect(VaultDeviceKey.fromJson({'deviceId': 'd', 'deviceKey': 'k'}).deviceKey, 'k');
    });
  });

  group('error codes', () {
    final l = AppLocalizationsEn();
    test('vault codes map to texts', () {
      expect(errorCodeText(l, 'vault_locked'), l.errVaultLocked);
      expect(errorCodeText(l, 'vault_busy'), l.errVaultBusy);
      expect(errorCodeText(l, 'vault_bad_secret'), l.errVaultBadSecret);
      expect(errorCodeText(l, 'use_vault_api'), l.errUseVaultApi);
      expect(errorCodeText(l, 'x', status: 423), l.errVaultLocked);
    });
    test('ApiException helpers', () {
      final e = ApiException('use_vault_api', '', status: 409, extra: {'error': {'code': 'use_vault_api'}, 'vaultId': 7});
      expect(e.isUseVaultApi, isTrue);
      expect(e.vaultId, 7);
      expect(ApiException('vault_locked', '', status: 423).isVaultLocked, isTrue);
    });
  });

  group('password strength', () {
    test('short is weak, long mixed is strong', () {
      expect(passwordStrength(''), 0);
      expect(passwordStrength('abc'), 1);
      expect(passwordStrength('aaaaaaaaaaaa'), 1);
      expect(passwordStrength('abcdefghij'), 1);
      expect(passwordStrength('abcdefghijkl'), 2);
      expect(passwordStrength('Abcdefghij1k'), 3);
      expect(passwordStrength('Correct-Horse-Battery-9'), 4);
    });
  });

  group('idle clock and background policy', () {
    final t0 = DateTime(2026, 1, 1, 12);
    test('counts down and resets on activity', () {
      final c = VaultIdleClock(timeout: const Duration(minutes: 5), unlockedAt: t0);
      expect(c.remaining(t0), const Duration(minutes: 5));
      expect(c.remaining(t0.add(const Duration(minutes: 2))), const Duration(minutes: 3));
      c.touch(t0.add(const Duration(minutes: 4)));
      expect(c.remaining(t0.add(const Duration(minutes: 6))), const Duration(minutes: 3));
      expect(c.expired(t0.add(const Duration(minutes: 9))), isTrue);
      expect(c.expired(t0.add(const Duration(minutes: 8, seconds: 59))), isFalse);
    });
    test('absolute 2 hour limit beats activity', () {
      final c = VaultIdleClock(timeout: const Duration(minutes: 60), unlockedAt: t0);
      for (var m = 10; m <= 110; m += 10) {
        c.touch(t0.add(Duration(minutes: m)));
      }
      expect(c.remaining(t0.add(const Duration(minutes: 115))), const Duration(minutes: 5));
      expect(c.expired(t0.add(const Duration(hours: 2))), isTrue);
    });
    test('timeout change applies', () {
      final c = VaultIdleClock(timeout: const Duration(minutes: 5), unlockedAt: t0)..timeout = const Duration(minutes: 1);
      expect(c.expired(t0.add(const Duration(minutes: 1))), isTrue);
    });
    test('format', () {
      expect(VaultIdleClock.format(const Duration(minutes: 4, seconds: 5)), '4:05');
    });
    test('background policy', () {
      final later = t0.add(const Duration(seconds: 30));
      expect(shouldLockAfterBackground(policy: BackgroundLockPolicy.immediately, backgroundedAt: t0, now: t0), isTrue);
      expect(shouldLockAfterBackground(policy: BackgroundLockPolicy.afterOneMinute, backgroundedAt: t0, now: later), isFalse);
      expect(shouldLockAfterBackground(policy: BackgroundLockPolicy.afterOneMinute, backgroundedAt: t0, now: t0.add(const Duration(minutes: 1))), isTrue);
      expect(shouldLockAfterBackground(policy: BackgroundLockPolicy.followServer, backgroundedAt: t0, now: t0.add(const Duration(hours: 5))), isFalse);
      expect(BackgroundLockPolicy.parse('nonsense'), BackgroundLockPolicy.immediately);
      expect(BackgroundLockPolicy.parse('followServer'), BackgroundLockPolicy.followServer);
    });
  });

  group('paths', () {
    test('vault id from request path, containment, join', () {
      expect(vaultIdFromPath('/vaults/12/browse'), 12);
      expect(vaultIdFromPath('http://h/api/v1/vaults/4/items/x/thumb/sm'), 4);
      expect(vaultIdFromPath('/media/3'), isNull);
      const v = Vault(id: 1, path: '/personal/P', name: 'P');
      expect(isInsideVault('/personal/P', [v]), isTrue);
      expect(isInsideVault('/personal/P/Trip', [v]), isTrue);
      expect(isInsideVault('/personal/Pictures', [v]), isFalse);
      expect(vaultJoin('/', 'a'), '/a');
      expect(vaultJoin('/a', 'b'), '/a/b');
      expect(vaultParent('/a/b'), '/a');
      expect(vaultParent('/a'), '/');
    });
  });

  group('biometric key lifecycle', () {
    late FakeStore store;
    late FakeFlags flags;
    late FakeVaultServer server;
    late ApiClient api;
    late VaultBiometrics bio;

    setUp(() {
      store = FakeStore();
      flags = FakeFlags();
      server = FakeVaultServer();
      api = ApiClient(serverUrl: 'https://x.org', token: 't', dio: Dio()..httpClientAdapter = server);
      bio = VaultBiometrics(store: store, flags: flags, slotPrefix: 'u1');
    });

    test('enroll stores creds behind the store and registers the device', () async {
      await bio.enroll(api, 3, 'Pixel 8', 'pw');
      expect(bio.isEnrolled(3), isTrue);
      expect(store.data[bio.slot(3)]!.deviceKey, 'S0VZ');
      expect(server.devices, {'d_1'});
    });

    test('enroll rolls back on local failure', () async {
      store.failWrite = true;
      await expectLater(bio.enroll(api, 3, 'Pixel 8', 'pw'), throwsStateError);
      expect(bio.isEnrolled(3), isFalse);
      expect(server.devices, isEmpty);
    });

    test('unlock succeeds with stored creds', () async {
      await bio.enroll(api, 3, 'Pixel 8', 'pw');
      final r = await bio.unlock(api, 3);
      expect(r.outcome, BiometricUnlockOutcome.unlocked);
      expect(r.vault!.id, 3);
    });

    test('not enrolled', () async {
      expect((await bio.unlock(api, 3)).outcome, BiometricUnlockOutcome.notEnrolled);
      expect(store.reads, 0);
    });

    test('user cancel keeps the key', () async {
      await bio.enroll(api, 3, 'Pixel 8', 'pw');
      store.failNextRead = BiometricReadFailure.cancelled;
      expect((await bio.unlock(api, 3)).outcome, BiometricUnlockOutcome.cancelled);
      expect(bio.isEnrolled(3), isTrue);
    });

    test('new fingerprint invalidates the key: removed locally, password required, re-enroll works', () async {
      await bio.enroll(api, 3, 'Pixel 8', 'pw');
      store.failNextRead = BiometricReadFailure.keyInvalidated;
      final r = await bio.unlock(api, 3);
      expect(r.outcome, BiometricUnlockOutcome.needsPassword);
      expect(r.reason, BiometricReadFailure.keyInvalidated);
      expect(bio.isEnrolled(3), isFalse);
      expect(store.data, isEmpty);
      expect(server.devices, {'d_1'}); // stale device still registered
      server.nextDeviceId = 'd_2';
      await bio.enroll(api, 3, 'Pixel 8', 'pw');
      expect(bio.isEnrolled(3), isTrue);
      expect(server.devices, {'d_2'}); // the stale one was revoked on re-enroll
    });

    test('device revoked on the server: unlock fails and the local key is removed', () async {
      await bio.enroll(api, 3, 'Pixel 8', 'pw');
      server.devices.clear();
      final r = await bio.unlock(api, 3);
      expect(r.outcome, BiometricUnlockOutcome.needsPassword);
      expect(bio.isEnrolled(3), isFalse);
      expect(store.data, isEmpty);
    });

    test('lockout keeps the key', () async {
      await bio.enroll(api, 3, 'Pixel 8', 'pw');
      store.failNextRead = BiometricReadFailure.lockedOut;
      expect((await bio.unlock(api, 3)).outcome, BiometricUnlockOutcome.failed);
      expect(bio.isEnrolled(3), isTrue);
    });

    test('disable removes local key and revokes on the server', () async {
      await bio.enroll(api, 3, 'Pixel 8', 'pw');
      await bio.disable(api, 3);
      expect(bio.isEnrolled(3), isFalse);
      expect(server.devices, isEmpty);
      expect(store.data, isEmpty);
    });

    test('disable on a locked vault asks for the password (423) and keeps the key until retried', () async {
      await bio.enroll(api, 3, 'Pixel 8', 'pw');
      server.locked = true;
      await expectLater(bio.disable(api, 3), throwsA(isA<ApiException>().having((e) => e.isVaultLocked, 'locked', true)));
      expect(bio.isEnrolled(3), isTrue);
      await bio.disable(api, 3, password: 'pw');
      expect(bio.isEnrolled(3), isFalse);
      expect(server.devices, isEmpty);
    });

    test('login sends and returns knownDevice', () async {
      final r = await api.login('u', 'p', 'dev', knownDevice: 'OLD');
      expect(r.knownDevice, 'KD');
      expect(server.loginBodies.single['knownDevice'], 'OLD');
      await api.loginTotp('m', '123456');
      expect(server.loginBodies.last.containsKey('knownDevice'), isFalse);
    });

    test('login solves the captcha when the server asks for it', () async {
      server.captcha = true;
      final r = await api.login('u', 'p', 'dev');
      expect(r.token, 'T');
      expect(server.loginBodies, hasLength(2));
      expect(server.loginBodies.last['captcha'], {'salt': 'photorack-vector', 'expires': 9, 'bits': 12, 'count': 3, 'sig': 's', 'nonces': [5216, 721, 678]});
    });

    test('timelineMonth follows nextOffset', () async {
      Map<String, dynamic> m(int id) => {'id': id, 'name': 'a$id.jpg', 'type': 'image', 'takenAt': '2024-07-01T00:00:00Z'};
      server.pages.addAll([
        {'media': [m(1), m(2)], 'total': 3, 'nextOffset': 2},
        {'media': [m(3)], 'total': 3, 'nextOffset': null},
      ]);
      final items = await api.timelineMonth('2024-07', pageSize: 2);
      expect(items.map((e) => e.id), [1, 2, 3]);
    });

    test('507 maps to insufficient storage', () {
      expect(ApiException('insufficient_storage', 'x', status: 507).isInsufficientStorage, isTrue);
    });

    test('reconcile drops keys of devices the server no longer lists', () async {
      await bio.enroll(api, 3, 'Pixel 8', 'pw');
      await bio.reconcile(3, [const VaultDevice(id: 'd_1', name: 'x')]);
      expect(bio.isEnrolled(3), isTrue);
      await bio.reconcile(3, const []);
      expect(bio.isEnrolled(3), isFalse);
    });

    test('creds encode/decode', () {
      final c = DeviceCreds.decode(const DeviceCreds('a', 'b').encode())!;
      expect((c.deviceId, c.deviceKey), ('a', 'b'));
      expect(DeviceCreds.decode('garbage'), isNull);
      expect(DeviceCreds.decode(null), isNull);
    });
  });

  group('session names', () {
    final l = AppLocalizationsEn();
    SessionInfo s({String client = 'web', String ua = '', String dev = ''}) =>
        SessionInfo(id: '1', client: client, deviceName: dev, ip: '1.2.3.4', createdAt: null, lastSeenAt: null, current: false, userAgent: ua);

    test('parseUserAgent', () {
      const chromeLinux = 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
      expect(parseUserAgent(chromeLinux).browser, 'Chrome');
      expect(parseUserAgent(chromeLinux).os, 'Linux');
      expect(parseUserAgent('Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120 Safari/537.36 Edg/120.0').browser, 'Edge');
      expect(parseUserAgent('Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1').os, 'iOS');
      expect(parseUserAgent('Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 Version/17.0 Safari/605.1.15').browser, 'Safari');
      expect(parseUserAgent('Mozilla/5.0 (X11; Linux x86_64; rv:121.0) Gecko/20100101 Firefox/121.0').browser, 'Firefox');
      expect(parseUserAgent('curl/8.4.0').browser, '');
      expect(parseUserAgent('').os, '');
    });

    test('titles', () {
      expect(sessionTitle(l, s(client: 'mobile', dev: 'Pixel 8', ua: 'Dart/3.5 (dart:io)')), 'PhotoRack app on Pixel 8');
      expect(sessionTitle(l, s(ua: 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/120.0.0.0 Safari/537.36')), 'Chrome on Linux');
      expect(sessionTitle(l, s(client: 'api', ua: 'curl/8.4.0')), 'API client');
      expect(sessionTitle(l, s(client: 'mobile')), 'PhotoRack app');
    });

    test('relative time', () {
      final now = DateTime(2026, 1, 10, 12);
      String r(Duration d) => relativeTime(l, now.subtract(d), now, (_) => 'abs');
      expect(r(const Duration(seconds: 20)), 'Just now');
      expect(r(const Duration(minutes: 5)), '5 minutes ago');
      expect(r(const Duration(hours: 1)), '1 hour ago');
      expect(r(const Duration(days: 3)), '3 days ago');
      expect(r(const Duration(days: 90)), 'abs');
      expect(relativeTime(l, null, now, (_) => ''), 'Never');
    });
  });

  group('mixed selection', () {
    Media m(int id, {Rights rights = Rights.all}) => Media(id: id, path: '/personal/a/$id.jpg', name: '$id.jpg', type: 'image', rights: rights);
    Folder f(String p, {Rights rights = Rights.all, VaultRef? vault}) => Folder(path: p, name: p.split('/').last, rights: rights, vault: vault);

    test('controller counts folders and media together', () {
      final c = SelectionController();
      c.toggle(m(1));
      c.toggle(m(2));
      c.toggleFolder(f('/personal/a'));
      c.toggleFolder(f('/personal/b'));
      expect(c.count, 4);
      expect(c.items.length, 2);
      expect(c.folders.length, 2);
      c.toggleFolder(f('/personal/a'));
      expect(c.hasFolder('/personal/a'), isFalse);
      c.clear();
      expect(c.active, isFalse);
    });

    test('caps respect rights of every entry', () {
      final caps = SelectionCaps.ofSelection([m(1)], [f('/personal/a')]);
      expect(caps.copy && caps.move && caps.delete, isTrue);
      expect(caps.rename, isFalse); // two entries
      expect(SelectionCaps.ofSelection(const [], [f('/personal/a')]).rename, isTrue);
      final ro = SelectionCaps.ofSelection([m(1)], [f('/shared/x', rights: Rights.readOnly)]);
      expect(ro.copy, isTrue); // read is enough to copy
      expect(ro.move, isFalse);
      expect(ro.delete, isFalse);
      expect(SelectionCaps.ofSelection([m(1, rights: const Rights(read: true, delete: true))], const []).delete, isTrue);
      expect(SelectionCaps.ofSelection([m(1, rights: const Rights(read: true, delete: true))], const []).move, isFalse);
    });

    test('virtual roots and vault roots are never actionable', () {
      expect(SelectionCaps.ofSelection(const [], [f('/personal')]).delete, isFalse);
      expect(SelectionCaps.ofSelection(const [], [f('/personal/P', vault: const VaultRef(1, true))]).move, isFalse);
    });

    test('summary text', () {
      final l = AppLocalizationsEn();
      expect(selectionSummary(l, 2, 3), '2 folders and 3 items');
      expect(selectionSummary(l, 1, 0), '1 folder');
      expect(selectionSummary(l, 0, 1), '1 item');
      expect(selectionSummary(l, 2, 3), isNot(contains('1 item')));
    });
  });

  group('lock on leaving', () {
    test('0 minutes uses the safety net, others their minutes', () {
      expect(vaultIdleTimeout(0), vaultLeaveLockIdle);
      expect(vaultIdleTimeout(10), const Duration(minutes: 10));
    });
    test('only the vault route counts as inside', () {
      expect(insideVaultRoute('/folders/vault/3', 3), isTrue);
      expect(insideVaultRoute('/folders/vault/31', 3), isFalse);
      expect(insideVaultRoute('/folders', 3), isFalse);
      expect(insideVaultRoute('/timeline', 3), isFalse);
    });
  });
}
