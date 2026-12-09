import '../../api/models.dart';
import '../../l10n/app_localizations.dart';

/// Browser and OS parsed from a User-Agent string; either may be empty.
class UaInfo {
  const UaInfo(this.browser, this.os);
  final String browser;
  final String os;
  @override
  String toString() => 'UaInfo($browser, $os)';
}

UaInfo parseUserAgent(String ua) {
  if (ua.isEmpty) return const UaInfo('', '');
  String os = '';
  if (RegExp(r'Android').hasMatch(ua)) {
    os = 'Android';
  } else if (RegExp(r'iPhone|iPad|iPod').hasMatch(ua)) {
    os = 'iOS';
  } else if (RegExp(r'Windows').hasMatch(ua)) {
    os = 'Windows';
  } else if (RegExp(r'Mac OS X|Macintosh').hasMatch(ua)) {
    os = 'macOS';
  } else if (RegExp(r'CrOS').hasMatch(ua)) {
    os = 'ChromeOS';
  } else if (RegExp(r'Linux|X11').hasMatch(ua)) {
    os = 'Linux';
  }
  String browser = '';
  if (RegExp(r'Edg(e|A|iOS)?/').hasMatch(ua)) {
    browser = 'Edge';
  } else if (RegExp(r'OPR/|Opera').hasMatch(ua)) {
    browser = 'Opera';
  } else if (RegExp(r'SamsungBrowser').hasMatch(ua)) {
    browser = 'Samsung Internet';
  } else if (RegExp(r'Firefox/|FxiOS').hasMatch(ua)) {
    browser = 'Firefox';
  } else if (RegExp(r'Chrome/|CriOS').hasMatch(ua)) {
    browser = 'Chrome';
  } else if (RegExp(r'Safari/').hasMatch(ua) && RegExp(r'Version/').hasMatch(ua)) {
    browser = 'Safari';
  } else if (RegExp(r'^(curl|Wget|python-requests|okhttp|Go-http-client|PostmanRuntime|axios|node-fetch|Dart)', caseSensitive: false).hasMatch(ua)) {
    browser = '';
  }
  return UaInfo(browser, os);
}

/// Friendly session title: "PhotoRack app on Pixel 8", "Chrome on Linux", "API client".
String sessionTitle(AppLocalizations l, SessionInfo s) {
  final ua = parseUserAgent(s.userAgent);
  final isApp = s.client == 'mobile' || RegExp(r'PhotoRack|PhotoFolder', caseSensitive: false).hasMatch(s.userAgent) && s.client != 'web';
  if (isApp) {
    final device = s.deviceName.isNotEmpty ? s.deviceName : ua.os;
    return device.isEmpty ? l.sessionApp : l.sessionAppOn(device);
  }
  if (ua.browser.isNotEmpty) {
    return ua.os.isEmpty ? ua.browser : l.sessionBrowserOn(ua.browser, ua.os);
  }
  if (s.client == 'web') return s.deviceName.isNotEmpty ? s.deviceName : l.sessionWeb;
  return s.deviceName.isNotEmpty ? s.deviceName : l.sessionApiClient;
}

/// "just now", "5 minutes ago", "3 days ago" ...
String relativeTime(AppLocalizations l, DateTime? t, DateTime now, String Function(DateTime) absolute) {
  if (t == null) return l.never;
  final d = now.difference(t);
  if (d.inSeconds < 60) return l.justNow;
  if (d.inMinutes < 60) return l.minutesAgo(d.inMinutes);
  if (d.inHours < 24) return l.hoursAgo(d.inHours);
  if (d.inDays < 30) return l.daysAgo(d.inDays);
  return absolute(t);
}
