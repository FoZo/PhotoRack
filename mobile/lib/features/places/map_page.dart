import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';
import '../../ui/scope_menu.dart';
import '../viewer/viewer_page.dart';
import 'map_cluster.dart';

const osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const osmUserAgentPackage = 'com.photorack.app';

/// OSM tile layer with the required user agent.
TileLayer osmTileLayer() => TileLayer(
      urlTemplate: osmTileUrl,
      userAgentPackageName: osmUserAgentPackage,
      maxNativeZoom: 19,
    );

Widget osmAttribution(BuildContext context) => SimpleAttributionLayer.singleLink(
      text: context.l.osmAttribution,
      onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright'), mode: LaunchMode.externalApplication),
    );

class MapPage extends ConsumerStatefulWidget {
  const MapPage({super.key, this.center, this.zoom});
  final LatLng? center;
  final double? zoom;

  @override
  ConsumerState<MapPage> createState() => _MapPageState();
}

class _MapPageState extends ConsumerState<MapPage> {
  final _controller = MapController();
  List<MapPoint> _points = const [];
  bool _loading = true;
  Object? _error;
  double _zoom = 3;
  List<MapCluster> _clusters = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await ref.read(apiProvider)!.mapResult(scope: ref.read(effectiveScopeProvider));
      final pts = res.points;
      if (!mounted) return;
      if (res.truncated) showSnack(context, context.l.mapTruncated);
      setState(() {
        _points = pts;
        _loading = false;
        _error = null;
        _clusters = clusterPoints(pts, _zoom);
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  void _onCamera(MapCamera cam) {
    final z = cam.zoom;
    if ((z - _zoom).abs() < 0.05 && _clusters.isNotEmpty) return;
    setState(() {
      _zoom = z;
      _clusters = clusterPoints(_points, z);
    });
  }

  Future<void> _tap(MapCluster c) async {
    final api = ref.read(apiProvider)!;
    if (c.count > 1 && _zoom < 17) {
      final bounds = LatLngBounds.fromPoints([for (final p in c.points) LatLng(p.lat, p.lon)]);
      final same = bounds.north == bounds.south && bounds.east == bounds.west;
      if (!same) {
        _controller.fitCamera(CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(60), maxZoom: 18));
        return;
      }
    }
    try {
      final ids = c.points.map((p) => p.id).toList();
      final first = await Future.wait(ids.take(100).map((i) => api.mediaDetail(i).then((d) => d.media)));
      var next = 100;
      if (!mounted) return;
      await openViewer(context, items: first, index: 0, loadMore: () async {
        if (next >= ids.length) return const [];
        final chunk = ids.sublist(next, (next + 100).clamp(0, ids.length));
        next += chunk.length;
        return Future.wait(chunk.map((i) => api.mediaDetail(i).then((d) => d.media)));
      });
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(apiProvider);
    ref.listen(effectiveScopeProvider, (_, _) {
      setState(() => _loading = true);
      _load();
    });
    if (api == null) return const LoadingView();
    Widget body;
    if (_loading) {
      body = const LoadingView();
    } else if (_error != null) {
      body = ErrorView(error: _error!, onRetry: _load);
    } else if (_points.isEmpty) {
      body = EmptyView(icon: Icons.map_outlined, title: l.mapEmpty);
    } else {
      final first = _points.first;
      body = FlutterMap(
        mapController: _controller,
        options: MapOptions(
          initialCenter: widget.center ?? LatLng(first.lat, first.lon),
          initialZoom: widget.zoom ?? 4,
          minZoom: 2,
          maxZoom: 19,
          onMapReady: () => _onCamera(_controller.camera),
          onPositionChanged: (cam, _) => _onCamera(cam),
        ),
        children: [
          osmTileLayer(),
          MarkerLayer(markers: [
            for (final c in _clusters)
              Marker(
                key: ValueKey(c.key),
                point: LatLng(c.lat, c.lon),
                width: 56,
                height: 56,
                child: GestureDetector(
                  onTap: () => _tap(c),
                  child: Stack(clipBehavior: Clip.none, children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black38)],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: api.thumbUrl(c.first.id, c.first.thumbVersion),
                          cacheKey: 'm${c.first.id}-${c.first.thumbVersion}-sm',
                          httpHeaders: api.authHeaders,
                          width: 52,
                          height: 52,
                          memCacheWidth: 160,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => const ColoredBox(color: Colors.grey),
                        ),
                      ),
                    ),
                    if (c.count > 1)
                      Positioned(
                        right: -6,
                        top: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(color: context.cs.primary, borderRadius: BorderRadius.circular(10)),
                          child: Text('${c.count}', style: TextStyle(color: context.cs.onPrimary, fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                      ),
                  ]),
                ),
              ),
          ]),
          osmAttribution(context),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l.map),
        actions: [const ScopeMenuButton(), IconButton(icon: const Icon(Icons.public), tooltip: l.places, onPressed: () => context.push('/more/places'))],
      ),
      body: body,
    );
  }
}

/// Small non-interactive map used by the viewer info sheet.
class MiniMap extends StatelessWidget {
  const MiniMap({super.key, required this.lat, required this.lon, this.height = 160, this.onTap});
  final double lat;
  final double lon;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pos = LatLng(lat, lon);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        child: Stack(children: [
          FlutterMap(
            options: MapOptions(initialCenter: pos, initialZoom: 13, interactionOptions: const InteractionOptions(flags: InteractiveFlag.none)),
            children: [
              osmTileLayer(),
              MarkerLayer(markers: [Marker(point: pos, width: 36, height: 36, child: Icon(Icons.location_on, color: context.cs.error, size: 36))]),
              osmAttribution(context),
            ],
          ),
          if (onTap != null) Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: onTap)),
        ]),
      ),
    );
  }
}
