import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/l10n/app_localizations.dart';
import 'package:photorack/ui/common.dart';
import 'package:photorack/ui/folder_tile.dart';

void main() {
  test('Folder reads coverCustom and keeps it in copyWith', () {
    final f = Folder.fromJson({'path': '/personal/Trips', 'name': 'Trips', 'coverId': 5, 'coverCustom': true, 'permission': 'write'});
    expect(f.coverCustom, isTrue);
    expect(f.copyWith(favorite: true).coverCustom, isTrue);
    // Older servers do not send the field.
    expect(Folder.fromJson({'path': '/personal/A', 'name': 'A'}).coverCustom, isFalse);
  });

  test('CoverFolder parses the branch entries', () {
    final c = CoverFolder.fromJson({'path': '/personal/Trips', 'name': 'Trips', 'isCover': true});
    expect(c.path, '/personal/Trips');
    expect(c.name, 'Trips');
    expect(c.isCover, isTrue);
    expect(CoverFolder.fromJson({'path': '/personal', 'name': 'Personal'}).isCover, isFalse);
  });

  testWidgets('a folder with only some accessible subfolders looks like any other', (tester) async {
    final f = Folder.fromJson({'path': '/shared/Family', 'name': 'Family', 'permission': 'none', 'coverId': 5, 'coverThumbVersion': 'v', 'folderCount': 2});
    expect(f.traverseOnly, isTrue);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: SizedBox(width: 200, height: 200, child: FolderTile(api: ApiClient(serverUrl: 'https://x.org', token: 't'), folder: f, onTap: () {})),
    ));
    await tester.pump();
    expect(find.byType(PhotoThumb), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(find.text('2 folders'), findsOneWidget);
  });
}
