import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'backup/background.dart';
import 'backup/backup_notifications.dart';
import 'core/providers.dart';
import 'core/storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The wordmark font ships under the SIL Open Font License, which must travel with it.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['DM Sans'], await rootBundle.loadString('assets/fonts/OFL-DMSans.txt'));
  });
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  final prefs = await LocalPrefs.load();
  // Large grids need a bigger decoded-image cache than the default. Not more than this: Android
  // closes an app that takes too much memory, and since version 14 it no longer warns before.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 200 << 20;
  PaintingBinding.instance.imageCache.maximumSize = 3000;
  try {
    await initBackgroundBackup();
    await BackupNotifications.instance.init();
  } catch (_) {
    // Background features are optional; the app must still start.
  }
  runApp(ProviderScope(
    retry: (_, _) => null,
    overrides: [localPrefsProvider.overrideWithValue(prefs)],
    child: const PhotoRackApp(),
  ));
}
