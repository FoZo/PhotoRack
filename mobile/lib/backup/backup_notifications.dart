import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../l10n/app_localizations.dart';
import '../l10n/languages.dart';
import 'backup_engine.dart';

/// Progress / result notifications for backup. Safe to use from the background
/// isolate (no BuildContext); strings come from the generated localizations.
class BackupNotifications {
  BackupNotifications._();
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const _id = 4001;
  static const _channel = 'backup';
  DateTime? _last;
  static final instance = BackupNotifications._();

  Future<void> init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
            requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
      ),
    );
    _ready = true;
  }

  Future<void> requestPermission() async {
    await init();
    if (Platform.isAndroid) {
      await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    } else if (Platform.isIOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: false, sound: false);
    }
  }

  AppLocalizations _l(String lang) => stringsFor(lang);

  /// Shows (throttled) progress for a running backup.
  Future<void> progress(BackupProgress p, String lang) async {
    if (!_ready) await init();
    final now = DateTime.now();
    if (_last != null && now.difference(_last!).inMilliseconds < 1000 && p.phase == BackupPhase.uploading) return;
    _last = now;
    final l = _l(lang);
    final title = l.backupNotifTitle;
    String body;
    var indeterminate = false;
    var max = 0;
    var value = 0;
    switch (p.phase) {
      case BackupPhase.scanning:
        body = l.backupPhaseScanning;
        indeterminate = true;
      case BackupPhase.hashing:
        body = l.backupPhaseHashing(p.step, p.stepTotal);
        max = p.stepTotal;
        value = p.step;
      case BackupPhase.checking:
        body = l.backupPhaseChecking;
        indeterminate = true;
      case BackupPhase.uploading:
        body = l.backupNotifUploading(p.backedUp, p.total);
        max = p.total;
        value = p.backedUp;
      default:
        return;
    }
    await _plugin.show(
      id: _id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel,
          l.backupNotifChannel,
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          onlyAlertOnce: true,
          showProgress: true,
          maxProgress: max,
          progress: value,
          indeterminate: indeterminate,
          silent: true,
        ),
        iOS: const DarwinNotificationDetails(presentSound: false, presentBadge: false),
      ),
    );
  }

  Future<void> finished(BackupProgress p, String lang) async {
    if (!_ready) await init();
    final l = _l(lang);
    final failed = p.phase == BackupPhase.failed;
    if (!failed && p.uploadedThisRun == 0 && p.alreadyThisRun == 0 && p.errors.isEmpty) {
      await clear();
      return;
    }
    await _plugin.show(
      id: _id,
      title: l.backupNotifTitle,
      body: failed
          ? l.backupNotifFailed
          : p.alreadyThisRun > 0
              ? l.backupRunSummary(p.uploadedThisRun, p.alreadyThisRun) + (p.errors.isEmpty ? '' : ' · ${l.backupErrors(p.errors.length)}')
              : (p.errors.isEmpty ? l.backupNotifDone(p.uploadedThisRun) : l.backupNotifDoneErrors(p.uploadedThisRun, p.errors.length)),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(_channel, l.backupNotifChannel, importance: Importance.low, priority: Priority.low, silent: true),
        iOS: const DarwinNotificationDetails(presentSound: false, presentBadge: false),
      ),
    );
  }

  Future<void> clear() async {
    if (!_ready) await init();
    await _plugin.cancel(id: _id);
  }
}
