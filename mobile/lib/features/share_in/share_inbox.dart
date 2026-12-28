import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A photo or video another app shared to PhotoRack ("Share" in the phone's gallery).
class SharedFile {
  const SharedFile({required this.uri, this.name, this.mime, this.taken, this.modified});

  /// Content address inside the app that shared it.
  final String uri;
  final String? name;
  final String? mime;
  final DateTime? taken;

  /// Seconds, as the phone's media store has it.
  final int? modified;

  /// Its id in the phone's media store, by which the backup knows it; null for files of other apps.
  String? get assetId => RegExp(r'^content://media/.+/(\d+)$').firstMatch(uri)?.group(1);

  bool get isVideo => mime?.startsWith('video/') ?? false;

  factory SharedFile.fromMap(Map<Object?, Object?> m) => SharedFile(
        uri: '${m['uri']}',
        name: m['name'] as String?,
        mime: m['mime'] as String?,
        taken: m['taken'] is int ? DateTime.fromMillisecondsSinceEpoch(m['taken'] as int) : null,
        modified: m['modified'] as int?,
      );
}

/// The Android side (ShareInbox.kt); replaced in tests.
class ShareSource {
  const ShareSource();
  static const _channel = MethodChannel('photorack/share');

  /// Calls [onIncoming] when something is shared while the app is open.
  void listen(void Function() onIncoming) {
    if (!Platform.isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'incoming') onIncoming();
    });
  }

  /// What was shared since the last call.
  Future<List<SharedFile>> take() async {
    if (!Platform.isAndroid) return const [];
    final l = await _channel.invokeListMethod<Map<Object?, Object?>>('take');
    return [for (final m in l ?? const <Map<Object?, Object?>>[]) SharedFile.fromMap(m)];
  }

  Future<Uint8List?> thumb(SharedFile f) => _channel.invokeMethod<Uint8List>('thumb', f.uri);

  /// Copies the content to [path]: the unchanged file when the app may read it, otherwise what
  /// Android gives other apps (a photo without its place).
  Future<void> copy(SharedFile f, String path) => _channel.invokeMethod<void>('copy', {'uri': f.uri, 'path': path});

  /// Goes back to the app that shared.
  Future<void> leave() => _channel.invokeMethod<void>('leave');
}

final shareSourceProvider = Provider<ShareSource>((ref) => const ShareSource());

/// The files shared to the app that wait to be shown; empty when there are none. They wait here
/// while the app starts or the user signs in.
class IncomingShare extends Notifier<List<SharedFile>> {
  @override
  List<SharedFile> build() {
    ref.read(shareSourceProvider).listen(_take);
    Future.microtask(_take);
    return const [];
  }

  Future<void> _take() async {
    try {
      final files = await ref.read(shareSourceProvider).take();
      if (files.isNotEmpty && ref.mounted) state = files;
    } catch (_) {
      // Nothing to show: the app opens as usual.
    }
  }

  void clear() => state = const [];
}

final incomingShareProvider = NotifierProvider<IncomingShare, List<SharedFile>>(IncomingShare.new);
