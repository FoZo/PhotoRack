import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:photo_manager/photo_manager.dart';

import '../api/api_client.dart';
import '../vault/vault_logic.dart';
import '../api/upload.dart';
import '../core/gallery_access.dart';
import '../core/storage.dart';
import 'backup_db.dart';
import 'backup_logic.dart';
import 'place_restore.dart';

enum BackupPhase { idle, scanning, hashing, checking, uploading, restoring, finished, failed }

class BackupError {
  const BackupError(this.assetId, this.name, this.message);
  final String assetId;
  final String name;
  final String message;
}

class BackupProgress {
  const BackupProgress({
    this.phase = BackupPhase.idle,
    this.total = 0,
    this.backedUp = 0,
    this.step = 0,
    this.stepTotal = 0,
    this.currentName,
    this.currentSent = 0,
    this.currentSize = 0,
    this.errors = const [],
    this.message,
    this.uploadedThisRun = 0,
    this.alreadyThisRun = 0,
    this.placedThisRun = 0,
    this.placesThisRun = 0,
  });
  final BackupPhase phase;
  final int total;
  final int backedUp;

  /// Progress of the current phase (assets hashed / uploaded in this run).
  final int step;
  final int stepTotal;
  final String? currentName;
  final int currentSent;
  final int currentSize;
  final List<BackupError> errors;
  final String? message;
  final int uploadedThisRun;

  /// Found on the server in this run instead of being sent (some of them placed into the backup
  /// folder from another copy: [placedThisRun]).
  final int alreadyThisRun;
  final int placedThisRun;

  /// Photos on the server that got their place back (see PlaceRestorer).
  final int placesThisRun;

  /// The backup ended and left nothing to do.
  bool get complete => phase == BackupPhase.finished && errors.isEmpty && remaining == 0;

  int get remaining => total - backedUp < 0 ? 0 : total - backedUp;
  bool get running =>
      phase == BackupPhase.scanning || phase == BackupPhase.hashing || phase == BackupPhase.checking || phase == BackupPhase.uploading || phase == BackupPhase.restoring;
  double get currentFraction => currentSize == 0 ? 0 : currentSent / currentSize;

  BackupProgress copyWith({
    BackupPhase? phase,
    int? total,
    int? backedUp,
    int? step,
    int? stepTotal,
    String? currentName,
    int? currentSent,
    int? currentSize,
    List<BackupError>? errors,
    String? message,
    int? uploadedThisRun,
    int? alreadyThisRun,
    int? placedThisRun,
    int? placesThisRun,
    bool clearCurrent = false,
  }) =>
      BackupProgress(
        phase: phase ?? this.phase,
        total: total ?? this.total,
        backedUp: backedUp ?? this.backedUp,
        step: step ?? this.step,
        stepTotal: stepTotal ?? this.stepTotal,
        currentName: clearCurrent ? null : (currentName ?? this.currentName),
        currentSent: clearCurrent ? 0 : (currentSent ?? this.currentSent),
        currentSize: clearCurrent ? 0 : (currentSize ?? this.currentSize),
        errors: errors ?? this.errors,
        message: message ?? this.message,
        uploadedThisRun: uploadedThisRun ?? this.uploadedThisRun,
        alreadyThisRun: alreadyThisRun ?? this.alreadyThisRun,
        placedThisRun: placedThisRun ?? this.placedThisRun,
        placesThisRun: placesThisRun ?? this.placesThisRun,
      );
}

Future<String> sha1OfFile(File f) async => (await sha1.bind(f.openRead()).first).toString();

/// Enumerates the selected device albums and returns de-duplicated assets.
Future<List<AssetEntity>> gatherAssets(BackupConfig cfg) async {
  if (cfg.albumIds.isEmpty) return const [];
  final type = cfg.includeVideos ? RequestType.common : RequestType.image;
  final paths = await PhotoManager.getAssetPathList(type: type, hasAll: true);
  final wanted = cfg.albumIds.toSet();
  final byId = <String, AssetEntity>{};
  for (final path in paths.where((p) => wanted.contains(p.id))) {
    final count = await path.assetCountAsync;
    for (var start = 0; start < count; start += 500) {
      final page = await path.getAssetListRange(start: start, end: start + 500);
      for (final a in page) {
        if (!cfg.includeVideos && a.type == AssetType.video) continue;
        if (a.type != AssetType.image && a.type != AssetType.video) continue;
        byId.putIfAbsent(a.id, () => a);
      }
    }
  }
  // newest first
  final list = byId.values.toList()..sort((a, b) => b.createDateTime.compareTo(a.createDateTime));
  return list;
}

/// Every photo and video of the phone, for [PlaceRestorer]: also those that are not in the backup,
/// they may have been uploaded by hand. [checked] ones are left out.
Future<List<PhonePhoto>> gatherForPlaces(BackupDb db) async {
  final all = await PhotoManager.getAssetPathList(type: RequestType.common, onlyAll: true);
  if (all.isEmpty) return const [];
  final checked = await db.placesChecked();
  final assets = <AssetInfo, AssetEntity>{};
  final count = await all.first.assetCountAsync;
  for (var start = 0; start < count; start += 500) {
    for (final a in await all.first.getAssetListRange(start: start, end: start + 500)) {
      final info = infoOf(a);
      if (checked[a.id] != info.modified) assets[info] = a;
    }
  }
  final recs = await db.getMany(assets.keys.map((e) => e.id));
  return [
    for (final MapEntry(key: info, value: a) in assets.entries)
      PhonePhoto(
        id: a.id,
        modified: info.modified,
        file: () => a.originFile,
        size: recs[a.id]?.modified == info.modified ? recs[a.id]!.size : null,
        sentAs: isDone(recs[a.id], info.modified) ? recs[a.id]!.sha1 : null,
      ),
  ];
}

AssetInfo infoOf(AssetEntity a) => AssetInfo(a.id, a.modifiedDateSecond ?? 0, a.type == AssetType.video);

/// Counts for the Backup screen without hashing or uploading anything.
Future<BackupCounts> countBackup(BackupConfig cfg, BackupDb db) async {
  final assets = await gatherAssets(cfg);
  final infos = assets.map(infoOf).toList();
  final recs = await db.getMany(infos.map((e) => e.id));
  return computeCounts(infos, recs);
}

/// The folder name of this phone in backups. Once used it is stored, so renaming the phone later
/// does not start a new folder. Phones that backed up before 1.5.0 keep their old name (brand and
/// model); new ones get the name set in the phone's settings.
Future<String> backupDeviceName(BackupConfig cfg, BackupDb db) async {
  if (cfg.deviceName.isNotEmpty) return sanitizeFolderName(cfg.deviceName);
  return sanitizeFolderName(await db.anyUploaded() ? await deviceModelName() : await deviceDisplayName());
}

class BackupEngine {
  BackupEngine({
    required this.api,
    required this.db,
    required this.config,
    required this.backupFolder,
    required this.deviceName,
    this.appVersion = '',
    this.confirmUpload,
    this.onProgress,
    this.isCancelled,
    this.background = false,
  });

  final ApiClient api;
  final BackupDb db;
  final BackupConfig config;
  final String backupFolder;
  final String deviceName;
  final String appVersion;

  /// Asked before sending more than [largeUpload] files (foreground runs only): `send` files to
  /// upload, `placed` more the server will take from copies it already has. False cancels.
  final Future<bool> Function(int send, int placed)? confirmUpload;
  static const largeUpload = 500;
  final void Function(BackupProgress)? onProgress;
  final bool Function()? isCancelled;

  /// Run by the background job, without a screen.
  final bool background;

  BackupProgress _p = const BackupProgress();
  final List<BackupError> _errors = [];

  void _emit(BackupProgress p) {
    _p = p;
    onProgress?.call(p);
  }

  bool get _cancelled => isCancelled?.call() ?? false;

  /// Runs one full backup pass: scan, hash (cached), check, upload; then tells the server how it
  /// went (Admin -> Server status).
  Future<BackupProgress> run() async {
    final started = DateTime.now();
    final p = await _run();
    await _report(p, started);
    return p;
  }

  Future<void> _report(BackupProgress p, DateTime started) async {
    final status = switch (p.phase) {
      BackupPhase.finished => 'finished',
      BackupPhase.failed => 'failed',
      _ => p.message == 'cancelled' ? 'cancelled' : null,
    };
    if (status == null || p.message == 'locked') return;
    try {
      await api.backupReport({
        'device': deviceName,
        'folder': backupDirectory(backupFolder),
        'appVersion': appVersion,
        'status': status,
        'message': status == 'failed' ? (p.message ?? '') : '',
        'onDevice': p.total,
        'backedUp': p.backedUp,
        'uploaded': p.uploadedThisRun,
        'already': p.alreadyThisRun,
        'placed': p.placedThisRun,
        'failed': p.errors.length,
        'errors': [for (final e in p.errors.take(20)) {'name': e.name, 'error': e.message}],
        'startedAt': started.toUtc().toIso8601String(),
        'finishedAt': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {
      // Older servers do not know reports; the backup itself is done.
    }
  }

  Future<BackupProgress> _run() async {
    _errors.clear();
    try {
      _emit(const BackupProgress(phase: BackupPhase.scanning));
      if (background) {
        // Without a screen photo_manager cannot check the permission (its check needs an Activity
        // and fails with a NullPointerException): the background job is only set up after the app
        // was given access, and reading the gallery without it simply fails below.
        await PhotoManager.setIgnorePermissionCheck(true);
      } else {
        final perm = await requestGalleryAccess();
        if (!perm.hasAccess) {
          _emit(_p.copyWith(phase: BackupPhase.failed, message: 'permission'));
          return _p;
        }
      }
      // Backup must never write into a vault (an unlocked vault would silently encrypt the uploads).
      try {
        final vaults = await api.vaults();
        if (isInsideVault(backupDirectory(backupFolder), vaults)) {
          _emit(_p.copyWith(phase: BackupPhase.failed, message: 'vault_backup'));
          return _p;
        }
      } on ApiException {
        // Servers without vault support: nothing to guard.
      }
      final assets = await gatherAssets(config);
      final infos = assets.map(infoOf).toList();
      final records = await db.getMany(infos.map((e) => e.id));
      var backedUp = infos.where((a) => isDone(records[a.id], a.modified)).length;
      _emit(_p.copyWith(total: assets.length, backedUp: backedUp));

      // 1. Hash only new or changed assets.
      final toHash = assets.where((a) => needsHash(records[a.id], infoOf(a).modified) && !isDone(records[a.id], infoOf(a).modified)).toList();
      _emit(_p.copyWith(phase: BackupPhase.hashing, step: 0, stepTotal: toHash.length));
      var hashed = 0;
      final fresh = <AssetRecord>[];
      for (final a in toHash) {
        if (_cancelled) return _cancel();
        final info = infoOf(a);
        try {
          final f = await a.originFile;
          if (f == null) throw StateError('original file unavailable');
          final size = await f.length();
          final digest = await sha1OfFile(f);
          final rec = AssetRecord(id: a.id, modified: info.modified, size: size, sha1: digest);
          records[a.id] = rec;
          fresh.add(rec);
        } catch (e) {
          _errors.add(BackupError(a.id, await _safeTitle(a), 'hash: $e'));
        }
        hashed++;
        if (fresh.length >= 50) {
          await db.putAll(fresh);
          fresh.clear();
        }
        if (hashed % 5 == 0 || hashed == toHash.length) {
          _emit(_p.copyWith(step: hashed, currentName: null, clearCurrent: true, errors: List.of(_errors)));
        }
      }
      if (fresh.isNotEmpty) await db.putAll(fresh);
      await _clearCache();

      // 2. Ask the server which hashes it already has.
      final pending = assets.where((a) {
        final r = records[a.id];
        return r != null && r.sha1 != null && !isDone(r, infoOf(a).modified);
      }).toList();
      _emit(_p.copyWith(phase: BackupPhase.checking, step: 0, stepTotal: pending.length));
      final needUpload = <AssetEntity>[];
      var checked = 0;
      var already = 0;
      var elsewhere = 0;
      final dir = backupDirectory(backupFolder);
      for (final chunk in batches(pending, 1000)) {
        if (_cancelled) return _cancel();
        final recs = chunk.map((a) => records[a.id]!).toList();
        // Newer servers answer for the backup folder and put copies found elsewhere into it
        // during the upload step without receiving the bytes again.
        final check = await api.backupCheck(recs.map((r) => r.sha1!).toList(), directory: dir);
        final diff = diffWithServer(recs, check.existing);
        elsewhere += diff.toUpload.where((r) => check.elsewhere.contains(r.sha1)).length;
        final have = diff.alreadyOnServer.map((r) => r.copyWith(uploaded: true, clearError: true, clearUploadId: true)).toList();
        await db.putAll(have);
        for (final r in have) {
          records[r.id] = r;
        }
        backedUp += have.length;
        already += have.length;
        final missingIds = diff.toUpload.map((r) => r.id).toSet();
        needUpload.addAll(chunk.where((a) => missingIds.contains(a.id)));
        checked += chunk.length;
        _emit(_p.copyWith(step: checked, backedUp: backedUp, alreadyThisRun: already));
      }

      final send = needUpload.length - elsewhere;
      if (send > largeUpload && confirmUpload != null && !await confirmUpload!(send, elsewhere)) return _cancel();

      // 3. Upload what the server does not have.
      _emit(_p.copyWith(phase: BackupPhase.uploading, step: 0, stepTotal: needUpload.length, errors: List.of(_errors)));
      final uploader = ChunkedUploader(api);
      if (needUpload.isNotEmpty) await api.ensureFolder(dir);
      var done = 0;
      var uploaded = 0;
      var placed = 0;
      for (final a in needUpload) {
        if (_cancelled) return _cancel();
        final rec = records[a.id]!;
        final title = await _safeTitle(a);
        final name = ensureFilename(title, a.id, mime: await a.mimeTypeAsync, isVideo: a.type == AssetType.video);
        _emit(_p.copyWith(currentName: name, currentSent: 0, currentSize: rec.size, step: done));
        try {
          final file = await a.originFile;
          if (file == null) throw StateError('original file unavailable');
          final size = await file.length();
          if (size == 0) throw StateError('empty file');
          final out = await uploader.upload(
            file: file,
            directory: dir,
            filename: name,
            relativePath: backupRelativePath(deviceName, a.createDateTime, name, layout: config.layout),
            sha1: rec.sha1,
            modifiedAt: a.createDateTime,
            dedupe: true,
            conflict: 'rename',
            existingUploadId: rec.uploadId,
            isCancelled: () => _cancelled,
            onUploadId: (id) => db.setUploadId(a.id, id),
            onProgress: (sent, total) => _emit(_p.copyWith(currentSent: sent, currentSize: total)),
          );
          if (out.status == 'done' || out.status == 'exists' || out.status == 'skipped') {
            final r = rec.copyWith(uploaded: true, clearError: true, clearUploadId: true);
            records[a.id] = r;
            await db.put(r);
            backedUp++;
            if (out.status == 'done') {
              uploaded++;
            } else {
              already++;
              if (out.placed != null) placed++;
            }
          }
        } on ApiException catch (e) {
          if (e.code == 'cancelled') return _cancel();
          // The content is not what was hashed: the photo was read without its place then and with
          // it now, or the other way round. Forgetting the hash makes the next run take it again.
          final stale = e.code == 'bad_request' && e.message.contains('sha1 mismatch');
          await db.put(stale ? AssetRecord(id: a.id, modified: rec.modified, size: rec.size, error: e.code) : rec.copyWith(error: e.code));
          _errors.add(BackupError(a.id, name, e.code));
          // Connection / auth / quota problems affect every remaining asset.
          if (e.isNetwork || e.isUnauthorized || e.isAddressRefused || e.code == 'quota_exceeded' || e.code == 'too_many_requests' || e.isInsufficientStorage) {
            _emit(_p.copyWith(phase: BackupPhase.failed, message: e.code, errors: List.of(_errors), clearCurrent: true));
            await _clearCache();
            return _p;
          }
        } catch (e) {
          await db.put(rec.copyWith(error: '$e'));
          _errors.add(BackupError(a.id, name, '$e'));
        }
        done++;
        _emit(_p.copyWith(
            step: done, backedUp: backedUp, uploadedThisRun: uploaded, alreadyThisRun: already, placedThisRun: placed, errors: List.of(_errors), clearCurrent: true));
        await _clearCache();
      }
      _emit(_p.copyWith(
          phase: BackupPhase.finished,
          backedUp: backedUp,
          uploadedThisRun: uploaded,
          alreadyThisRun: already,
          placedThisRun: placed,
          errors: List.of(_errors),
          clearCurrent: true));
      return _p;
    } on ApiException catch (e) {
      _emit(_p.copyWith(phase: BackupPhase.failed, message: e.code, errors: List.of(_errors), clearCurrent: true));
      return _p;
    } catch (e) {
      _emit(_p.copyWith(phase: BackupPhase.failed, message: '$e', errors: List.of(_errors), clearCurrent: true));
      return _p;
    }
  }

  BackupProgress _cancel() {
    _emit(_p.copyWith(phase: BackupPhase.idle, message: 'cancelled', errors: List.of(_errors), clearCurrent: true));
    return _p;
  }

  Future<String> _safeTitle(AssetEntity a) async {
    try {
      return await a.titleAsync;
    } catch (_) {
      return a.title ?? a.id;
    }
  }

  Future<void> _clearCache() async {
    try {
      await PhotoManager.clearFileCache();
    } catch (_) {}
  }
}
