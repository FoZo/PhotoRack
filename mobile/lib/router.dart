import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'features/inbox/inbox_page.dart';
import 'features/accounts/accounts.dart';
import 'core/providers.dart';
import 'features/albums/album_detail_page.dart';
import 'features/albums/albums_page.dart';
import 'features/auth/login_page.dart';
import 'features/people/people_page.dart';
import 'features/places/map_page.dart';
import 'features/places/places_page.dart';
import 'features/auth/totp_flow.dart';
import 'features/backup/backup_page.dart';
import 'features/folders/folders_page.dart';
import 'features/library/favorites_page.dart';
import 'features/library/memories_page.dart';
import 'features/library/search_page.dart';
import 'features/library/shared_with_me_page.dart';
import 'features/library/trash_page.dart';
import 'features/more/more_page.dart';
import 'features/settings/settings_page.dart';
import 'features/shell.dart';
import 'features/timeline/timeline_page.dart';
import 'ui/common.dart';
import 'vault/vault_page.dart';
import 'vault/vault_session.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authProvider.select((s) => s.status), (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;
      switch (auth.status) {
        case AuthStatus.loading:
          return loc == '/splash' ? null : '/splash';
        case AuthStatus.error:
          // From the error screen another account can be signed in to (the server may have moved).
          return loc == '/splash' || loc == '/add-account' ? null : '/splash';
        case AuthStatus.loggedOut:
          return loc == '/login' ? null : '/login';
        case AuthStatus.needsEnrollment:
          return loc == '/enroll' ? null : '/enroll';
        case AuthStatus.ready:
          if (loc == '/splash' || loc == '/login' || loc == '/enroll') {
            return auth.settings.defaultView == 'folders' ? '/folders' : '/timeline';
          }
          return null;
      }
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const _SplashPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      // Another server or account, added while one is signed in.
      GoRoute(path: '/add-account', builder: (_, s) => LoginPage(adding: true, initialUrl: s.uri.queryParameters['url'])),
      GoRoute(path: '/enroll', builder: (_, _) => const EnrollmentPage()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/timeline',
              builder: (_, _) => const TimelinePage(),
              // Search opened from the timeline stays in its tab, so back returns to the timeline.
              routes: [GoRoute(path: 'search', builder: (_, _) => const SearchPage())],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/folders',
              builder: (_, _) => const FoldersPage(path: '/'),
              routes: [
                GoRoute(path: 'browse', builder: (_, s) => FoldersPage(path: s.uri.queryParameters['path'] ?? '/')),
                GoRoute(
                  path: 'vault/:id',
                  builder: (_, s) => VaultPage(
                    vaultId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0,
                    name: s.uri.queryParameters['name'] ?? '',
                    path: s.uri.queryParameters['path'] ?? '/',
                  ),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/albums',
              builder: (_, _) => const AlbumsPage(),
              routes: [
                GoRoute(path: 'favorites', builder: (_, _) => const FavoritesPage()),
                GoRoute(path: ':id', builder: (_, s) => AlbumDetailPage(albumId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0)),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/more',
              builder: (_, _) => const MorePage(),
              routes: [
                GoRoute(path: 'favorites', builder: (_, _) => const FavoritesPage()),
                GoRoute(path: 'search', builder: (_, _) => const SearchPage()),
                GoRoute(path: 'memories', builder: (_, _) => const MemoriesPage()),
                GoRoute(path: 'shared', builder: (_, _) => const SharedWithMePage(), routes: [
                  GoRoute(path: 'browse', builder: (_, s) => FoldersPage(path: s.uri.queryParameters['path'] ?? '/')),
                ]),
                GoRoute(path: 'trash', builder: (_, _) => const TrashPage()),
                GoRoute(path: 'inbox', builder: (_, _) => const InboxPage()),
                GoRoute(path: 'settings', builder: (_, _) => const SettingsPage()),
                GoRoute(path: 'backup', builder: (_, _) => const BackupPage()),
                GoRoute(path: 'people', builder: (_, _) => const PeoplePage(), routes: [
                  GoRoute(path: ':id', builder: (_, s) => PersonDetailPage(personId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0)),
                ]),
                GoRoute(path: 'map', builder: (_, _) => const MapPage()),
                GoRoute(path: 'places', builder: (_, _) => const PlacesPage(), routes: [
                  GoRoute(
                    path: 'media',
                    builder: (_, s) => PlaceMediaPage(
                      countryCode: s.uri.queryParameters['cc'] ?? '',
                      city: s.uri.queryParameters['city'],
                      title: s.uri.queryParameters['name'] ?? '',
                    ),
                  ),
                ]),
              ],
            ),
          ]),
        ],
      ),
    ],
  );
  // Vaults that lock on leaving follow the screen the app shows.
  void onRoute() => ref.read(vaultSessionsProvider.notifier).onLocation(router.routerDelegate.currentConfiguration.uri.path);
  router.routerDelegate.addListener(onRoute);
  ref.onDispose(() => router.routerDelegate.removeListener(onRoute));
  return router;
});

class _SplashPage extends ConsumerWidget {
  const _SplashPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    if (auth.status == AuthStatus.error) {
      return Scaffold(
        body: EmptyView(
          icon: Icons.cloud_off_outlined,
          title: errorCodeText(context.l, auth.error ?? 'network'),
          subtitle: auth.serverUrl,
          action: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
            FilledButton(onPressed: () => ref.read(authProvider.notifier).bootstrap(), child: Text(context.l.retry)),
            // The server may have moved to another address.
            OutlinedButton(onPressed: () => showChangeAddressDialog(context, ref), child: Text(context.l.changeAddress)),
            if (auth.accounts.length > 1) OutlinedButton(onPressed: () => showAccountsSheet(context, ref), child: Text(context.l.accountsTitle)),
            OutlinedButton(onPressed: () => ref.read(authProvider.notifier).logout(), child: Text(context.l.logout)),
          ]),
        ),
      );
    }
    return const Scaffold(body: LoadingView());
  }
}
