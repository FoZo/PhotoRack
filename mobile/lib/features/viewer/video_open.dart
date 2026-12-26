import 'dart:ui';

import 'package:video_player/video_player.dart';

import '../../api/api_client.dart';
import '../../api/models.dart';

/// The server could not prepare the video.
class VideoFailed implements Exception {
  const VideoFailed();
}

/// Opens a video for playing. The original is tried first when phones usually play it (HEVC, what
/// they record themselves), so that it starts at once; if this phone cannot, or with
/// [convert], a copy converted by the server is used, and [onProgress] tells how far that is.
/// Null when [cancelled] became true meanwhile.
Future<VideoPlayerController?> openVideo(
  ApiClient api,
  Media media, {
  required bool Function() cancelled,
  void Function(double progress)? onProgress,
  bool convert = false,
  VideoPlayerController Function(Uri url, Map<String, String> headers)? create,
  Duration poll = const Duration(seconds: 2),
}) async {
  var direct = !convert;
  while (!cancelled()) {
    final info = await api.playbackFor(media, direct: direct);
    if (cancelled()) return null;
    if (info.ready) {
      final url = Uri.parse(api.absoluteUrl(info.url!));
      final vc = create != null ? create(url, api.authHeaders) : VideoPlayerController.networkUrl(url, httpHeaders: api.authHeaders);
      try {
        await vc.initialize();
        // Only the sound was understood.
        if (info.direct && vc.value.size == Size.zero) throw const VideoFailed();
      } catch (_) {
        await vc.dispose();
        if (!info.direct) rethrow;
        direct = false;
        continue;
      }
      if (cancelled()) {
        await vc.dispose();
        return null;
      }
      return vc;
    }
    if (!info.processing) throw const VideoFailed();
    onProgress?.call(info.progress);
    await Future<void>.delayed(poll);
  }
  return null;
}
