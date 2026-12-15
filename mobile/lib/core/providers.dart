import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/languages.dart';
import '../vault/vault_session.dart';
import 'storage.dart';

final secureStoreProvider = Provider<SecureStore>((ref) => SecureStore());

/// Overridden in main() after SharedPreferences are loaded.
final localPrefsProvider = Provider<LocalPrefs>((ref) => throw UnimplementedError('localPrefsProvider'));

enum AuthStatus { loading, loggedOut, needsEnrollment, ready, error }

class AuthState {
  const AuthState({
    this.status = AuthStatus.loading,
    this.user,
    this.settings = const Settings(),
    this.serverUrl,
    this.error,
  });
  final AuthStatus status;
  final User? user;
  final Settings settings;
  final String? serverUrl;
  final String? error;

  AuthState copyWith({AuthStatus? status, User? user, Settings? settings, String? serverUrl, String? error}) => AuthState(
        status: status ?? this.status,
        user: user ?? this.user,
        settings: settings ?? this.settings,
        serverUrl: serverUrl ?? this.serverUrl,
        error: error,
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
    final url = await _store.serverUrl();
    final token = await _store.token();
    if (url == null || url.isEmpty || token == null || token.isEmpty) {
      state = AuthState(status: AuthStatus.loggedOut, serverUrl: url);
      return;
    }
    _client = _newClient(url, token);
    await _loadMe(url);
  }

  Future<void> _loadMe(String url) async {
    try {
      final me = await _client!.me();
      _applyMe(url, me);
    } on ApiException catch (e) {
      if (e.isEnrollmentRequired) {
        state = AuthState(status: AuthStatus.needsEnrollment, serverUrl: url);
      } else if (e.isUnauthorized) {
        await _clear();
      } else {
        state = AuthState(status: AuthStatus.error, serverUrl: url, error: e.code);
      }
    }
  }

  void _applyMe(String url, MeResult me) {
    final fromServer = matchLanguage(me.settings.language);
    if (fromServer != null) ref.read(localPrefsProvider).language = fromServer;
    state = AuthState(
      status: me.enrollmentRequired ? AuthStatus.needsEnrollment : AuthStatus.ready,
      user: me.user,
      settings: me.settings,
      serverUrl: url,
    );
    // A new account has no language yet: it keeps the one the app shows (the server names places in it).
    ref.read(languageProvider.notifier).set(ref.read(localPrefsProvider).language, persistToServer: me.settings.language.isEmpty);
  }

  /// Called after a successful login(/totp) response that carried a token.
  Future<void> acceptLogin(String serverUrl, LoginResult r) async {
    final url = ApiClient.normalizeServerUrl(serverUrl);
    await _store.saveServerUrl(url);
    await _store.saveToken(r.token ?? '');
    _client = _newClient(url, r.token);
    if (r.enrollmentRequired) {
      state = AuthState(status: AuthStatus.needsEnrollment, user: r.user, serverUrl: url);
      return;
    }
    await _loadMe(url);
  }

  /// After forced 2FA enrollment finished.
  Future<void> enrollmentDone() async {
    final url = state.serverUrl ?? await _store.serverUrl() ?? '';
    await _loadMe(url);
  }

  Future<void> refreshMe() async {
    final c = _client;
    if (c == null) return;
    try {
      _applyMe(state.serverUrl ?? c.origin, await c.me());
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

  Future<void> logout() async {
    // The server drops all unlocks with the session; clear decrypted content locally first.
    ref.read(vaultSessionsProvider.notifier).clearAll();
    try {
      await _client?.logout();
    } catch (_) {}
    await _clear();
  }

  void _onUnauthorized() => unawaited(_clear());

  Future<void> _clear() async {
    ref.read(vaultSessionsProvider.notifier).clearAll();
    await _store.clearToken();
    _client = null;
    state = AuthState(status: AuthStatus.loggedOut, serverUrl: state.serverUrl);
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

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
