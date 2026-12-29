import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/features/viewer/video_open.dart';
import 'package:video_player/video_player.dart';

class _Api extends ApiClient {
  _Api(this.answers) : super(serverUrl: 'https://photos.example.com');
  final List<Map<String, dynamic>> answers;
  final asked = <bool>[];
  final qualities = <String?>[];
  @override
  Future<PlaybackInfo> playbackFor(Media m, {bool direct = false, String? quality}) async {
    asked.add(direct);
    qualities.add(quality);
    return PlaybackInfo.fromJson(answers.removeAt(0));
  }
}

class _Player extends VideoPlayerController {
  _Player(super.url, this.size, this.disposed) : super.networkUrl();

  /// Null = cannot be opened.
  final Size? size;
  final List<String> disposed;
  @override
  Future<void> initialize() async {
    if (size == null) throw Exception('no decoder');
    value = VideoPlayerValue(duration: const Duration(seconds: 5), size: size!, isInitialized: true);
  }

  @override
  // ignore: must_call_super
  Future<void> dispose() async => disposed.add(dataSource);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final media = Media.fromJson({'id': 1, 'path': '/personal/a.mp4', 'name': 'a.mp4', 'type': 'video'});
  const original = {'status': 'ready', 'url': '/o', 'direct': true}, copy = {'status': 'ready', 'url': '/v'};

  Future<(VideoPlayerController?, _Api, List<String>, List<double>)> open(List<Map<String, dynamic>> answers, Map<String, Size?> sizes, {bool convert = false, String? quality, void Function(PlaybackInfo)? onReady}) async {
    final api = _Api([...answers]), disposed = <String>[], progress = <double>[];
    final vc = await openVideo(api, media,
        cancelled: () => false, convert: convert, quality: quality, onReady: onReady, onProgress: progress.add, poll: Duration.zero, create: (u, _) => _Player(u, sizes[u.path], disposed));
    return (vc, api, disposed, progress);
  }

  test('the original starts at once', () async {
    final (vc, api, disposed, _) = await open([original], {'/o': const Size(1920, 1080)});
    expect(vc!.dataSource, 'https://photos.example.com/o');
    expect(api.asked, [true]);
    expect(disposed, isEmpty);
  });

  test('the converted copy when the phone cannot play the original, or only its sound', () async {
    for (final size in [null, Size.zero]) {
      final (vc, api, disposed, progress) = await open([original, {'status': 'processing', 'progress': 0.4}, copy], {'/o': size, '/v': const Size(1920, 1080)});
      expect(vc!.dataSource, 'https://photos.example.com/v');
      expect(api.asked, [true, false, false]);
      expect(progress, [0.4]);
      expect(disposed, ['https://photos.example.com/o']);
    }
  });

  test('a large video: the quality is passed on, and the copy is used when the original does not open', () async {
    const large = {'status': 'ready', 'url': '/o', 'quality': 'original'}, lighter = {'status': 'ready', 'url': '/v', 'quality': '1080'};
    PlaybackInfo? opened;
    var (vc, api, _, _) = await open([lighter], {'/v': const Size(1920, 1080)}, quality: 'auto', onReady: (i) => opened = i);
    expect(api.qualities, ['auto']);
    expect(opened!.quality, '1080');
    (vc, api, _, _) = await open([large], {'/o': const Size(3840, 2160)}, onReady: (i) => opened = i);
    expect(api.qualities, [null]);
    expect(opened!.quality, 'original');
    (vc, api, _, _) = await open([large, lighter], {'/o': null, '/v': const Size(1920, 1080)});
    expect(vc!.dataSource, 'https://photos.example.com/v');
    expect(api.qualities, [null, '1080']);
    // Nothing smaller to fall back to: no endless loop.
    expect(open([large, large], {'/o': null}), throwsA(isA<Exception>()));
  });

  test('straight to the copy on request, and an error when there is none', () async {
    final (_, api, _, _) = await open([copy], {'/v': const Size(10, 10)}, convert: true);
    expect(api.asked, [false]);
    expect(open([{'status': 'failed'}], {}), throwsA(isA<VideoFailed>()));
    expect(open([copy], {'/v': null}), throwsA(isA<Exception>()));
  });
}
