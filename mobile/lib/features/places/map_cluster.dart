import 'dart:math' as math;

import '../../api/models.dart';

/// A group of map points that fall into the same screen-space grid cell.
class MapCluster {
  MapCluster(this.points);
  final List<MapPoint> points;

  int get count => points.length;
  MapPoint get first => points.first;

  double get lat => points.map((p) => p.lat).reduce((a, b) => a + b) / points.length;
  double get lon => points.map((p) => p.lon).reduce((a, b) => a + b) / points.length;

  /// Stable key so unchanged clusters keep their widget (and loaded thumbnail).
  String get key => '${points.length}:${points.first.id}:${points.last.id}';
}

/// Web-mercator pixel coordinates at [zoom] (256 px tiles).
({double x, double y}) mercatorPixel(double lat, double lon, double zoom) {
  final scale = 256 * math.pow(2, zoom);
  final x = (lon + 180) / 360 * scale;
  final s = math.sin(lat.clamp(-85.0511, 85.0511) * math.pi / 180);
  final y = (0.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi)) * scale;
  return (x: x, y: y);
}

/// Grid clustering in screen space at [zoom]; [cellPx] is the cell size.
List<MapCluster> clusterPoints(List<MapPoint> points, double zoom, {double cellPx = 64}) {
  final cells = <String, List<MapPoint>>{};
  for (final p in points) {
    final px = mercatorPixel(p.lat, p.lon, zoom);
    final key = '${(px.x / cellPx).floor()}:${(px.y / cellPx).floor()}';
    (cells[key] ??= []).add(p);
  }
  return cells.values.map(MapCluster.new).toList();
}
