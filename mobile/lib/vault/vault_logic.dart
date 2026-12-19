// Pure (UI-free) vault logic: password strength, idle clock, background lock
// policy, path helpers and the biometric key lifecycle. Everything here is
// unit-tested with fakes.
import 'dart:convert';

import '../api/api_client.dart';
import '../api/models.dart';

/// Minimum password length required by the server.
const int vaultMinPasswordLength = 10;

/// Absolute unlock lifetime on the server (docs/ARCHITECTURE.md).
const Duration vaultAbsoluteLimit = Duration(hours: 2);

/// Password strength 0 (too short / trivial) .. 4 (strong).
int passwordStrength(String p) {
  if (p.length < vaultMinPasswordLength) return p.isEmpty ? 0 : 1;
  var classes = 0;
  if (RegExp(r'[a-z]').hasMatch(p)) classes++;
  if (RegExp(r'[A-Z]').hasMatch(p)) classes++;
  if (RegExp(r'[0-9]').hasMatch(p)) classes++;
  if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) classes++;
  var score = 1;
  if (p.length >= 12) score++;
  if (classes >= 3) score++;
  if (p.length >= 16 && classes >= 2) score++;
  if (p.toLowerCase().split('').toSet().length <= 3) score = 1; // "aaaaaaaaaaaa"
  return score.clamp(1, 4);
}

/// What the app does when it goes to the background while a vault is unlocked.
enum BackgroundLockPolicy {
  immediately,
  afterOneMinute,
  followServer;

  static BackgroundLockPolicy parse(String? s) => BackgroundLockPolicy.values.firstWhere((e) => e.name == s, orElse: () => BackgroundLockPolicy.immediately);
}

/// True when a vault must be locked after the app returned to the foreground.
bool shouldLockAfterBackground({
  required BackgroundLockPolicy policy,
  required DateTime backgroundedAt,
  required DateTime now,
}) {
  switch (policy) {
    case BackgroundLockPolicy.immediately:
      return true;
    case BackgroundLockPolicy.afterOneMinute:
      return now.difference(backgroundedAt) >= const Duration(minutes: 1);
    case BackgroundLockPolicy.followServer:
      return false; // the server timeout decides
  }
}

/// Idle limit of a vault that locks whenever it is left (autoLockMinutes 0): the server's
/// safety net for when the app could not say so.
const vaultLeaveLockIdle = Duration(minutes: 5);

/// Whether a route path of the app shows the inside of the vault.
bool insideVaultRoute(String path, int id) => path == '/folders/vault/$id';

/// The idle timeout of a vault's auto-lock setting.
Duration vaultIdleTimeout(int autoLockMinutes) => autoLockMinutes <= 0 ? vaultLeaveLockIdle : Duration(minutes: autoLockMinutes);

/// Idle auto-lock clock mirroring the server: the timeout restarts on every
/// request, and the unlock never lasts longer than [vaultAbsoluteLimit].
class VaultIdleClock {
  VaultIdleClock({required this.timeout, required DateTime unlockedAt, this.absolute = vaultAbsoluteLimit})
      : unlockedAt = unlockedAt,
        _last = unlockedAt;

  Duration timeout;
  final Duration absolute;
  final DateTime unlockedAt;
  DateTime _last;

  void touch(DateTime now) {
    if (now.isAfter(_last)) _last = now;
  }

  /// Time left before the vault locks by itself (never negative).
  Duration remaining(DateTime now) {
    final idle = timeout - now.difference(_last);
    final abs = absolute - now.difference(unlockedAt);
    final r = idle < abs ? idle : abs;
    return r.isNegative ? Duration.zero : r;
  }

  bool expired(DateTime now) => remaining(now) == Duration.zero;

  static String format(Duration d) {
    final s = d.inSeconds;
    final m = s ~/ 60;
    return '$m:${(s % 60).toString().padLeft(2, '0')}';
  }
}

/// Parses the vault id out of an API path like `/vaults/3/items/...`.
int? vaultIdFromPath(String path) {
  final m = RegExp(r'/vaults/(\d+)').firstMatch(path);
  return m == null ? null : int.tryParse(m.group(1)!);
}

/// True when [path] equals or lies below the root of one of [vaults].
bool isInsideVault(String path, Iterable<Vault> vaults) {
  final p = path.endsWith('/') && path.length > 1 ? path.substring(0, path.length - 1) : path;
  return vaults.any((v) => p == v.path || p.startsWith('${v.path}/'));
}

/// Joins a vault-relative path ("/", "/a/b") with a child name.
String vaultJoin(String parent, String name) => parent == '/' || parent.isEmpty ? '/$name' : '$parent/$name';

String vaultParent(String path) {
  final i = path.lastIndexOf('/');
  return i <= 0 ? '/' : path.substring(0, i);
}

// ---- biometric key lifecycle --------------------------------------------------

/// Device credentials for one vault, kept behind biometrics.
class DeviceCreds {
  const DeviceCreds(this.deviceId, this.deviceKey);
  final String deviceId;
  final String deviceKey;
  String encode() => jsonEncode({'deviceId': deviceId, 'deviceKey': deviceKey});
  static DeviceCreds? decode(String? s) {
    if (s == null || s.isEmpty) return null;
    try {
      final j = jsonDecode(s) as Map;
      return DeviceCreds('${j['deviceId']}', '${j['deviceKey']}');
    } catch (_) {
      return null;
    }
  }
}

enum BiometricAvailability { available, notEnrolled, unsupported }

/// Why reading the biometric-protected key failed.
enum BiometricReadFailure { cancelled, keyInvalidated, lockedOut, unavailable }

class BiometricReadException implements Exception {
  BiometricReadException(this.failure);
  final BiometricReadFailure failure;
  @override
  String toString() => 'BiometricReadException($failure)';
}

/// Platform seam (Android Keystore / iOS Keychain behind biometrics).
abstract class BiometricKeyStore {
  Future<BiometricAvailability> availability();

  /// Stores [creds]; may prompt for biometrics.
  Future<void> write(String slot, DeviceCreds creds);

  /// Returns null when nothing is stored. Prompts for biometrics.
  /// Throws [BiometricReadException].
  Future<DeviceCreds?> read(String slot);
  Future<void> delete(String slot);
}

/// Non-secret record of which vaults have biometric unlock on this device.
abstract class BiometricFlags {
  String? deviceId(String slot);
  Future<void> setDeviceId(String slot, String? deviceId);
}

enum BiometricUnlockOutcome {
  /// Vault unlocked.
  unlocked,

  /// User cancelled the prompt: stay on the password form, keep the key.
  cancelled,

  /// Key invalidated (new fingerprint enrolled) or revoked on the server: local key removed,
  /// the user must use the password and can re-enroll.
  needsPassword,

  /// Not enrolled or not available on this device.
  notEnrolled,

  /// Transient failure (network, lockout): key kept.
  failed,
}

class BiometricUnlockResult {
  const BiometricUnlockResult(this.outcome, {this.vault, this.reason});
  final BiometricUnlockOutcome outcome;
  final Vault? vault;
  final BiometricReadFailure? reason;
}

/// Orchestrates enroll / unlock / disable on top of the seams above.
class VaultBiometrics {
  VaultBiometrics({required this.store, required this.flags, required this.slotPrefix});
  final BiometricKeyStore store;
  final BiometricFlags flags;
  final String slotPrefix;

  String slot(int vaultId) => '${slotPrefix}_$vaultId';

  bool isEnrolled(int vaultId) => flags.deviceId(slot(vaultId)) != null;
  String? deviceId(int vaultId) => flags.deviceId(slot(vaultId));

  Future<bool> canEnroll() async => (await store.availability()) == BiometricAvailability.available;

  /// Registers this device on the server and stores the key behind biometrics.
  /// On any local failure the server registration is rolled back.
  Future<void> enroll(ApiClient api, int vaultId, String deviceName, String password) async {
    final key = await api.enrollVaultDevice(vaultId, deviceName, password);
    try {
      await store.write(slot(vaultId), DeviceCreds(key.deviceId, key.deviceKey));
      await flags.setDeviceId(slot(vaultId), key.deviceId);
      await _revokeStale(api, vaultId, password);
    } catch (e) {
      try {
        await api.revokeVaultDevice(vaultId, key.deviceId);
      } catch (_) {}
      await store.delete(slot(vaultId)).catchError((_) {});
      await flags.setDeviceId(slot(vaultId), null);
      rethrow;
    }
  }

  Future<BiometricUnlockResult> unlock(ApiClient api, int vaultId) async {
    if (!isEnrolled(vaultId)) return const BiometricUnlockResult(BiometricUnlockOutcome.notEnrolled);
    DeviceCreds? creds;
    try {
      creds = await store.read(slot(vaultId));
    } on BiometricReadException catch (e) {
      switch (e.failure) {
        case BiometricReadFailure.cancelled:
          return BiometricUnlockResult(BiometricUnlockOutcome.cancelled, reason: e.failure);
        case BiometricReadFailure.keyInvalidated:
          // The server still lists this device; remember it so the next enrollment can revoke it.
          final old = deviceId(vaultId);
          if (old != null) await flags.setDeviceId('${slot(vaultId)}_stale', old);
          await forget(vaultId);
          return BiometricUnlockResult(BiometricUnlockOutcome.needsPassword, reason: e.failure);
        case BiometricReadFailure.lockedOut:
        case BiometricReadFailure.unavailable:
          return BiometricUnlockResult(BiometricUnlockOutcome.failed, reason: e.failure);
      }
    }
    if (creds == null) {
      await forget(vaultId);
      return const BiometricUnlockResult(BiometricUnlockOutcome.needsPassword);
    }
    try {
      final v = await api.unlockVault(vaultId, deviceId: creds.deviceId, deviceKey: creds.deviceKey);
      return BiometricUnlockResult(BiometricUnlockOutcome.unlocked, vault: v);
    } on ApiException catch (e) {
      // Device revoked on the server (or key unknown): drop the local key.
      if (e.isBadSecret || e.isNotFound || e.status == 400 || e.status == 403) {
        await forget(vaultId);
        return const BiometricUnlockResult(BiometricUnlockOutcome.needsPassword);
      }
      return const BiometricUnlockResult(BiometricUnlockOutcome.failed);
    }
  }

  Future<void> _revokeStale(ApiClient api, int vaultId, String password) async {
    final stale = flags.deviceId('${slot(vaultId)}_stale');
    if (stale == null) return;
    try {
      await api.revokeVaultDevice(vaultId, stale, password: password);
    } on ApiException {
      // already gone or not allowed: nothing to clean up
    }
    await flags.setDeviceId('${slot(vaultId)}_stale', null);
  }

  /// Removes the local key only.
  Future<void> forget(int vaultId) async {
    try {
      await store.delete(slot(vaultId));
    } catch (_) {}
    await flags.setDeviceId(slot(vaultId), null);
  }

  /// Removes the local key and revokes the device on the server (best effort).
  ///
  /// A locked vault answers 423; the error is rethrown with the local key kept so the caller can
  /// ask for the vault password and call again with [password].
  Future<void> disable(ApiClient api, int vaultId, {String? password}) async {
    final id = deviceId(vaultId);
    if (id != null) {
      try {
        await api.revokeVaultDevice(vaultId, id, password: password);
      } on ApiException catch (e) {
        if (!e.isNotFound) rethrow;
      }
    }
    await forget(vaultId);
  }

  /// Drops local keys for devices the server no longer lists (revoked elsewhere).
  Future<void> reconcile(int vaultId, List<VaultDevice> serverDevices) async {
    final id = deviceId(vaultId);
    if (id != null && !serverDevices.any((d) => d.id == id)) await forget(vaultId);
  }
}
