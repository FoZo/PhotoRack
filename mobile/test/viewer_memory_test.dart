import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/cast/cast.dart';
import 'package:photorack/core/providers.dart';
import 'package:photorack/core/storage.dart';
import 'package:photorack/features/viewer/viewer_page.dart';
import 'package:photorack/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cast_test.dart' show FakeTv;

class _Pictures implements HttpClientAdapter {
  _Pictures(this.large, this.small);
  final Uint8List large, small;
  int largeAsked = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    final lg = o.path.contains('/thumb/lg');
    if (lg) largeAsked++;
    if (!o.path.contains('/thumb/')) {
      return ResponseBody.fromString(jsonEncode({'error': {'code': 'not_found', 'message': 'no'}}), 404, headers: {Headers.contentTypeHeader: ['application/json']});
    }
    return ResponseBody.fromBytes(lg ? large : small, 200);
  }

  @override
  void close({bool force = false}) {}
}

Future<Uint8List> _png(int w, int h) async {
  final rec = ui.PictureRecorder();
  Canvas(rec).drawColor(Colors.teal, BlendMode.src);
  final img = await rec.endRecording().toImage(w, h);
  final d = await img.toByteData(format: ui.ImageByteFormat.png);
  return d!.buffer.asUint8List();
}

void main() {
  // Vault items: their pictures come through dio, so the test can serve them.
  testWidgets('swiping through a large album keeps only the pictures around the open one', (t) async {
    const w = 1280, h = 960, one = w * h * 4;
    SharedPreferences.setMockInitialValues({'viewer_tools': true});
    final prefs = LocalPrefs(await SharedPreferences.getInstance());
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(384, 832);
    addTearDown(t.view.reset);
    final server = (await t.runAsync(() async => _Pictures(await _png(w, h), await _png(40, 30))))!;
    final cache = PaintingBinding.instance.imageCache..clear();
    final old = cache.maximumSizeBytes;
    cache.maximumSizeBytes = 400 << 20;
    addTearDown(() => cache.maximumSizeBytes = old);
    final items = [
      for (var i = 0; i < 5000; i++) Media.fromVaultItem({'id': 'i$i', 'path': '/$i.jpg', 'name': '$i.jpg', 'type': 'image', 'thumbVersion': 'v', 'width': w, 'height': h}, vaultId: 1),
    ];
    final dio = Dio()..httpClientAdapter = server;
    final nav = GlobalKey<NavigatorState>();
    await t.pumpWidget(ProviderScope(
      overrides: [
        localPrefsProvider.overrideWithValue(prefs),
        castBackendProvider.overrideWithValue(FakeTv()),
        apiProvider.overrideWithValue(ApiClient(serverUrl: 'http://x', token: 't', dio: dio)),
      ],
      child: MaterialApp(
        navigatorKey: nav,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SizedBox(),
      ),
    ));
    nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => ViewerPage(items: items, index: 1000)));
    Future<void> settle() async {
      for (var i = 0; i < 4; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 12)));
        await t.pump(const Duration(milliseconds: 120));
      }
    }

    await settle();
    var most = 0;
    for (var i = 0; i < 40; i++) {
      await t.fling(find.byType(ViewerPage), const Offset(-300, 0), 2000);
      await settle();
      if (cache.currentSizeBytes > most) most = cache.currentSizeBytes;
    }
    expect(server.largeAsked, greaterThan(40));
    expect(t.takeException(), isNull);
    expect(most, lessThan(6 * one));
    expect(cache.liveImageCount, lessThan(4)); // nothing holds on to the pictures passed

    nav.currentState!.pop();
    await settle();
    await settle();
    await settle();
    expect(find.byType(ViewerPage), findsNothing);
    expect(cache.currentSizeBytes, lessThan(one)); // closed: only small ones stay
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });
}
