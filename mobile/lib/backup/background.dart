import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:photo_manager/photo_manager.dart' show PhotoManager;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../api/api_client.dart';
import '../core/storage.dart';
import '../l10n/languages.dart';
import 'backup_db.dart';
import 'backup_engine.dart';
import 'backup_notifications.dart';
import 'quick_check.dart';

/// Must match the identifiers in ios/Runner/Info.plist and AppDelegate.swift.
const kBackupUniqueName = 'com.photorack.backup.periodic';
const kBackupTaskName = 'photorack.backup';

/// Set when Android stops the running background task (time limit, constraints no longer met,
/// the user stopped it): the engine then stops at the next file and the lock is released.
bool _stoppedByOs = false;

/// Entry point of the Workmanager background isolate.
@pragma('vm:entry-point')
void backupCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    _stoppedByOs = false;
    return runBackgroundBackup();
  }, onTaskStopped: (task, reason) async => _stoppedByOs = true);
}

Future<void> initBackgroundBackup() async {
  if (!(Platform.isAndroid || Platform.isIOS)) return;
  await Workmanager().initialize(backupCallbackDispatcher);
}

/// (Re)schedules or cancels the periodic task from the current configuration.
Future<void> applyBackupSchedule(BackupConfig cfg) async {
  if (!(Platform.isAndroid || Platform.isIOS)) return;
  final wm = Workmanager();
  if (!cfg.enabled || !cfg.background || cfg.albumIds.isEmpty) {
    await wm.cancelByUniqueName(kBackupUniqueName);
    return;
  }
  // Each run is a foreground service with the backup's progress notification: Android then lets
  // it run until it is done instead of stopping it after 10 minutes. (Android 12+ allows that
  // from the background only when the app is exempted from battery optimization, see Power; if
  // not, the run goes on as a plain background task.)
  final prefs = await SharedPreferences.getInstance();
  final l = stringsFor(matchLanguage(prefs.getString('language')) ?? deviceLanguage());
  await wm.registerPeriodicTask(
    kBackupUniqueName,
    kBackupTaskName,
    frequency: const Duration(hours: 1),
    foregroundServiceConfig: Platform.isAndroid
        ? ForegroundServiceConfig(
            notificationTitle: l.backupNotifTitle,
            notificationText: l.backupPhaseScanning,
            notificationChannelId: BackupNotifications.channel,
            notificationChannelName: l.backupNotifChannel,
            notificationId: BackupNotifications.runId,
            foregroundServiceType: ForegroundServiceType.dataSync,
          )
        : null,
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    constraints: Constraints(
      networkType: cfg.wifiOnly ? NetworkType.unmetered : NetworkType.connected,
      requiresCharging: cfg.chargingOnly,
      requiresBatteryNotLow: true,
    ),
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(minutes: 15),
  );
}

/// Cooperative lock so the foreground UI and the background task never upload at once.
class BackupLock {
  static const _key = 'bk_lock_ms';
  static const _stale = Duration(minutes: 3);

  static Future<bool> tryAcquire(SharedPreferences p) async {
    await p.reload();
    final t = p.getInt(_key) ?? 0;
    if (DateTime.now().millisecondsSinceEpoch - t < _stale.inMilliseconds) return false;
    await p.setInt(_key, DateTime.now().millisecondsSinceEpoch);
    return true;
  }

  static int _beat = 0;

  /// Called with every progress; written now and then only, each write goes to the storage.
  static Future<void> heartbeat(SharedPreferences p) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if ((now - _beat).abs() < 20000) return;
    _beat = now;
    await p.setInt(_key, now);
  }

  static Future<void> release(SharedPreferences p) => p.setInt(_key, 0);
}

/// One background backup pass. Returns false to ask the OS for a retry.
Future<bool> runBackgroundBackup() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final cfg = BackupConfig.read(prefs);
  if (!cfg.enabled || !cfg.background || cfg.albumIds.isEmpty) return true;

  final acc = await SecureStore().backupAccount();
  if (acc == null || !acc.signedIn) return true;
  if (!await BackupLock.tryAcquire(prefs)) return true;

  final quick = QuickCheck(prefs, acc.backupDb);
  try {
    // No screen here to ask for the permission with, see BackupEngine.
    await PhotoManager.setIgnorePermissionCheck(true);
  } catch (_) {}
  final look = await quick.look(cfg);
  if (quick.isCurrent(look)) {
    await BackupLock.release(prefs);
    return true;
  }

  final lang = matchLanguage(prefs.getString('language')) ?? deviceLanguage();
  final notes = BackupNotifications.instance;
  try {
    final api = ApiClient(serverUrl: acc.url, token: acc.token);
    final settings = await api.settings();
    final db = await BackupDb.open(acc.backupDb);
    final device = await backupDeviceName(cfg, db);
    if (cfg.deviceName.isEmpty) await cfg.copyWith(deviceName: device).write(prefs);
    String version = '';
    try {
      version = (await PackageInfo.fromPlatform()).version;
    } catch (_) {}
    final engine = BackupEngine(
      api: api,
      db: db,
      config: cfg,
      backupFolder: settings.backupFolder,
      deviceName: device,
      appVersion: version,
      isCancelled: () => _stoppedByOs,
      background: true,
      onProgress: (p) {
        BackupLock.heartbeat(prefs);
        notes.progress(p, lang);
      },
    );
    final result = await engine.run();
    await notes.finished(result, lang, background: true);
    if (result.complete) await quick.done(look, result.total);
    if (result.phase == BackupPhase.failed) {
      // network errors are worth retrying, permission/auth errors are not
      return result.message != 'permission' && result.message != 'vault_backup' && result.message != 'insufficient_storage';
    }
    return true;
  } on ApiException catch (e) {
    await notes.clear();
    return !e.isUnauthorized;
  } catch (_) {
    await notes.clear();
    return false;
  } finally {
    await BackupLock.release(prefs);
  }
}
