import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/cast/cast.dart';
import 'package:photorack/core/providers.dart';
import 'package:photorack/core/storage.dart';
import 'package:photorack/features/timeline/timeline_page.dart';
import 'package:photorack/l10n/app_localizations.dart';
import 'package:photorack/ui/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cast_test.dart' show FakeTv;

/// A small library in one month; photos can be deleted and turned.
class _Server implements HttpClientAdapter {
  final photos = [
    for (var i = 1; i <= 6; i++)
      <String, Object?>{
        'id': i,
        'path': '/p/$i.JPG',
        'name': '$i.JPG',
        'type': 'image',
        'permission': 'write',
        'rights': {'read': true, 'create': true, 'edit': true, 'delete': true, 'move': true, 'share': true},
        'thumbVersion': 'v$i',
        'takenAt': DateTime.utc(2024, 3, 10, 12 - i).toIso8601String(),
      },
  ];

  /// What an edit does to the row: an older server gives an overwritten .JPG a new id.
  int Function(int id) idAfterEdit = (id) => id;
  final modes = <String>[];

  /// How long the photos of a month take, and how often they were asked for.
  Duration slow = Duration.zero;
  int asked = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    Object? out;
    final data = o.data;
    if (o.path == '/timeline/buckets') {
      out = {
        'buckets': [
          {'month': '2024-03', 'count': photos.length},
        ],
      };
    } else if (o.path == '/timeline') {
      asked++;
      out = {'media': [...photos], 'total': photos.length};
      if (slow > Duration.zero) await Future<void>.delayed(slow);
    } else if (o.path == '/fs/delete') {
      final paths = (data as Map)['paths'] as List;
      photos.removeWhere((p) => paths.contains(p['path']));
      out = {'trashed': paths.length};
    } else if (o.path.endsWith('/edit')) {
      final id = int.parse(o.path.split('/')[2]);
      final mode = (data as Map)['saveMode'] as String;
      modes.add(mode);
      final i = photos.indexWhere((p) => p['id'] == id);
      if (mode == 'copy') {
        out = {...photos[i], 'id': 100 + id, 'name': '${id}_edited.jpg', 'path': '/p/${id}_edited.jpg', 'category': 'image', 'thumbVersion': 'turned'};
        photos.insert(i, out as Map<String, Object?>);
      } else {
        out = photos[i] = {...photos[i], 'id': idAfterEdit(id), 'thumbVersion': 'turned'};
      }
    }
    return ResponseBody.fromString(jsonEncode(out ?? {'error': {'code': 'not_found', 'message': 'no'}}), out == null ? 404 : 200,
        headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Server server;

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester t, _Server s, {bool strip = true}) async {
    server = s;
    SharedPreferences.setMockInitialValues({'viewer_tools': true, 'viewer_strip': strip});
    final prefs = LocalPrefs(await SharedPreferences.getInstance());
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(384, 832);
    t.view.padding = const FakeViewPadding(top: 30, bottom: 24);
    addTearDown(t.view.reset);
    final dio = Dio()
      ..httpClientAdapter = s
      ..transformer = SyncTransformer();
    await t.pumpWidget(ProviderScope(
      overrides: [
        localPrefsProvider.overrideWithValue(prefs),
        castBackendProvider.overrideWithValue(FakeTv()),
        apiProvider.overrideWithValue(ApiClient(serverUrl: 'http://x', token: 't', dio: dio)),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const TimelinePage(),
      ),
    ));
    await settle(t);
  }

  Finder tile(int id) => find.byWidgetPredicate((w) => w is MediaTile && w.media.id == id);

  /// The large picture on screen: `id-version`.
  String shown(WidgetTester t) {
    final keys = [
      for (final e in find.byWidgetPredicate((w) => w.runtimeType.toString() == 'PhotoView').hitTestable().evaluate()) (e.widget.key! as ValueKey).value as String,
    ];
    expect(keys, hasLength(1));
    return keys.single.substring(1, keys.single.lastIndexOf('-'));
  }

  Future<void> end(WidgetTester t) async {
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  }

  Future<void> delete(WidgetTester t) async {
    await t.ensureVisible(find.byIcon(Icons.delete_outline)); // the bar scrolls sideways
    await t.pump();
    await t.tap(find.byIcon(Icons.delete_outline));
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(t);
  }

  Future<void> back(WidgetTester t) async {
    await t.tap(find.byIcon(Icons.arrow_back));
    await settle(t);
    await settle(t);
  }

  testWidgets('photos deleted in the viewer are gone from the timeline', (t) async {
    await open(t, _Server());
    await t.tap(tile(2));
    await settle(t);
    await delete(t);
    await delete(t);
    expect(server.photos, hasLength(4));
    await back(t);
    expect(tile(2), findsNothing);
    expect(tile(3), findsNothing);
    expect(tile(4), findsOneWidget);
    await end(t);
  });

  testWidgets('deleted photos are gone at once, while the server still answers', (t) async {
    final s = _Server();
    await open(t, s);
    s.slow = const Duration(seconds: 5);
    await t.tap(tile(2));
    await settle(t);
    await delete(t);
    await back(t);
    expect(tile(2), findsNothing);
    expect(tile(3), findsOneWidget);
    // an answer from before the next deletion does not bring that photo back
    await t.tap(tile(3));
    await settle(t);
    await delete(t);
    await back(t);
    expect(tile(3), findsNothing);
    await t.pump(const Duration(seconds: 6));
    await settle(t);
    await t.pump(const Duration(seconds: 6));
    await settle(t);
    expect(s.asked, greaterThanOrEqualTo(3)); // at the start and after each deletion
    expect(tile(3), findsNothing);
    expect(tile(4), findsOneWidget);
    await end(t);
  });

  for (final strip in [true, false]) {
    testWidgets('a message leaves the buttons free, filmstrip $strip', (t) async {
      await open(t, _Server(), strip: strip);
      await t.tap(tile(2));
      await settle(t);
      await delete(t);
      final msg = t.getRect(find.descendant(of: find.byType(SnackBar), matching: find.byType(Material)).last);
      for (final i in [Icons.delete_outline, Icons.rotate_right, Icons.expand_more]) {
        expect(t.getRect(find.ancestor(of: find.byIcon(i), matching: find.byType(IconButton)).first).top, greaterThanOrEqualTo(msg.bottom), reason: '$i');
      }
      await delete(t); // the button works while the message is there
      expect(server.photos, hasLength(4));
      await end(t);
    });
  }

  testWidgets('a turned photo is shown turned, also when it got a new id', (t) async {
    for (final newId in [2, 50]) {
      await open(t, _Server()..idAfterEdit = (_) => newId);
      await t.tap(tile(2));
      await settle(t);
      await t.tap(find.byIcon(Icons.rotate_right));
      await settle(t);
      expect(server.modes, ['overwrite']);
      expect(shown(t), '$newId-turned');
      await back(t);
      expect(tile(newId), findsOneWidget);
      expect(tile(1), findsOneWidget);
      await end(t);
    }
  });

  testWidgets('a turned RAW file opens the turned copy', (t) async {
    final s = _Server();
    s.photos[1]['category'] = 'raw';
    await open(t, s);
    await t.tap(tile(2));
    await settle(t);
    await t.tap(find.byIcon(Icons.rotate_right));
    await settle(t);
    expect(s.modes, ['copy']);
    expect(shown(t), '102-turned');
    await end(t);
  });

  testWidgets('the items of the menu are in line, on or off', (t) async {
    for (final strip in [true, false]) {
      await open(t, _Server(), strip: strip);
      await t.tap(tile(2));
      await settle(t);
      await t.tap(find.byIcon(Icons.adaptive.more));
      await settle(t);
      expect(t.getTopLeft(find.text('Filmstrip')).dx, t.getTopLeft(find.text('Rename')).dx);
      expect(find.byIcon(Icons.check), strip ? findsOneWidget : findsNothing);
      await t.tap(find.text('Filmstrip'));
      await settle(t);
      await end(t);
    }
  });
}
