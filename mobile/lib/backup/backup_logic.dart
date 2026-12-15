// Pure (platform independent) backup decision logic, unit tested.

/// What the local database remembers about one device asset.
class AssetRecord {
  const AssetRecord({
    required this.id,
    required this.modified,
    required this.size,
    this.sha1,
    this.uploaded = false,
    this.uploadId,
    this.error,
  });
  final String id;

  /// Asset modification time (seconds); a changed value invalidates the cached hash.
  final int modified;
  final int size;
  final String? sha1;
  final bool uploaded;
  final String? uploadId;
  final String? error;

  AssetRecord copyWith({String? sha1, bool? uploaded, String? uploadId, bool clearUploadId = false, String? error, bool clearError = false, int? size}) =>
      AssetRecord(
        id: id,
        modified: modified,
        size: size ?? this.size,
        sha1: sha1 ?? this.sha1,
        uploaded: uploaded ?? this.uploaded,
        uploadId: clearUploadId ? null : (uploadId ?? this.uploadId),
        error: clearError ? null : (error ?? this.error),
      );
}

/// A device asset reduced to the fields the backup logic needs.
class AssetInfo {
  const AssetInfo(this.id, this.modified, this.isVideo);
  final String id;
  final int modified;
  final bool isVideo;
}

/// True when the SHA-1 must be (re)computed: never hashed, or the asset changed.
bool needsHash(AssetRecord? rec, int assetModified) =>
    rec == null || rec.sha1 == null || rec.sha1!.isEmpty || rec.modified != assetModified;

/// True when the asset is known to be on the server and unchanged since.
bool isDone(AssetRecord? rec, int assetModified) =>
    rec != null && rec.uploaded && rec.modified == assetModified && rec.sha1 != null;

/// Removes duplicates by id (an asset can be in several albums), applies the
/// "include videos" switch and keeps first-seen order.
List<AssetInfo> selectAssets(Iterable<AssetInfo> all, {required bool includeVideos}) {
  final seen = <String>{};
  final out = <AssetInfo>[];
  for (final a in all) {
    if (!includeVideos && a.isVideo) continue;
    if (seen.add(a.id)) out.add(a);
  }
  return out;
}

/// Splits [items] in consecutive batches of at most [size].
List<List<T>> batches<T>(List<T> items, int size) {
  if (size <= 0) throw ArgumentError.value(size, 'size');
  return [for (var i = 0; i < items.length; i += size) items.sublist(i, i + size > items.length ? items.length : i + size)];
}

class ServerDiff {
  const ServerDiff(this.alreadyOnServer, this.toUpload);
  final List<AssetRecord> alreadyOnServer;
  final List<AssetRecord> toUpload;
}

/// Partitions hashed, not-yet-uploaded records by the server's `existing` answer.
ServerDiff diffWithServer(Iterable<AssetRecord> hashed, Set<String> existingSha1) {
  final have = <AssetRecord>[];
  final missing = <AssetRecord>[];
  for (final r in hashed) {
    final h = r.sha1;
    if (h == null) continue;
    (existingSha1.contains(h) ? have : missing).add(r);
  }
  return ServerDiff(have, missing);
}

class BackupCounts {
  const BackupCounts(this.total, this.backedUp);
  final int total;
  final int backedUp;
  int get remaining => total - backedUp < 0 ? 0 : total - backedUp;
  double get fraction => total == 0 ? 1 : backedUp / total;
}

BackupCounts computeCounts(List<AssetInfo> selected, Map<String, AssetRecord> records) {
  var done = 0;
  for (final a in selected) {
    if (isDone(records[a.id], a.modified)) done++;
  }
  return BackupCounts(selected.length, done);
}

/// Server-relative target below the backup folder: `<device>/<YYYY>/<MM>/<filename>`, or with
/// another [layout] (see BackupLayout) `<device>/<YYYY>/<filename>` or `<device>/<filename>`.
String backupRelativePath(String deviceName, DateTime created, String filename, {String layout = BackupLayout.yearMonth}) {
  final y = created.year.toString().padLeft(4, '0');
  final m = created.month.toString().padLeft(2, '0');
  return switch (layout) {
    BackupLayout.year => '$deviceName/$y/$filename',
    BackupLayout.none => '$deviceName/$filename',
    _ => '$deviceName/$y/$m/$filename',
  };
}

/// Normalises the configured backup folder into a virtual directory.
String backupDirectory(String backupFolder) {
  final parts = backupFolder.split('/').where((s) => s.trim().isNotEmpty).map((s) => s.trim()).toList();
  return '/personal${parts.isEmpty ? '' : '/${parts.join('/')}'}';
}

const _mimeExt = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/heic': 'heic',
  'image/heif': 'heif',
  'image/webp': 'webp',
  'image/gif': 'gif',
  'video/mp4': 'mp4',
  'video/quicktime': 'mov',
  'video/3gpp': '3gp',
};

/// Makes sure the file name has an extension; falls back to the mime type.
String ensureFilename(String? title, String id, {String? mime, bool isVideo = false}) {
  var name = (title ?? '').trim().replaceAll(RegExp(r'[\\/\x00-\x1f]'), '_');
  if (name.isEmpty) name = id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
  if (!RegExp(r'\.[A-Za-z0-9]{2,5}$').hasMatch(name)) {
    name = '$name.${_mimeExt[mime] ?? (isVideo ? 'mp4' : 'jpg')}';
  }
  return name;
}

/// Albums holding what the phone's camera takes (Android "Camera"/DCIM, iOS "Camera Roll").
bool isCameraAlbumName(String name) => const {'camera', 'camera roll', 'dcim', 'камера'}.contains(name.trim().toLowerCase());

/// Order of the backup album picker: camera albums first, then the rest by size, and the
/// "all photos" album last (it also holds screenshots and images saved by chat apps).
List<T> orderBackupAlbums<T>(Iterable<T> albums, {required String Function(T) name, required bool Function(T) isAll, required int Function(T) count}) {
  int rank(T a) => isAll(a) ? 2 : (isCameraAlbumName(name(a)) ? 0 : 1);
  final list = albums.toList();
  // Stable: equal keys keep the platform's order.
  final indexed = [for (var i = 0; i < list.length; i++) (i, list[i])];
  indexed.sort((x, y) {
    final r = rank(x.$2).compareTo(rank(y.$2));
    if (r != 0) return r;
    final c = count(y.$2).compareTo(count(x.$2));
    return c != 0 ? c : x.$1.compareTo(y.$1);
  });
  return [for (final e in indexed) e.$2];
}

/// How backed-up files are arranged below the device folder.
abstract final class BackupLayout {
  static const yearMonth = 'ym'; // <device>/2024/05/IMG.jpg
  static const year = 'y'; // <device>/2024/IMG.jpg
  static const none = 'none'; // <device>/IMG.jpg
  static const all = [yearMonth, year, none];
  static String valid(String? v) => all.contains(v) ? v! : yearMonth;
}
