import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/l10n/app_localizations.dart';
import 'package:photorack/ui/fast_scroller.dart';

void main() {
  Widget app(int count, {String Function(double, double)? label}) {
    final list = ListView.builder(itemCount: count, itemExtent: 50, itemBuilder: (_, i) => Text('item $i'));
    return MaterialApp(
      scrollBehavior: const FastScrollBehavior(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: label == null ? list : FastScrollLabel(labelAt: label, child: list)),
    );
  }

  testWidgets('a long list shows the thumb while scrolling; dragging it jumps to the end', (t) async {
    await t.pumpWidget(app(1000, label: (o, max) => o >= max * 0.9 ? 'END' : 'START'));
    expect(find.byIcon(Icons.unfold_more), findsNothing); // appears once the list scrolls
    await t.drag(find.text('item 2'), const Offset(0, -300));
    await t.pump();
    final thumb = find.byIcon(Icons.unfold_more);
    final g = await t.startGesture(t.getCenter(thumb));
    await g.moveBy(const Offset(0, 5));
    await t.pump();
    await g.moveTo(Offset(t.getCenter(thumb).dx, 2000));
    await t.pump();
    expect(find.text('END'), findsOneWidget); // the label while dragging
    await g.up();
    await t.pumpAndSettle();
    expect(find.text('item 999'), findsOneWidget);
    expect(find.text('END'), findsNothing);
    // It fades out a moment after the scrolling stops.
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    final fade = t.widget<AnimatedOpacity>(find.ancestor(of: find.byIcon(Icons.unfold_more), matching: find.byType(AnimatedOpacity)));
    expect(fade.opacity, 0);
  });

  testWidgets('a short list gets no thumb', (t) async {
    await t.pumpWidget(app(20));
    await t.drag(find.text('item 2'), const Offset(0, -300));
    await t.pump();
    expect(find.byIcon(Icons.unfold_more), findsNothing);
    await t.pump(const Duration(seconds: 2));
  });
}
