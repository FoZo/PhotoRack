import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/backup/place_restore.dart';

/// Has blanked out files by size, and takes the blocks that differ like the real server.
class _Server implements HttpClientAdapter {
  _Server(this.files);
  final Map<int, Uint8List> files;
  int? failAfter;
  int calls = 0;
  int sent = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    ResponseBody json(Object b, [int status = 200]) =>
        ResponseBody.fromString(jsonEncode(b), status, headers: {Headers.contentTypeHeader: ['application/json']});
    calls++;
    if (failAfter != null && calls > failAfter!) return json({'error': {'code': 'not_found', 'message': ''}}, 404);
    final d = o.data as Map;
    if (o.path == '/backup/places/check') {
      return json({'sizes': [for (final s in d['sizes'] as List) if (files.containsKey(s)) s]});
    }
    final size = d['size'] as int, bs = d['blockSize'] as int;
    final have = files[size]!;
    final blocks = d['blocks'] as List;
    final differ = [
      for (var i = 0; i < blocks.length; i++)
        if (sha1.convert(have.sublist(i * bs, (i + 1) * bs > size ? size : (i + 1) * bs)).toString() != blocks[i]) i,
    ];
    if (differ.isEmpty) return json({'status': 'none'});
    final data = d['data'] as Map?;
    if (data == null) return json({'status': 'need', 'blocks': differ});
    for (final i in differ) {
      final b = base64Decode(data['$i'] as String);
      sent += b.length;
      have.setRange(i * bs, i * bs + b.length, b);
    }
    return sha1.convert(have).toString() == d['sha1'] ? json({'status': 'done', 'restored': 1}) : json({'status': 'none'});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('places'));
  tearDown(() => dir.deleteSync(recursive: true));

  Uint8List bytes(int n, int seed) => Uint8List.fromList([for (var i = 0; i < n; i++) (i * 7 + seed + i ~/ 251) % 255 + 1]);
  Uint8List blank(Uint8List b, int from, int to) => Uint8List.fromList(b)..fillRange(from, to, 0);

  PhonePhoto photo(String id, Uint8List b, {String? sentAs}) {
    final f = File('${dir.path}/$id')..writeAsBytesSync(b);
    return PhonePhoto(id: id, modified: 1, file: () async => f, sentAs: sentAs);
  }

  Future<({int n, List<String> checked, Map<String, String> done})> run(_Server s, List<PhonePhoto> photos, {bool Function()? cancelled}) async {
    final checked = <String>[];
    final done = <String, String>{};
    final n = await PlaceRestorer(
      api: ApiClient(serverUrl: 'http://x', token: 't', dio: Dio()..httpClientAdapter = s),
      photos: photos,
      onChecked: (l) async => checked.addAll(l.map((p) => p.id)),
      onRestored: (p, sum, _) async => done[p.id] = sum,
      isCancelled: cancelled,
    ).run();
    return (n: n, checked: checked, done: done);
  }

  test('only the blocks with the place are sent; the server then has the original', () async {
    final a = bytes(200000, 1), b = bytes(150000, 2), c = bytes(90000, 3);
    final server = _Server({a.length: blank(a, 40000, 40100), c.length: Uint8List.fromList(c)});
    final r = await run(server, [photo('a', a, sentAs: 'old'), photo('b', b), photo('c', c, sentAs: '${sha1.convert(c)}')]);
    expect(r.n, 1);
    expect(r.done, {'a': '${sha1.convert(a)}'});
    expect(server.files[a.length], a);
    expect(server.sent, 32 << 10);
    expect(r.checked..sort(), ['a', 'b', 'c']); // b is not on the server, c has no place on the phone either
    expect(server.calls, 3); // one question, two offers for a; c is known to be the same
  });

  test('an older server or a lost connection leaves the rest for the next run', () async {
    final a = bytes(50000, 1), b = bytes(60000, 2);
    expect((await run(_Server({})..failAfter = 0, [photo('a', a)])).checked, isEmpty);
    final server = _Server({a.length: blank(a, 10, 20), b.length: blank(b, 10, 20)})..failAfter = 3;
    final r = await run(server, [photo('a', a), photo('b', b)]);
    expect(r.n, 1);
    expect(r.checked, ['a']);
    expect((await run(_Server({}), [photo('a', a)], cancelled: () => true)).checked, isEmpty);
  });

  test('a photo that cannot be read is skipped', () async {
    final a = bytes(50000, 1);
    final gone = PhonePhoto(id: 'x', modified: 1, size: a.length, file: () async => null);
    final r = await run(_Server({a.length: blank(a, 10, 20)}), [gone, photo('a', a)]);
    expect(r.n, 1);
    expect(r.checked, ['a']);
  });

  test('block sums', () async {
    final b = bytes(100000, 5);
    final p = photo('p', b);
    final s = await fileSums((await p.file())!.path, 32768);
    expect(s.sha1, '${sha1.convert(b)}');
    expect(s.blocks, [for (var i = 0; i < 100000; i += 32768) '${sha1.convert(b.sublist(i, i + 32768 > 100000 ? 100000 : i + 32768))}']);
    expect(placeBlockSize(3000000), 32 << 10);
    expect(placeBlockSize(4 << 30), 512 << 10);
  });
}
