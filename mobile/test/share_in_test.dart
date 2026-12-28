import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/core/providers.dart';
import 'package:photorack/features/share_in/share_inbox.dart';
import 'package:photorack/features/share_in/share_page.dart';
import 'package:photorack/features/share_in/share_upload.dart';
import 'package:photorack/l10n/app_localizations.dart';

/// The phone side: file contents by address.
class FakeShare extends ShareSource {
  FakeShare(this.content);
  final Map<String, List<int>> content;
  bool left = false;

  @override
  void listen(void Function() onIncoming) {}
  @override
  Future<List<SharedFile>> take() async => const [];
  @override
  Future<Uint8List?> thumb(SharedFile f) async => null;
  @override
  Future<void> copy(SharedFile f, String path) async {
    final c = content[f.uri];
    if (c == null) throw const FileSystemException('gone');
    File(path).writeAsBytesSync(c);
  }

  @override
  Future<void> leave() async => left = true;
}

/// A server with uploads and albums; [have] maps the sha1 of files it already has to their id.
class FakeServer implements HttpClientAdapter {
  final Map<String, int> have = {};
  final List<Map<String, dynamic>> inits = [];
  final List<String> log = [];
  final Map<int, Set<int>> albums = {5: {}, 6: {}};
  bool offline = false;
  int _next = 100;
  String? _sha;

  ResponseBody _json(Object body, [int status = 200]) => ResponseBody.fromString(jsonEncode(body), status, headers: {
        Headers.contentTypeHeader: ['application/json'],
      });
  Map<String, Object> _media(int id) => {'id': id, 'path': '/personal/$id.jpg', 'name': '$id.jpg', 'type': 'image'};

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    log.add('${o.method} ${o.path}');
    if (offline) throw DioException.connectionError(requestOptions: o, reason: 'offline');
    if (o.method == 'POST' && o.path == '/uploads') {
      final d = (o.data as Map).cast<String, dynamic>();
      inits.add(d);
      final sha = d['sha1'] as String;
      if (have[sha] case final id?) return _json({'status': 'exists', 'media': _media(id)});
      _sha = sha;
      return _json({'status': 'created', 'uploadId': 'u_1', 'chunkSize': 1024, 'offset': 0});
    }
    if (o.method == 'PUT') {
      final n = await body!.fold<int>(0, (n, c) => n + c.length);
      return _json({'offset': n});
    }
    if (o.path == '/uploads/u_1/complete') {
      final id = have[_sha!] = _next++;
      return _json({'status': 'done', 'media': _media(id)});
    }
    if (o.method == 'GET' && o.path == '/albums') {
      return _json([
        {'id': 5, 'name': 'Summer', 'permission': 'owner', 'itemCount': 1},
        {'id': 6, 'name': 'Family', 'permission': 'write', 'itemCount': 1, 'owner': {'id': 2, 'username': 'andy', 'displayName': 'Andy'}},
        {'id': 7, 'name': 'Look only', 'permission': 'read', 'itemCount': 1, 'owner': {'id': 2, 'username': 'andy', 'displayName': 'Andy'}},
      ]);
    }
    if (o.method == 'POST' && o.path == '/albums') {
      final ids = ((o.data as Map)['mediaIds'] as List).cast<int>().toSet();
      albums[9] = ids;
      return _json({'id': 9, 'name': (o.data as Map)['name'], 'permission': 'owner', 'itemCount': ids.length});
    }
    if (RegExp(r'^/albums/(\d+)/items$').firstMatch(o.path) case final m?) {
      final a = albums[int.parse(m.group(1)!)]!;
      final before = a.length;
      a.addAll(((o.data as Map)['mediaIds'] as List).cast<int>());
      return _json({'added': a.length - before});
    }
    if (o.path == '/backup/check') return _json({'existing': [for (final h in (o.data as Map)['sha1s'] as List) if (have.containsKey(h)) h]});
    if (o.path == '/fs/mkdir') return _json({'path': 'x'});
    return _json({'error': {'code': 'not_found', 'message': 'no'}}, 404);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory tmp;
  late FakeServer server;
  late ApiClient api;
  final phone = FakeShare({'content://a': utf8.encode('photo a'), 'content://b': utf8.encode('photo b')});
  final a = SharedFile(uri: 'content://a', name: 'IMG_1.jpg', mime: 'image/jpeg', taken: DateTime(2026, 7, 3));
  const b = SharedFile(uri: 'content://b', mime: 'video/mp4');
  const gone = SharedFile(uri: 'content://gone', name: 'gone.jpg', mime: 'image/jpeg');
  const backup = ShareTarget('/personal/MobileBackup', device: 'Phone');

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('share_in');
    server = FakeServer();
    api = ApiClient(serverUrl: 'http://x', token: 't', dio: Dio()..httpClientAdapter = server);
    phone.left = false;
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  ShareUploader uploader(List<SharedFile> files) => ShareUploader(api: api, source: phone, tempDir: tmp, files: files);

  test('knows files of the phone by their id', () {
    expect(const SharedFile(uri: 'content://media/external/images/media/19').assetId, '19');
    expect(const SharedFile(uri: 'content://com.whatsapp.provider.media/item/19').assetId, isNull);
  });

  test('uploads next to the backup and leaves no copies on the phone', () async {
    final up = uploader([a, b]);
    await up.run(backup, reuse: true);
    expect(up.mediaIds, [100, 101]);
    expect(server.inits.first, containsPair('relativePath', 'Phone/2026/07/IMG_1.jpg'));
    expect(server.inits.first, containsPair('reuse', true));
    expect(server.inits.last['filename'], endsWith('.mp4'));
    expect(tmp.listSync(), isEmpty);
  });

  test('takes a photo that is already on the server', () async {
    server.have[sha1.convert(utf8.encode('photo a')).toString()] = 7;
    final up = uploader([a]);
    await up.run(const ShareTarget('/shared/Family'), reuse: false);
    expect(up.mediaIds, [7]);
    expect(server.inits.single.containsKey('reuse'), isFalse);
    expect(server.inits.single.containsKey('relativePath'), isFalse);
    // A chosen folder exists already.
    expect(server.log, ['POST /uploads']);
  });

  test('finds the copy an older backup made without the place', () async {
    final old = sha1.convert(utf8.encode('photo -')).toString();
    ShareUploader uploader(List<SharedFile> files) => ShareUploader(api: api, source: phone, tempDir: tmp, files: files, backedUpAs: (_) async => old);
    server.have[old] = 8;
    final up = uploader([a]);
    await up.run(backup, reuse: true);
    expect(up.mediaIds, [8]);
    expect(server.log.where((l) => l.startsWith('PUT')), isEmpty);
    // The unchanged one wins when both are there.
    server.have[sha1.convert(utf8.encode('photo a')).toString()] = 9;
    final again = uploader([a]);
    await again.run(backup, reuse: true);
    expect(again.mediaIds, [9]);
    expect(tmp.listSync(), isEmpty);
  });

  test('one unreadable file does not stop the others, and a retry takes only what is missing', () async {
    final up = uploader([gone, a]);
    await up.run(backup, reuse: true);
    expect(up.failed.map((i) => i.file), [gone]);
    expect(up.mediaIds, [100]);
    phone.content['content://gone'] = utf8.encode('back');
    server.inits.clear();
    await up.run(backup, reuse: true);
    phone.content.remove('content://gone');
    expect(up.failed, isEmpty);
    expect(server.inits, hasLength(1));
    expect(up.mediaIds, [101, 100]);
  });

  Future<void> pump(WidgetTester t, List<SharedFile> files) async {
    await t.pumpWidget(ProviderScope(
      overrides: [
        apiProvider.overrideWithValue(api),
        shareSourceProvider.overrideWithValue(phone),
        shareTargetProvider.overrideWith((ref) async => backup),
        shareTempProvider.overrideWith((ref) async => tmp),
        authProvider.overrideWith(_Auth.new),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (c) => TextButton(onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => SharePage(files: files))), child: const Text('open')),
        ),
      ),
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }

  // File work needs real time, which the test clock does not give.
  Future<void> work(WidgetTester t) async {
    for (var i = 0; i < 200 && find.byIcon(Icons.close).evaluate().isEmpty || i < 3; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('adds to an own album and goes back to the gallery', (t) async {
    await pump(t, [a, b]);
    expect(find.text('/personal/MobileBackup/Phone\nWhat is already on the server is not uploaded again.'), findsOneWidget);
    expect(find.text('Look only'), findsNothing);
    await t.tap(find.text('Summer'));
    await work(t);
    expect(server.albums[5], {100, 101});
    expect(find.text('Summer: 2 items added to the album'), findsOneWidget);
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(phone.left, isTrue);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('says when the photo was in the album already', (t) async {
    server.have[sha1.convert(utf8.encode('photo a')).toString()] = 7;
    server.albums[5]!.add(7);
    await pump(t, [a]);
    await t.tap(find.text('Summer'));
    await work(t);
    expect(find.text('1 item was already in the album'), findsOneWidget);
    expect(find.textContaining('added to the album'), findsNothing);
  });

  testWidgets('creates a new album with the photos', (t) async {
    await pump(t, [a]);
    await t.tap(find.text('New album'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'Trip');
    await t.tap(find.text('OK'));
    await work(t);
    expect(server.albums[9], {100});
    expect(find.text('Trip: 1 item added to the album'), findsOneWidget);
  });

  testWidgets('asks for a folder before adding to an album of another user', (t) async {
    await pump(t, [a]);
    await t.tap(find.text('Family'));
    await t.pumpAndSettle();
    expect(find.textContaining('This album belongs to Andy'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(server.inits, isEmpty);
    expect(find.text('Summer'), findsOneWidget);
  });

  testWidgets('without a connection it can be tried again', (t) async {
    await pump(t, [a]);
    server.offline = true;
    await t.tap(find.text('Summer'));
    await work(t);
    expect(find.text('Retry'), findsOneWidget);
    expect(server.albums[5], isEmpty);
    server.offline = false;
    await t.tap(find.text('Retry'));
    await work(t);
    expect(server.albums[5], {100});
    expect(find.text('Summer: 1 item added to the album'), findsOneWidget);
  });
}

class _Auth extends AuthController {
  @override
  AuthState build() => const AuthState(status: AuthStatus.ready);
}
