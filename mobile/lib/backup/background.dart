import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../api/api_client.dart';
import '../core/storage.dart';
import '../l10n/languages.dart';
import 'backup_db.dart';
import 'backup_engine.dart';
import 'backup_notifications.dart';

/// Must match the identifiers in ios/Runner/Info.plist and AppDelegate.swift.
const kBackupUniqueName = 'com.photorack.backup.periodic';
const kBackupTaskName = 'photorack.backup';

/// Entry point of the Workmanager background isolate.
@pragma('vm:entry-point')
void backupCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    return runBackgroundBackup();
  });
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
  await wm.registerPeriodicTask(
    kBackupUniqueName,
    kBackupTaskName,
    frequency: const Duration(hours: 1),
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

  static Future<void> heartbeat(SharedPreferences p) => p.setInt(_key, DateTime.now().millisecondsSinceEpoch);
  static Future<void> release(SharedPreferences p) => p.setInt(_key, 0);
}

/// One background backup pass. Returns false to ask the OS for a retry.
Future<bool> runBackgroundBackup() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final cfg = BackupConfig.read(prefs);
  if (!cfg.enabled || !cfg.background || cfg.albumIds.isEmpty) return true;

  final store = SecureStore();
  final url = await store.serverUrl();
  final token = await store.token();
  if (url == null || token == null || token.isEmpty) return true;
  if (!await BackupLock.tryAcquire(prefs)) return true;

  final lang = matchLanguage(prefs.getString('language')) ?? deviceLanguage();
  final notes = BackupNotifications.instance;
  var cancelledByOs = false;
  try {
    final api = ApiClient(serverUrl: url, token: token);
    final settings = await api.settings();
    final db = await BackupDb.open();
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
      isCancelled: () => cancelledByOs,
      onProgress: (p) {
        BackupLock.heartbeat(prefs);
        notes.progress(p, lang);
      },
    );
    final result = await engine.run();
    await notes.finished(result, lang);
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
