/// True when the server offers a newer Android build than the installed one.
bool isUpdateAvailable({required bool serverAvailable, required int serverVersionCode, required int installedVersionCode}) =>
    serverAvailable && serverVersionCode > installedVersionCode;

/// Parses the installed build number reported by package_info_plus
/// (a string like "12"); unknown or non-numeric values count as 0.
int parseBuildNumber(String? s) => int.tryParse((s ?? '').trim()) ?? 0;

/// Oldest server version this app is tested against.
const String kMinServerVersion = '1.3.0';

/// Highest API major version this app understands.
const int kSupportedApiMajor = 1;

enum ServerCompat { ok, serverTooOld, apiNewer }

List<int>? _parseVersion(String v) {
  final m = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)').firstMatch(v.trim());
  if (m == null) return null;
  return [int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!)];
}

/// Compares two versions numerically (pre-release suffixes ignored); null when either is not a
/// version (for example "dev").
int? compareVersions(String a, String b) {
  final x = _parseVersion(a), y = _parseVersion(b);
  if (x == null || y == null) return null;
  for (var i = 0; i < 3; i++) {
    if (x[i] != y[i]) return x[i] < y[i] ? -1 : 1;
  }
  return 0;
}

/// Judges the server against this app: a newer API major always wins over the version check;
/// an unparsable server version ("dev", empty) is not flagged.
ServerCompat checkServerCompat(String serverVersion, int apiMajor,
    {String minVersion = kMinServerVersion, int supportedApiMajor = kSupportedApiMajor}) {
  if (apiMajor > supportedApiMajor) return ServerCompat.apiNewer;
  final c = compareVersions(serverVersion, minVersion);
  if (c != null && c < 0) return ServerCompat.serverTooOld;
  return ServerCompat.ok;
}
