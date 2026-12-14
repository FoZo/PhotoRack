import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:photo_manager/photo_manager.dart';

import '../api/api_client.dart';
import '../vault/vault_logic.dart';
import '../api/upload.dart';
import '../core/storage.dart';
import 'backup_db.dart';
import 'backup_logic.dart';

enum BackupPhase { idle, scanning, hashing, checking, uploading, finished, failed }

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

  int get remaining => total - backedUp < 0 ? 0 : total - backedUp;
  bool get running =>
      phase == BackupPhase.scanning || phase == BackupPhase.hashing || phase == BackupPhase.checking || phase == BackupPhase.uploading;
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

AssetInfo infoOf(AssetEntity a) => AssetInfo(a.id, a.modifiedDateSecond ?? 0, a.type == AssetType.video);

/// Counts for the Backup screen without hashing or uploading anything.
Future<BackupCounts> countBackup(BackupConfig cfg, BackupDb db) async {
  final assets = await gatherAssets(cfg);
  final infos = assets.map(infoOf).toList();
  final recs = await db.getMany(infos.map((e) => e.id));
  return computeCounts(infos, recs);
}

class BackupEngine {
  BackupEngine({
    required this.api,
    required this.db,
    required this.config,
    required this.backupFolder,
    required this.deviceName,
    this.onProgress,
    this.isCancelled,
  });

  final ApiClient api;
  final BackupDb db;
  final BackupConfig config;
  final String backupFolder;
  final String deviceName;
  final void Function(BackupProgress)? onProgress;
  final bool Function()? isCancelled;

  BackupProgress _p = const BackupProgress();
  final List<BackupError> _errors = [];

  void _emit(BackupProgress p) {
    _p = p;
    onProgress?.call(p);
  }

  bool get _cancelled => isCancelled?.call() ?? false;

  /// Runs one full backup pass: scan, hash (cached), check, upload.
  Future<BackupProgress> run() async {
    _errors.clear();
    try {
      _emit(const BackupProgress(phase: BackupPhase.scanning));
      final perm = await PhotoManager.requestPermissionExtend();
      if (!perm.hasAccess) {
        _emit(_p.copyWith(phase: BackupPhase.failed, message: 'permission'));
        return _p;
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
      for (final chunk in batches(pending, 1000)) {
        if (_cancelled) return _cancel();
        final recs = chunk.map((a) => records[a.id]!).toList();
        final existing = await api.backupCheck(recs.map((r) => r.sha1!).toList());
        final diff = diffWithServer(recs, existing);
        final have = diff.alreadyOnServer.map((r) => r.copyWith(uploaded: true, clearError: true, clearUploadId: true)).toList();
        await db.putAll(have);
        for (final r in have) {
          records[r.id] = r;
        }
        backedUp += have.length;
        final missingIds = diff.toUpload.map((r) => r.id).toSet();
        needUpload.addAll(chunk.where((a) => missingIds.contains(a.id)));
        checked += chunk.length;
        _emit(_p.copyWith(step: checked, backedUp: backedUp));
      }

      // 3. Upload what the server does not have.
      _emit(_p.copyWith(phase: BackupPhase.uploading, step: 0, stepTotal: needUpload.length, errors: List.of(_errors)));
      final uploader = ChunkedUploader(api);
      final dir = backupDirectory(backupFolder);
      if (needUpload.isNotEmpty) await api.ensureFolder(dir);
      var done = 0;
      var uploaded = 0;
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
            relativePath: backupRelativePath(deviceName, a.createDateTime, name),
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
            uploaded++;
          }
        } on ApiException catch (e) {
          if (e.code == 'cancelled') return _cancel();
          await db.put(rec.copyWith(error: e.code));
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
        _emit(_p.copyWith(step: done, backedUp: backedUp, uploadedThisRun: uploaded, errors: List.of(_errors), clearCurrent: true));
        await _clearCache();
      }
      _emit(_p.copyWith(
          phase: BackupPhase.finished, backedUp: backedUp, uploadedThisRun: uploaded, errors: List.of(_errors), clearCurrent: true));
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
