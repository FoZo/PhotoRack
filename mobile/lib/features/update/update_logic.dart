/// True when the server offers a newer Android build than the installed one.
bool isUpdateAvailable({required bool serverAvailable, required int serverVersionCode, required int installedVersionCode}) =>
    serverAvailable && serverVersionCode > installedVersionCode;

/// Parses the installed build number reported by package_info_plus
/// (a string like "12"); unknown or non-numeric values count as 0.
int parseBuildNumber(String? s) => int.tryParse((s ?? '').trim()) ?? 0;
