import 'dart:io';
import 'dart:typed_data';

import 'api_client.dart';
import 'models.dart';

/// A byte range [start, endExclusive) of a file to be sent as one chunk.
class ChunkRange {
  const ChunkRange(this.start, this.endExclusive);
  final int start;
  final int endExclusive;
  int get length => endExclusive - start;

  /// Value of the Content-Range header for a file of [total] bytes.
  String contentRange(int total) => 'bytes $start-${endExclusive - 1}/$total';

  @override
  bool operator ==(Object other) => other is ChunkRange && other.start == start && other.endExclusive == endExclusive;
  @override
  int get hashCode => Object.hash(start, endExclusive);
  @override
  String toString() => 'ChunkRange($start, $endExclusive)';
}

/// Splits [size] bytes into chunks of at most [chunkSize], starting at [offset]
/// (used to resume an interrupted upload).
List<ChunkRange> planChunks(int size, int chunkSize, {int offset = 0}) {
  if (chunkSize <= 0) throw ArgumentError.value(chunkSize, 'chunkSize');
  final out = <ChunkRange>[];
  var pos = offset < 0 ? 0 : offset;
  while (pos < size) {
    final end = pos + chunkSize > size ? size : pos + chunkSize;
    out.add(ChunkRange(pos, end));
    pos = end;
  }
  return out;
}

/// Parses `{"offset":N}` hints out of a 409 conflict response.
int? offsetFromConflict(ApiException e) {
  final extra = e.extra;
  if (extra != null) {
    final o = extra['offset'];
    if (o is num) return o.toInt();
    final err = extra['error'];
    if (err is Map && err['offset'] is num) return (err['offset'] as num).toInt();
  }
  final m = RegExp(r'"?offset"?\s*[:=]\s*(\d+)').firstMatch(e.message);
  return m == null ? null : int.tryParse(m.group(1)!);
}

class UploadOutcome {
  const UploadOutcome(this.status, {this.media, this.uploadId, this.placed});
  final String status; // done | exists | skipped
  final String? placed; // see UploadInit.placed
  final Media? media;
  final String? uploadId;
}

/// Runs a resumable chunked upload of one local file.
class ChunkedUploader {
  ChunkedUploader(this.api);
  final ApiClient api;

  /// [existingUploadId] allows resuming after a restart; [onUploadId] lets the
  /// caller persist the id as soon as it is known.
  Future<UploadOutcome> upload({
    required File file,
    required String directory,
    required String filename,
    String? relativePath,
    String? sha1,
    DateTime? modifiedAt,
    bool dedupe = false,
    bool reuse = false,
    String conflict = 'rename',
    String? existingUploadId,
    void Function(int sent, int total)? onProgress,
    void Function(String uploadId)? onUploadId,
    bool Function()? isCancelled,
  }) async {
    final size = await file.length();
    String? uploadId;
    var chunkSize = 8 * 1024 * 1024;
    var offset = 0;

    if (existingUploadId != null) {
      try {
        offset = await api.uploadOffset(existingUploadId);
        uploadId = existingUploadId;
      } on ApiException catch (e) {
        if (!e.isNotFound && e.status != 410) rethrow;
      }
    }
    if (uploadId == null) {
      final init = await api.uploadInit(
        directory: directory,
        filename: filename,
        size: size,
        relativePath: relativePath,
        sha1: sha1,
        modifiedAt: modifiedAt,
        conflict: conflict,
        dedupe: dedupe,
        reuse: reuse,
      );
      if (init.status == 'exists') return UploadOutcome('exists', media: init.media, placed: init.placed);
      if (init.status == 'skipped') return const UploadOutcome('skipped');
      uploadId = init.uploadId;
      chunkSize = init.chunkSize;
      offset = init.offset;
      if (uploadId == null) throw ApiException('internal', 'Server did not return an upload id');
      onUploadId?.call(uploadId);
    }

    final raf = await file.open();
    try {
      var retriedConflict = 0;
      while (offset < size) {
        if (isCancelled?.call() ?? false) throw ApiException('cancelled', 'cancelled');
        final end = offset + chunkSize > size ? size : offset + chunkSize;
        await raf.setPosition(offset);
        final bytes = Uint8List.fromList(await raf.read(end - offset));
        try {
          offset = await api.uploadChunk(uploadId, bytes, offset, size);
          retriedConflict = 0;
        } on ApiException catch (e) {
          if (e.status == 409 && retriedConflict < 3) {
            retriedConflict++;
            offset = offsetFromConflict(e) ?? await api.uploadOffset(uploadId);
          } else {
            rethrow;
          }
        }
        onProgress?.call(offset, size);
      }
    } finally {
      await raf.close();
    }
    if (size == 0) onProgress?.call(0, 0);
    final media = await api.uploadComplete(uploadId);
    return UploadOutcome('done', media: media, uploadId: uploadId);
  }
}
