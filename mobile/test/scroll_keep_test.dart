import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/cast/cast.dart';
import 'package:photorack/core/providers.dart';
import 'package:photorack/core/storage.dart';
import 'package:photorack/features/folders/folders_page.dart';
import 'package:photorack/features/library/paged_media.dart';
import 'package:photorack/features/timeline/timeline_page.dart';
import 'package:photorack/features/viewer/viewer_page.dart';
import 'package:photorack/l10n/app_localizations.dart';
import 'package:photorack/ui/common.dart';
import 'package:photorack/ui/fast_scroller.dart';
import 'package:photorack/ui/keep_place.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cast_test.dart' show FakeTv;

const _count = 1500;

/// Photo 1 is the newest, one per hour.
final _photos = [
  for (var i = 0; i < _count; i++)
    {
      'id': i + 1,
      'path': '/p/$i.jpg',
      'name': '$i.jpg',
      'type': 'image',
      'permission': 'read',
      'takenAt': DateTime(2024, 3, 1).subtract(Duration(hours: i)).toIso8601String(),
    },
];

class _Server implements HttpClientAdapter {
  int calls = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    final q = o.queryParameters;
    calls++;
    List<Map<String, Object>> page(List<Map<String, Object>> all) {
      final from = (q['offset'] as int? ?? 0).clamp(0, all.length);
      return all.sublist(from, (from + (q['limit'] as int? ?? 200)).clamp(0, all.length));
    }

    Object? out;
    if (o.path == '/browse') {
      out = {
        'path': q['path'],
        'folders': <Object>[],
        'media': page(_photos),
        'total': _count,
        'rights': {'read': true},
      };
    } else if (o.path == '/timeline/buckets') {
      final n = <String, int>{};
      for (final p in _photos) {
        n.update((p['takenAt']! as String).substring(0, 7), (v) => v + 1, ifAbsent: () => 1);
      }
      out = {
        'buckets': [for (final e in n.entries) {'month': e.key, 'count': e.value}],
      };
    } else if (o.path == '/timeline') {
      final all = [for (final p in _photos) if ((p['takenAt']! as String).startsWith(q['month'] as String)) p];
      out = {'media': page(all), 'total': all.length};
    }
    return ResponseBody.fromString(jsonEncode(out ?? {'error': {'code': 'not_found', 'message': 'no'}}), out == null ? 404 : 200,
        headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late ProviderContainer c;
  late _Server server;
  var albumCalls = 0;

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester t, Widget page) async {
    SharedPreferences.setMockInitialValues({'folder_sort': 'date'});
    final prefs = LocalPrefs(await SharedPreferences.getInstance());
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(384, 832);
    addTearDown(t.view.reset);
    // Long answers are read in place: the isolate dio uses for them never ends in test time.
    final dio = Dio()
      ..httpClientAdapter = server = _Server()
      ..transformer = SyncTransformer();
    c = ProviderContainer(overrides: [
      localPrefsProvider.overrideWithValue(prefs),
      castBackendProvider.overrideWithValue(FakeTv()),
      apiProvider.overrideWithValue(ApiClient(serverUrl: 'http://x', token: 't', dio: dio)),
    ]);
    addTearDown(c.dispose);
    await t.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        scrollBehavior: const FastScrollBehavior(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: page,
      ),
    ));
    await settle(t);
  }

  Widget album({Object key = 1}) => PagedMediaScaffold(
        title: 'x',
        fetchKey: key,
        emptyIcon: Icons.abc,
        emptyTitle: 'e',
        fetch: (o, n) async {
          albumCalls++;
          return MediaPage([for (final p in _photos.skip(o).take(n)) Media.fromJson(p)], _count);
        },
      );

  ScrollController ctl(WidgetTester t) => t.widget<ScrollView>(find.byWidgetPredicate((w) => w is ScrollView && w.controller != null).first).controller!;

  /// The photos of which any part is inside the screen.
  List<int> seen(WidgetTester t) {
    final list = t.getRect(find.byWidgetPredicate((w) => w is ScrollView && w.controller != null).first);
    return [
      for (final e in find.byType(MediaTile).evaluate())
        if (t.getRect(find.byWidget(e.widget)).deflate(1).overlaps(list)) (e.widget as MediaTile).media.id,
    ]..sort();
  }

  Future<void> down(WidgetTester t, {double share = 0.8}) async {
    for (var i = 0; i < 9; i++) {
      ctl(t).jumpTo(ctl(t).position.maxScrollExtent);
      await settle(t);
    }
    ctl(t).jumpTo(ctl(t).position.maxScrollExtent * share);
    await settle(t);
  }

  Future<int> openPhoto(WidgetTester t) async {
    final ids = seen(t);
    final id = ids[ids.length ~/ 2];
    await t.tap(find.byWidgetPredicate((w) => w is MediaTile && w.media.id == id));
    await settle(t);
    expect(find.byType(ViewerPage), findsOneWidget);
    return id;
  }

  Future<void> swipe(WidgetTester t, int times) async {
    for (var i = 0; i < times; i++) {
      await t.fling(find.byType(ViewerPage), const Offset(-300, 0), 2000);
      await settle(t);
      await settle(t);
    }
  }

  Future<void> back(WidgetTester t) async {
    Navigator.of(t.element(find.byType(ViewerPage))).pop();
    await settle(t);
    expect(find.byType(ViewerPage), findsNothing);
  }

  Future<void> end(WidgetTester t) async {
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  }

  final pages = <String, Widget Function()>{
    'an album': album,
    'a folder': () => const FoldersPage(path: '/shared/a'),
    'the timeline': () => const TimelinePage(),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets('$name stays at its place when the viewer closes, also after a refresh', (t) async {
      await open(t, page());
      await down(t);
      final at = ctl(t).offset;
      expect(seen(t).first, greaterThan(900));
      final id = await openPhoto(t);
      await swipe(t, 2);
      final calls = server.calls + albumCalls;
      c.read(libraryRevisionProvider.notifier).bump(); // a favorite, a finished backup
      await settle(t);
      expect(server.calls + albumCalls, greaterThan(calls));
      await back(t);
      expect(seen(t), containsAll([id, id + 2]));
      expect(ctl(t).offset, at);
      await end(t);
    });

    testWidgets('$name shows the photo open last, also on a turned phone', (t) async {
      await open(t, page());
      await down(t);
      final id = await openPhoto(t);
      await swipe(t, 25);
      await back(t);
      expect(seen(t), contains(id + 25));

      final id2 = await openPhoto(t);
      t.view.physicalSize = const Size(832, 384);
      await settle(t);
      await back(t);
      expect(seen(t), contains(id2));

      // turned back in the list itself: the photo at the top stays on screen
      final top = seen(t).first;
      t.view.physicalSize = const Size(384, 832);
      await settle(t);
      expect(seen(t), contains(top));
      await end(t);
    });
  }

  testWidgets('other content starts with the first page again', (t) async {
    await open(t, album());
    await down(t);
    expect(ctl(t).position.maxScrollExtent, greaterThan(30000));
    await t.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        scrollBehavior: const FastScrollBehavior(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: album(key: 2),
      ),
    ));
    await t.pump();
    await t.pump();
    expect(ctl(t).position.maxScrollExtent, lessThan(12000));
    await end(t);
  });

  test('a list is filled up to its old length, not past the end', () async {
    final asked = <(int, int)>[];
    Future<List<int>> fetch(int o, int n) async {
      asked.add((o, n));
      return [for (var i = o; i < o + n && i < 2500; i++) i];
    }

    expect(firstPageLimit(0, 200), 200);
    expect(firstPageLimit(700, 200), 700);
    expect(firstPageLimit(2300, 200), 1000);
    final first = [for (var i = 0; i < 1000; i++) i];
    expect((await fillUp(first, want: 2300, total: 2500, fetch: fetch)).length, 2300);
    expect(asked, [(1000, 1000), (2000, 300)]);
    expect((await fillUp(first, want: 9000, total: 2600, fetch: fetch)).length, 2500); // fewer than announced
    asked.clear();
    expect((await fillUp(first, want: 0, total: 2500, fetch: fetch)).length, 1000);
    expect(asked, isEmpty);
  });
}
