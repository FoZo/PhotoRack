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

import 'cast_test.dart' show CastServer, FakeTv;

void main() {
  // All buttons of the viewer's top bar fit on small phones, also for a photo with a RAW file.
  for (final width in [320.0, 360.0, 411.0]) {
    testWidgets('the top bar fits a screen $width wide', (t) async {
      SharedPreferences.setMockInitialValues({'viewer_tools': true});
      final prefs = LocalPrefs(await SharedPreferences.getInstance());
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width, 850);
      addTearDown(t.view.reset);
      final m = Media.fromJson({'id': 1, 'path': '/p/a.jpg', 'name': 'IMG_20261226_120000.jpg', 'type': 'image', 'permission': 'read', 'rawId': 9});
      expect(m.rawId, 9);
      await t.pumpWidget(ProviderScope(
        overrides: [
          localPrefsProvider.overrideWithValue(prefs),
          castBackendProvider.overrideWithValue(FakeTv()),
          apiProvider.overrideWithValue(ApiClient(serverUrl: 'http://x', token: 't', dio: Dio()..httpClientAdapter = CastServer())),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ViewerPage(items: [m], index: 0),
        ),
      ));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      expect(find.byIcon(Icons.cast), findsOneWidget);
      for (final b in find.byType(IconButton).evaluate()) {
        expect((b.renderObject! as RenderBox).localToGlobal(Offset.zero).dx + b.size!.width, lessThanOrEqualTo(width));
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
