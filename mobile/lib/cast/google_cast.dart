import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_chrome_cast/flutter_chrome_cast.dart';

import '../api/models.dart';
import 'cast.dart';

/// [CastBackend] on the Google Cast SDK (Android): the TV runs Google's default media receiver,
/// which shows a photo or plays a video from a URL.
class GoogleCastBackend implements CastBackend {
  bool _ok = false;

  @override
  bool get supported => Platform.isAndroid;

  @override
  Future<bool> init() async {
    if (_ok) return true;
    if (!supported) return false;
    try {
      _ok = await GoogleCastContext.instance.setSharedInstanceWithOptions(
          GoogleCastOptionsAndroid(appId: GoogleCastDiscoveryCriteria.kDefaultApplicationId));
    } catch (_) {
      _ok = false; // no Google Play services, or they are not ready yet
    }
    return _ok;
  }

  @override
  Stream<List<CastTarget>> get devices => GoogleCastDiscoveryManager.instance.devicesStream
      .map((l) => [for (final d in l) CastTarget(d.deviceID, d.friendlyName, d.modelName)]);

  @override
  Stream<String?> get connected => GoogleCastSessionManager.instance.currentSessionStream.map((s) =>
      s != null && s.connectionState == GoogleCastConnectState.connected ? (s.device?.friendlyName ?? '') : null).distinct();

  @override
  Stream<void> get finished => GoogleCastRemoteMediaClient.instance.mediaStatusStream
      .where((s) => s != null && s.playerState == CastMediaPlayerState.idle && s.idleReason == GoogleCastMediaIdleReason.finished)
      .map((_) {});

  @override
  Stream<void> get failed => GoogleCastRemoteMediaClient.instance.mediaStatusStream
      .where((s) => s != null && s.playerState == CastMediaPlayerState.idle && s.idleReason == GoogleCastMediaIdleReason.error)
      .map((_) {});

  /// The position comes about once a second while playing; the status (pause, duration) when it
  /// changes. Each of them gives a new value made of both.
  @override
  Stream<CastPlayback> get playback {
    final client = GoogleCastRemoteMediaClient.instance;
    CastPlayback now() {
      final s = client.mediaStatus;
      return CastPlayback(client.playerPosition, s?.mediaInformation?.duration, s?.playerState == CastMediaPlayerState.playing);
    }

    final subs = <StreamSubscription<Object?>>[];
    late final StreamController<CastPlayback> c;
    c = StreamController<CastPlayback>(
      onListen: () {
        c.add(now());
        subs
          ..add(client.playerPositionStream.listen((_) => c.add(now())))
          ..add(client.mediaStatusStream.listen((_) => c.add(now())));
      },
      onCancel: () {
        for (final s in subs) {
          s.cancel();
        }
      },
    );
    return c.stream;
  }

  @override
  Future<void> startDiscovery({bool active = false}) => GoogleCastDiscoveryManager.instance.startDiscovery(activeScan: active);

  @override
  Future<void> stopDiscovery() => GoogleCastDiscoveryManager.instance.stopDiscovery();

  @override
  Future<String?> probe() => const MethodChannel('photorack/cast').invokeMethod<String>('probe');

  @override
  Future<bool> connect(CastTarget t) async {
    for (final d in GoogleCastDiscoveryManager.instance.devices) {
      if (d.deviceID == t.id) return GoogleCastSessionManager.instance.startSessionWithDevice(d);
    }
    return false;
  }

  @override
  Future<void> disconnect() => GoogleCastSessionManager.instance.endSessionAndStopCasting();

  @override
  Future<void> load(CastLink link) => GoogleCastRemoteMediaClient.instance.loadMedia(
        GoogleCastMediaInformationAndroid(
          contentId: link.url!,
          contentUrl: Uri.parse(link.url!),
          streamType: link.image ? CastMediaStreamType.none : CastMediaStreamType.buffered,
          contentType: link.mime ?? (link.image ? 'image/webp' : 'video/mp4'),
          metadata: link.image ? GoogleCastPhotoMediaMetadata(title: link.title) : GoogleCastGenericMediaMetadata(title: link.title),
        ),
        autoPlay: true,
      );

  @override
  Future<void> play() => GoogleCastRemoteMediaClient.instance.play();

  @override
  Future<void> pause() => GoogleCastRemoteMediaClient.instance.pause();

  @override
  Future<void> seek(Duration to) => GoogleCastRemoteMediaClient.instance.seek(GoogleCastMediaSeekOption(position: to));
}
