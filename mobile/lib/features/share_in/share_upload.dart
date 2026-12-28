import 'dart:io';

import 'package:path/path.dart' as p;

import '../../api/api_client.dart';
import '../../api/upload.dart';
import '../../backup/backup_engine.dart' show sha1OfFile;
import '../../backup/backup_logic.dart';
import 'share_inbox.dart';

/// Where shared files are saved: [directory] itself, or with [device] the dated folders the
/// backup of this phone uses below it, so that a later backup finds them there.
class ShareTarget {
  const ShareTarget(this.directory, {this.device, this.layout = BackupLayout.yearMonth});
  final String directory;
  final String? device;
  final String layout;

  String get label => device == null ? directory : '$directory/$device';
}

/// One shared file on its way to the server.
class ShareItem {
  ShareItem(this.file);
  final SharedFile file;

  /// Set when it is on the server.
  int? mediaId;
  Object? error;
  String name = '';
  String? _uploadId;
}

/// Puts shared files on the server, one after the other. Running it again takes only those that
/// are not there yet and goes on where an upload was interrupted.
class ShareUploader {
  ShareUploader({required this.api, required this.source, required this.tempDir, required List<SharedFile> files, this.backedUpAs}) : items = [for (final f in files) ShareItem(f)];

  final ApiClient api;
  final ShareSource source;
  final Directory tempDir;

  /// The hash under which this phone's backup sent a file, null when it did not.
  final Future<String?> Function(SharedFile)? backedUpAs;
  final List<ShareItem> items;
  bool _cancelled = false;

  void cancel() => _cancelled = true;
  bool get cancelled => _cancelled;

  List<int> get mediaIds => {for (final i in items) ?i.mediaId}.toList();
  List<ShareItem> get failed => [for (final i in items) if (i.error != null) i];

  /// With [reuse] a photo that is already anywhere in the library is taken from there; without it
  /// a copy is put into [target].
  Future<void> run(ShareTarget target, {required bool reuse, void Function(int index, double fraction)? onProgress}) async {
    _cancelled = false;
    for (final i in items) {
      i.error = null;
    }
    await tempDir.create(recursive: true);
    // The backup folder may not exist yet; a chosen one does.
    if (target.device != null && items.any((i) => i.mediaId == null)) await api.ensureFolder(target.directory);
    for (var n = 0; n < items.length && !_cancelled; n++) {
      final item = items[n];
      if (item.mediaId != null) continue;
      onProgress?.call(n, 0);
      try {
        await _one(item, n, target, reuse, (f) => onProgress?.call(n, f));
      } on ApiException catch (e) {
        if (e.code == 'cancelled') return;
        item.error = e;
        // These stop every other file too.
        if (e.isNetwork || e.isUnauthorized || e.isAddressRefused || e.isInsufficientStorage || e.code == 'quota_exceeded' || e.code == 'too_many_requests') {
          for (final rest in items.skip(n + 1)) {
            if (rest.mediaId == null) rest.error = e;
          }
          return;
        }
      } catch (e) {
        item.error = e;
      }
    }
  }

  /// The copy the backup of this phone made, when it is not what the phone has now: until 1.17.0
  /// the app read photos without their place, so the hashes differ. A second copy of the same
  /// photo in the library would be worse than one without its place.
  Future<int?> _backedUpDifferently(SharedFile f, String name, String sum, int size, ShareTarget target) async {
    final known = await backedUpAs?.call(f);
    if (known == null || known == sum) return null;
    final have = (await api.backupCheck([sum, known])).existing;
    if (have.contains(sum) || !have.contains(known)) return null;
    final init = await api.uploadInit(directory: target.directory, filename: name, size: size, sha1: known, dedupe: true, reuse: true);
    if (init.uploadId case final id?) await api.uploadAbort(id);
    return init.media?.id;
  }

  Future<void> _one(ShareItem item, int n, ShareTarget target, bool reuse, void Function(double) onProgress) async {
    final f = item.file;
    final name = item.name = ensureFilename(f.name, 'shared_${n + 1}', mime: f.mime, isVideo: f.isVideo);
    final tmp = File(p.join(tempDir.path, '$n.part'));
    try {
      await source.copy(f, tmp.path);
      if (await tmp.length() == 0) throw const FileSystemException('empty file');
      final sum = await sha1OfFile(tmp);
      if (reuse) {
        final id = await _backedUpDifferently(f, name, sum, await tmp.length(), target);
        if (id != null) {
          item.mediaId = id;
          return;
        }
      }
      final device = target.device;
      final out = await ChunkedUploader(api).upload(
        file: tmp,
        directory: target.directory,
        filename: name,
        relativePath: device == null ? null : backupRelativePath(device, f.taken ?? DateTime.now(), name, layout: target.layout),
        sha1: sum,
        modifiedAt: f.taken,
        dedupe: true,
        reuse: reuse,
        existingUploadId: item._uploadId,
        onUploadId: (id) => item._uploadId = id,
        isCancelled: () => _cancelled,
        onProgress: (sent, total) => onProgress(total == 0 ? 1 : sent / total),
      );
      item._uploadId = null;
      item.mediaId = out.media?.id;
      if (item.mediaId == null) throw ApiException('internal', 'the server did not return the file');
    } finally {
      try {
        await tmp.delete();
      } catch (_) {}
    }
  }
}
