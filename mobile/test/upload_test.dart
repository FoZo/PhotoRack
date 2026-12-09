import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/upload.dart';

/// Minimal in-memory server for the upload endpoints of API.md.
class FakeUploadServer implements HttpClientAdapter {
  final List<String> log = [];
  int offset = 0;
  int total = 0;
  final BytesBuilder received = BytesBuilder();
  bool conflictOnce = false;
  final int chunkSize;
  FakeUploadServer({this.chunkSize = 4});

  ResponseBody _json(Object body, [int status = 200]) =>
      ResponseBody.fromString(jsonEncode(body), status, headers: {Headers.contentTypeHeader: ['application/json']});

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    log.add('${o.method} ${o.path}');
    if (o.method == 'POST' && o.path == '/uploads') {
      total = (o.data as Map)['size'] as int;
      return _json({'status': 'created', 'uploadId': 'u_1', 'chunkSize': chunkSize, 'offset': 0});
    }
    if (o.method == 'PUT' && o.path == '/uploads/u_1') {
      final range = o.headers['Content-Range'] as String;
      final m = RegExp(r'bytes (\d+)-(\d+)/(\d+)').firstMatch(range)!;
      final start = int.parse(m.group(1)!);
      if (conflictOnce) {
        conflictOnce = false;
        return _json({'error': {'code': 'conflict', 'message': 'offset mismatch'}, 'offset': offset}, 409);
      }
      expect(start, offset);
      final bytes = await body!.fold<BytesBuilder>(BytesBuilder(), (b, c) => b..add(c));
      received.add(bytes.takeBytes());
      offset = int.parse(m.group(2)!) + 1;
      return _json({'offset': offset});
    }
    if (o.method == 'GET' && o.path == '/uploads/u_1') return _json({'offset': offset, 'size': total});
    if (o.method == 'POST' && o.path == '/uploads/u_1/complete') {
      return _json({'status': 'done', 'media': {'id': 77, 'path': '/personal/x.jpg', 'name': 'x.jpg', 'type': 'image'}});
    }
    return _json({'error': {'code': 'not_found', 'message': 'no'}}, 404);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('planChunks', () {
    test('splits evenly with remainder', () {
      final c = planChunks(10, 4);
      expect(c, [const ChunkRange(0, 4), const ChunkRange(4, 8), const ChunkRange(8, 10)]);
      expect(c.last.length, 2);
    });
    test('resumes from offset and handles exact multiples', () {
      expect(planChunks(8, 4, offset: 4), [const ChunkRange(4, 8)]);
      expect(planChunks(8, 4, offset: 8), isEmpty);
      expect(planChunks(0, 4), isEmpty);
    });
    test('Content-Range uses inclusive end', () {
      expect(const ChunkRange(0, 4).contentRange(10), 'bytes 0-3/10');
      expect(const ChunkRange(8, 10).contentRange(10), 'bytes 8-9/10');
    });
    test('invalid chunk size', () => expect(() => planChunks(5, 0), throwsArgumentError));
  });

  test('offsetFromConflict reads the offset from the body', () {
    expect(offsetFromConflict(ApiException('conflict', 'x', status: 409, extra: {'offset': 12})), 12);
    expect(offsetFromConflict(ApiException('conflict', 'expected offset: 7', status: 409)), 7);
    expect(offsetFromConflict(ApiException('conflict', 'no', status: 409)), isNull);
  });

  group('ChunkedUploader', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('photorack_upload'));
    tearDown(() => tmp.deleteSync(recursive: true));

    test('uploads all chunks in order and completes', () async {
      final f = File('${tmp.path}/a.bin')..writeAsBytesSync(List.generate(10, (i) => i));
      final fake = FakeUploadServer();
      final api = ApiClient(serverUrl: 'https://x.org', token: 't', dio: Dio()..httpClientAdapter = fake);
      final progress = <int>[];
      final out = await ChunkedUploader(api).upload(file: f, directory: '/personal/X', filename: 'a.bin', onProgress: (s, t) => progress.add(s));
      expect(out.status, 'done');
      expect(out.media!.id, 77);
      expect(fake.received.takeBytes(), List.generate(10, (i) => i));
      expect(progress, [4, 8, 10]);
      expect(fake.log.last, 'POST /uploads/u_1/complete');
    });

    test('recovers from a 409 using the reported offset', () async {
      final f = File('${tmp.path}/b.bin')..writeAsBytesSync(List.filled(9, 1));
      final fake = FakeUploadServer()..conflictOnce = true;
      final api = ApiClient(serverUrl: 'https://x.org', token: 't', dio: Dio()..httpClientAdapter = fake);
      final out = await ChunkedUploader(api).upload(file: f, directory: '/personal/X', filename: 'b.bin');
      expect(out.status, 'done');
      expect(fake.offset, 9);
    });

    test('resumes an existing upload id from the server offset', () async {
      final f = File('${tmp.path}/c.bin')..writeAsBytesSync(List.generate(8, (i) => i));
      final fake = FakeUploadServer()
        ..offset = 4
        ..total = 8;
      final api = ApiClient(serverUrl: 'https://x.org', token: 't', dio: Dio()..httpClientAdapter = fake);
      final out = await ChunkedUploader(api).upload(file: f, directory: '/personal/X', filename: 'c.bin', existingUploadId: 'u_1');
      expect(out.status, 'done');
      expect(fake.received.takeBytes(), [4, 5, 6, 7]);
      expect(fake.log.contains('POST /uploads'), false);
    });
  });
}
