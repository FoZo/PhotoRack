import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/providers.dart';
import 'features/shell.dart';
import 'ui/fast_scroller.dart';
import 'ui/palette.dart';
import 'l10n/app_localizations.dart';
import 'l10n/languages.dart';
import 'router.dart';
import 'vault/vault_actions.dart';

const _seed = Color(0xFF1F8A70);

ThemeData _theme(Brightness b, ThemeColors colors, {bool compact = false}) {
  // The default look is the app's own; anything chosen comes from the palette shared with the web.
  final own = colors.isDefault ? null : Palette.of(colors, dark: b == Brightness.dark);
  final scheme = own?.scheme ?? ColorScheme.fromSeed(seedColor: _seed, brightness: b);
  final dark = scheme.brightness == Brightness.dark;
  final page = own?.bg ?? (dark ? const Color(0xFF0E1110) : scheme.surface);
  return ThemeData(
    useMaterial3: true,
    pageTransitionsTheme: appPageTransitions,
    visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
    colorScheme: scheme,
    scaffoldBackgroundColor: page,
    appBarTheme: AppBarTheme(
      backgroundColor: page,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: compact ? 48 : null,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: compact ? 56 : 68,
      backgroundColor: own?.surface ?? (dark ? const Color(0xFF151A18) : scheme.surfaceContainer),
      indicatorColor: scheme.primaryContainer,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: SnackBarThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    listTileTheme: ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16), dense: compact, minVerticalPadding: compact ? 2 : null),
  );
}

class PhotoRackApp extends ConsumerWidget {
  const PhotoRackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final lang = ref.watch(languageProvider);
    final compact = ref.watch(compactProvider);
    final colors = ref.watch(colorsProvider);
    return MaterialApp.router(
      title: 'PhotoRack',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      // A fast scroll thumb on every long list and grid.
      scrollBehavior: const FastScrollBehavior(),
      theme: _theme(Brightness.light, colors, compact: compact),
      darkTheme: _theme(Brightness.dark, colors, compact: compact),
      themeMode: ref.watch(themeProvider),
      locale: localeOfTag(lang),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => CallbackShortcuts(
        bindings: {
          // Esc closes the topmost dialog/route, like the back button.
          const SingleActivator(LogicalKeyboardKey.escape): () {
            final nav = rootNavigatorKey.currentState;
            if (nav != null && nav.canPop()) {
              nav.maybePop();
            } else if (router.canPop()) {
              router.pop();
            }
          },
        },
        child: VaultLifecycleGuard(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}
