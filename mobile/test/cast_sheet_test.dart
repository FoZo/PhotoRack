import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/cast/cast.dart';
import 'package:photorack/cast/cast_button.dart';
import 'package:photorack/l10n/app_localizations.dart';

import 'cast_test.dart' show FakeTv;

void main() {
  Future<void> pump(WidgetTester t, FakeTv tv) => t.pumpWidget(ProviderScope(
        overrides: [castBackendProvider.overrideWithValue(tv)],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: TvCastButton()),
        ),
      ));

  testWidgets('the list of TVs says what to check when none is found', (t) async {
    final tv = FakeTv();
    await pump(t, tv);
    await t.tap(find.byIcon(Icons.cast));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(tv.active, isTrue);
    expect(find.text('Looking for TVs…'), findsOneWidget);
    expect(find.textContaining('No TV found yet'), findsNothing);
    await t.pump(const Duration(seconds: 8));
    await t.pump();
    expect(find.textContaining('No TV found yet'), findsOneWidget);
    expect(find.text('Android 17 (37) · mDNS 0'), findsOneWidget);

    tv.devicesC.add([const CastTarget('tv1', 'Living room')]);
    await t.pump();
    await t.pump();
    expect(find.text('Living room'), findsOneWidget);
    expect(find.textContaining('No TV found yet'), findsNothing);
    await t.tap(find.text('Living room'));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.cast_connected), findsOneWidget);
  });

  testWidgets('says when casting could not start', (t) async {
    await pump(t, FakeTv()..ok = false);
    await t.tap(find.byIcon(Icons.cast));
    await t.pumpAndSettle();
    expect(find.textContaining('Casting could not start'), findsOneWidget);
  });

  testWidgets('no button on a device that cannot cast', (t) async {
    await pump(t, FakeTv()..supported = false);
    expect(find.byType(IconButton), findsNothing);
  });
}
