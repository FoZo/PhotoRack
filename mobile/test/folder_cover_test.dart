import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/models.dart';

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
}
