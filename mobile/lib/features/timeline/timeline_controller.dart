import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/models.dart';
import '../../core/providers.dart';

class TimelineState {
  const TimelineState({
    this.scope = 'all',
    this.type,
    this.buckets = const [],
    this.months = const {},
    this.stale = const {},
    this.loading = true,
    this.error,
    this.version = 0,
  });
  final String scope;

  /// Media type filter: null = all, 'image' or 'video'.
  final String? type;
  final List<TimelineBucket> buckets;
  final Map<String, List<Media>> months;

  /// Months that are loaded but should be refetched when they come into view.
  final Set<String> stale;
  final bool loading;
  final Object? error;

  /// Incremented on every change so the UI can cache derived row layouts.
  final int version;

  TimelineState copyWith({
    String? scope,
    List<TimelineBucket>? buckets,
    Map<String, List<Media>>? months,
    Set<String>? stale,
    bool? loading,
    Object? error,
    bool clearError = false,
  }) =>
      TimelineState(
        scope: scope ?? this.scope,
        type: type, // the filter is changed only by setType, which builds a new state
        buckets: buckets ?? this.buckets,
        months: months ?? this.months,
        stale: stale ?? this.stale,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
        version: version + 1,
      );
}

class TimelineController extends Notifier<TimelineState> {
  final Set<String> _inFlight = {};
  int _epoch = 0;

  /// Counts the changes of the library: an answer asked for before the last one may be out of date.
  int _change = 0;

  @override
  TimelineState build() {
    ref.listen(libraryRevisionProvider, (_, _) => reload());
    ref.listen(effectiveScopeProvider, (_, next) {
      if (next != state.scope) _applyScope(next);
    });
    final scope = ref.read(effectiveScopeProvider);
    final t = ref.read(localPrefsProvider).timelineType;
    Future.microtask(reload);
    return TimelineState(scope: scope, type: t == 'image' || t == 'video' ? t : null);
  }

  /// Changes the media type filter (persisted) and reloads.
  Future<void> setType(String? type) async {
    ref.read(localPrefsProvider).timelineType = type ?? '';
    _epoch++;
    state = TimelineState(scope: state.scope, type: type, version: state.version + 1);
    await reload();
  }

  /// Changes the shared browse scope (persisted); the listener above reloads the timeline.
  void setScope(String scope) => ref.read(browseScopeProvider.notifier).set(scope);

  Future<void> _applyScope(String scope) async {
    _epoch++;
    state = TimelineState(scope: scope, type: state.type, version: state.version + 1);
    await reload();
  }

  /// Refetches the month list. Loaded months are kept (shown stale) and
  /// refetched lazily when scrolled into view, unless [full] is set.
  Future<void> reload({bool full = false}) async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    final epoch = _epoch;
    final change = ++_change;
    try {
      final buckets = await api.timelineBuckets(scope: state.scope, type: state.type);
      if (epoch != _epoch || change != _change) return;
      final keep = <String, List<Media>>{};
      final stale = <String>{};
      if (!full) {
        for (final b in buckets) {
          final cached = state.months[b.month];
          if (cached != null) {
            keep[b.month] = cached;
            stale.add(b.month);
          }
        }
      }
      state = state.copyWith(buckets: buckets, months: keep, stale: stale, loading: false, clearError: true);
    } catch (e) {
      if (epoch != _epoch || change != _change) return;
      state = state.copyWith(loading: false, error: e);
    }
  }

  /// Takes deleted files and folders out at once; the months are loaded again only when seen.
  void removePaths(List<String> paths) {
    final gone = paths.toSet();
    bool isGone(Media m) => gone.contains(m.path) || paths.any((p) => m.path.startsWith('$p/'));
    final months = {
      for (final e in state.months.entries) e.key: e.value.any(isGone) ? [for (final m in e.value) if (!isGone(m)) m] : e.value,
    };
    state = state.copyWith(months: months);
  }

  /// Loads [month] if missing or stale.
  Future<void> ensureMonth(String month) async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    final loaded = state.months.containsKey(month);
    if (loaded && !state.stale.contains(month)) return;
    if (!_inFlight.add(month)) return;
    final epoch = _epoch;
    final change = _change;
    try {
      final items = await api.timelineMonth(month, scope: state.scope, type: state.type);
      if (epoch != _epoch) return;
      if (change != _change) {
        // The library changed while this was loading: it is asked for again when drawn. What is
        // on screen stays, as this answer may still hold photos deleted meanwhile.
        state = state.copyWith(
          months: {...state.months, if (!state.months.containsKey(month)) month: items},
          stale: {...state.stale, month},
        );
        return;
      }
      state = state.copyWith(
        months: {...state.months, month: items},
        stale: {...state.stale}..remove(month),
      );
    } catch (_) {
      if (epoch == _epoch && !loaded) {
        // Leave the placeholder; it retries on the next build.
        state = state.copyWith(stale: {...state.stale}..remove(month), months: {...state.months, month: const []});
      }
    } finally {
      _inFlight.remove(month);
    }
  }
}

final timelineProvider = NotifierProvider<TimelineController, TimelineState>(TimelineController.new);

final memoriesProvider = FutureProvider<List<Memory>>((ref) async {
  ref.watch(libraryRevisionProvider);
  final api = ref.watch(apiProvider);
  if (api == null) return const [];
  return api.memories();
});
