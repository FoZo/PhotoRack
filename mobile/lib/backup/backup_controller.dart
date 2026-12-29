import 'dart:async';
import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../core/gallery_access.dart';
import '../core/providers.dart';
import '../core/storage.dart';
import 'background.dart';
import 'backup_db.dart';
import 'backup_engine.dart';
import 'backup_logic.dart';
import 'backup_notifications.dart';
import 'place_restore.dart';
import 'quick_check.dart';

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
      final c = await countBackup(cfg, await _db());
      if (!running) state = state.copyWith(total: c.total, backedUp: c.backedUp);
    } catch (_) {}
  }

  void cancel() => _cancel = true;

  /// The backup state of the account the backup goes to.
  Future<BackupDb> _db() async {
    final acc = await ref.read(secureStoreProvider).backupAccount();
    return BackupDb.open(acc?.backupDb ?? 'backup_state.db');
  }

  /// Forgets what was uploaded to the backup account (everything is checked again next time).
  Future<void> resetState() async {
    await (await _db()).clear();
    final prefs = ref.read(localPrefsProvider).p;
    final acc = await ref.read(secureStoreProvider).backupAccount();
    if (acc != null) {
      await QuickCheck(prefs, acc.backupDb).clear();
      await prefs.remove(_placesKey(acc.backupDb));
    }
    state = const BackupProgress();
    unawaited(refreshCounts());
  }

  /// Set once all photos were compared with the server for their place: until then an automatic
  /// backup is not skipped.
  static String _placesKey(String db) => 'bk_places_$db';

  /// The device folder name; stored the first time so it stays the same (see backupDeviceName).
  Future<String> _deviceName(BackupConfig cfg, BackupDb db) async {
    final name = await backupDeviceName(cfg, db);
    if (cfg.deviceName.isEmpty) await ref.read(backupConfigProvider.notifier).update(cfg.copyWith(deviceName: name));
    return name;
  }

  /// Starts a foreground backup pass; [confirmUpload] is asked before a large upload.
  Future<void> start({Future<bool> Function(int send, int placed)? confirmUpload}) async {
    if (running) return;
    final cfg = ref.read(backupConfigProvider);
    final acc = await ref.read(secureStoreProvider).backupAccount();
    if (acc == null || !acc.signedIn || cfg.albumIds.isEmpty) return;
    // The backup may go to another account than the one shown: it uses that account's session.
    final active = ref.read(authProvider).account?.id == acc.id;
    final api = active ? ref.read(apiProvider) : ApiClient(serverUrl: acc.url, token: acc.token);
    if (api == null) return;
    final prefs = ref.read(localPrefsProvider).p;
    if (!await BackupLock.tryAcquire(prefs)) {
      state = state.copyWith(phase: BackupPhase.failed, message: 'locked');
      return;
    }
    _cancel = false;
    final notes = BackupNotifications.instance;
    final lang = ref.read(languageProvider);
    await notes.startForeground(lang);
    try {
      final db = await BackupDb.open(acc.backupDb);
      // Hashes from before the app could read the place of photos (1.17.0) no longer fit.
      final originals = 'backup_originals_${acc.backupDb}';
      if (prefs.getBool(originals) != true && (await requestGalleryAccess()).hasAccess && await requestMediaLocation()) {
        await db.forgetUnsentHashes();
        await prefs.setBool(originals, true);
      }
      final device = await _deviceName(cfg, db);
      final quick = QuickCheck(prefs, acc.backupDb);
      final look = await quick.look(cfg);
      final backupFolder = active ? ref.read(authProvider).settings.backupFolder : (await api.settings()).backupFolder;
      var version = '';
      try {
        version = (await PackageInfo.fromPlatform()).version;
      } catch (_) {}
      final engine = BackupEngine(
        api: api,
        db: db,
        config: ref.read(backupConfigProvider),
        backupFolder: backupFolder,
        deviceName: device,
        appVersion: version,
        confirmUpload: confirmUpload,
        isCancelled: () => _cancel,
        onProgress: (p) {
          state = p;
          BackupLock.heartbeat(prefs);
          notes.progress(p, lang);
        },
      );
      var result = await engine.run();
      if (result.phase == BackupPhase.finished) result = await _restorePlaces(api, db, result, prefs, notes, lang, _placesKey(acc.backupDb));
      if (result.complete) await quick.done(look, result.total);
      state = result;
      await notes.finished(result, lang);
      if ((result.uploadedThisRun > 0 || result.placesThisRun > 0) && active) ref.read(libraryRevisionProvider.notifier).bump();
    } catch (e) {
      state = state.copyWith(phase: BackupPhase.failed, message: e is ApiException ? e.code : 'network');
      await notes.clear();
    } finally {
      await notes.stopForeground();
      await BackupLock.release(prefs);
    }
  }

  /// Photos sent by older versions lost their place: puts it back from the originals on the phone.
  Future<BackupProgress> _restorePlaces(ApiClient api, BackupDb db, BackupProgress done, SharedPreferences prefs, BackupNotifications notes, String lang, String placesKey) async {
    if (_cancel) return done;
    if (!Platform.isAndroid || !await requestMediaLocation()) {
      await prefs.setBool(placesKey, true); // nothing can be done about them
      return done;
    }
    try {
      final photos = await gatherForPlaces(db);
      if (photos.isEmpty) {
        await prefs.setBool(placesKey, true);
        return done;
      }
      final restorer = PlaceRestorer(
        api: api,
        photos: photos,
        isCancelled: () => _cancel,
        onChecked: (list) => db.markPlaces({for (final p in list) p.id: p.modified}),
        onRestored: (p, sha1, size) async {
          if (p.sentAs != null) await db.put(AssetRecord(id: p.id, modified: p.modified, size: size, sha1: sha1, uploaded: true));
        },
        onProgress: (step, total) {
          state = done.copyWith(phase: BackupPhase.restoring, step: step, stepTotal: total);
          BackupLock.heartbeat(prefs);
          notes.progress(state, lang);
        },
      );
      final n = await restorer.run();
      if (restorer.finished) await prefs.setBool(placesKey, true);
      return done.copyWith(placesThisRun: n);
    } catch (_) {
      return done; // the backup itself is fine; the next one tries again
    } finally {
      try {
        await PhotoManager.clearFileCache();
      } catch (_) {}
    }
  }

  /// Called when the app opens or resumes: runs automatically if enabled, the constraints hold and
  /// something changed since the last complete backup.
  Future<void> autoStart() async {
    final cfg = ref.read(backupConfigProvider);
    if (!cfg.enabled || cfg.albumIds.isEmpty || running) return;
    final c = await checkConstraints(cfg);
    if (!c.ok || running) return;
    final acc = await ref.read(secureStoreProvider).backupAccount();
    final prefs = ref.read(localPrefsProvider).p;
    if (acc != null && prefs.getBool(_placesKey(acc.backupDb)) == true) {
      await prefs.reload(); // the background backup writes there too
      final quick = QuickCheck(prefs, acc.backupDb);
      if (quick.isCurrent(await quick.look(cfg))) {
        if (!running) state = state.copyWith(total: quick.total, backedUp: quick.total);
        return;
      }
    }
    await start();
  }
}

final backupControllerProvider = NotifierProvider<BackupController, BackupProgress>(BackupController.new);
