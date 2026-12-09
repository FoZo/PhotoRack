import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api_client.dart';
import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';
import '../../ui/scope_menu.dart';
import '../library/paged_media.dart';

final placesProvider = FutureProvider.autoDispose<List<PlaceCountry>>((ref) async {
  ref.watch(libraryRevisionProvider);
  final api = ref.watch(apiProvider);
  if (api == null) return const [];
  return api.places(scope: ref.watch(effectiveScopeProvider));
});

/// Countries list; tapping one shows its cities.
class PlacesPage extends ConsumerWidget {
  const PlacesPage({super.key, this.countryCode});
  final String? countryCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final api = ref.watch(apiProvider);
    final places = ref.watch(placesProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.places),
        actions: [const ScopeMenuButton(), IconButton(icon: const Icon(Icons.map_outlined), tooltip: l.map, onPressed: () => context.push('/more/map'))],
      ),
      body: api == null
          ? const LoadingView()
          : places.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(placesProvider)),
              data: (countries) {
                if (countries.isEmpty) return EmptyView(icon: Icons.place_outlined, title: l.placesEmpty, subtitle: l.placesEmptyHint);
                return Column(children: [
                  Expanded(
                    child: ListView(padding: const EdgeInsets.all(12), children: [
                      for (final c in countries) _CountryCard(api: api, country: c),
                    ]),
                  ),
                  Padding(padding: const EdgeInsets.all(8), child: Text(l.geonamesAttribution, style: context.tt.bodySmall?.copyWith(color: context.cs.outline))),
                ]);
              },
            ),
    );
  }
}

class _CountryCard extends StatelessWidget {
  const _CountryCard({required this.api, required this.country});
  final ApiClient api;
  final PlaceCountry country;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: _Cover(api: api, id: country.coverId, version: country.coverThumbVersion),
        title: Text(country.country, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${l.mapPhotosHere(country.count)}  -  ${l.placeCities(country.cities.length)}'),
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(country.country),
            subtitle: Text(l.mapPhotosHere(country.count)),
            onTap: () => context.push(Uri(path: '/more/places/media', queryParameters: {'cc': country.countryCode, 'name': country.country}).toString()),
          ),
          for (final city in country.cities)
            ListTile(
              leading: _Cover(api: api, id: city.coverId, version: city.coverThumbVersion, size: 40),
              title: Text(city.city),
              subtitle: Text([if (city.region.isNotEmpty) city.region, l.mapPhotosHere(city.count)].join('  -  ')),
              onTap: () => context.push(Uri(path: '/more/places/media', queryParameters: {'cc': country.countryCode, 'city': city.city, 'name': '${city.city}, ${country.country}'}).toString()),
            ),
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.api, required this.id, required this.version, this.size = 52});
  final ApiClient api;
  final int? id;
  final String version;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: size,
          height: size,
          child: id == null ? ColoredBox(color: context.cs.surfaceContainerHighest, child: const Icon(Icons.place_outlined)) : PhotoThumb(api: api, id: id!, version: version, cacheWidth: 200),
        ),
      );
}

/// Media of one country or city through /search.
class PlaceMediaPage extends ConsumerWidget {
  const PlaceMediaPage({super.key, required this.countryCode, this.city, required this.title});
  final String countryCode;
  final String? city;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final scope = ref.watch(effectiveScopeProvider);
    return PagedMediaScaffold(
      title: title,
      fetch: (o, n) => ref.read(apiProvider)!.search(countryCode: countryCode, city: city, scope: scope, offset: o, limit: n),
      fetchKey: '$countryCode/$city/$scope',
      emptyIcon: Icons.place_outlined,
      emptyTitle: l.searchNoResults,
    );
  }
}
