import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/core/storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the single server of older versions becomes the first account, with its backup state', () async {
    FlutterSecureStorage.setMockInitialValues({'server_url': 'https://photos.example.com', 'session_token': 'tok'});
    final s = SecureStore();
    final list = await s.accounts();
    expect(list, hasLength(1));
    final a = list.single;
    expect(a.id, 'a1');
    expect(a.url, 'https://photos.example.com');
    expect(a.token, 'tok');
    expect(a.keyUrl, 'https://photos.example.com');
    expect(a.backupDb, 'backup_state.db');
    expect((await s.activeAccount())?.id, 'a1');
    expect((await s.backupAccount())?.id, 'a1');
    // Migrated once: the token now lives only in the account.
    expect(await const FlutterSecureStorage().read(key: 'session_token'), isNull);
    expect((await s.accounts()).single.token, 'tok');
  });

  test('a fresh install has no account', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final s = SecureStore();
    expect(await s.accounts(), isEmpty);
    expect(await s.activeAccount(), isNull);
    expect(await s.backupAccount(), isNull);
  });

  test('accounts are added, replaced and removed; the backup falls back to the active one', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final s = SecureStore();
    final id1 = await s.newAccountId();
    await s.saveAccount(Account(id: id1, url: 'https://one.example', token: 't1'));
    final id2 = await s.newAccountId();
    expect(id2, isNot(id1));
    await s.saveAccount(Account(id: id2, url: 'https://two.example', token: 't2'));
    await s.setActive(id2);
    await s.setBackupAccount(id1);
    expect((await s.backupAccount())?.id, id1);
    expect((await s.accounts()).map((a) => a.id), [id1, id2]);

    await s.saveAccount((await s.activeAccount())!.copyWith(token: ''));
    expect((await s.activeAccount())!.signedIn, isFalse);
    expect(await s.accounts(), hasLength(2));

    await s.removeAccount(id1);
    expect(await s.backupAccountId(), isNull);
    expect((await s.backupAccount())?.id, id2);
    expect(await s.newAccountId(), isNot(id2));
  });

  test('a new address keeps the key of what is stored per account', () {
    final a = Account(id: 'a3', url: 'https://old.example', token: 't', serverId: 'abc');
    final moved = a.copyWith(url: 'https://new.example');
    expect(moved.url, 'https://new.example');
    expect(moved.keyUrl, 'https://old.example');
    expect(moved.backupDb, 'backup_state_a3.db');
    final back = Account.fromJson(moved.toJson())!;
    expect(back.keyUrl, 'https://old.example');
    expect(back.serverId, 'abc');
    expect(back.token, 't');
    expect(Account.fromJson({'id': '', 'url': 'x'}), isNull);
    expect(Account.fromJson('nope'), isNull);
  });

  test('server info carries the server id', () {
    expect(ServerInfo.fromJson({'version': '1.6.0', 'serverId': 'ff00'}).serverId, 'ff00');
    expect(ServerInfo.fromJson({'version': '1.5.1'}).serverId, '');
  });
}
