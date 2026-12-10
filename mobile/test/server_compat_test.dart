import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/features/update/update_logic.dart';

void main() {
  test('compareVersions is numeric', () {
    expect(compareVersions('1.10.0', '1.9.9'), 1);
    expect(compareVersions('1.3.0', 'v1.3.0'), 0);
    expect(compareVersions('1.2.9', '1.3.0'), -1);
    expect(compareVersions('dev', '1.3.0'), isNull);
  });

  test('server compatibility', () {
    expect(checkServerCompat('1.3.0', 1), ServerCompat.ok);
    expect(checkServerCompat('1.4.2', 1), ServerCompat.ok);
    expect(checkServerCompat('1.2.0', 1), ServerCompat.serverTooOld);
    expect(checkServerCompat('1.0.0', 1), ServerCompat.serverTooOld);
    expect(checkServerCompat('1.3.0', 2), ServerCompat.apiNewer);
    expect(checkServerCompat('2.0.0', 2), ServerCompat.apiNewer);
    expect(checkServerCompat('dev', 1), ServerCompat.ok);
    expect(checkServerCompat('', 1), ServerCompat.ok);
    expect(kMinServerVersion, '1.3.0');
  });

  test('update offer logic is unchanged: only a higher versionCode updates', () {
    expect(isUpdateAvailable(serverAvailable: true, serverVersionCode: 7, installedVersionCode: 6), isTrue);
    expect(isUpdateAvailable(serverAvailable: true, serverVersionCode: 6, installedVersionCode: 6), isFalse);
    expect(isUpdateAvailable(serverAvailable: false, serverVersionCode: 9, installedVersionCode: 6), isFalse);
  });

  test('ServerInfo parses the new fields and defaults for old servers', () {
    final n = ServerInfo.fromJson({'name': 'PhotoRack', 'version': '1.4.0', 'commit': 'abc1234', 'buildDate': '2026-01-01T00:00:00Z', 'apiMajor': 1, 'storageOk': false, 'require2fa': true});
    expect(n.commit, 'abc1234');
    expect(n.storageOk, isFalse);
    final o = ServerInfo.fromJson({'name': 'PhotoRack', 'version': '1.2.0', 'require2fa': false});
    expect(o.apiMajor, 1);
    expect(o.storageOk, isTrue);
    expect(o.commit, '');
  });
}
