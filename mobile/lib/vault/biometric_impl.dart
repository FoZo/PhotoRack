import 'dart:io';

import 'package:biometric_storage/biometric_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'vault_logic.dart';

/// Real key store: Android Keystore key with setUserAuthenticationRequired
/// (BiometricPrompt, crypto-object bound, invalidated by new enrollments) and
/// iOS Keychain with `.biometryCurrentSet` access control.
class PlatformBiometricKeyStore implements BiometricKeyStore {
  static final _opts = StorageFileInitOptions(
    authenticationRequired: true,
    androidBiometricOnly: true,
    darwinBiometricOnly: true,
  );

  PromptInfo _prompt(String title, String cancel) => PromptInfo(
        androidPromptInfo: AndroidPromptInfo(title: title, negativeButton: cancel, confirmationRequired: false),
        iosPromptInfo: IosPromptInfo(saveTitle: title, accessTitle: title),
      );

  /// Prompt texts are set by the UI before use (localized).
  String promptTitle = 'PhotoRack';
  String promptCancel = 'Cancel';

  @override
  Future<BiometricAvailability> availability() async {
    if (!(Platform.isAndroid || Platform.isIOS)) return BiometricAvailability.unsupported;
    try {
      final r = await BiometricStorage().canAuthenticate(options: _opts);
      switch (r) {
        case CanAuthenticateResponse.success:
          return BiometricAvailability.available;
        case CanAuthenticateResponse.errorNoBiometricEnrolled:
          return BiometricAvailability.notEnrolled;
        default:
          return BiometricAvailability.unsupported;
      }
    } catch (_) {
      return BiometricAvailability.unsupported;
    }
  }

  Future<BiometricStorageFile> _file(String slot) =>
      BiometricStorage().getStorage(slot, options: _opts, promptInfo: _prompt(promptTitle, promptCancel));

  @override
  Future<void> write(String slot, DeviceCreds creds) async {
    final f = await _file(slot);
    await f.write(creds.encode());
  }

  @override
  Future<DeviceCreds?> read(String slot) async {
    try {
      final f = await _file(slot);
      return DeviceCreds.decode(await f.read());
    } on AuthException catch (e) {
      switch (e.code) {
        case AuthExceptionCode.userCanceled:
        case AuthExceptionCode.canceled:
          throw BiometricReadException(BiometricReadFailure.cancelled);
        case AuthExceptionCode.keyInvalidated:
          throw BiometricReadException(BiometricReadFailure.keyInvalidated);
        case AuthExceptionCode.lockout:
        case AuthExceptionCode.lockoutPermanent:
          throw BiometricReadException(BiometricReadFailure.lockedOut);
        default:
          throw BiometricReadException(BiometricReadFailure.unavailable);
      }
    } on BiometricStorageException {
      throw BiometricReadException(BiometricReadFailure.unavailable);
    }
  }

  @override
  Future<void> delete(String slot) async {
    try {
      final f = await _file(slot);
      await f.delete();
    } catch (_) {}
  }
}

/// SharedPreferences-backed flag (not secret: only says "a key exists").
class PrefsBiometricFlags implements BiometricFlags {
  PrefsBiometricFlags(this.p);
  final SharedPreferences p;

  @override
  String? deviceId(String slot) => p.getString('vbio_$slot');

  @override
  Future<void> setDeviceId(String slot, String? deviceId) async {
    if (deviceId == null) {
      await p.remove('vbio_$slot');
    } else {
      await p.setString('vbio_$slot', deviceId);
    }
  }
}
