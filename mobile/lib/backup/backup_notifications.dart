import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../l10n/app_localizations.dart';
import '../l10n/languages.dart';
import '../ui/common.dart' show errorCodeText;
import 'backup_engine.dart';

/// Progress / result notifications for backup. Safe to use from the background
/// isolate (no BuildContext); strings come from the generated localizations.
class BackupNotifications {
  BackupNotifications._();
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// The result of a run.
  static const _id = 4001;

  /// The progress of a running backup; also the notification of the foreground service that
  /// keeps it running (the app's own, or WorkManager's in the background, see background.dart).
  static const runId = 4002;
  static const channel = 'backup';
  static const _channel = channel;
  bool _foreground = false;
  DateTime? _last;
  (BackupPhase, int, int)? _shown;
  static final instance = BackupNotifications._();

  Future<void> init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
      ),
    );
    _ready = true;
  }

  Future<void> requestPermission() async {
    await init();
    if (Platform.isAndroid) {
      await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    } else if (Platform.isIOS) {
      await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: false, sound: false);
    }
  }

  AppLocalizations _l(String lang) => stringsFor(lang);

  /// Shows (throttled) progress for a running backup.
  Future<void> progress(BackupProgress p, String lang) async {
    if (!_ready) await init();
    final now = DateTime.now();
    if (_last != null && now.difference(_last!).inMilliseconds < 1000 && (p.phase == BackupPhase.uploading || p.phase == BackupPhase.restoring)) return;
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
      case BackupPhase.restoring:
        body = l.backupPhasePlaces(p.step, p.stepTotal);
        max = p.stepTotal;
        value = p.step;
      default:
        return;
    }
    // Nothing new to show: every update wakes the system's notification service.
    if (_shown == (p.phase, value, max)) return;
    _shown = (p.phase, value, max);
    final android = _running(l, max: max, value: value, indeterminate: indeterminate);
    if (_foreground) {
      // Updating the foreground service's notification.
      try {
        await _android?.startForegroundService(
          id: runId,
          title: title,
          body: body,
          notificationDetails: android,
          startType: AndroidServiceStartType.startNotSticky,
          foregroundServiceTypes: {AndroidServiceForegroundType.foregroundServiceTypeDataSync},
        );
        return;
      } catch (_) {}
    }
    await _plugin.show(
      id: runId,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: android, iOS: const DarwinNotificationDetails(presentSound: false, presentBadge: false)),
    );
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      Platform.isAndroid ? _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>() : null;

  AndroidNotificationDetails _running(AppLocalizations l, {int max = 0, int value = 0, bool indeterminate = true}) => AndroidNotificationDetails(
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
  );

  /// Runs a backup started in the app as an Android foreground service, so that it keeps going
  /// with the screen off or another app in front (Android freezes apps it does not see).
  Future<void> startForeground(String lang) async {
    _shown = null;
    if (!Platform.isAndroid || _foreground) return;
    if (!_ready) await init();
    final l = _l(lang);
    try {
      await _android?.startForegroundService(
        id: runId,
        title: l.backupNotifTitle,
        body: l.backupPhaseScanning,
        notificationDetails: _running(l),
        startType: AndroidServiceStartType.startNotSticky,
        foregroundServiceTypes: {AndroidServiceForegroundType.foregroundServiceTypeDataSync},
      );
      _foreground = true;
    } catch (_) {
      // Not allowed now (e.g. started from the background): the backup runs without it.
    }
  }

  Future<void> stopForeground() async {
    if (!_foreground) return;
    _foreground = false;
    try {
      await _android?.stopForegroundService();
    } catch (_) {}
  }

  /// Shows how a run ended. A [background] run that could not reach the server (the phone away
  /// from the server's network, say) says nothing: it is tried again in an hour by itself, and a
  /// notice every hour would only say that the phone is not at home.
  Future<void> finished(BackupProgress p, String lang, {bool background = false}) async {
    if (!_ready) await init();
    final l = _l(lang);
    final failed = p.phase == BackupPhase.failed;
    _shown = null;
    await stopForeground();
    await _plugin.cancel(id: runId);
    if (failed && background && isTemporaryFailure(p.message)) return;
    if (!failed && p.uploadedThisRun == 0 && p.alreadyThisRun == 0 && p.placesThisRun == 0 && p.errors.isEmpty) {
      await clear();
      return;
    }
    await _plugin.show(
      id: _id,
      title: l.backupNotifTitle,
      body: failed
          ? ((p.message ?? '').isEmpty ? l.backupNotifFailed : l.backupNotifFailedReason(errorCodeText(l, p.message!)))
          : p.placesThisRun > 0 && p.uploadedThisRun == 0 && p.alreadyThisRun == 0 && p.errors.isEmpty
          ? l.backupPlacesDone(p.placesThisRun)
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
    await stopForeground();
    await _plugin.cancel(id: runId);
    await _plugin.cancel(id: _id);
  }
}

/// Whether a backup stopped for a reason that goes away by itself (no connection to the server, an
/// address it refuses, too many requests): the next run tries again.
bool isTemporaryFailure(String? code) =>
    code == 'network' || code == 'ip_not_allowed' || code == 'ip_blocked' || code == 'too_many_requests';
