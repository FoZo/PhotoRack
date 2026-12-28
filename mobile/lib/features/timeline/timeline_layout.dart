import '../../api/models.dart';

/// Flat row model of the timeline list. Every row has a known height so the
/// list can use `itemExtentBuilder` and the scroller can map offsets to months.
sealed class TimelineRow {
  const TimelineRow(this.month);
  final String month;
}

class MemoriesRow extends TimelineRow {
  const MemoriesRow() : super('');
}

/// Zoom level of the timeline: how items are grouped under headers.
enum TimelineZoom {
  years,
  months,
  days;

  static TimelineZoom parse(String? v) => TimelineZoom.values.firstWhere((e) => e.name == v, orElse: () => TimelineZoom.days);
}

/// Next zoom level when pinching: [direction] -1 zooms in (towards days),
/// +1 zooms out (towards years). Clamped at both ends.
TimelineZoom nextZoom(TimelineZoom current, int direction) {
  final i = (current.index - direction).clamp(0, TimelineZoom.values.length - 1);
  return TimelineZoom.values[i];
}

/// Columns used at [zoom] given the user's base column count (used for days).
int columnsForZoom(TimelineZoom zoom, int baseColumns) => switch (zoom) {
      TimelineZoom.days => baseColumns,
      TimelineZoom.months => (baseColumns + 1).clamp(4, 7),
      TimelineZoom.years => 7,
    };

/// "2024" from "2024-07".
String yearOfMonth(String month) => month.length >= 4 ? month.substring(0, 4) : month;

/// Total photo count per year, in the order of [buckets] (newest first).
Map<String, int> countsByYear(List<TimelineBucket> buckets) {
  final out = <String, int>{};
  for (final b in buckets) {
    out.update(yearOfMonth(b.month), (v) => v + b.count, ifAbsent: () => b.count);
  }
  return out;
}

class YearHeaderRow extends TimelineRow {
  const YearHeaderRow(super.month, this.year, this.count);
  final String year;
  final int count;
}

class MonthHeaderRow extends TimelineRow {
  const MonthHeaderRow(super.month, this.count);
  final int count;
}

class DayHeaderRow extends TimelineRow {
  const DayHeaderRow(super.month, this.day, this.items);
  final DateTime day;
  final List<Media> items;
}

class MediaRowData extends TimelineRow {
  const MediaRowData(super.month, this.items, this.firstIndexInMonth);
  final List<Media> items;
  final int firstIndexInMonth;
}

class PlaceholderRow extends TimelineRow {
  const PlaceholderRow(super.month);
}

class RowLayout {
  RowLayout(this.rows, this.offsets, this.heights);
  final List<TimelineRow> rows;

  /// Prefix sums: offsets[i] is the start of row i; offsets.last is the total extent.
  final List<double> offsets;
  final List<double> heights;

  double get total => offsets.last;

  /// Index of the row containing scroll [offset].
  int rowAt(double offset) {
    var lo = 0;
    var hi = rows.length - 1;
    if (hi < 0) return 0;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (offsets[mid] <= offset) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  /// The start of the row that shows the media [id]; null when it is not loaded.
  double? offsetOf(int id) {
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      if (r is MediaRowData && r.items.any((m) => m.id == id)) return offsets[i];
    }
    return null;
  }

  /// The first media at or below [offset], within the same month; null when it is not loaded yet.
  int? mediaAt(double offset) {
    if (rows.isEmpty) return null;
    final first = rowAt(offset);
    for (var i = first; i < rows.length; i++) {
      final r = rows[i];
      if (r is MediaRowData) return r.items.first.id;
      if (r is PlaceholderRow) return null;
    }
    return null;
  }

  String monthAt(double offset) {
    if (rows.isEmpty) return '';
    for (var i = rowAt(offset); i < rows.length; i++) {
      if (rows[i].month.isNotEmpty) return rows[i].month;
    }
    return '';
  }
}

DateTime _dayOf(Media m) {
  final d = m.displayDate;
  return DateTime(d.year, d.month, d.day);
}

/// Splits [items] into consecutive per-day groups (items are sorted newest first).
List<List<Media>> groupByDay(List<Media> items) {
  final out = <List<Media>>[];
  DateTime? cur;
  for (final m in items) {
    final d = _dayOf(m);
    if (cur == null || d != cur) {
      out.add([]);
      cur = d;
    }
    out.last.add(m);
  }
  return out;
}

RowLayout buildLayout({
  required List<TimelineBucket> buckets,
  required Map<String, List<Media>> months,
  required int columns,
  required double cell,
  bool memories = false,
  TimelineZoom zoom = TimelineZoom.days,
  double memoriesHeight = 168,
  double monthHeaderHeight = 56,
  double dayHeaderHeight = 40,
}) {
  final rows = <TimelineRow>[];
  final heights = <double>[];
  void add(TimelineRow r, double h) {
    rows.add(r);
    heights.add(h);
  }

  final rowHeight = cell + 2;
  final yearCounts = countsByYear(buckets);
  String? lastYear;
  if (memories) add(const MemoriesRow(), memoriesHeight);
  for (final b in buckets) {
    final year = yearOfMonth(b.month);
    switch (zoom) {
      case TimelineZoom.years:
        if (year != lastYear) add(YearHeaderRow(b.month, year, yearCounts[year] ?? 0), monthHeaderHeight);
      case TimelineZoom.months:
      case TimelineZoom.days:
        add(MonthHeaderRow(b.month, b.count), monthHeaderHeight);
    }
    lastYear = year;
    final items = months[b.month];
    if (items == null) {
      final n = (b.count / columns).ceil().clamp(1, 1 << 20);
      for (var i = 0; i < n; i++) {
        add(PlaceholderRow(b.month), rowHeight);
      }
      continue;
    }
    var index = 0;
    final groups = zoom == TimelineZoom.days ? groupByDay(items) : [items];
    for (final group in groups) {
      if (group.isEmpty) continue;
      if (zoom == TimelineZoom.days) add(DayHeaderRow(b.month, _dayOf(group.first), group), dayHeaderHeight);
      for (var i = 0; i < group.length; i += columns) {
        final end = i + columns > group.length ? group.length : i + columns;
        add(MediaRowData(b.month, group.sublist(i, end), index + i), rowHeight);
      }
      index += group.length;
    }
  }
  final offsets = List<double>.filled(rows.length + 1, 0);
  for (var i = 0; i < rows.length; i++) {
    offsets[i + 1] = offsets[i] + heights[i];
  }
  return RowLayout(rows, offsets, heights);
}

/// Next column count when pinching: -1 zooms in (fewer columns), +1 zooms out.
int nextColumns(int current, int direction, {List<int> steps = const [3, 4, 5, 7]}) {
  final i = steps.indexOf(current);
  final base = i < 0 ? 1 : i;
  return steps[(base + direction).clamp(0, steps.length - 1)];
}
