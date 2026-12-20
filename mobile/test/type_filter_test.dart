import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/l10n/app_localizations.dart';
import 'package:photorack/ui/type_filter.dart';

void main() {
  Widget app(Widget button) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(appBar: AppBar(actions: [button])),
      );

  testWidgets('picks a media type', (tester) async {
    String? picked = 'none';
    await tester.pumpWidget(app(TypeFilterButton(type: null, onType: (v) => picked = v)));
    await tester.tap(find.byType(TypeFilterButton));
    await tester.pumpAndSettle();
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Include subfolders'), findsNothing); // not offered without subfolders
    await tester.tap(find.text('Videos'));
    await tester.pumpAndSettle();
    expect(picked, 'video');
  });

  testWidgets('"All" clears the filter and the subfolders option toggles', (tester) async {
    String? picked = 'none';
    bool? sub;
    await tester.pumpWidget(app(TypeFilterButton(type: 'image', onType: (v) => picked = v, subfolders: false, onSubfolders: (v) => sub = v)));
    await tester.tap(find.byType(TypeFilterButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Include subfolders'));
    await tester.pumpAndSettle();
    expect(sub, isTrue);
    expect(picked, 'none');
    await tester.tap(find.byType(TypeFilterButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(picked, isNull);
  });
}
