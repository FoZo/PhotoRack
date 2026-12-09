import 'dart:async';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../api/api_client.dart';
import 'vault_session.dart';

/// Image provider for vault content. Bytes live only in RAM
/// ([VaultBytesCache] + Flutter's ImageCache) and are dropped on lock; nothing
/// is ever written to disk (no cached_network_image / flutter_cache_manager).
@immutable
class VaultImage extends ImageProvider<VaultImage> {
  const VaultImage(this.api, this.url);
  final ApiClient api;
  final String url;

  @override
  Future<VaultImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture<VaultImage>(this);

  @override
  ImageStreamCompleter loadImage(VaultImage key, ImageDecoderCallback decode) {
    return MultiFrameImageStreamCompleter(
      codec: _load(key, decode),
      scale: 1.0,
      debugLabel: 'vault-image',
    );
  }

  Future<ui.Codec> _load(VaultImage key, ImageDecoderCallback decode) async {
    var bytes = VaultBytesCache.instance.get(key.url);
    if (bytes == null) {
      final res = await key.api.dio.get<List<int>>(
        key.url,
        options: Options(responseType: ResponseType.bytes, headers: {'Cache-Control': 'no-store'}),
      );
      bytes = res.data ?? const <int>[];
      if (bytes.isEmpty) throw StateError('empty vault image');
      VaultBytesCache.instance.put(key.url, bytes);
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes is Uint8List ? bytes : Uint8List.fromList(bytes));
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) => other is VaultImage && other.url == url;

  @override
  int get hashCode => url.hashCode;
}
