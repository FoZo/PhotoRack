import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../core/providers.dart';
import 'biometric_impl.dart';
import 'vault_logic.dart';

/// Local view of one unlocked vault.
class VaultSession {
  VaultSession(this.vault, this.clock);
  Vault vault;
  final VaultIdleClock clock;
}

class VaultSessionsState {
  const VaultSessionsState({this.unlocked = const {}, this.lockEpoch = 0});

  /// Unlocked vaults by id.
  final Map<int, VaultSession> unlocked;

  /// Bumped on every lock so listeners (viewers, image providers) can react.
  final int lockEpoch;

  bool isUnlocked(int id) => unlocked.containsKey(id);
}

/// Tracks which vaults are unlocked in this app session, runs the idle clock,
/// and clears in-memory vault content whenever a vault locks.
class VaultSessions extends Notifier<VaultSessionsState> {
  Timer? _tick;
  DateTime? _backgroundedAt;
  int _externalUi = 0;

  @override
  VaultSessionsState build() {
    ref.onDispose(() => _tick?.cancel());
    return const VaultSessionsState();
  }

  ApiClient? get _api => ref.read(authProvider.notifier).client;

  // ---- lifecycle of an unlock ------------------------------------------------

  void markUnlocked(Vault v) {
    final now = DateTime.now();
    final existing = state.unlocked[v.id];
    final clock = existing?.clock ?? VaultIdleClock(timeout: vaultIdleTimeout(v.autoLockMinutes), unlockedAt: now);
    clock.timeout = vaultIdleTimeout(v.autoLockMinutes);
    clock.touch(now);
    state = VaultSessionsState(unlocked: {...state.unlocked, v.id: VaultSession(v, clock)}, lockEpoch: state.lockEpoch);
    _ensureTicker();
  }

  // ---- lock on leaving (autoLockMinutes 0) ----------------------------------

  /// The app moved to another screen ([path] of the route). Vaults that lock on leaving lock when
  /// it is not inside them any more (a moment later, so a brief hop does not count). Photos and
  /// settings opened from a vault stay on its route.
  void onLocation(String path) {
    _location = path;
    final leaving = [
      for (final s in state.unlocked.values)
        if (s.vault.autoLockMinutes == 0 && !insideVaultRoute(path, s.vault.id)) s.vault.id,
    ];
    if (leaving.isEmpty) return;
    Timer(const Duration(milliseconds: 800), () {
      for (final id in leaving) {
        if (!insideVaultRoute(_location, id) && state.unlocked[id]?.vault.autoLockMinutes == 0) unawaited(lock(id));
      }
    });
  }

  String _location = '';

  /// Any successful vault request restarts the idle clock.
  void touch(int id) => state.unlocked[id]?.clock.touch(DateTime.now());

  /// Local lock (the server already locked, or we are about to tell it).
  void markLocked(int id) {
    if (!state.unlocked.containsKey(id)) return;
    final m = {...state.unlocked}..remove(id);
    state = VaultSessionsState(unlocked: m, lockEpoch: state.lockEpoch + 1);
    clearVaultMemory();
    if (m.isEmpty) _tick?.cancel();
  }

  /// Locks on the server and locally.
  Future<void> lock(int id) async {
    markLocked(id);
    try {
      await _api?.lockVault(id);
    } catch (_) {}
  }

  /// A vault that locks on leaving was used from outside (files copied into it): locks it again.
  Future<void> lockIfLeft(Vault v) async {
    if (v.autoLockMinutes == 0 && !insideVaultRoute(_location, v.id)) await lock(v.id);
  }

  Future<void> lockAll() async {
    final ids = state.unlocked.keys.toList();
    for (final id in ids) {
      await lock(id);
    }
  }

  /// Logout / session end: the server already dropped the unlocks.
  void clearAll() {
    if (state.unlocked.isEmpty) return;
    state = VaultSessionsState(lockEpoch: state.lockEpoch + 1);
    clearVaultMemory();
    _tick?.cancel();
  }

  /// Handles a 423 anywhere in the app.
  void onServerLocked(String path) {
    final id = vaultIdFromPath(path);
    if (id != null) {
      markLocked(id);
    } else {
      // e.g. an upload into a vault: reconcile with the server.
      unawaited(refresh());
    }
  }

  /// Re-reads vault states from the server.
  Future<void> refresh() async {
    try {
      final list = await _api?.vaults() ?? const <Vault>[];
      for (final v in list) {
        if (v.locked) {
          markLocked(v.id);
        } else {
          markUnlocked(v);
        }
      }
    } catch (_) {}
  }

  void _ensureTicker() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      for (final e in state.unlocked.entries.toList()) {
        if (e.value.clock.expired(now)) markLocked(e.key);
      }
    });
  }

  // ---- app lifecycle ---------------------------------------------------------

  /// Run [body] while an external activity (picker, share sheet) is on top, so
  /// leaving the app does not count as going to the background.
  Future<T> withExternalUi<T>(Future<T> Function() body) async {
    _externalUi++;
    try {
      return await body();
    } finally {
      _externalUi--;
    }
  }

  /// Runs [body], a long copy into vault [id]: the vault neither runs out of time nor locks when
  /// the app is left meanwhile, and the screen stays on. If the app is still in the background at
  /// the end, the vaults lock then.
  Future<T> whileWorking<T>(int id, Future<T> Function() body) async {
    void wake(bool on) => unawaited(WakelockPlus.toggle(enable: on).catchError((_) {}));
    final keep = Timer.periodic(const Duration(seconds: 20), (_) => touch(id));
    wake(true);
    try {
      return await withExternalUi(body);
    } finally {
      keep.cancel();
      wake(false);
      final life = WidgetsBinding.instance.lifecycleState;
      if (life == AppLifecycleState.paused || life == AppLifecycleState.hidden) onBackgrounded();
    }
  }

  BackgroundLockPolicy get policy => BackgroundLockPolicy.parse(ref.read(localPrefsProvider).vaultBackgroundPolicy);

  void onBackgrounded() {
    if (state.unlocked.isEmpty || _externalUi > 0) return;
    _backgroundedAt = DateTime.now();
    if (policy == BackgroundLockPolicy.immediately) {
      unawaited(lockAll());
      return;
    }
    // Leaving the app leaves the vaults that lock on leaving.
    for (final s in state.unlocked.values.toList()) {
      if (s.vault.autoLockMinutes == 0) unawaited(lock(s.vault.id));
    }
  }

  void onResumed() {
    final at = _backgroundedAt;
    _backgroundedAt = null;
    if (state.unlocked.isEmpty) return;
    if (at != null && shouldLockAfterBackground(policy: policy, backgroundedAt: at, now: DateTime.now())) {
      unawaited(lockAll());
    } else {
      unawaited(refresh());
    }
  }
}

final vaultSessionsProvider = NotifierProvider<VaultSessions, VaultSessionsState>(VaultSessions.new);

/// Drops every decoded vault image and in-memory byte cache.
void clearVaultMemory() {
  VaultBytesCache.instance.clear();
  PaintingBinding.instance.imageCache
    ..clear()
    ..clearLiveImages();
}

/// Small in-memory LRU of vault thumbnail bytes. Never touches the disk.
class VaultBytesCache {
  VaultBytesCache._();
  static final instance = VaultBytesCache._();
  static const _maxBytes = 48 << 20;
  final _m = <String, List<int>>{};
  int _size = 0;

  List<int>? get(String k) {
    final v = _m.remove(k);
    if (v != null) _m[k] = v;
    return v;
  }

  void put(String k, List<int> v) {
    if (v.length > _maxBytes ~/ 2) return;
    _m.remove(k)?.let((o) => _size -= o.length);
    _m[k] = v;
    _size += v.length;
    while (_size > _maxBytes && _m.isNotEmpty) {
      final first = _m.keys.first;
      _size -= _m.remove(first)!.length;
    }
  }

  void clear() {
    _m.clear();
    _size = 0;
  }
}

extension _Let<T> on T {
  void let(void Function(T) f) => f(this);
}

// ---- screen protection ------------------------------------------------------

/// Reference-counted Android FLAG_SECURE toggle (screenshots + recents).
class SecureScreen {
  static const _ch = MethodChannel('photorack/secure');
  static int _n = 0;

  static Future<void> acquire() async {
    if (!Platform.isAndroid) return;
    if (_n++ == 0) await _set(true);
  }

  static Future<void> release() async {
    if (!Platform.isAndroid) return;
    if (_n > 0 && --_n == 0) await _set(false);
  }

  static Future<void> _set(bool on) async {
    try {
      await _ch.invokeMethod<void>('set', on);
    } catch (_) {}
  }
}

final biometricStoreProvider = Provider<PlatformBiometricKeyStore>((ref) => PlatformBiometricKeyStore());

/// Biometric lifecycle for the signed-in account on this server.
final vaultBiometricsProvider = Provider<VaultBiometrics>((ref) {
  final auth = ref.watch(authProvider);
  // keyUrl, not the current address: biometric unlock survives a change of the server's address.
  final prefix = 'pfv_${sha1.convert(utf8.encode(auth.account?.keyUrl ?? auth.serverUrl ?? '')).toString().substring(0, 10)}_${auth.user?.id ?? 0}';
  return VaultBiometrics(
    store: ref.watch(biometricStoreProvider),
    flags: PrefsBiometricFlags(ref.read(localPrefsProvider).p),
    slotPrefix: prefix,
  );
});
