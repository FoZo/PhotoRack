import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photorack/core/gallery_access.dart';
import 'package:photorack/features/backup/backup_page.dart';
import 'package:photorack/l10n/app_localizations.dart';

/// The gallery plugin of a phone: [access] is what Android gives, [afterAsking] what it gives once
/// its question about selected photos was shown again.
class _Phone {
  _Phone(this.access, {PermissionState? afterAsking}) : afterAsking = afterAsking ?? access {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('com.fluttercandies/photo_manager'), (c) async {
      calls.add(c.method);
      switch (c.method) {
        case 'requestPermissionExtend' || 'getPermissionState':
          return access.index;
      }
      return null;
    });
    askForMorePhotos = () async {
      calls.add('again');
      access = this.afterAsking;
    };
  }
  PermissionState access;
  final PermissionState afterAsking;
  final calls = <String>[];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('asks again only when Android gives selected photos', () async {
    final some = _Phone(PermissionState.limited, afterAsking: PermissionState.authorized);
    expect(await requestAllPhotos(), PermissionState.authorized);
    expect(some.calls, contains('again'));
    for (final p in [PermissionState.authorized, PermissionState.denied]) {
      final phone = _Phone(p);
      expect(await requestAllPhotos(), p);
      expect(phone.calls, isNot(contains('again')));
    }
  });

  Future<void> show(WidgetTester tester, {required bool wanted, VoidCallback? onAllowed}) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: ListView(children: [GalleryAccessCard(key: UniqueKey(), wanted: wanted, onAllowed: onAllowed ?? () {})])),
    ));
    await tester.pumpAndSettle();
  }

  const title = 'The app does not see all photos';

  testWidgets('the card goes away once all photos are allowed', (tester) async {
    _Phone(PermissionState.limited, afterAsking: PermissionState.authorized);
    var allowed = 0;
    await show(tester, wanted: false, onAllowed: () => allowed++);
    expect(find.text(title), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
    expect(allowed, 1);
  });

  testWidgets('no card with full access, or before a backup is set up', (tester) async {
    _Phone(PermissionState.authorized);
    await show(tester, wanted: true);
    expect(find.text(title), findsNothing);
    _Phone(PermissionState.denied);
    await show(tester, wanted: false);
    expect(find.text(title), findsNothing);
    await show(tester, wanted: true);
    expect(find.text(title), findsOneWidget);
  });
}
