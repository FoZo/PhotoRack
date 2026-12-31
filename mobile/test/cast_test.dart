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
  final failedC = StreamController<void>.broadcast();
  final playbackC = StreamController<CastPlayback>.broadcast();
  final loaded = <CastLink>[];
  final seeks = <Duration>[];
  bool discovering = false;
  bool active = false;

  @override
  bool supported = true;

  /// The TV refuses originals at once (an error from load) instead of reporting it later.
  bool refuseOriginals = false;

  @override
  Future<bool> init() async => ok;
  @override
  Stream<List<CastTarget>> get devices => devicesC.stream;
  @override
  Stream<String?> get connected => connectedC.stream;
  @override
  Stream<void> get finished => finishedC.stream;
  @override
  Stream<void> get failed => failedC.stream;
  @override
  Stream<CastPlayback> get playback => playbackC.stream;
  @override
  Future<void> startDiscovery({bool active = false}) async {
    discovering = true;
    this.active = active;
  }

  @override
  Future<void> stopDiscovery() async => discovering = false;
  @override
  Future<String?> probe() async => 'Android 17 (37) · mDNS 0';
  @override
  Future<bool> connect(CastTarget t) async {
    connectedC.add(t.name);
    return true;
  }

  @override
  Future<void> disconnect() async => connectedC.add(null);
  @override
  Future<void> load(CastLink link) async {
    if (refuseOriginals && link.direct) throw Exception('LOAD_FAILED');
    loaded.add(link);
  }
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seek(Duration to) async => seeks.add(to);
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
    // 6 is an HEVC video: its original first, the converted copy when asked for
    if (id == 6) {
      final convert = o.queryParameters['convert'] == '1';
      return _json({'status': 'ready', 'path': '/api/v1/cast/T6${convert ? 'v' : 'o'}', 'mime': 'video/mp4', 'title': '6.mp4', 'image': false, 'direct': !convert});
    }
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

  test('the button is there before a TV is found', () async {
    final ctl = c.read(castProvider.notifier);
    expect(c.read(castProvider).supported, isTrue);
    await ctl.open();
    expect(tv.discovering, isTrue);
    tv.devicesC.add([const CastTarget('tv1', 'Living room')]);
    await settle();
    expect(c.read(castProvider).devices.single.name, 'Living room');
    ctl.close();
    expect(tv.discovering, isFalse);
  });

  test('no button on a device that cannot cast', () {
    tv.supported = false;
    expect(c.read(castProvider).supported, isFalse);
  });

  test('searches harder only while the list of TVs is open', () async {
    final ctl = c.read(castProvider.notifier);
    await ctl.open();
    expect(tv.active, isFalse);
    await ctl.scan();
    expect(tv.active, isTrue);
    ctl.endScan();
    expect(tv.active, isFalse);
    expect(tv.discovering, isTrue);

    // a TV was chosen: the search calms down when it answers, not while it connects
    await ctl.scan();
    final connecting = ctl.connect(const CastTarget('tv1', 'Living room'));
    ctl.endScan();
    expect(tv.active, isTrue);
    await connecting;
    await settle();
    expect(c.read(castProvider).connectedTo, 'Living room');
    expect(tv.active, isFalse);
  });

  test('does not search while the app is not on screen, and keeps a connected TV', () async {
    final ctl = c.read(castProvider.notifier);
    await ctl.open();
    expect(tv.discovering, isTrue);
    ctl.hidden();
    expect(tv.discovering, isFalse);
    ctl.shown();
    expect(tv.discovering, isTrue);
    // The viewer closed meanwhile: nothing to search for.
    ctl.hidden();
    ctl.close();
    ctl.shown();
    expect(tv.discovering, isFalse);

    await ctl.open();
    await ctl.connect(const CastTarget('1', 'TV'));
    await settle();
    ctl.hidden();
    expect(tv.discovering, isTrue);
    // The TV went away while the app was hidden.
    tv.connectedC.add(null);
    await settle();
    expect(tv.discovering, isFalse);
  });

  test('tries again when casting could not start', () async {
    tv.ok = false;
    final ctl = c.read(castProvider.notifier);
    await ctl.open();
    expect(c.read(castProvider).startFailed, isTrue);
    tv.ok = true;
    await ctl.scan();
    expect(c.read(castProvider).startFailed, isFalse);
    expect(c.read(castProvider).available, isTrue);
    expect(tv.active, isTrue);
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

  test('an original the TV cannot play is replaced by the converted copy', () async {
    final ctl = c.read(castProvider.notifier);
    await ctl.open();
    await ctl.connect(const CastTarget('tv1', 'TV'));
    await settle();
    expect(await ctl.show(_media(6, type: 'video')), isNull);
    expect(tv.loaded.single.url, 'http://nas.home:8082/api/v1/cast/T6o');
    expect(tv.loaded.single.direct, isTrue);

    tv.failedC.add(null); // the TV reports an error a moment later
    for (var i = 0; i < 200 && tv.loaded.length < 2; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10)); // longer on a busy computer
    }
    expect(tv.loaded.map((l) => l.url!.split('/').last), ['T6o', 'T6v']);

    // A later error (of the converted copy) does not ask again.
    tv.failedC.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(tv.loaded, hasLength(2));

    // Refused at once: straight to the converted copy.
    tv.refuseOriginals = true;
    expect(await ctl.show(_media(6, type: 'video')), isNull);
    expect(tv.loaded.last.url, 'http://nas.home:8082/api/v1/cast/T6v');
  });

  test('seeking goes to the TV', () async {
    final ctl = c.read(castProvider.notifier);
    await ctl.open();
    await ctl.seek(const Duration(seconds: 42));
    expect(tv.seeks, [const Duration(seconds: 42)]);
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
