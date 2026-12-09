import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backup/backup_controller.dart';
import '../core/providers.dart';
import '../ui/common.dart';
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
    if (state == AppLifecycleState.resumed) unawaited(ref.read(backupControllerProvider.notifier).autoStart());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final backup = ref.watch(backupControllerProvider);
    return Scaffold(
      body: widget.shell,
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

