import 'dart:io';

import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';

const _ch = MethodChannel('photorack/gallery');

/// Asks for the photos of the phone and, once given, for the place they were taken at: without
/// that second permission Android hands the app every photo with its place blanked out. Refusing
/// the place does not count as refusing the photos.
Future<PermissionState> requestGalleryAccess() async {
  final perm = await PhotoManager.requestPermissionExtend();
  if (perm.hasAccess) await requestMediaLocation();
  return perm;
}

/// Whether photos can be read unchanged, place included (MediaLocation.kt); asks when needed.
Future<bool> requestMediaLocation() async {
  if (!Platform.isAndroid) return true;
  try {
    return await _ch.invokeMethod<bool>('askLocation') ?? false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}
