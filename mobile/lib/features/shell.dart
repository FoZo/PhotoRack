import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backup/backup_controller.dart';
import '../core/providers.dart';
import '../api/models.dart';
import '../ui/common.dart';
import 'inbox/inbox_page.dart';
import 'share_in/share_inbox.dart';
import 'share_in/share_page.dart';
import 'update/update_logic.dart';
import 'update/update_service.dart';

/// Bottom navigation scaffold; also triggers automatic foreground backup.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) unawaited(ref.read(backupControllerProvider.notifier).autoStart());
    });
    Future.delayed(const Duration(seconds: 4), _startupUpdateCheck);
    unawaited(_refreshServerInfo());
    // Photos shared from the gallery, also those that waited for the sign-in.
    ref.listenManual(incomingShareProvider, fireImmediately: true, (_, files) {
      if (files.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _openShared());
    });
    _watchInbox();
  }

  /// The notification count, now and then while the app is on screen.
  void _watchInbox() {
    _inboxTimer?.cancel();
    _inboxTimer = Timer.periodic(const Duration(minutes: 2), (_) => ref.invalidate(inboxUnreadProvider));
  }

  void _openShared() {
    if (!mounted) return;
    final files = ref.read(incomingShareProvider);
    if (files.isEmpty) return;
    ref.read(incomingShareProvider.notifier).clear();
    unawaited(Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => SharePage(files: files))));
  }

  Timer? _inboxTimer;

  ServerInfo? _serverInfo;

  /// Reads /meta/info to warn about an unsupported server or an unavailable photo library.
  Future<void> _refreshServerInfo() async {
    try {
      final api = ref.read(apiProvider);
      if (api == null) return;
      final info = await api.info();
      if (mounted) setState(() => _serverInfo = info);
    } catch (_) {
      // Best effort: the banner is only a hint.
    }
  }

  String? _serverWarning() {
    final i = _serverInfo;
    if (i == null) return null;
    final l = context.l;
    if (!i.storageOk) return l.storageUnavailableWarning;
    switch (checkServerCompat(i.version, i.apiMajor)) {
      case ServerCompat.apiNewer:
        return l.serverApiNewerWarning;
      case ServerCompat.serverTooOld:
        return l.serverTooOldWarning(i.version, kMinServerVersion);
      case ServerCompat.ok:
        return null;
    }
  }

  Future<void> _startupUpdateCheck() async {
    if (!mounted) return;
    try {
      final api = ref.read(apiProvider);
      if (api == null) return;
      final offer = await checkForUpdate(api);
      if (offer != null && mounted) await showUpdateDialog(context, ref, offer);
    } catch (_) {
      // Update checks are best effort on startup.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inboxTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(backupControllerProvider.notifier).autoStart());
      unawaited(_refreshServerInfo());
      ref.invalidate(inboxUnreadProvider);
      _watchInbox();
    } else if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      _inboxTimer?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final backingUp = ref.watch(backupControllerProvider.select((p) => p.running));
    final unread = ref.watch(inboxUnreadProvider).value ?? 0;
    return TabBackScope(
      shell: widget.shell,
      homeBranch: ref.watch(authProvider.select((a) => a.settings.defaultView)) == 'folders' ? 1 : 0,
      child: Scaffold(
        body: Column(
          children: [
            if (_serverWarning() case final w?)
              Material(
                color: context.cs.errorContainer,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: context.cs.onErrorContainer),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(w, style: TextStyle(color: context.cs.onErrorContainer)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(child: widget.shell),
          ],
        ),
        // One line per label: a long translation is cut instead of wrapping out of the bar.
        bottomNavigationBar: DefaultTextStyle.merge(
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          child: NavigationBar(
            selectedIndex: widget.shell.currentIndex,
            // Tapping the open tab goes to its start. More always opens on its list: it is a menu,
            // and coming back to the page last opened from it hid the other options.
            onDestinationSelected: (i) => widget.shell.goBranch(i, initialLocation: i == widget.shell.currentIndex || i == _moreBranch),
            destinations: [
              NavigationDestination(icon: const Icon(Icons.photo_outlined), selectedIcon: const Icon(Icons.photo), label: l.navTimeline),
              NavigationDestination(icon: const Icon(Icons.folder_outlined), selectedIcon: const Icon(Icons.folder), label: l.navFolders),
              NavigationDestination(icon: const Icon(Icons.photo_album_outlined), selectedIcon: const Icon(Icons.photo_album), label: l.albums),
              // Backup lives in More; the dot shows while it runs.
              // Unread notifications show their count; otherwise a dot while the backup runs.
              NavigationDestination(
                icon: Badge(isLabelVisible: unread > 0 || backingUp, smallSize: 8, label: unread > 0 ? Text(unread > 99 ? '99+' : '$unread') : null, child: const Icon(Icons.menu)),
                selectedIcon: Badge(isLabelVisible: unread > 0 || backingUp, smallSize: 8, label: unread > 0 ? Text(unread > 99 ? '99+' : '$unread') : null, child: const Icon(Icons.menu_open)),
                label: l.navMore,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Index of the More tab (the last branch in router.dart).
const _moreBranch = 3;

/// Back handling for the tabs.
///
/// Each tab has its own navigator, and Android only learns from the navigator that changed last
/// whether the app wants the back gesture. After switching tabs back therefore either did nothing
/// or left the app from the middle of a tab. Never letting the shell pop keeps Android sending every
/// back gesture to the app. go_router first gives it to the open screen of the current tab (which
/// closes, or clears a selection); only at the root of a tab does [_onBackAtRoot] run: it goes to
/// the home tab, and from there leaves the app.
class TabBackScope extends StatelessWidget {
  const TabBackScope({super.key, required this.shell, required this.homeBranch, required this.child});
  final StatefulNavigationShell shell;
  final int homeBranch;
  final Widget child;

  void _onBackAtRoot(bool didPop, Object? _) {
    if (didPop) return;
    if (shell.currentIndex != homeBranch) {
      shell.goBranch(homeBranch);
    } else {
      unawaited(SystemNavigator.pop());
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(canPop: false, onPopInvokedWithResult: _onBackAtRoot, child: child);
}

/// Page transitions of the app.
///
/// Android's default (predictive back) lets every screen that is on top of its own navigator follow
/// a back swipe, also those of the hidden tabs: one swipe closed the screen you saw and the top
/// screen of every other tab, or only a hidden one, so "nothing happened". With a plain transition
/// the swipe is an ordinary back, which go_router gives to the visible tab alone.
final appPageTransitions = PageTransitionsTheme(
  builders: {...const PageTransitionsTheme().builders, TargetPlatform.android: const FadeForwardsPageTransitionsBuilder()},
);
