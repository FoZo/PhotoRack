import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/ui/common.dart';

void main() {
  Media m(int id, String? takenAt) => Media(id: id, path: '/p/$id.jpg', name: '$id.jpg', type: 'image', takenAt: takenAt == null ? null : DateTime.parse(takenAt));
  String title(DateTime d) => '${d.year}-${d.month}-${d.day}';
  String shape(List<MediaGroupOf> g) => g.map((x) => '${x.title}:${x.items.map((i) => i.id).join(',')}').join(' | ');

  test('one group per day, newest first', () {
    final g = dayGroups([m(1, '2025-04-12T15:00:00'), m(2, '2025-04-12T09:00:00'), m(3, '2025-04-03T10:00:00'), m(4, '2024-04-03T10:00:00')], title);
    expect(shape(g), '2025-4-12:1,2 | 2025-4-3:3 | 2024-4-3:4');
  });

  test('oldest first, and media without a date stay together', () {
    final g = dayGroups([m(1, '2025-03-30T10:00:00'), m(2, '2025-03-30T23:00:00'), m(3, null), m(4, null)], title);
    expect(shape(g), '2025-3-30:1,2 | :3,4');
  });

  test('empty', () => expect(dayGroups(const [], title), isEmpty));
}
