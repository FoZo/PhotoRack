import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api_client.dart';
import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';
import 'update_logic.dart';

class UpdateOffer {
  const UpdateOffer(this.info, this.installedVersion, this.installedCode);
  final AppInfo info;
  final String installedVersion;
  final int installedCode;
}

/// Checks /meta/app against the installed build. Returns null on iOS, when the
/// server has no app or when the installed build is current.
Future<UpdateOffer?> checkForUpdate(ApiClient api) async {
  if (!Platform.isAndroid) return null;
  final info = await api.appInfo();
  final pkg = await PackageInfo.fromPlatform();
  final code = parseBuildNumber(pkg.buildNumber);
  if (!isUpdateAvailable(serverAvailable: info.androidAvailable, serverVersionCode: info.versionCode, installedVersionCode: code)) return null;
  return UpdateOffer(info, pkg.version, code);
}

/// Downloads the APK, verifies its sha256 and starts the Android installer.
Future<void> downloadAndInstall(BuildContext context, WidgetRef ref, UpdateOffer offer) async {
  final l = context.l;
  final api = ref.read(apiProvider)!;
  final dir = Directory(p.join((await getTemporaryDirectory()).path, 'update'));
  if (await dir.exists()) await dir.delete(recursive: true);
  await dir.create(recursive: true);
  final file = p.join(dir.path, 'photorack-${offer.info.versionCode}.apk');
  if (!context.mounted) return;
  final ok = await runWithProgress<bool>(context, l.updateDownloading, (setProgress, cancel) async {
    await api.downloadUrl(api.absoluteUrl(offer.info.url), file, cancel: cancel, onProgress: (r, t) {
      if (t > 0) setProgress(r / t);
    });
    final digest = await sha256.bind(File(file).openRead()).first;
    final expected = offer.info.sha256.toLowerCase();
    if (expected.isNotEmpty && digest.toString() != expected) {
      await File(file).delete();
      return false;
    }
    return true;
  });
  if (ok == null || !context.mounted) return;
  if (!ok) {
    showSnack(context, l.updateVerifyFailed, error: true);
    return;
  }
  final res = await OpenFilex.open(file, type: 'application/vnd.android.package-archive');
  if (!context.mounted) return;
  if (res.type == ResultType.permissionDenied) {
    showSnack(context, l.updatePermission, error: true);
  } else if (res.type != ResultType.done) {
    showSnack(context, l.updateInstallFailed(res.message), error: true);
  }
}

/// Dialog offering the update; "Download and install" starts the installer.
Future<void> showUpdateDialog(BuildContext context, WidgetRef ref, UpdateOffer offer) async {
  final l = context.l;
  final go = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(l.updateAvailable),
      content: Text(l.updateBody(offer.info.version.isEmpty ? '${offer.info.versionCode}' : offer.info.version, offer.installedVersion)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.updateLater)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.updateDownload)),
      ],
    ),
  );
  if (go == true && context.mounted) await downloadAndInstall(context, ref, offer);
}

/// Manual check from Settings: reports "up to date" or the iOS link.
Future<void> manualUpdateCheck(BuildContext context, WidgetRef ref) async {
  final l = context.l;
  try {
    final api = ref.read(apiProvider)!;
    if (!Platform.isAndroid) {
      final info = await api.appInfo();
      if (info.iosUrl != null) {
        await launchUrl(Uri.parse(info.iosUrl!), mode: LaunchMode.externalApplication);
      } else if (context.mounted) {
        showSnack(context, l.updateUnavailable);
      }
      return;
    }
    final offer = await checkForUpdate(api);
    if (!context.mounted) return;
    if (offer == null) {
      final info = await api.appInfo();
      if (context.mounted) showSnack(context, info.androidAvailable ? l.upToDate : l.updateUnavailable);
    } else {
      await showUpdateDialog(context, ref, offer);
    }
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
