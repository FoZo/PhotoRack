import 'dart:io';

import 'package:flutter_chrome_cast/flutter_chrome_cast.dart';

import '../api/models.dart';
import 'cast.dart';

/// [CastBackend] on the Google Cast SDK (Android): the TV runs Google's default media receiver,
/// which shows a photo or plays a video from a URL.
class GoogleCastBackend implements CastBackend {
  bool? _ok;

  @override
  Future<bool> init() async {
    if (_ok != null) return _ok!;
    if (!Platform.isAndroid) return _ok = false;
    try {
      _ok = await GoogleCastContext.instance.setSharedInstanceWithOptions(
          GoogleCastOptionsAndroid(appId: GoogleCastDiscoveryCriteria.kDefaultApplicationId));
    } catch (_) {
      _ok = false; // no Google Play services
    }
    return _ok!;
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
  Future<void> startDiscovery() => GoogleCastDiscoveryManager.instance.startDiscovery();

  @override
  Future<void> stopDiscovery() => GoogleCastDiscoveryManager.instance.stopDiscovery();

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
}
