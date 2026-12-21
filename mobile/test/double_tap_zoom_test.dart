import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/features/viewer/viewer_logic.dart';

void main() {
  const screen = Size(400, 800);

  test('zooms at the tapped spot', () {
    // a portrait photo that fills the screen: the tapped spot stays under the finger
    final p = doubleTapZoomPosition(viewport: screen, image: const Size(1000, 2000), tap: const Offset(300, 200));
    expect(p, const Offset(-150, 300)); // (100, -200) from the center, times (1 - 2.5)
  });

  test('never moves the photo past its edges', () {
    // tapping the very corner: the photo's corner reaches the screen's corner, no further
    final p = doubleTapZoomPosition(viewport: screen, image: const Size(1000, 2000), tap: Offset.zero);
    expect(p, const Offset(300, 600));
    // a wide photo is short on a tall screen: zoomed, it is still shorter than the screen and
    // stays centered up and down
    final w = doubleTapZoomPosition(viewport: screen, image: const Size(3000, 1000), tap: const Offset(200, 100));
    expect(w.dy, 0);
  });

  group('double tap spotter', () {
    final t0 = DateTime(2026);
    DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

    test('two quick taps', () {
      final s = DoubleTapSpotter();
      s.down(const Offset(10, 10), at(0));
      expect(s.up(const Offset(10, 10), at(80)), isNull);
      s.down(const Offset(14, 12), at(200));
      expect(s.up(const Offset(14, 12), at(260)), const Offset(14, 12));
      // a third tap starts over
      s.down(const Offset(14, 12), at(400));
      expect(s.up(const Offset(14, 12), at(450)), isNull);
    });

    test('too slow, too far, a drag or a pinch is no double tap', () {
      final s = DoubleTapSpotter();
      s.down(Offset.zero, at(0));
      s.up(Offset.zero, at(50));
      s.down(Offset.zero, at(600));
      expect(s.up(Offset.zero, at(650)), isNull, reason: 'too slow');

      s.down(const Offset(200, 0), at(700));
      expect(s.up(const Offset(200, 0), at(750)), isNull, reason: 'too far from the first');

      s.down(Offset.zero, at(800));
      expect(s.up(const Offset(80, 0), at(850)), isNull, reason: 'a drag');

      s.down(Offset.zero, at(900));
      s.up(Offset.zero, at(950));
      s.down(Offset.zero, at(1000));
      s.down(const Offset(100, 100), at(1010)); // second finger
      expect(s.up(Offset.zero, at(1050)), isNull, reason: 'a pinch');
      expect(s.up(const Offset(100, 100), at(1060)), isNull);
    });
  });
}
