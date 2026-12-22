import 'dart:math' as math;
import 'dart:ui';

import '../../api/models.dart';

/// Allowed slideshow intervals in seconds (same as the web lightbox).
const slideshowIntervals = [3, 5, 10];

int clampSlideshowInterval(int seconds) => slideshowIntervals.contains(seconds) ? seconds : 5;

/// How long an item is shown in the slideshow before advancing. Videos return
/// null: they advance when playback ends instead of on a timer.
Duration? slideshowDelay(Media m, int seconds) => m.isVideo ? null : Duration(seconds: clampSlideshowInterval(seconds));

enum SlideStep { advance, stop }

/// What the slideshow does when the current item is done. At the last loaded
/// item it keeps going only while more items may still arrive.
SlideStep slideshowStep({required bool atEnd, required bool exhausted}) {
  if (!atEnd) return SlideStep.advance;
  return exhausted ? SlideStep.stop : SlideStep.advance;
}

/// Zoom factor after pressing a zoom button, relative to the fit scale.
double nextZoomFactor(double current, int direction, {double step = 1.5, double max = 8}) {
  final next = direction >= 0 ? current * step : current / step;
  return next.clamp(1.0, max);
}

/// How far a double tap zooms a photo, relative to its fit size.
const doubleTapZoomFactor = 2.5;

/// Where a photo zoomed [factor] times its fit size by a double tap at [tap] (from the viewport's
/// top left) goes: the tapped spot stays under the finger, but the photo never moves past its
/// edges. Returns the photo view position: the offset of the photo's center from the viewport's
/// center. [image] is the photo's size (orientation applied), null when unknown.
Offset doubleTapZoomPosition({required Size viewport, required Size? image, required Offset tap, double factor = doubleTapZoomFactor}) {
  final p = (tap - viewport.center(Offset.zero)) * (1 - factor);
  var fit = viewport;
  if (image != null && image.width > 0 && image.height > 0) {
    fit = image * math.min(viewport.width / image.width, viewport.height / image.height);
  }
  final mx = math.max(0.0, (fit.width * factor - viewport.width) / 2);
  final my = math.max(0.0, (fit.height * factor - viewport.height) / 2);
  return Offset(p.dx.clamp(-mx, mx), p.dy.clamp(-my, my));
}

/// Spots a double tap from raw pointer events, beside the photo view's own gestures: two short
/// taps of one finger close in time and place. A second finger (pinch) or a drag cancels it.
class DoubleTapSpotter {
  DoubleTapSpotter({
    this.maxGap = const Duration(milliseconds: 300),
    this.maxPress = const Duration(milliseconds: 250),
    this.slop = 24,
    this.reach = 48,
  });

  final Duration maxGap;
  final Duration maxPress;
  final double slop;
  final double reach;

  int _pointers = 0;
  bool _multi = false;
  Offset? _downAt;
  DateTime? _downTime;
  Offset? _lastTap;
  DateTime? _lastTapTime;

  void down(Offset p, DateTime t) {
    _pointers++;
    if (_pointers > 1) {
      _multi = true;
      _lastTap = null;
      return;
    }
    _multi = false;
    _downAt = p;
    _downTime = t;
  }

  /// A finger lifted: returns where the double tap was when this ends one, else null.
  Offset? up(Offset p, DateTime t) {
    _pointers = math.max(0, _pointers - 1);
    if (_multi) return null;
    final d = _downAt, dt = _downTime;
    if (d == null || dt == null || (p - d).distance > slop || t.difference(dt) > maxPress) {
      _lastTap = null;
      return null;
    }
    final last = _lastTap, lt = _lastTapTime;
    if (last != null && lt != null && t.difference(lt) <= maxGap && (p - last).distance <= reach) {
      _lastTap = null;
      return p;
    }
    _lastTap = p;
    _lastTapTime = t;
    return null;
  }

  void cancel() {
    _pointers = math.max(0, _pointers - 1);
    _lastTap = null;
  }
}

/// True when the end of the loaded list is near enough to fetch more.
bool shouldLoadMore(int index, int length, {int threshold = 5}) => index >= length - threshold;
