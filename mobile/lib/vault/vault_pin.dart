import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../core/providers.dart';

/// Unlocking a vault with a PIN or a pattern of its own (like a phone's secure folder).
///
/// The server keeps the vault key wrapped under the device key AND the PIN together: the device
/// key lives only here (in the platform keystore), the PIN only in the user's head, and the
/// server counts wrong PINs (5, then this unlock is removed and the password is needed).

enum PinKind { pin, pattern }

/// The shortest PIN (digits) and pattern (dots).
const vaultMinPinDigits = 4;
const vaultMinPatternDots = 4;

/// The secret sent to the server for a pattern: its dots (0..8, row by row) after a "P".
String patternSecret(List<int> dots) => 'P${dots.join()}';

bool validPin(String pin) => pin.length >= vaultMinPinDigits && pin.length <= 16 && RegExp(r'^\d+$').hasMatch(pin);
bool validPattern(List<int> dots) => dots.length >= vaultMinPatternDots && dots.toSet().length == dots.length && dots.every((d) => d >= 0 && d <= 8);

class PinCreds {
  const PinCreds(this.deviceId, this.deviceKey, this.kind);
  final String deviceId;
  final String deviceKey;
  final PinKind kind;
  String encode() => jsonEncode({'deviceId': deviceId, 'deviceKey': deviceKey, 'kind': kind.name});
  static PinCreds? decode(String? s) {
    if (s == null || s.isEmpty) return null;
    try {
      final j = jsonDecode(s) as Map;
      return PinCreds('${j['deviceId']}', '${j['deviceKey']}', j['kind'] == 'pattern' ? PinKind.pattern : PinKind.pin);
    } catch (_) {
      return null;
    }
  }
}

/// Where the device key is kept. The key is useless without the PIN, whose tries the server
/// counts, so it needs no fingerprint: the platform keystore is enough.
abstract class PinKeyStore {
  Future<String?> read(String slot);
  Future<void> write(String slot, String value);
  Future<void> delete(String slot);
}

class SecurePinKeyStore implements PinKeyStore {
  const SecurePinKeyStore([this._s = const FlutterSecureStorage()]);
  final FlutterSecureStorage _s;
  @override
  Future<String?> read(String slot) => _s.read(key: slot);
  @override
  Future<void> write(String slot, String value) => _s.write(key: slot, value: value);
  @override
  Future<void> delete(String slot) => _s.delete(key: slot);
}

enum PinUnlockOutcome { unlocked, wrong, removed, failed }

class PinUnlockResult {
  const PinUnlockResult(this.outcome, {this.vault, this.attemptsLeft, this.error});
  final PinUnlockOutcome outcome;
  final Vault? vault;
  final int? attemptsLeft;
  final Object? error;
}

class VaultPins {
  VaultPins({required this.store, required this.prefs, required this.slotPrefix});
  final PinKeyStore store;
  final SharedPreferences prefs;
  final String slotPrefix;

  String slot(int vaultId) => '${slotPrefix}_pin_$vaultId';
  String get _flag => 'vpin_';

  /// The kind of this device's PIN unlock for the vault, null when it has none.
  PinKind? kind(int vaultId) => switch (prefs.getString('$_flag${slot(vaultId)}')) {
        'pin' => PinKind.pin,
        'pattern' => PinKind.pattern,
        _ => null,
      };
  bool isEnrolled(int vaultId) => kind(vaultId) != null;
  String? deviceId(int vaultId) => prefs.getString('$_flag${slot(vaultId)}_id');

  /// Registers this device with the PIN (or pattern secret) and keeps its key here. On a local
  /// failure the server registration is rolled back.
  Future<void> enroll(ApiClient api, int vaultId, String deviceName, String password, String secret, PinKind kind) async {
    final old = deviceId(vaultId);
    final key = await api.enrollVaultDevice(vaultId, deviceName, password, pin: secret);
    try {
      await store.write(slot(vaultId), PinCreds(key.deviceId, key.deviceKey, kind).encode());
      await prefs.setString('$_flag${slot(vaultId)}', kind.name);
      await prefs.setString('$_flag${slot(vaultId)}_id', key.deviceId);
    } catch (e) {
      try {
        await api.revokeVaultDevice(vaultId, key.deviceId);
      } catch (_) {}
      await forget(vaultId);
      rethrow;
    }
    // A previous PIN of this device is replaced.
    if (old != null && old != key.deviceId) {
      try {
        await api.revokeVaultDevice(vaultId, old, password: password);
      } catch (_) {}
    }
  }

  Future<PinUnlockResult> unlock(ApiClient api, int vaultId, String secret) async {
    final creds = PinCreds.decode(await store.read(slot(vaultId)).catchError((_) => null));
    if (creds == null) {
      await forget(vaultId);
      return const PinUnlockResult(PinUnlockOutcome.removed);
    }
    try {
      final v = await api.unlockVault(vaultId, deviceId: creds.deviceId, deviceKey: creds.deviceKey, pin: secret);
      return PinUnlockResult(PinUnlockOutcome.unlocked, vault: v);
    } on ApiException catch (e) {
      if (e.code == 'vault_pin_removed') {
        await forget(vaultId);
        return const PinUnlockResult(PinUnlockOutcome.removed);
      }
      if (e.isBadSecret) {
        final left = e.extra?['attemptsLeft'];
        if (left is num) return PinUnlockResult(PinUnlockOutcome.wrong, attemptsLeft: left.toInt());
        // Not a PIN device any more (removed on the server): the password is needed.
        await forget(vaultId);
        return const PinUnlockResult(PinUnlockOutcome.removed);
      }
      return PinUnlockResult(PinUnlockOutcome.failed, error: e);
    }
  }

  /// Turns it off: removes this device on the server (with [password] when the vault is
  /// locked) and the local key.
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

  /// Removes the local key only.
  Future<void> forget(int vaultId) async {
    await store.delete(slot(vaultId)).catchError((_) {});
    await prefs.remove('$_flag${slot(vaultId)}');
    await prefs.remove('$_flag${slot(vaultId)}_id');
  }
}

/// PIN unlock for the signed-in account on this server (same slots as the fingerprint unlock).
final vaultPinsProvider = Provider<VaultPins>((ref) {
  final auth = ref.watch(authProvider);
  final prefix = 'pfv_${sha1.convert(utf8.encode(auth.account?.keyUrl ?? auth.serverUrl ?? '')).toString().substring(0, 10)}_${auth.user?.id ?? 0}';
  return VaultPins(store: const SecurePinKeyStore(), prefs: ref.read(localPrefsProvider).p, slotPrefix: prefix);
});
