import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../backup/backup_db.dart';
import '../l10n/languages.dart';
import '../ui/palette.dart';
import '../vault/vault_session.dart';
import 'storage.dart';

final secureStoreProvider = Provider<SecureStore>((ref) => SecureStore());

/// Overridden in main() after SharedPreferences are loaded.
final localPrefsProvider = Provider<LocalPrefs>((ref) => throw UnimplementedError('localPrefsProvider'));

enum AuthStatus { loading, loggedOut, needsEnrollment, ready, error }

/// What [AuthController.changeAddress] found at the new address.
enum AddressChange { changed, unreachable, otherServer, cannotVerify, signedOut }

class AuthState {
  const AuthState({
    this.status = AuthStatus.loading,
    this.user,
    this.settings = const Settings(),
    this.serverUrl,
    this.error,
    this.account,
    this.accounts = const [],
  });
  final AuthStatus status;
  final User? user;
  final Settings settings;
  final String? serverUrl;
  final String? error;

  /// The active account (null before the first sign-in) and all accounts on this phone.
  final Account? account;
  final List<Account> accounts;

  AuthState copyWith({AuthStatus? status, User? user, Settings? settings, String? serverUrl, String? error, Account? account, List<Account>? accounts}) => AuthState(
        status: status ?? this.status,
        user: user ?? this.user,
        settings: settings ?? this.settings,
        serverUrl: serverUrl ?? this.serverUrl,
        error: error,
        account: account ?? this.account,
        accounts: accounts ?? this.accounts,
      );
}

class AuthController extends Notifier<AuthState> {
  ApiClient? _client;

  /// The authenticated client, or null when logged out.
  ApiClient? get client => _client;

  @override
  AuthState build() {
    Future.microtask(bootstrap);
    return const AuthState();
  }

  ApiClient _newClient(String url, String? token) => ApiClient(
        serverUrl: url,
        token: token,
        onUnauthorized: _onUnauthorized,
        onVaultLocked: (p) => ref.read(vaultSessionsProvider.notifier).onServerLocked(p),
        onVaultActivity: (id) => ref.read(vaultSessionsProvider.notifier).touch(id),
      );

  SecureStore get _store => ref.read(secureStoreProvider);

  Future<void> bootstrap() async {
    state = const AuthState(status: AuthStatus.loading);
    final accounts = await _store.accounts();
    final acc = await _store.activeAccount();
    if (acc == null || !acc.signedIn) {
      _client = null;
      state = AuthState(status: AuthStatus.loggedOut, serverUrl: acc?.url, account: acc, accounts: accounts);
      return;
    }
    _client = _newClient(acc.url, acc.token);
    await _loadMe(acc, accounts);
  }

  Future<void> _loadMe(Account acc, List<Account> accounts) async {
    final base = AuthState(serverUrl: acc.url, account: acc, accounts: accounts);
    try {
      final me = await _client!.me();
      await _applyMe(acc, me);
      unawaited(_learnServer(acc.id));
    } on ApiException catch (e) {
      if (e.isEnrollmentRequired) {
        state = base.copyWith(status: AuthStatus.needsEnrollment);
      } else if (e.isUnauthorized) {
        await _clear();
      } else {
        state = base.copyWith(status: AuthStatus.error, error: e.code);
      }
    }
  }

  Future<void> _applyMe(Account acc, MeResult me) async {
    final fromServer = matchLanguage(me.settings.language);
    if (fromServer != null) ref.read(localPrefsProvider).language = fromServer;
    // Keep the names shown in the account list up to date.
    final updated = acc.copyWith(userId: me.user.id, username: me.user.username, displayName: me.user.displayName);
    if (updated.userId != acc.userId || updated.username != acc.username || updated.displayName != acc.displayName) {
      await _store.saveAccount(updated);
    }
    state = AuthState(
      status: me.enrollmentRequired ? AuthStatus.needsEnrollment : AuthStatus.ready,
      user: me.user,
      settings: me.settings,
      serverUrl: updated.url,
      account: updated,
      accounts: await _store.accounts(),
    );
    if (me.settings.theme != null) ref.read(colorsProvider.notifier).show(me.settings.theme!);
    // A new account has no language yet: it keeps the one the app shows (the server names places in it).
    ref.read(languageProvider.notifier).set(ref.read(localPrefsProvider).language, persistToServer: me.settings.language.isEmpty);
  }

  /// Records the server's name and id (best effort): the id is what lets a new address be checked.
  Future<void> _learnServer(String id) async {
    try {
      final info = await _client!.info();
      final acc = (await _store.accounts()).where((a) => a.id == id).firstOrNull;
      if (acc == null) return;
      if (info.name == acc.serverName && (info.serverId.isEmpty || info.serverId == acc.serverId)) return;
      final updated = acc.copyWith(serverName: info.name, serverId: info.serverId.isEmpty ? null : info.serverId);
      await _store.saveAccount(updated);
      if (state.account?.id == id) state = state.copyWith(account: updated, accounts: await _store.accounts());
    } catch (_) {}
  }

  /// Called after a successful login(/totp) response that carried a token. The same user on the
  /// same server (by its id, else by address) takes over that account, with its backup state;
  /// anything else becomes a new account. The account becomes the active one.
  Future<void> acceptLogin(String serverUrl, LoginResult r, {ServerInfo? info}) async {
    final url = ApiClient.normalizeServerUrl(serverUrl);
    final token = r.token ?? '';
    final c = _newClient(url, token);
    User? user = r.user;
    MeResult? me;
    if (!r.enrollmentRequired) {
      try {
        me = await c.me();
        user = me.user;
      } catch (_) {}
    }
    final serverId = info?.serverId ?? '';
    final accounts = await _store.accounts();
    Account? match;
    for (final a in accounts) {
      final sameServer = serverId.isNotEmpty && a.serverId.isNotEmpty ? a.serverId == serverId : ApiClient.normalizeServerUrl(a.url) == url;
      // userId 0: not learned yet (the server of a version before 1.6.0, signed out before the update).
      final sameUser = user != null && (a.userId == user.id || (a.userId == 0 && (a.username.isEmpty || a.username == user.username)));
      if (sameServer && sameUser) {
        match = a;
        break;
      }
    }
    final acc = (match ?? Account(id: await _store.newAccountId(), url: url)).copyWith(
      url: url,
      token: token,
      userId: user?.id,
      username: user?.username,
      displayName: user?.displayName,
      serverName: info?.name,
      serverId: serverId.isEmpty ? null : serverId,
    );
    await _store.saveAccount(acc);
    await _store.setActive(acc.id);
    // The first account receives the phone backup until another is chosen.
    final backupId = await _store.backupAccountId();
    if (backupId == null || !accounts.any((a) => a.id == backupId)) await _store.setBackupAccount(acc.id);
    ref.read(vaultSessionsProvider.notifier).clearAll();
    // Through "loading": the router rebuilds the tabs for the account now shown.
    state = AuthState(status: AuthStatus.loading, account: acc, serverUrl: url);
    _client = c;
    final all = await _store.accounts();
    if (r.enrollmentRequired || me == null) {
      state = AuthState(status: r.enrollmentRequired ? AuthStatus.needsEnrollment : AuthStatus.loading, user: user, serverUrl: url, account: acc, accounts: all);
      if (!r.enrollmentRequired) await _loadMe(acc, all);
      return;
    }
    await _applyMe(acc, me);
  }

  /// After forced 2FA enrollment finished.
  Future<void> enrollmentDone() async {
    final acc = state.account ?? await _store.activeAccount();
    if (acc == null) return;
    await _loadMe(acc, await _store.accounts());
  }

  Future<void> refreshMe() async {
    final c = _client;
    final acc = state.account;
    if (c == null || acc == null) return;
    try {
      await _applyMe(acc, await c.me());
    } on ApiException {
      // keep the current state
    }
  }

  Future<void> updateSettings(Settings s) async {
    final c = _client;
    if (c == null) return;
    final saved = await c.updateSettings(s);
    state = state.copyWith(settings: saved);
  }

  /// Shows another account of this phone.
  Future<void> switchTo(String id) async {
    if (id == state.account?.id && state.status == AuthStatus.ready) return;
    ref.read(vaultSessionsProvider.notifier).clearAll();
    await _store.setActive(id);
    await bootstrap();
  }

  /// Signs out of the active account. It stays in the list (to sign in again with its backup
  /// state); the app moves to another signed-in account if there is one.
  Future<void> logout() async {
    // The server drops all unlocks with the session; clear decrypted content locally first.
    ref.read(vaultSessionsProvider.notifier).clearAll();
    try {
      await _client?.logout();
    } catch (_) {}
    await _clear();
  }

  /// Removes an account from this phone (signing it out first) and forgets its backup state.
  Future<void> removeAccount(String id) async {
    final acc = (await _store.accounts()).where((a) => a.id == id).firstOrNull;
    if (acc == null) return;
    if (acc.signedIn) {
      try {
        await ApiClient(serverUrl: acc.url, token: acc.token).logout();
      } catch (_) {}
    }
    final wasActive = state.account?.id == id;
    await _store.removeAccount(id);
    try {
      await BackupDb.delete(acc.backupDb);
    } catch (_) {}
    if (wasActive) {
      ref.read(vaultSessionsProvider.notifier).clearAll();
      final next = (await _store.accounts()).where((a) => a.signedIn).firstOrNull;
      if (next != null) await _store.setActive(next.id);
      await bootstrap();
    } else {
      state = state.copyWith(accounts: await _store.accounts());
    }
  }

  /// Moves the active account to a new address of the same server. The session is sent there only
  /// once the server at the new address has proved to be the same one (its id); nothing else
  /// changes: the session, the backup state and the settings stay.
  Future<AddressChange> changeAddress(String newUrl) async {
    final acc = state.account;
    if (acc == null || !acc.signedIn) return AddressChange.signedOut;
    final url = ApiClient.normalizeServerUrl(newUrl);
    ServerInfo there;
    try {
      there = await ApiClient(serverUrl: url).info();
    } catch (_) {
      return AddressChange.unreachable;
    }
    var known = acc.serverId;
    if (known.isEmpty) {
      // Not learned yet: ask the old address while it still works.
      try {
        known = (await ApiClient(serverUrl: acc.url).info()).serverId;
      } catch (_) {}
    }
    if (known.isEmpty || there.serverId.isEmpty) return AddressChange.cannotVerify;
    if (known != there.serverId) return AddressChange.otherServer;
    final c = _newClient(url, acc.token);
    final MeResult me;
    try {
      me = await c.me();
    } catch (_) {
      return AddressChange.unreachable;
    }
    final updated = acc.copyWith(url: url, serverId: known, serverName: there.name);
    await _store.saveAccount(updated);
    // The device stays known to the server at its new address (no new sign-in alert).
    final device = await _store.knownDevice(ApiClient.normalizeServerUrl(acc.url));
    if (device != null) await _store.saveKnownDevice(url, device);
    state = AuthState(status: AuthStatus.loading, account: updated, serverUrl: url);
    _client = c;
    await _applyMe(updated, me);
    return AddressChange.changed;
  }

  void _onUnauthorized() => unawaited(_clear());

  Future<void> _clear() async {
    ref.read(vaultSessionsProvider.notifier).clearAll();
    final acc = state.account ?? await _store.activeAccount();
    _client = null;
    if (acc != null) await _store.saveAccount(acc.copyWith(token: ''));
    final next = (await _store.accounts()).where((a) => a.signedIn && a.id != acc?.id).firstOrNull;
    if (next != null) {
      await _store.setActive(next.id);
      await bootstrap();
      return;
    }
    final signedOut = acc?.copyWith(token: '');
    state = AuthState(status: AuthStatus.loggedOut, serverUrl: signedOut?.url, account: signedOut, accounts: await _store.accounts());
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

/// The account the phone backup goes to (see SecureStore.backupAccount).
final backupAccountProvider = FutureProvider<Account?>((ref) async {
  ref.watch(authProvider.select((s) => (s.account?.id, s.accounts.length, s.status)));
  return ref.read(secureStoreProvider).backupAccount();
});

/// The authenticated API client (null while logged out).
final apiProvider = Provider<ApiClient?>((ref) {
  final s = ref.watch(authProvider);
  if (s.status != AuthStatus.ready && s.status != AuthStatus.needsEnrollment) return null;
  return ref.read(authProvider.notifier).client;
});

/// Convenience for screens that are only shown when logged in.
extension RefApi on WidgetRef {
  ApiClient get api => read(apiProvider)!;
}

/// Bumped after any change to the library; list providers watch it to refetch.
class RevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final libraryRevisionProvider = NotifierProvider<RevisionNotifier, int>(RevisionNotifier.new);

/// Compact layout: smaller grid gaps, paddings and app bars (stored locally).
class CompactNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(localPrefsProvider).compact;

  void set(bool v) {
    ref.read(localPrefsProvider).compact = v;
    state = v;
  }
}

final compactProvider = NotifierProvider<CompactNotifier, bool>(CompactNotifier.new);

class VaultPolicyNotifier extends Notifier<String> {
  @override
  String build() => ref.read(localPrefsProvider).vaultBackgroundPolicy;

  void set(String v) {
    ref.read(localPrefsProvider).vaultBackgroundPolicy = v;
    state = v;
  }
}

final vaultPolicyProvider = NotifierProvider<VaultPolicyNotifier, String>(VaultPolicyNotifier.new);

class ThemeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => switch (ref.read(localPrefsProvider).theme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  void set(ThemeMode m) {
    ref.read(localPrefsProvider).theme = switch (m) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      _ => 'system',
    };
    state = m;
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, ThemeMode>(ThemeNotifier.new);

/// Colors of the interface. They belong to the account; the phone keeps a copy.
class ColorsNotifier extends Notifier<ThemeColors> {
  @override
  ThemeColors build() => ThemeColors.decode(ref.read(localPrefsProvider).colors);

  /// Shows these colors without saving them to the account.
  void show(ThemeColors c) {
    if (c == state) return;
    ref.read(localPrefsProvider).colors = c.encode();
    state = c;
  }

  /// Shows and saves them. An older server cannot keep them: then they stay on this phone.
  Future<void> set(ThemeColors c) async {
    show(c);
    final auth = ref.read(authProvider);
    if (auth.status != AuthStatus.ready || auth.settings.theme == null) return;
    await ref.read(authProvider.notifier).updateSettings(auth.settings.copyWith(theme: c));
  }
}

final colorsProvider = NotifierProvider<ColorsNotifier, ThemeColors>(ColorsNotifier.new);

class LanguageNotifier extends Notifier<String> {
  @override
  String build() => ref.read(localPrefsProvider).language;

  Future<void> set(String lang, {bool persistToServer = true}) async {
    ref.read(localPrefsProvider).language = lang;
    state = lang;
    if (persistToServer) {
      final auth = ref.read(authProvider);
      if (auth.status == AuthStatus.ready && auth.settings.language != lang) {
        try {
          await ref.read(authProvider.notifier).updateSettings(auth.settings.copyWith(language: lang));
        } catch (_) {}
      }
    }
  }
}

final languageProvider = NotifierProvider<LanguageNotifier, String>(LanguageNotifier.new);

class ColumnsNotifier extends Notifier<int> {
  @override
  int build() {
    final c = ref.read(localPrefsProvider).columns;
    return const [3, 4, 5, 7].contains(c) ? c : 4;
  }

  void set(int c) {
    ref.read(localPrefsProvider).columns = c;
    state = c;
  }
}

final columnsProvider = NotifierProvider<ColumnsNotifier, int>(ColumnsNotifier.new);

/// True when the signed-in user may use the whole-library scope and the `/users` browse root.
final fullAccessActiveProvider = Provider<bool>((ref) => ref.watch(authProvider.select((s) => s.user?.fullAccessActive ?? false)));

/// The listing scope chosen by the user (persisted); shared by timeline, search, map, places and people.
class BrowseScopeNotifier extends Notifier<String> {
  @override
  String build() => ref.read(localPrefsProvider).timelineScope;

  void set(String scope) {
    ref.read(localPrefsProvider).timelineScope = scope;
    state = scope;
  }
}

final browseScopeProvider = NotifierProvider<BrowseScopeNotifier, String>(BrowseScopeNotifier.new);

/// The scope actually sent to the server: `library` degrades to `all` when full access is not effective
/// (flag removed, 2FA turned off).
final effectiveScopeProvider = Provider<String>((ref) {
  return Scopes.effective(ref.watch(browseScopeProvider), fullAccessActive: ref.watch(fullAccessActiveProvider));
});
