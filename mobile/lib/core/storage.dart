import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../backup/backup_logic.dart';
import '../l10n/languages.dart';

/// Token and server URL live in the platform keystore. The same class is used
/// from the background isolate, so it has no Flutter UI dependencies.
class SecureStore {
  SecureStore([FlutterSecureStorage? s])
      : _s = s ??
            const FlutterSecureStorage(
              // Background backup must be able to read the token while the device is locked.
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
            );
  final FlutterSecureStorage _s;

  static const _kUrl = 'server_url';
  static const _kToken = 'session_token';

  Future<String?> serverUrl() => _s.read(key: _kUrl);
  Future<String?> token() => _s.read(key: _kToken);
  Future<void> saveServerUrl(String v) => _s.write(key: _kUrl, value: v);
  Future<void> saveToken(String v) => _s.write(key: _kToken, value: v);
  Future<void> clearToken() => _s.delete(key: _kToken);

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

  String get language => matchLanguage(p.getString('language')) ?? deviceLanguage();
  set language(String v) => p.setString('language', v);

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
