import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/cast/cast.dart';
import 'package:photorack/core/providers.dart';

/// A TV that records what it was sent.
class FakeTv implements CastBackend {
  bool ok = true;
  final devicesC = StreamController<List<CastTarget>>.broadcast();
  final connectedC = StreamController<String?>.broadcast();
  final finishedC = StreamController<void>.broadcast();
  final loaded = <CastLink>[];
  bool discovering = false;

  @override
  Future<bool> init() async => ok;
  @override
  Stream<List<CastTarget>> get devices => devicesC.stream;
  @override
  Stream<String?> get connected => connectedC.stream;
  @override
  Stream<void> get finished => finishedC.stream;
  @override
  Future<void> startDiscovery() async => discovering = true;
  @override
  Future<void> stopDiscovery() async => discovering = false;
  @override
  Future<bool> connect(CastTarget t) async {
    connectedC.add(t.name);
    return true;
  }

  @override
  Future<void> disconnect() async => connectedC.add(null);
  @override
  Future<void> load(CastLink link) async => loaded.add(link);
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
}

/// The server's cast endpoint: photos are ready, video 2 converts twice first, 3 is unsupported.
class CastServer implements HttpClientAdapter {
  final calls = <int, int>{};
  ResponseBody _json(Object body, [int status = 200]) =>
      ResponseBody.fromString(jsonEncode(body), status, headers: {Headers.contentTypeHeader: ['application/json']});

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    final m = RegExp(r'^/media/(\d+)/cast$').firstMatch(o.path);
    if (o.method != 'POST' || m == null) return _json({'error': {'code': 'not_found', 'message': 'no'}}, 404);
    final id = int.parse(m.group(1)!);
    final n = calls[id] = (calls[id] ?? 0) + 1;
    if (id == 3) return _json({'error': {'code': 'unsupported_type', 'message': 'no'}}, 415);
    if (id == 2 && n <= 2) return _json({'status': 'processing', 'progress': 0.5});
    return _json({
      'status': 'ready',
      'url': 'https://photos.example/api/v1/cast/T$id',
      'path': '/api/v1/cast/T$id',
      'mime': id == 2 ? 'video/mp4' : 'image/webp',
      'title': '$id.jpg',
      'image': id != 2,
    });
  }

  @override
  void close({bool force = false}) {}
}

Media _media(int id, {String type = 'image'}) =>
    Media.fromJson({'id': id, 'path': '/p/$id', 'name': '$id', 'type': type, 'permission': 'read'});

void main() {
  late FakeTv tv;
  late CastServer server;
  late ProviderContainer c;

  setUp(() {
    tv = FakeTv();
    server = CastServer();
    final api = ApiClient(serverUrl: 'http://nas.home:8082', token: 't', dio: Dio()..httpClientAdapter = server);
    c = ProviderContainer(overrides: [
      castBackendProvider.overrideWithValue(tv),
      apiProvider.overrideWithValue(api),
    ]);
    CastController.prepareDelay = Duration.zero;
  });
  tearDown(() => c.dispose());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('the button shows only when a TV is found', () async {
    final ctl = c.read(castProvider.notifier);
    await ctl.open();
    expect(tv.discovering, isTrue);
    expect(c.read(castProvider).visible, isFalse);
    tv.devicesC.add([const CastTarget('tv1', 'Living room')]);
    await settle();
    expect(c.read(castProvider).visible, isTrue);
    ctl.close();
    expect(tv.discovering, isFalse);
  });

  test('no casting without Google Play services', () async {
    tv.ok = false;
    await c.read(castProvider.notifier).open();
    expect(c.read(castProvider).available, isFalse);
    expect(tv.discovering, isFalse);
  });

  test('sends photos and videos with the app\'s own server address', () async {
    final ctl = c.read(castProvider.notifier);
    await ctl.open();
    expect(await ctl.show(_media(1)), isNull);
    expect(tv.loaded, isEmpty, reason: 'nothing is sent before a TV is chosen');

    await ctl.connect(const CastTarget('tv1', 'Living room'));
    await settle();
    expect(c.read(castProvider).connectedTo, 'Living room');
    expect(await ctl.show(_media(1)), isNull);
    expect(tv.loaded.single.url, 'http://nas.home:8082/api/v1/cast/T1');
    expect(tv.loaded.single.image, isTrue);

    // A video still converting: wait, then play it.
    expect(await ctl.show(_media(2, type: 'video')), isNull);
    expect(server.calls[2], 3);
    expect(tv.loaded.last.mime, 'video/mp4');
    expect(c.read(castProvider).preparing, isFalse);

    expect(await ctl.show(_media(3)), CastFailure.unsupported);

    // Discovery keeps running while casting, even after the viewer closes.
    ctl.close();
    expect(tv.discovering, isTrue);
    await ctl.disconnect();
    expect(c.read(castProvider).active, isFalse);
  });

  test('a newer item wins over one still preparing, and vault items are never sent', () async {
    final ctl = c.read(castProvider.notifier);
    await ctl.open();
    await ctl.connect(const CastTarget('tv1', 'TV'));
    await settle();
    CastController.prepareDelay = const Duration(milliseconds: 20);
    final video = ctl.show(_media(2, type: 'video'));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await ctl.show(_media(4));
    await video;
    expect(tv.loaded.map((l) => l.title), ['4.jpg']);

    final secret = Media(id: 5, path: '/v', name: 'v.jpg', type: 'image', vaultId: 3);
    expect(await ctl.show(secret), isNull);
    expect(server.calls.containsKey(5), isFalse);
  });

  test('the TV reports the end of a video', () async {
    final ctl = c.read(castProvider.notifier);
    await ctl.open();
    var ended = 0;
    final sub = ctl.finished.listen((_) => ended++);
    tv.finishedC.add(null);
    await settle();
    expect(ended, 1);
    await sub.cancel();
  });
}
