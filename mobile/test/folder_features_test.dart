import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/features/albums/album_actions.dart';
import 'package:photorack/features/albums/albums_page.dart';
import 'package:photorack/ui/actions.dart';

Folder folder(String path, {bool favorite = false, int folderCount = 0, String permission = 'write', Map<String, dynamic>? vault}) => Folder.fromJson({
      'path': path,
      'name': path.split('/').last,
      'folderCount': folderCount,
      'permission': permission,
      'favorite': favorite,
      'vault': ?vault,
    });

Media media(int id, {bool favorite = false}) => Media.fromJson({
      'id': id,
      'path': '/personal/a$id.jpg',
      'name': 'a$id.jpg',
      'type': 'image',
      'favorite': favorite,
      'permission': 'write',
    });

void main() {
  group('parsing', () {
    test('Folder.favorite', () {
      expect(folder('/personal/A', favorite: true).favorite, true);
      expect(Folder.fromJson({'path': '/personal/A', 'name': 'A'}).favorite, false);
      expect(folder('/personal/A').copyWith(favorite: true).favorite, true);
    });

    test('GET /favorites returns folders next to media', () {
      final p = MediaPage.fromJson({
        'media': [
          {'id': 1, 'path': '/personal/x.jpg', 'name': 'x.jpg', 'type': 'image'}
        ],
        'total': 1,
        'folders': [
          {'path': '/personal/Trips', 'name': 'Trips', 'favorite': true}
        ],
      });
      expect(p.media.length, 1);
      expect(p.folders.single.path, '/personal/Trips');
      expect(p.folders.single.favorite, true);
      expect(MediaPage.fromJson({'media': [], 'total': 0}).folders, isEmpty);
    });

    test('Album.folders and AlbumFolder', () {
      final a = Album.fromJson({
        'id': 5,
        'name': 'Best',
        'permission': 'owner',
        'folders': [
          {'id': 7, 'name': 'Trips', 'path': '/personal/Trips', 'recursive': true, 'missing': false, 'folder': {'path': '/personal/Trips', 'name': 'Trips', 'itemCount': 3}},
          {'id': 8, 'name': 'Gone', 'path': '/personal/Gone', 'recursive': false, 'missing': true, 'folder': null},
        ],
      });
      expect(a.folders.length, 2);
      expect(a.folders[0].recursive, true);
      expect(a.folders[0].folder!.itemCount, 3);
      expect(a.folders[1].missing, true);
      expect(a.folders[1].folder, isNull);
      expect(Album.fromJson({'id': 1, 'name': 'x'}).folders, isEmpty);
      final page = AlbumPage.fromJson({
        'album': {'id': 5, 'name': 'B', 'folders': [{'id': 7, 'name': 'T', 'path': '/personal/T', 'recursive': false, 'missing': false}]},
        'media': [],
        'total': 0
      });
      expect(page.album.folders.single.id, 7);
    });
  });

  group('selection logic', () {
    test('favorite state of mixed selections', () {
      expect(FavoriteState.of([], []).can, false);
      var s = FavoriteState.of([media(1, favorite: true)], [folder('/personal/A', favorite: true)]);
      expect(s.can, true);
      expect(s.all, true);
      s = FavoriteState.of([media(1, favorite: true)], [folder('/personal/A')]);
      expect(s.all, false);
      s = FavoriteState.of([], [folder('/personal/A')]);
      expect(s.can, true);
      expect(s.all, false);
      // Virtual roots and vaults are not eligible.
      s = FavoriteState.of([], [folder('/personal')]);
      expect(s.can, false);
      expect(folderCanFavorite(folder('/personal/V', vault: {'id': 1, 'locked': true})), false);
      expect(folderCanFavorite(folder('/personal/A', permission: 'none')), false);
    });

    test('add to album is offered for folders and mixed selections, never vaults', () {
      final m = media(1);
      expect(SelectionCaps.ofSelection([], [folder('/personal/A')]).album, true);
      expect(SelectionCaps.ofSelection([m], [folder('/personal/A')]).album, true);
      expect(SelectionCaps.ofSelection([m], []).album, true);
      expect(SelectionCaps.ofSelection([], []).album, false);
      expect(SelectionCaps.ofSelection([m], [folder('/personal/V', vault: {'id': 1, 'locked': false})]).album, false);
      expect(SelectionCaps.ofSelection([], [folder('/personal')]).album, false);
    });

    test('include subfolders default', () {
      expect(defaultIncludeSubfolders([folder('/personal/A')]), false);
      expect(defaultIncludeSubfolders([folder('/personal/A'), folder('/personal/B', folderCount: 2)]), true);
      expect(defaultIncludeSubfolders([]), false);
    });

    test('favorites card count is media plus folders', () {
      final p = MediaPage([media(9)], 4, [folder('/personal/A'), folder('/personal/B')]);
      final s = FavoritesSummary.of(p);
      expect(s.count, 6);
      expect(s.cover!.id, 9);
      expect(FavoritesSummary.of(const MediaPage([], 0)).cover, isNull);
    });
  });
}
