import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backup/backup_controller.dart';
import '../core/providers.dart';
import '../api/models.dart';
import '../ui/common.dart';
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
  }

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
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(backupControllerProvider.notifier).autoStart());
      unawaited(_refreshServerInfo());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final backup = ref.watch(backupControllerProvider);
    return Scaffold(
      body: Column(children: [
        if (_serverWarning() case final w?)
          Material(
            color: context.cs.errorContainer,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(children: [
                  Icon(Icons.warning_amber_rounded, color: context.cs.onErrorContainer),
                  const SizedBox(width: 8),
                  Expanded(child: Text(w, style: TextStyle(color: context.cs.onErrorContainer))),
                ]),
              ),
            ),
          ),
        Expanded(child: widget.shell),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: widget.shell.currentIndex,
        onDestinationSelected: (i) => widget.shell.goBranch(i, initialLocation: i == widget.shell.currentIndex),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.photo_outlined), selectedIcon: const Icon(Icons.photo), label: l.navTimeline),
          NavigationDestination(icon: const Icon(Icons.folder_outlined), selectedIcon: const Icon(Icons.folder), label: l.navFolders),
          NavigationDestination(
            icon: Badge(isLabelVisible: backup.running, smallSize: 8, child: const Icon(Icons.cloud_upload_outlined)),
            selectedIcon: Badge(isLabelVisible: backup.running, smallSize: 8, child: const Icon(Icons.cloud_upload)),
            label: l.navBackup,
          ),
          NavigationDestination(icon: const Icon(Icons.menu), selectedIcon: const Icon(Icons.menu_open), label: l.navMore),
        ],
      ),
    );
  }
}

