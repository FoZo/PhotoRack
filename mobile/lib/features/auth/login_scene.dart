import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../ui/palette.dart';

/// Background of the sign-in page: the picture the server's administrator chose, or drawn shelves
/// (the same as on the web, web/src/pages/Auth.tsx).
class LoginScene extends ConsumerWidget {
  const LoginScene({super.key, this.pictureUrl});

  /// Null = the shelves.
  final String? pictureUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = artColors(ref.watch(colorsProvider), dark: Theme.of(context).brightness == Brightness.dark);
    final shelves = CustomPaint(painter: _ShelvesPainter(art.back, art.mist, art.photo, MediaQuery.paddingOf(context).top + 84), size: Size.infinite);
    return Stack(fit: StackFit.expand, children: [
      ColoredBox(color: art.back),
      if (pictureUrl == null)
        shelves
      else
        Align(
          alignment: Alignment.topCenter,
          child: LayoutBuilder(
            // On a phone the sheet covers the lower part, so the picture fills the upper one.
            builder: (_, box) => SizedBox(
              width: box.maxWidth,
              height: box.maxWidth < 700 ? box.maxHeight * 0.66 : box.maxHeight,
              child: Image.network(
                pictureUrl!,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => shelves,
                frameBuilder: (_, child, frame, sync) => sync ? child : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 400), child: child),
              ),
            ),
          ),
        ),
      // Keeps the name and the clock of the phone readable on any picture.
      const Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          height: 150,
          width: double.infinity,
          child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x80000000), Color(0x00000000)]))),
        ),
      ),
    ]);
  }
}

enum _Tone { paper, mist, photo }

class _Print {
  const _Print(this.base, this.x, this.w, this.h, this.tone, this.opacity, this.lean);
  final double base, x, w, h, opacity, lean;
  final _Tone tone;
}

const _prints = [
  _Print(190, 24, 54, 150, _Tone.paper, 0.16, 0),
  _Print(190, 86, 42, 118, _Tone.mist, 0.55, 0),
  _Print(190, 138, 118, 156, _Tone.photo, 1, 0),
  _Print(190, 268, 40, 104, _Tone.paper, 0.3, 0),
  _Print(190, 316, 44, 134, _Tone.paper, 0.14, 0),
  _Print(190, 376, 46, 128, _Tone.mist, 0.35, 9),
  _Print(190, 452, 124, 92, _Tone.photo, 1, 0),
  _Print(190, 604, 44, 140, _Tone.paper, 0.2, 0),
  _Print(190, 656, 44, 112, _Tone.mist, 0.45, 0),
  _Print(190, 712, 104, 148, _Tone.photo, 1, 0),
  _Print(190, 832, 48, 120, _Tone.paper, 0.14, 0),
  _Print(190, 892, 46, 136, _Tone.mist, 0.3, 8),
  _Print(190, 968, 130, 98, _Tone.photo, 1, 0),
  _Print(190, 1116, 44, 146, _Tone.paper, 0.22, 0),
  _Print(190, 1170, 44, 110, _Tone.mist, 0.5, 0),
  _Print(190, 1228, 112, 152, _Tone.photo, 1, 0),
  _Print(190, 1354, 48, 128, _Tone.paper, 0.16, 0),
  _Print(404, 16, 150, 112, _Tone.photo, 1, 0),
  _Print(404, 180, 46, 164, _Tone.paper, 0.22, 0),
  _Print(404, 234, 46, 140, _Tone.mist, 0.5, 0),
  _Print(404, 288, 46, 176, _Tone.paper, 0.12, 0),
  _Print(404, 346, 96, 124, _Tone.paper, 0.3, 0),
  _Print(404, 456, 104, 160, _Tone.photo, 1, 0),
  _Print(404, 576, 40, 112, _Tone.paper, 0.18, 0),
  _Print(404, 624, 46, 150, _Tone.mist, 0.4, 0),
  _Print(404, 684, 142, 106, _Tone.photo, 1, 0),
  _Print(404, 842, 46, 170, _Tone.paper, 0.16, 0),
  _Print(404, 896, 46, 132, _Tone.paper, 0.28, 0),
  _Print(404, 954, 46, 156, _Tone.mist, 0.45, 0),
  _Print(404, 1014, 108, 162, _Tone.photo, 1, 0),
  _Print(404, 1138, 46, 118, _Tone.paper, 0.2, 0),
  _Print(404, 1192, 46, 168, _Tone.paper, 0.12, 0),
  _Print(404, 1252, 148, 110, _Tone.photo, 1, 0),
];

class _ShelvesPainter extends CustomPainter {
  const _ShelvesPainter(this.back, this.mist, this.photo, this.top);
  final Color back, mist, photo;
  final double top;

  static const _paper = Color(0xFFF6F4F0);

  @override
  void paint(Canvas canvas, Size size) {
    // The drawing is 1400 x 430; what does not fit on the right is cut off.
    final scale = math.max(size.width / 1400, 300 / 430);
    canvas
      ..save()
      ..translate(0, top)
      ..scale(scale);
    for (final p in _prints) {
      canvas.save();
      if (p.lean != 0) {
        canvas
          ..translate(p.x, p.base)
          ..rotate(p.lean * math.pi / 180)
          ..translate(-p.x, -p.base);
      }
      final r = Rect.fromLTWH(p.x, p.base - p.h, p.w, p.h);
      if (p.tone == _Tone.photo) {
        _photo(canvas, r);
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)), Paint()..color = (p.tone == _Tone.mist ? mist : _paper).withValues(alpha: p.opacity));
      }
      canvas.restore();
    }
    for (final y in const [190.0, 404.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-40, y, 1480, 14), const Radius.circular(7)), Paint()..color = _paper.withValues(alpha: 0.9));
    }
    canvas.restore();
  }

  void _photo(Canvas canvas, Rect r) {
    canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(9)), Paint()..color = _paper);
    final i = r.deflate(8);
    double x(double t) => i.left + i.width * t;
    double y(double t) => i.top + i.height * t;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(i, const Radius.circular(5)))
      ..drawRect(i, Paint()..color = photo)
      ..drawPath(
        Path()
          ..moveTo(x(0), y(0.86))
          ..lineTo(x(0.38), y(0.5))
          ..lineTo(x(0.6), y(0.7))
          ..lineTo(x(0.8), y(0.42))
          ..lineTo(x(1), y(0.62))
          ..lineTo(x(1), y(1))
          ..lineTo(x(0), y(1))
          ..close(),
        Paint()..color = mist,
      )
      ..drawCircle(Offset(x(0.74), y(0.24)), math.min(i.width, i.height) * 0.1, Paint()..color = const Color(0xFFF2C46D))
      ..restore();
  }

  @override
  bool shouldRepaint(_ShelvesPainter old) => old.back != back || old.mist != mist || old.photo != photo || old.top != top;
}
