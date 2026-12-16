import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/features/people/person_groups.dart';

void main() {
  Media m(int id, String takenAt, String path) => Media(id: id, path: path, name: '$id.jpg', type: 'image', takenAt: DateTime.parse(takenAt));
  List<Object> shape(List<MediaGroup> gs) => [
        for (final g in gs) ...[g.title, g.items.map((e) => e.id).toList()],
      ];

  // newest first, as the server sends them
  final media = [
    m(1, '2024-05-01T00:00:00Z', '/s/b/1.jpg'),
    m(2, '2023-05-01T00:00:00Z', '/s/a/2.jpg'),
    m(3, '2022-05-01T00:00:00Z', '/s/b/3.jpg'),
    m(4, '2021-05-01T00:00:00Z', '/s/c/4.jpg'),
    m(5, '2020-05-01T00:00:00Z', ''),
  ];

  test('folders in each order, photos reachable only through an album last', () {
    expect(shape(groupByFolder(media, 'name')), [
      '/s/a',
      [2],
      '/s/b',
      [1, 3],
      '/s/c',
      [4],
      '',
      [5],
    ]);
    expect(shape(groupByFolder(media, 'newest')), [
      '/s/b',
      [1, 3],
      '/s/a',
      [2],
      '/s/c',
      [4],
      '',
      [5],
    ]);
    expect(shape(groupByFolder(media, 'oldest')), [
      '/s/c',
      [4],
      '/s/b',
      [3, 1],
      '/s/a',
      [2],
      '',
      [5],
    ]);
    expect(shape(groupByFolder(media, 'count')), [
      '/s/b',
      [1, 3],
      '/s/a',
      [2],
      '/s/c',
      [4],
      '',
      [5],
    ]);
  });

  test('a photo in two albums is in both, photos in no album last', () {
    final albums = {
      1: [const AlbumRef(7, 'Sea'), const AlbumRef(8, 'Best')],
      3: [const AlbumRef(7, 'Sea')],
    };
    expect(shape(groupByAlbum(media, albums, 'name')), [
      'Best',
      [1],
      'Sea',
      [1, 3],
      '',
      [2, 4, 5],
    ]);
    expect(shape(groupByAlbum(media, albums, 'count')), [
      'Sea',
      [1, 3],
      'Best',
      [1],
      '',
      [2, 4, 5],
    ]);
  });

  test('the albums map is read from the server reply', () {
    final p = PersonPage.fromJson({
      'person': {'id': 1, 'name': ''},
      'media': [],
      'total': 0,
      'albums': {
        '5': [
          {'id': 2, 'name': 'Sea'},
        ],
      },
    });
    expect(p.albums[5]!.single.name, 'Sea');
  });
}
