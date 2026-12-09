import 'dart:math' as math;
import 'dart:ui';

/// Crop geometry helpers. Rects are in normalised image fractions (0..1).
/// [imageAspect] is width / height of the image as currently displayed.
enum CropCorner { topLeft, topRight, bottomLeft, bottomRight }

const double kMinCrop = 0.05;

/// Largest centered rect with the pixel aspect [ratio] (w/h); whole image when null.
Rect initialCrop(double? ratio, double imageAspect) {
  if (ratio == null) return const Rect.fromLTWH(0, 0, 1, 1);
  // pixel aspect of a fraction rect = (w * imageAspect) / h
  var w = 1.0;
  var h = imageAspect / ratio;
  if (h > 1) {
    h = 1;
    w = ratio / imageAspect;
  }
  return Rect.fromLTWH((1 - w) / 2, (1 - h) / 2, w, h);
}

/// Moves [r] by [delta] (fractions) keeping it inside the image.
Rect moveCrop(Rect r, Offset delta) {
  final dx = (r.left + delta.dx).clamp(0.0, 1.0 - r.width);
  final dy = (r.top + delta.dy).clamp(0.0, 1.0 - r.height);
  return Rect.fromLTWH(dx, dy, r.width, r.height);
}

/// Drags [corner] of [r] to [target] (fraction coordinates). The opposite corner
/// stays fixed; with [ratio] the pixel aspect ratio is preserved.
Rect resizeCrop(Rect r, CropCorner corner, Offset target, {double? ratio, required double imageAspect}) {
  final Offset anchor = switch (corner) {
    CropCorner.topLeft => r.bottomRight,
    CropCorner.topRight => r.bottomLeft,
    CropCorner.bottomLeft => r.topRight,
    CropCorner.bottomRight => r.topLeft,
  };
  final sx = target.dx >= anchor.dx ? 1.0 : -1.0;
  final sy = target.dy >= anchor.dy ? 1.0 : -1.0;
  final maxW = sx > 0 ? 1 - anchor.dx : anchor.dx;
  final maxH = sy > 0 ? 1 - anchor.dy : anchor.dy;
  var w = math.min((target.dx - anchor.dx).abs(), maxW);
  var h = math.min((target.dy - anchor.dy).abs(), maxH);
  if (ratio != null) {
    final byW = w * imageAspect / ratio;
    if (byW <= h) {
      h = byW;
    } else {
      w = h * ratio / imageAspect;
    }
    if (h < kMinCrop || w < kMinCrop) {
      // grow to the minimum along the limiting axis
      h = math.max(h, kMinCrop);
      w = h * ratio / imageAspect;
      if (w > maxW) {
        w = maxW;
        h = w * imageAspect / ratio;
      }
      if (h > maxH) {
        h = maxH;
        w = h * ratio / imageAspect;
      }
    }
  } else {
    w = math.max(w, kMinCrop);
    h = math.max(h, kMinCrop);
    w = math.min(w, maxW);
    h = math.min(h, maxH);
  }
  final left = sx > 0 ? anchor.dx : anchor.dx - w;
  final top = sy > 0 ? anchor.dy : anchor.dy - h;
  return Rect.fromLTWH(left, top, w, h);
}

/// True when the rect is (almost) the whole image, i.e. no crop op is needed.
bool isFullCrop(Rect r) => r.left < 0.001 && r.top < 0.001 && r.width > 0.998 && r.height > 0.998;

/// Row-major 4x5 colour matrix for Flutter's ColorFilter.matrix.
/// [brightness], [contrast], [saturation] are in -100..100.
List<double> adjustMatrix(double brightness, double contrast, double saturation) {
  final s = 1 + saturation / 100;
  const lr = 0.2126, lg = 0.7152, lb = 0.0722;
  final sat = <double>[
    lr * (1 - s) + s, lg * (1 - s), lb * (1 - s),
    lr * (1 - s), lg * (1 - s) + s, lb * (1 - s),
    lr * (1 - s), lg * (1 - s), lb * (1 - s) + s,
  ];
  final c = 1 + contrast / 100;
  final offset = (brightness / 100) * 255 + 128 * (1 - c);
  return [
    sat[0] * c, sat[1] * c, sat[2] * c, 0, offset,
    sat[3] * c, sat[4] * c, sat[5] * c, 0, offset,
    sat[6] * c, sat[7] * c, sat[8] * c, 0, offset,
    0, 0, 0, 1, 0,
  ];
}

/// Aspect ratio of the image after rotating by [degrees] (multiples of 90).
double rotatedAspect(double aspect, int degrees) => (degrees ~/ 90).isOdd ? 1 / aspect : aspect;

/// Builds the API `ops` list in the order the preview applies them.
List<Map<String, dynamic>> buildImageOps({
  required int rotation,
  required bool flipH,
  required bool flipV,
  required Rect crop,
  required double brightness,
  required double contrast,
  required double saturation,
}) {
  final ops = <Map<String, dynamic>>[];
  if (rotation % 360 != 0) ops.add({'op': 'rotate', 'degrees': rotation % 360});
  if (flipH) ops.add({'op': 'flip', 'direction': 'horizontal'});
  if (flipV) ops.add({'op': 'flip', 'direction': 'vertical'});
  if (!isFullCrop(crop)) {
    ops.add({'op': 'crop', 'x': crop.left, 'y': crop.top, 'width': crop.width, 'height': crop.height});
  }
  if (brightness != 0 || contrast != 0 || saturation != 0) {
    ops.add({'op': 'adjust', 'brightness': brightness.round(), 'contrast': contrast.round(), 'saturation': saturation.round()});
  }
  return ops;
}
