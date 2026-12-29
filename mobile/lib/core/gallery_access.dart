import 'dart:io';

import 'package:flutter/foundation.dart';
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

/// Shows Android's question about the photos again, after it was answered with selected photos.
/// Photos and videos only: the app has no permission for sound. Replaced in tests.
@visibleForTesting
Future<void> Function() askForMorePhotos = () => PhotoManager.presentLimited(type: RequestType.common);

/// Like [requestGalleryAccess], and asks once more when Android was told to give only selected
/// photos: it does not ask by itself again, and the app would go on seeing just those.
Future<PermissionState> requestAllPhotos() async {
  final perm = await requestGalleryAccess();
  if (perm != PermissionState.limited) return perm;
  await askForMorePhotos();
  return galleryAccess();
}

/// The access to the photos of the phone as it is now, without asking.
Future<PermissionState> galleryAccess() => PhotoManager.getPermissionState(requestOption: const PermissionRequestOption());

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
