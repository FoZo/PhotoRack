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

/// True when the end of the loaded list is near enough to fetch more.
bool shouldLoadMore(int index, int length, {int threshold = 5}) => index >= length - threshold;
