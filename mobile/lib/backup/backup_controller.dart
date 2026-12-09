import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../core/providers.dart';
import '../core/storage.dart';
import 'background.dart';
import 'backup_db.dart';
import 'backup_engine.dart';
import 'backup_notifications.dart';

class BackupConfigNotifier extends Notifier<BackupConfig> {
  @override
  BackupConfig build() => BackupConfig.read(ref.read(localPrefsProvider).p);

  Future<void> update(BackupConfig c) async {
    state = c;
    await c.write(ref.read(localPrefsProvider).p);
    await applyBackupSchedule(c);
    if (c.enabled) unawaited(BackupNotifications.instance.requestPermission());
  }
}

final backupConfigProvider = NotifierProvider<BackupConfigNotifier, BackupConfig>(BackupConfigNotifier.new);

class ConstraintStatus {
  const ConstraintStatus(this.wifiOk, this.chargingOk);
  final bool wifiOk;
  final bool chargingOk;
  bool get ok => wifiOk && chargingOk;
}

Future<ConstraintStatus> checkConstraints(BackupConfig cfg) async {
  var wifi = true;
  var charging = true;
  try {
    if (cfg.wifiOnly) {
      final r = await Connectivity().checkConnectivity();
      wifi = r.contains(ConnectivityResult.wifi) || r.contains(ConnectivityResult.ethernet);
    }
    if (cfg.chargingOnly) {
      final s = await Battery().batteryState;
      charging = s == BatteryState.charging || s == BatteryState.full;
    }
  } catch (_) {}
  return ConstraintStatus(wifi, charging);
}

class BackupController extends Notifier<BackupProgress> {
  bool _cancel = false;

  @override
  BackupProgress build() => const BackupProgress();

  bool get running => state.running;

  /// Recomputes total / backed up counts without uploading.
  Future<void> refreshCounts() async {
    if (running) return;
    final cfg = ref.read(backupConfigProvider);
    if (cfg.albumIds.isEmpty) {
      state = state.copyWith(total: 0, backedUp: 0);
      return;
    }
    try {
      final perm = await PhotoManager.getPermissionState(requestOption: const PermissionRequestOption());
      if (!perm.hasAccess) return;
      final c = await countBackup(cfg, await BackupDb.open());
      if (!running) state = state.copyWith(total: c.total, backedUp: c.backedUp);
    } catch (_) {}
  }

  void cancel() => _cancel = true;

  Future<String> _deviceName(BackupConfig cfg) async =>
      cfg.deviceName.isNotEmpty ? sanitizeFolderName(cfg.deviceName) : sanitizeFolderName(await deviceDisplayName());

  /// Starts a foreground backup pass.
  Future<void> start() async {
    if (running) return;
    final api = ref.read(apiProvider);
    final cfg = ref.read(backupConfigProvider);
    if (api == null || cfg.albumIds.isEmpty) return;
    final prefs = ref.read(localPrefsProvider).p;
    if (!await BackupLock.tryAcquire(prefs)) {
      state = state.copyWith(phase: BackupPhase.failed, message: 'locked');
      return;
    }
    _cancel = false;
    final notes = BackupNotifications.instance;
    final lang = ref.read(languageProvider);
    try {
      final db = await BackupDb.open();
      final engine = BackupEngine(
        api: api,
        db: db,
        config: cfg,
        backupFolder: ref.read(authProvider).settings.backupFolder,
        deviceName: await _deviceName(cfg),
        isCancelled: () => _cancel,
        onProgress: (p) {
          state = p;
          BackupLock.heartbeat(prefs);
          notes.progress(p, lang);
        },
      );
      final result = await engine.run();
      state = result;
      await notes.finished(result, lang);
      if (result.uploadedThisRun > 0) ref.read(libraryRevisionProvider.notifier).bump();
    } finally {
      await BackupLock.release(prefs);
    }
  }

  /// Called when the app opens or resumes: runs automatically if enabled and the constraints hold.
  Future<void> autoStart() async {
    final cfg = ref.read(backupConfigProvider);
    if (!cfg.enabled || cfg.albumIds.isEmpty || running) return;
    final c = await checkConstraints(cfg);
    if (c.ok) await start();
  }
}

final backupControllerProvider = NotifierProvider<BackupController, BackupProgress>(BackupController.new);
