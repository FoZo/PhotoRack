import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../backup/backup_logic.dart';
import '../l10n/languages.dart';

/// One server and the account signed in to it. Several can be kept; one is active (what the app
/// shows) and one receives the phone backup.
class Account {
  Account({
    required this.id,
    required this.url,
    this.token = '',
    String? keyUrl,
    this.userId = 0,
    this.username = '',
    this.displayName = '',
    this.serverName = '',
    this.serverId = '',
    String? backupDb,
  })  : keyUrl = keyUrl ?? url,
        backupDb = backupDb ?? 'backup_state_$id.db';

  final String id;

  /// Where the server is reached now; changes when its owner moves it to another address.
  final String url;

  /// Session token; empty while signed out (the account is kept for signing in again).
  final String token;

  /// The address when the account was added: a stable key for what is stored per account on the
  /// phone (biometric vault unlock), so that it survives a change of address.
  final String keyUrl;
  final int userId;
  final String username;
  final String displayName;
  final String serverName;

  /// The server's own id (/meta/info serverId, servers from 1.6.0): proves that a new address
  /// leads to the same server. Empty until known.
  final String serverId;

  /// File name of this account's backup state (what was already uploaded from this phone).
  final String backupDb;

  bool get signedIn => token.isNotEmpty;

  /// What the account is called in lists: the user's name, else the username.
  String get label => displayName.isNotEmpty ? displayName : (username.isNotEmpty ? username : url);

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'token': token,
        'keyUrl': keyUrl,
        'userId': userId,
        'username': username,
        'displayName': displayName,
        'serverName': serverName,
        'serverId': serverId,
        'backupDb': backupDb,
      };

  static Account? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], url = j['url'];
    if (id is! String || url is! String || id.isEmpty || url.isEmpty) return null;
    String str(String k) => j[k] is String ? j[k] as String : '';
    return Account(
      id: id,
      url: url,
      token: str('token'),
      keyUrl: str('keyUrl').isEmpty ? url : str('keyUrl'),
      userId: j['userId'] is int ? j['userId'] as int : 0,
      username: str('username'),
      displayName: str('displayName'),
      serverName: str('serverName'),
      serverId: str('serverId'),
      backupDb: str('backupDb').isEmpty ? null : str('backupDb'),
    );
  }

  Account copyWith({String? url, String? token, int? userId, String? username, String? displayName, String? serverName, String? serverId}) => Account(
        id: id,
        url: url ?? this.url,
        token: token ?? this.token,
        keyUrl: keyUrl,
        userId: userId ?? this.userId,
        username: username ?? this.username,
        displayName: displayName ?? this.displayName,
        serverName: serverName ?? this.serverName,
        serverId: serverId ?? this.serverId,
        backupDb: backupDb,
      );
}

/// Accounts (server, token) live in the platform keystore. The same class is used from the
/// background isolate, so it has no Flutter UI dependencies.
class SecureStore {
  SecureStore([FlutterSecureStorage? s])
      : _s = s ??
            const FlutterSecureStorage(
              // Background backup must be able to read the token while the device is locked.
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
            );
  final FlutterSecureStorage _s;

  static const _kAccounts = 'accounts';
  static const _kActive = 'active_account';
  static const _kBackup = 'backup_account';
  // Before 1.6.0: a single server and token.
  static const _kUrl = 'server_url';
  static const _kToken = 'session_token';

  /// All accounts, oldest first. The single server of versions before 1.6.0 becomes the first
  /// account, keeping its backup state.
  Future<List<Account>> accounts() async {
    final raw = await _s.read(key: _kAccounts);
    if (raw != null) {
      try {
        final list = jsonDecode(raw);
        if (list is List) return [for (final j in list) ?Account.fromJson(j)];
      } catch (_) {}
      return [];
    }
    final url = await _s.read(key: _kUrl);
    final out = <Account>[];
    if (url != null && url.isNotEmpty) {
      out.add(Account(id: 'a1', url: url, token: await _s.read(key: _kToken) ?? '', backupDb: 'backup_state.db'));
      await _s.write(key: _kActive, value: 'a1');
      await _s.write(key: _kBackup, value: 'a1');
    }
    await _write(out);
    await _s.delete(key: _kToken);
    return out;
  }

  Future<void> _write(List<Account> list) => _s.write(key: _kAccounts, value: jsonEncode([for (final a in list) a.toJson()]));

  Future<Account?> _byKey(String key) async {
    final id = await _s.read(key: key);
    final list = await accounts();
    for (final a in list) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// The account the app shows; null when there is none yet.
  Future<Account?> activeAccount() => _byKey(_kActive);
  Future<void> setActive(String id) => _s.write(key: _kActive, value: id);

  /// The account the phone backup goes to: the chosen one, else the active one.
  Future<Account?> backupAccount() async => await _byKey(_kBackup) ?? await activeAccount();
  Future<void> setBackupAccount(String id) => _s.write(key: _kBackup, value: id);

  /// The chosen backup account's id, null when none was chosen.
  Future<String?> backupAccountId() => _s.read(key: _kBackup);

  /// Adds the account, or replaces the one with its id.
  Future<void> saveAccount(Account a) async {
    final list = await accounts();
    final i = list.indexWhere((x) => x.id == a.id);
    if (i >= 0) {
      list[i] = a;
    } else {
      list.add(a);
    }
    await _write(list);
  }

  Future<void> removeAccount(String id) async {
    final list = await accounts();
    list.removeWhere((a) => a.id == id);
    await _write(list);
    if (await _s.read(key: _kBackup) == id) await _s.delete(key: _kBackup);
    if (await _s.read(key: _kActive) == id) await _s.delete(key: _kActive);
  }

  /// A new account id, unused on this phone.
  Future<String> newAccountId() async {
    final used = {for (final a in await accounts()) a.id};
    var n = used.length + 1;
    while (used.contains('a$n')) {
      n++;
    }
    return 'a$n';
  }

  /// Known-device marker per server origin: survives logout (it identifies the device, not a session).
  Future<String?> knownDevice(String origin) => _s.read(key: 'known_device_$origin');
  Future<void> saveKnownDevice(String origin, String v) => _s.write(key: 'known_device_$origin', value: v);
}

/// The phone's name as the user set it in Android (Settings -> About phone), else its model.
Future<String> deviceDisplayName() async {
  try {
    final info = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final a = await info.androidInfo;
      if (a.name.trim().isNotEmpty) return a.name.trim();
      return _model(a.brand, a.model);
    }
    if (Platform.isIOS) {
      final i = await info.iosInfo;
      return i.name.isNotEmpty ? i.name : i.model;
    }
  } catch (_) {}
  return 'Mobile';
}

/// Brand and model ("Samsung SM-S918B"): what versions before 1.5.0 named the backup folder.
Future<String> deviceModelName() async {
  try {
    if (Platform.isAndroid) {
      final a = await DeviceInfoPlugin().androidInfo;
      return _model(a.brand, a.model);
    }
  } catch (_) {}
  return deviceDisplayName();
}

String _model(String brandRaw, String model) {
  final brand = brandRaw.isEmpty ? '' : '${brandRaw[0].toUpperCase()}${brandRaw.substring(1)} ';
  return model.toLowerCase().startsWith(brandRaw.toLowerCase()) ? model : '$brand$model';
}

/// Makes a device name safe to use as a single folder name.
String sanitizeFolderName(String s) {
  var out = s.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_').trim();
  while (out.startsWith('.')) {
    out = out.substring(1);
  }
  if (out.length > 80) out = out.substring(0, 80);
  return out.isEmpty ? 'Mobile' : out;
}

/// Local (per-device) preferences, including the backup configuration that the
/// background isolate also reads.
class LocalPrefs {
  LocalPrefs(this.p);
  final SharedPreferences p;

  static Future<LocalPrefs> load() async => LocalPrefs(await SharedPreferences.getInstance());

  String get theme => p.getString('theme') ?? 'system';
  set theme(String v) => p.setString('theme', v);

  /// The colors of the account last shown (JSON), for the start of the app and the sign-in page.
  String get colors => p.getString('colors') ?? '';
  set colors(String v) => p.setString('colors', v);

  String get language => matchLanguage(p.getString('language')) ?? deviceLanguage();
  set language(String v) => p.setString('language', v);

  bool get peopleUnnamed => p.getBool('people_unnamed') ?? false;
  set peopleUnnamed(bool v) => p.setBool('people_unnamed', v);

  String get personSort => p.getString('person_sort') ?? 'newest';
  set personSort(String v) => p.setString('person_sort', v);

  String get personGroupOrder => p.getString('person_group_order') ?? 'name';
  set personGroupOrder(String v) => p.setString('person_group_order', v);

  int get columns => p.getInt('columns') ?? 4;
  set columns(int v) => p.setInt('columns', v);

  String get timelineScope => p.getString('timeline_scope') ?? 'all';
  set timelineScope(String v) => p.setString('timeline_scope', v);

  bool get viewerStrip => p.getBool('viewer_strip') ?? false;
  set viewerStrip(bool v) => p.setBool('viewer_strip', v);

  /// Viewer buttons beyond Back (hidden until asked for, then remembered).
  bool get viewerTools => p.getBool('viewer_tools') ?? false;
  set viewerTools(bool v) => p.setBool('viewer_tools', v);

  int get slideshowSeconds => p.getInt('slideshow_seconds') ?? 5;
  set slideshowSeconds(int v) => p.setInt('slideshow_seconds', v);

  String get timelineZoom => p.getString('timeline_zoom') ?? 'days';
  set timelineZoom(String v) => p.setString('timeline_zoom', v);

  String get folderSort => p.getString('folder_sort') ?? 'date';
  set folderSort(String v) => p.setString('folder_sort', v);

  /// Smaller grid gaps, paddings and app bars.
  bool get compact => p.getBool('compact') ?? false;
  set compact(bool v) => p.setBool('compact', v);

  /// What happens to unlocked vaults when the app goes to the background.
  String get vaultBackgroundPolicy => p.getString('vault_bg_policy') ?? 'immediately';
  set vaultBackgroundPolicy(String v) => p.setString('vault_bg_policy', v);

  String get folderOrder => p.getString('folder_order') ?? 'desc';
  set folderOrder(String v) => p.setString('folder_order', v);

  /// Sort, order and media type filter of vault folders.
  String get vaultSort => p.getString('vault_sort') ?? 'date';
  set vaultSort(String v) => p.setString('vault_sort', v);
  String get vaultOrder => p.getString('vault_order') ?? 'desc';
  set vaultOrder(String v) => p.setString('vault_order', v);
  String get vaultType => p.getString('vault_type') ?? '';
  set vaultType(String v) => p.setString('vault_type', v);

  /// Media type filters ('' = all, 'image', 'video') of the folders and of the timeline.
  String get folderType => p.getString('folder_type') ?? '';
  set folderType(String v) => p.setString('folder_type', v);
  String get timelineType => p.getString('timeline_type') ?? '';
  set timelineType(String v) => p.setString('timeline_type', v);

  /// Folders also list the media of all their subfolders.
  bool get folderSubfolders => p.getBool('folder_subfolders') ?? false;
  set folderSubfolders(bool v) => p.setBool('folder_subfolders', v);
}

class BackupConfig {
  const BackupConfig({
    this.enabled = false,
    this.wifiOnly = true,
    this.chargingOnly = false,
    this.includeVideos = true,
    this.background = true,
    this.albumIds = const [],
    this.deviceName = '',
    this.layout = BackupLayout.yearMonth,
  });
  final bool enabled;
  final bool wifiOnly;
  final bool chargingOnly;
  final bool includeVideos;
  final bool background;
  final List<String> albumIds;
  final String deviceName;

  /// Subfolders under the device folder: see [BackupLayout].
  final String layout;

  static BackupConfig read(SharedPreferences p) => BackupConfig(
        enabled: p.getBool('bk_enabled') ?? false,
        wifiOnly: p.getBool('bk_wifi') ?? true,
        chargingOnly: p.getBool('bk_charging') ?? false,
        includeVideos: p.getBool('bk_videos') ?? true,
        background: p.getBool('bk_background') ?? true,
        albumIds: p.getStringList('bk_albums') ?? const [],
        deviceName: p.getString('bk_device') ?? '',
        layout: BackupLayout.valid(p.getString('bk_layout')),
      );

  Future<void> write(SharedPreferences p) async {
    await p.setBool('bk_enabled', enabled);
    await p.setBool('bk_wifi', wifiOnly);
    await p.setBool('bk_charging', chargingOnly);
    await p.setBool('bk_videos', includeVideos);
    await p.setBool('bk_background', background);
    await p.setStringList('bk_albums', albumIds);
    await p.setString('bk_device', deviceName);
    await p.setString('bk_layout', layout);
  }

  BackupConfig copyWith({
    bool? enabled,
    bool? wifiOnly,
    bool? chargingOnly,
    bool? includeVideos,
    bool? background,
    List<String>? albumIds,
    String? deviceName,
    String? layout,
  }) =>
      BackupConfig(
        enabled: enabled ?? this.enabled,
        wifiOnly: wifiOnly ?? this.wifiOnly,
        chargingOnly: chargingOnly ?? this.chargingOnly,
        includeVideos: includeVideos ?? this.includeVideos,
        background: background ?? this.background,
        albumIds: albumIds ?? this.albumIds,
        deviceName: deviceName ?? this.deviceName,
        layout: layout ?? this.layout,
      );
}
