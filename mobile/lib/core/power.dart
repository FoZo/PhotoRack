import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';

/// Android battery optimization. Android, and on Samsung its "sleeping apps" on top, stops or
/// delays apps in the background; the backup needs to be exempted to keep running. Everywhere
/// else (iOS, tests) there is nothing to ask and everything reports as allowed.
class Power {
  static const _ch = MethodChannel('photorack/power');

  /// Whether the app may run in the background without battery restrictions.
  static Future<bool> isUnrestricted() async {
    if (!Platform.isAndroid) return true;
    try {
      return await _ch.invokeMethod<bool>('isUnrestricted') ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }

  /// Shows the system dialog that exempts the app; false when it could not be shown.
  static Future<bool> requestUnrestricted() => _call('requestUnrestricted');

  /// Opens the app's system settings (Battery is there), the way back when the dialog was declined.
  static Future<bool> openAppSettings() => _call('openAppSettings');

  /// Samsung has its own background limits ("sleeping apps") on top of Android's.
  static Future<bool> isSamsung() async {
    if (!Platform.isAndroid) return false;
    try {
      return (await DeviceInfoPlugin().androidInfo).manufacturer.toLowerCase() == 'samsung';
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _call(String method) async {
    if (!Platform.isAndroid) return false;
    try {
      return await _ch.invokeMethod<bool>(method) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
