import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/features/editor/crop_math.dart';
import 'package:photorack/features/timeline/timeline_layout.dart';
import 'package:photorack/api/models.dart';

double pixelAspect(Rect r, double imageAspect) => r.width * imageAspect / r.height;

void main() {
  group('initialCrop', () {
    test('free crop is the full image', () => expect(initialCrop(null, 1.5), const Rect.fromLTWH(0, 0, 1, 1)));
    test('1:1 on a landscape image', () {
      final r = initialCrop(1, 1.5);
      expect(pixelAspect(r, 1.5), closeTo(1, 1e-9));
      expect(r.height, 1);
      expect(r.center.dx, closeTo(0.5, 1e-9));
    });
    test('16:9 on a portrait image fits the width', () {
      final r = initialCrop(16 / 9, 0.75);
      expect(r.width, 1);
      expect(pixelAspect(r, 0.75), closeTo(16 / 9, 1e-9));
      expect(r.top, greaterThan(0));
    });
  });

  test('moveCrop clamps to the image', () {
    const r = Rect.fromLTWH(0.2, 0.2, 0.5, 0.5);
    expect(moveCrop(r, const Offset(1, 1)), const Rect.fromLTWH(0.5, 0.5, 0.5, 0.5));
    expect(moveCrop(r, const Offset(-1, -1)).topLeft, Offset.zero);
  });

  group('resizeCrop', () {
    const r = Rect.fromLTWH(0.25, 0.25, 0.5, 0.5);
    test('free resize keeps the opposite corner', () {
      final n = resizeCrop(r, CropCorner.bottomRight, const Offset(0.9, 0.8), imageAspect: 1);
      expect(n.topLeft, const Offset(0.25, 0.25));
      expect(n.right, closeTo(0.9, 1e-9));
      expect(n.bottom, closeTo(0.8, 1e-9));
    });
    test('clamps at the image border', () {
      final n = resizeCrop(r, CropCorner.topLeft, const Offset(-0.5, -0.5), imageAspect: 1);
      expect(n.left, 0);
      expect(n.top, 0);
      expect(n.bottomRight, const Offset(0.75, 0.75));
    });
    test('dragging past the anchor flips the rect', () {
      final n = resizeCrop(r, CropCorner.bottomRight, const Offset(0.1, 0.1), imageAspect: 1);
      expect(n.right, closeTo(0.25, 1e-9));
      expect(n.left, closeTo(0.1, 1e-9));
    });
    test('fixed ratio is preserved', () {
      final n = resizeCrop(r, CropCorner.bottomRight, const Offset(0.95, 0.6), ratio: 16 / 9, imageAspect: 1.5);
      expect(pixelAspect(n, 1.5), closeTo(16 / 9, 1e-6));
      expect(n.left, closeTo(0.25, 1e-9));
      expect(n.right, lessThanOrEqualTo(1.0));
      expect(n.bottom, lessThanOrEqualTo(1.0));
    });
    test('enforces a minimum size', () {
      final n = resizeCrop(r, CropCorner.bottomRight, const Offset(0.26, 0.26), imageAspect: 1);
      expect(n.width, greaterThanOrEqualTo(kMinCrop - 1e-9));
      expect(n.height, greaterThanOrEqualTo(kMinCrop - 1e-9));
    });
  });

  test('rotatedAspect swaps on quarter turns', () {
    expect(rotatedAspect(2, 0), 2);
    expect(rotatedAspect(2, 90), 0.5);
    expect(rotatedAspect(2, 180), 2);
    expect(rotatedAspect(2, 270), 0.5);
  });

  test('adjustMatrix identity and bounds', () {
    final m = adjustMatrix(0, 0, 0);
    expect(m.length, 20);
    for (final i in [0, 6, 12, 18]) {
      expect(m[i], closeTo(1, 1e-9));
    }
    expect(m[4], closeTo(0, 1e-9));
    final bright = adjustMatrix(100, 0, 0);
    expect(bright[4], closeTo(255, 1e-9));
    final gray = adjustMatrix(0, 0, -100);
    expect(gray[0], closeTo(gray[5], 1e-9) );
    expect(gray[0] + gray[1] + gray[2], closeTo(1, 1e-9));
  });

  test('buildImageOps emits ops in order and omits no-ops', () {
    expect(buildImageOps(rotation: 0, flipH: false, flipV: false, crop: const Rect.fromLTWH(0, 0, 1, 1), brightness: 0, contrast: 0, saturation: 0), isEmpty);
    final ops = buildImageOps(rotation: 90, flipH: true, flipV: false, crop: const Rect.fromLTWH(0.1, 0.05, 0.8, 0.9), brightness: 10, contrast: -5, saturation: 20);
    expect(ops.map((o) => o['op']), ['rotate', 'flip', 'crop', 'adjust']);
    expect(ops[0]['degrees'], 90);
    expect(ops[1]['direction'], 'horizontal');
    expect(ops[2]['width'], 0.8);
    expect(ops[3]['saturation'], 20);
  });

  group('timeline layout', () {
    Media m(int id, String takenAt) => Media(id: id, path: '/p/$id.jpg', name: '$id.jpg', type: 'image', takenAt: DateTime.parse(takenAt));

    test('nextColumns steps through 3/4/5/7', () {
      expect(nextColumns(4, -1), 3);
      expect(nextColumns(3, -1), 3);
      expect(nextColumns(5, 1), 7);
      expect(nextColumns(7, 1), 7);
      expect(nextColumns(6, 1), 5);
    });

    test('groupByDay splits consecutive days', () {
      final g = groupByDay([m(1, '2024-07-02T12:00:00'), m(2, '2024-07-02T08:00:00'), m(3, '2024-07-01T09:00:00')]);
      expect(g.map((e) => e.length), [2, 1]);
    });

    test('layout uses placeholders for unloaded months and maps offsets to months', () {
      final layout = buildLayout(
        buckets: const [TimelineBucket('2024-07', 10), TimelineBucket('2024-06', 3)],
        months: {'2024-07': [for (var i = 0; i < 5; i++) m(i, '2024-07-0${i + 1}T10:00:00')]},
        columns: 4,
        cell: 100,
      );
      // month header + (5 days: header + row each) + month header + 1 placeholder row
      expect(layout.rows.whereType<DayHeaderRow>().length, 5);
      expect(layout.rows.whereType<PlaceholderRow>().length, 1);
      expect(layout.total, closeTo(56 + 5 * (40 + 102) + 56 + 102, 1e-9));
      expect(layout.monthAt(0), '2024-07');
      expect(layout.monthAt(layout.total - 1), '2024-06');
      expect(layout.rowAt(0), 0);
    });
  });
}
