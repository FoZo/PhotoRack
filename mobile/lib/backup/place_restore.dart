import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../api/api_client.dart';
import 'backup_logic.dart';

/// A photo or video of the phone, as far as [PlaceRestorer] needs it.
class PhonePhoto {
  const PhonePhoto({required this.id, required this.modified, required this.file, this.size, this.sentAs});
  final String id;
  final int modified;

  /// The unchanged original (the permission for the place must be there).
  final Future<File?> Function() file;

  /// Its size when known already.
  final int? size;

  /// The hash under which the backup sent it, null when it did not.
  final String? sentAs;
}

/// The hash of a whole file and of each of its blocks.
typedef FileSums = ({String sha1, List<String> blocks});

/// Blocks of 32 KB, larger for files that would have too many of them.
int placeBlockSize(int size, {int maxBlocks = 8192}) {
  var bs = 32 << 10;
  while (size > bs * maxBlocks) {
    bs *= 2;
  }
  return bs;
}

Future<FileSums> fileSums(String path, int blockSize) => Isolate.run(() {
      final f = File(path).openSync();
      try {
        final whole = _Last();
        final sink = sha1.startChunkedConversion(whole);
        final blocks = <String>[];
        final buf = Uint8List(blockSize);
        while (true) {
          var n = 0;
          while (n < blockSize) {
            final got = f.readIntoSync(buf, n);
            if (got == 0) break;
            n += got;
          }
          if (n == 0) break;
          final b = Uint8List.sublistView(buf, 0, n);
          sink.add(b);
          blocks.add(sha1.convert(b).toString());
          if (n < blockSize) break;
        }
        sink.close();
        return (sha1: whole.value.toString(), blocks: blocks);
      } finally {
        f.closeSync();
      }
    });

class _Last implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest d) => value = d;
  @override
  void close() {}
}

/// Gives photos on the server their place back. Before 1.17.0 the app got every photo with the
/// place blanked out by Android and sent it like that. The originals are still on the phone: for
/// those that have such a file on the server, only the blocks that differ are sent, and the server
/// puts them in. Albums, faces and the path stay.
class PlaceRestorer {
  PlaceRestorer({required this.api, required this.photos, required this.onChecked, required this.onRestored, this.onProgress, this.isCancelled});
  final ApiClient api;
  final List<PhonePhoto> photos;

  /// These need no further look, in later runs either.
  final Future<void> Function(List<PhonePhoto>) onChecked;

  /// The server has the original with this hash now.
  final Future<void> Function(PhonePhoto photo, String sha1, int size) onRestored;
  final void Function(int done, int total)? onProgress;
  final bool Function()? isCancelled;

  /// Whether the last [run] got through all photos.
  bool finished = false;

  static const _batch = 200;
  bool get _cancelled => isCancelled?.call() ?? false;

  /// Returns how many photos got their place back. A server that does not know this yet, a lost
  /// connection or a cancel ends it early; the next run goes on with what is left.
  Future<int> run() async {
    var restored = 0;
    var done = 0;
    onProgress?.call(0, photos.length);
    try {
      for (final chunk in batches(photos, _batch)) {
        final sizes = <PhonePhoto, int>{};
        for (final p in chunk) {
          if (_cancelled) return restored;
          final n = await _size(p);
          if (n != null && n > 0) sizes[p] = n;
        }
        final hits = sizes.isEmpty ? const <int>{} : await api.placesCheck(sizes.values.toSet().toList());
        await onChecked([for (final e in sizes.entries) if (!hits.contains(e.value)) e.key]);
        done += chunk.where((p) => !hits.contains(sizes[p])).length;
        onProgress?.call(done, photos.length);
        for (final MapEntry(key: p, value: size) in sizes.entries) {
          if (!hits.contains(size)) continue;
          if (_cancelled) return restored;
          try {
            if (await _one(p, size)) restored++;
            await onChecked([p]);
          } on ApiException catch (e) {
            // Only this photo (it changed just now, say): it is looked at again next time.
            if (e.status != 400) rethrow;
          } on FileSystemException {
            // not readable now
          }
          onProgress?.call(++done, photos.length);
        }
      }
    } on ApiException {
      return restored;
    }
    finished = true;
    return restored;
  }

  Future<int?> _size(PhonePhoto p) async {
    if ((p.size ?? 0) > 0) return p.size;
    try {
      return await (await p.file())?.length();
    } catch (_) {
      return null;
    }
  }

  Future<bool> _one(PhonePhoto p, int size) async {
    final f = await p.file();
    if (f == null) throw const FileSystemException('original file unavailable');
    final bs = placeBlockSize(size);
    final sums = await fileSums(f.path, bs);
    if (sums.sha1 == p.sentAs) return false; // it has no place on the phone either
    var r = await api.placesRestore(size: size, sha1: sums.sha1, blockSize: bs, blocks: sums.blocks);
    if (r.status == 'need') {
      final raf = await f.open();
      final data = <String, String>{};
      try {
        for (final b in r.blocks) {
          await raf.setPosition(b * bs);
          data['$b'] = base64Encode(await raf.read(bs));
        }
      } finally {
        await raf.close();
      }
      r = await api.placesRestore(size: size, sha1: sums.sha1, blockSize: bs, blocks: sums.blocks, data: data);
    }
    if (r.status != 'done') return false;
    await onRestored(p, sums.sha1, size);
    return true;
  }
}
