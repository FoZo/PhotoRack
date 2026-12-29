// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get languageName => 'English';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Cancel';

  @override
  String get back => 'Back';

  @override
  String get retry => 'Retry';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get create => 'Create';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get share => 'Share';

  @override
  String get rename => 'Rename';

  @override
  String get edit => 'Edit';

  @override
  String get more => 'More';

  @override
  String get info => 'Info';

  @override
  String get done => 'Done';

  @override
  String get never => 'Never';

  @override
  String get select => 'Select';

  @override
  String get selectAll => 'Select all';

  @override
  String get reset => 'Reset';

  @override
  String get discard => 'Discard';

  @override
  String get continueLabel => 'Continue';

  @override
  String get verify => 'Verify';

  @override
  String get date => 'Date';

  @override
  String get folder => 'Folder';

  @override
  String get location => 'Location';

  @override
  String get dimensions => 'Details';

  @override
  String get version => 'Version';

  @override
  String get admin => 'administrator';

  @override
  String selectedCount(int count) {
    return '$count selected';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'Empty',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders',
      one: '$count folder',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Timeline';

  @override
  String get navFolders => 'Folders';

  @override
  String get navBackup => 'Backup';

  @override
  String get navMore => 'More';

  @override
  String get errNetwork =>
      'Cannot reach the server. Check your connection and the server address.';

  @override
  String get errGeneric => 'Something went wrong.';

  @override
  String get errForbidden => 'You do not have permission to do that.';

  @override
  String get errNotFound => 'Not found.';

  @override
  String get errQuota => 'Storage quota exceeded.';

  @override
  String get errUnsupported => 'This file type is not supported.';

  @override
  String errTooMany(int seconds) {
    return 'Too many attempts. Try again in $seconds s.';
  }

  @override
  String get errIpBlocked =>
      'This address is blocked by the administrator of the server.';

  @override
  String get errIpNotAllowed =>
      'This account cannot be used from this address. The allowed addresses are set in the web app.';

  @override
  String get errCaptcha => 'The sign-in check failed. Please try again.';

  @override
  String get errInvalidName =>
      'Invalid name. Do not use \"/\" or a leading dot.';

  @override
  String get errInvalidUrl => 'Enter a valid server address.';

  @override
  String get errNoToken => 'The server did not return a session token.';

  @override
  String get errGalleryPermission =>
      'Access to the photo library was denied. Allow it in the system settings.';

  @override
  String get galleryLimitedTitle => 'The app does not see all photos';

  @override
  String get galleryLimitedText =>
      'Android gives it only the photos you selected, or none. To choose albums and back up everything, allow all photos: Permissions > Photos and videos > Allow all.';

  @override
  String get connectToServer => 'Connect to your server';

  @override
  String get connectHint => 'Enter the address of your PhotoRack server.';

  @override
  String get serverUrl => 'Server address';

  @override
  String get httpWarning =>
      'This connection is not encrypted (http). Your password and photos can be intercepted. Use it only on a trusted local network.';

  @override
  String get signIn => 'Sign in';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get server2faNote => 'This server requires two-factor authentication.';

  @override
  String get twoFaTitle => 'Two-factor authentication';

  @override
  String get twoFaLoginHint =>
      'Enter the 6-digit code from your authenticator app or a recovery code.';

  @override
  String get twoFaCodeOrRecovery => 'Code or recovery code';

  @override
  String get twoFaCode => '6-digit code';

  @override
  String get twoFaRequiredTitle => 'Set up two-factor authentication';

  @override
  String get twoFaRequiredBody =>
      'The server requires two-factor authentication. Set it up now to continue using PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'Confirm your password to generate a secret for your authenticator app.';

  @override
  String get twoFaScanInstructions =>
      'Scan the QR code with an authenticator app, or enter the secret manually. Then type the 6-digit code.';

  @override
  String get twoFaSecretLabel => 'Secret key';

  @override
  String get verifyAndEnable => 'Verify and enable';

  @override
  String get currentPassword => 'Current password';

  @override
  String get recoveryCodesTitle => 'Recovery codes';

  @override
  String get recoveryCodesHint =>
      'Store these codes safely. Each can be used once if you lose access to your authenticator app. They will not be shown again.';

  @override
  String get recoverySaved => 'I have saved the codes';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirm => 'Log out of this device?';

  @override
  String get scope => 'Scope';

  @override
  String get scopeAll => 'All photos';

  @override
  String get scopePersonal => 'Personal';

  @override
  String get scopeShared => 'Shared';

  @override
  String get search => 'Search';

  @override
  String get timelineEmpty => 'No photos yet';

  @override
  String get timelineEmptyHint =>
      'Upload photos or turn on backup to see them here.';

  @override
  String get fastScroller => 'Fast scroll';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years years ago',
      one: '1 year ago',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'All folders';

  @override
  String get newFolder => 'New folder';

  @override
  String get folderName => 'Folder name';

  @override
  String get noSubfolders => 'No subfolders here';

  @override
  String get folderEmpty => 'This folder is empty';

  @override
  String get folderEmptyHint => 'Upload photos with the button below.';

  @override
  String get sort => 'Sort';

  @override
  String get sortDate => 'Date';

  @override
  String get sortName => 'Name';

  @override
  String get sortSize => 'Size';

  @override
  String get ascending => 'ascending';

  @override
  String get descending => 'descending';

  @override
  String get upload => 'Upload';

  @override
  String get uploadHere => 'Upload here';

  @override
  String get moveTo => 'Move to...';

  @override
  String get copyTo => 'Copy to...';

  @override
  String get moveHere => 'Move here';

  @override
  String get copyHere => 'Copy here';

  @override
  String get shareWithUser => 'Share with a user';

  @override
  String get searchUsers => 'Search users';

  @override
  String get alreadySharedWith => 'Shared with';

  @override
  String get stopSharing => 'Stop sharing';

  @override
  String get permRead => 'Read only';

  @override
  String get permWrite => 'Can edit';

  @override
  String sharedWith(String name) {
    return 'Shared with $name';
  }

  @override
  String get createLink => 'Create public link';

  @override
  String get manageLinks => 'Public links';

  @override
  String get linkCreated => 'Link created';

  @override
  String get allowDownload => 'Allow download';

  @override
  String get linkExpires => 'Expires';

  @override
  String get linkPasswordOptional => 'Password (optional)';

  @override
  String get passwordProtected => 'Password protected';

  @override
  String get noLinks => 'There are no public links for this folder.';

  @override
  String get downloadZip => 'Download as ZIP';

  @override
  String get preparingZip => 'Preparing ZIP archive...';

  @override
  String get downloading => 'Downloading...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count items?',
      one: 'Delete 1 item?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get deleteGoesToTrash =>
      'Items are moved to the trash and can be restored.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items moved to trash',
      one: '1 item moved to trash',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items moved',
      one: '1 item moved',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items copied',
      one: '1 item copied',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return '$count failed';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items saved to your gallery',
      one: '1 item saved to your gallery',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Save to device';

  @override
  String get favorite => 'Favorite';

  @override
  String get showInFolder => 'Show in folder';

  @override
  String get editDate => 'Edit date';

  @override
  String get videoFailed => 'The video could not be prepared for playback.';

  @override
  String get videoWatch1080 => 'Watch in 1080p';

  @override
  String videoProcessing(int percent) {
    return 'Preparing video... $percent%';
  }

  @override
  String get saveChanges => 'Save changes';

  @override
  String get saveOverwrite => 'Replace original';

  @override
  String get saveOverwriteHint => 'The original goes to the trash.';

  @override
  String get saveCopy => 'Save as copy';

  @override
  String get saveCopyHint => 'Creates a new file next to the original.';

  @override
  String get saving => 'Saving...';

  @override
  String get discardChanges => 'Discard changes?';

  @override
  String get rotateLeft => 'Rotate left';

  @override
  String get rotateRight => 'Rotate right';

  @override
  String get flipHorizontal => 'Flip horizontally';

  @override
  String get flipVertical => 'Flip vertically';

  @override
  String get toolRotate => 'Rotate';

  @override
  String get toolCrop => 'Crop';

  @override
  String get toolAdjust => 'Adjust';

  @override
  String get cropFree => 'Free';

  @override
  String get brightness => 'Brightness';

  @override
  String get contrast => 'Contrast';

  @override
  String get saturation => 'Saturation';

  @override
  String get mute => 'Mute';

  @override
  String trimLength(String duration) {
    return 'Length $duration';
  }

  @override
  String get pickMedia => 'Choose photos and videos';

  @override
  String get allPhotos => 'All photos';

  @override
  String get noDeviceMedia => 'No photos or videos on this device';

  @override
  String uploadCount(int count) {
    return 'Upload ($count)';
  }

  @override
  String get uploading => 'Uploading';

  @override
  String get uploadFinished => 'Upload finished';

  @override
  String uploadingFile(int index, int total) {
    return 'File $index of $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errors',
      one: '1 error',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Back up this device';

  @override
  String get backupNoAlbums => 'Choose albums to back up';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count albums selected',
      one: '1 album selected',
      zero: 'No albums selected',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Albums to back up';

  @override
  String get chooseAlbumsHint =>
      'Photos and videos in selected albums are uploaded to your server.';

  @override
  String get backupTotal => 'On device';

  @override
  String get backupDone => 'Backed up';

  @override
  String get backupRemaining => 'Remaining';

  @override
  String get backupNow => 'Back up now';

  @override
  String get backupIdle => 'Ready';

  @override
  String get backupCancelled => 'Backup cancelled';

  @override
  String get backupFinished => 'Everything is backed up';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errors',
      one: '1 error',
    );
    return 'Finished with $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Backup stopped: $reason';
  }

  @override
  String get backupAlreadyRunning => 'A backup is already running.';

  @override
  String get backupPhaseScanning => 'Scanning the device...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Preparing files $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Comparing with the server...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Uploading $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files failed',
      one: '1 file failed',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Backup settings';

  @override
  String get backupWifiOnly => 'Wi-Fi only';

  @override
  String get backupChargingOnly => 'Only while charging';

  @override
  String get backupIncludeVideos => 'Include videos';

  @override
  String get backupBackground => 'Background backup';

  @override
  String get backupBackgroundHint =>
      'Runs periodically even when the app is closed. The system decides the exact timing.';

  @override
  String get backupBatteryTitle => 'Android may stop the backup';

  @override
  String get backupBatteryText =>
      'Allow PhotoRack to use the battery without restrictions, so that the backup keeps running with the screen off and in the background.';

  @override
  String get backupBatterySamsung =>
      'Samsung: also open Settings → Battery → Background usage limits and make sure PhotoRack is not in Sleeping apps or Deep sleeping apps.';

  @override
  String get backupBatteryAllow => 'Allow';

  @override
  String get backupBatterySettings => 'App settings';

  @override
  String get deviceName => 'Device name';

  @override
  String get backupTarget => 'Server folder';

  @override
  String get backupFolderName => 'Backup folder name';

  @override
  String get constraintsNotMet => 'Backup conditions are not met';

  @override
  String get notOnWifi => 'You are not connected to Wi-Fi.';

  @override
  String get notCharging => 'The device is not charging.';

  @override
  String get runAnyway => 'Run anyway';

  @override
  String get backupNotifTitle => 'PhotoRack backup';

  @override
  String get backupNotifChannel => 'Backup progress';

  @override
  String backupNotifUploading(int done, int total) {
    return 'Uploaded $done of $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files backed up',
      one: '1 file backed up',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count backed up, $errors failed';
  }

  @override
  String get backupNotifFailed => 'Backup stopped. It will retry later.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Backup stopped: $reason. It will try again later.';
  }

  @override
  String get favorites => 'Favorites';

  @override
  String get favoritesEmpty => 'No favorites yet';

  @override
  String get favoritesEmptyHint =>
      'Tap the heart on a photo or a folder to add it here.';

  @override
  String get searchFieldHint => 'File name, folder or camera';

  @override
  String get searchHint => 'Search by name or pick a filter';

  @override
  String get searchNoResults => 'Nothing found';

  @override
  String get typeImages => 'Photos';

  @override
  String get typeVideos => 'Videos';

  @override
  String get typeAll => 'All';

  @override
  String get mediaTypeFilter => 'Type';

  @override
  String get includeSubfolders => 'Include subfolders';

  @override
  String get dateRange => 'Date range';

  @override
  String get memories => 'Memories';

  @override
  String get memoriesEmpty => 'No memories today';

  @override
  String get memoriesEmptyHint =>
      'Photos taken on this day in previous years appear here.';

  @override
  String get sharedWithMe => 'Shared with me';

  @override
  String get sharedByMe => 'Shared by me';

  @override
  String get sharedEmpty => 'Nothing is shared yet';

  @override
  String get sharedEmptyHint =>
      'Folders other people share with you appear here.';

  @override
  String get trash => 'Trash';

  @override
  String get trashEmpty => 'The trash is empty';

  @override
  String get trashEmptyHint => 'Deleted items stay here until they are purged.';

  @override
  String get restore => 'Restore';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items restored',
      one: '1 item restored',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Delete permanently';

  @override
  String get emptyTrash => 'Empty trash';

  @override
  String get emptyTrashConfirm => 'Permanently delete everything in the trash?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Permanently delete $count items?',
      one: 'Permanently delete 1 item?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'This cannot be undone.';

  @override
  String get settings => 'Settings';

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsLibrary => 'Library';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsStorage => 'Storage';

  @override
  String get changePassword => 'Change password';

  @override
  String get newPassword => 'New password';

  @override
  String get repeatPassword => 'Repeat new password';

  @override
  String get passwordMin => 'At least 10 characters';

  @override
  String get passwordsDiffer => 'Passwords do not match';

  @override
  String get passwordChanged =>
      'Password changed. Other sessions were signed out.';

  @override
  String get twoFaOn => 'Enabled';

  @override
  String get twoFaOff => 'Disabled';

  @override
  String get twoFaEnable => 'Enable two-factor authentication';

  @override
  String get twoFaDisable => 'Disable two-factor authentication';

  @override
  String get twoFaDisabled => 'Two-factor authentication disabled';

  @override
  String get regenerateRecovery => 'Generate new recovery codes';

  @override
  String get sessions => 'Active sessions';

  @override
  String get thisDevice => 'This device';

  @override
  String get lastSeen => 'Last active';

  @override
  String get revoke => 'Sign out this session';

  @override
  String get visibilityFilter => 'Visible file types';

  @override
  String get visibilityHint =>
      'Hidden files stay on the server and are never deleted. They are just not listed.';

  @override
  String visibilityCustom(int count) {
    return '$count extensions visible';
  }

  @override
  String get presetAll => 'All';

  @override
  String get presetOnlyJpeg => 'Only JPEG';

  @override
  String get presetNoRaw => 'No RAW';

  @override
  String get catImages => 'Images';

  @override
  String get catRaw => 'RAW photos';

  @override
  String get catVideos => 'Videos';

  @override
  String extCount(int visible, int total) {
    return '$visible of $total';
  }

  @override
  String get rawPairs => 'Photos with a RAW file';

  @override
  String get rawPairsHint =>
      'When a RAW file and a JPEG, HEIC, PNG or other image have the same name in the same folder, show:';

  @override
  String get rawPairsJpeg =>
      'The image (JPEG, HEIC, ...), with the RAW as a download';

  @override
  String get rawPairsRaw => 'The RAW file';

  @override
  String get rawPairsBoth => 'Both files';

  @override
  String get defaultView => 'Start screen';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get clearCache => 'Clear image cache';

  @override
  String get cacheCleared => 'Cache cleared';

  @override
  String get resetBackupState => 'Reset backup state';

  @override
  String get resetBackupStateHint =>
      'Forget which files were backed up. Files already on the server are detected again, nothing is uploaded twice.';

  @override
  String get errBadRequest => 'Invalid request.';

  @override
  String get errUnauthorized =>
      'Your session expired or the credentials are wrong.';

  @override
  String get errMfaRequired => 'A two-factor code is required.';

  @override
  String get errMfaEnrollment => 'Set up two-factor authentication first.';

  @override
  String get errConflict =>
      'Conflict: an item with the same name or state already exists.';

  @override
  String get errTooLarge => 'The file is too large.';

  @override
  String get errInternal => 'Server error. Try again later.';

  @override
  String get errFacesDisabled =>
      'Face recognition is not enabled on the server.';

  @override
  String get rightsTitle => 'Permissions';

  @override
  String get rightRead => 'View and download';

  @override
  String get rightCreate => 'Add files';

  @override
  String get rightEdit => 'Edit';

  @override
  String get rightMove => 'Move and rename';

  @override
  String get rightDelete => 'Delete';

  @override
  String get rightShare => 'Share with link';

  @override
  String get presetViewer => 'Viewer';

  @override
  String get presetContributor => 'Contributor';

  @override
  String get presetEditor => 'Editor';

  @override
  String get presetManager => 'Manager';

  @override
  String get presetCustom => 'Custom';

  @override
  String get traverseOnlyTitle => 'No access to this folder';

  @override
  String get traverseOnlyHint =>
      'You can only continue into the subfolders you have access to.';

  @override
  String get noRightsHere => 'You are not allowed to do this here.';

  @override
  String get shareFolderTitle => 'Share folder';

  @override
  String get shareWithUserTab => 'User';

  @override
  String get shareWithGroupTab => 'Group';

  @override
  String get searchGroups => 'Search groups';

  @override
  String get noGroups => 'No groups found';

  @override
  String viaGroup(String name) {
    return 'via group $name';
  }

  @override
  String get shareRightsUpdated => 'Permissions updated';

  @override
  String groupLabel(String name) {
    return 'Group: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'from $owner';
  }

  @override
  String get albums => 'Albums';

  @override
  String get albumsMine => 'Mine';

  @override
  String get albumsShared => 'Shared with me';

  @override
  String get albumsEmpty => 'No albums yet';

  @override
  String get albumsEmptyHint =>
      'Create an album and add photos from any folder.';

  @override
  String get newAlbum => 'New album';

  @override
  String get albumName => 'Album name';

  @override
  String get albumCreated => 'Album created';

  @override
  String get albumEmpty => 'This album is empty';

  @override
  String get albumEmptyHint => 'Add photos from the timeline or folders.';

  @override
  String get addToAlbum => 'Add to album';

  @override
  String get chooseAlbum => 'Choose an album';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items added to the album',
      one: '1 item added to the album',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Remove from album';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items removed from the album',
      one: '1 item removed from the album',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Remove from the album? The files stay untouched.';

  @override
  String get renameAlbum => 'Rename album';

  @override
  String get deleteAlbum => 'Delete album';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Delete album \"$name\"? The files stay untouched.';
  }

  @override
  String get shareAlbum => 'Share album';

  @override
  String get albumPublicLink => 'Public album link';

  @override
  String albumOwnerLabel(String name) {
    return 'Owner: $name';
  }

  @override
  String get albumPermView => 'View only';

  @override
  String get albumPermWrite => 'Can add and remove';

  @override
  String get inAlbums => 'In albums';

  @override
  String get albumDownload => 'Download album as ZIP';

  @override
  String get setAsCover => 'Set as cover';

  @override
  String get coverSet => 'Cover updated';

  @override
  String get people => 'People';

  @override
  String get peopleEmpty => 'No people recognised yet';

  @override
  String get peopleEmptyHint =>
      'Faces are grouped automatically once photos have been processed.';

  @override
  String get personUnnamed => 'Unnamed';

  @override
  String get personSimilarTitle => 'Maybe the same person';

  @override
  String get personSimilarMerge => 'Merge';

  @override
  String get personSimilarNot => 'Not them';

  @override
  String get peopleShowUnnamed => 'Show unnamed';

  @override
  String get peopleNoNamed => 'No named people yet';

  @override
  String get peopleNoNamedHint =>
      'Name people to see them here first. The others are found too: show them with Show unnamed.';

  @override
  String get personSortNewest => 'Newest first';

  @override
  String get personSortOldest => 'Oldest first';

  @override
  String get personSortAlbum => 'By album';

  @override
  String get personSortFolder => 'By folder';

  @override
  String get personNoAlbum => 'Not in an album';

  @override
  String get personNoFolder => 'Shared through albums only';

  @override
  String get personGroupOrder => 'Order of the groups';

  @override
  String get personGroupName => 'By name';

  @override
  String get personGroupCount => 'Most photos first';

  @override
  String get renamePerson => 'Set name';

  @override
  String get personName => 'Name';

  @override
  String get mergePerson => 'Merge with...';

  @override
  String get mergeChoose => 'Choose a person to merge in';

  @override
  String get peopleActionsHint =>
      'Tap a person to see their photos. Press and hold to name, merge or hide.';

  @override
  String get mergeDone => 'People merged';

  @override
  String mergeConfirm(String source, String target) {
    return 'Merge \"$source\" into \"$target\"?';
  }

  @override
  String get hidePerson => 'Hide this person';

  @override
  String get unhidePerson => 'Show this person';

  @override
  String get showHiddenPeople => 'Show hidden';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faces',
      one: '1 face',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Faces in this photo';

  @override
  String get assignFace => 'Change person';

  @override
  String get assignFaceNew => 'New person...';

  @override
  String get unassignFace => 'Remove from person';

  @override
  String get faceUpdated => 'Face updated';

  @override
  String get noFaces => 'No faces detected';

  @override
  String get choosePerson => 'Choose a person';

  @override
  String get places => 'Places';

  @override
  String get map => 'Map';

  @override
  String get mapEmpty => 'No photos with GPS coordinates';

  @override
  String get placesEmpty => 'No places yet';

  @override
  String get placesEmptyHint =>
      'Places are derived from the GPS coordinates of your photos.';

  @override
  String get geonamesAttribution => 'Place names: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© OpenStreetMap contributors';

  @override
  String get openPlaces => 'Browse by place';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cities',
      one: '1 city',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Place';

  @override
  String get previous => 'Previous';

  @override
  String get next => 'Next';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get zoomFit => 'Fit to screen';

  @override
  String get slideshowPlay => 'Start slideshow';

  @override
  String get slideshowPause => 'Pause slideshow';

  @override
  String get slideshowInterval => 'Slideshow interval';

  @override
  String secondsN(int n) {
    return '$n s';
  }

  @override
  String get filmstrip => 'Filmstrip';

  @override
  String get rotated => 'Photo rotated';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Close';

  @override
  String get copiedTo => 'Copied';

  @override
  String get downloadOriginal => 'Download original';

  @override
  String get renamedOk => 'Renamed';

  @override
  String get dateChanged => 'Date changed';

  @override
  String get viewerHelp =>
      'Arrows: navigate. Space: slideshow or pause. Esc: close.';

  @override
  String get zoomYears => 'Years';

  @override
  String get zoomMonths => 'Months';

  @override
  String get zoomDays => 'Days';

  @override
  String get timelineZoom => 'Timeline zoom';

  @override
  String get updateAvailable => 'A new version is available';

  @override
  String updateBody(String version, String current) {
    return 'Version $version is ready to install (installed: $current).';
  }

  @override
  String get updateDownload => 'Download and install';

  @override
  String get updateLater => 'Later';

  @override
  String get checkUpdates => 'Check for updates';

  @override
  String get upToDate => 'You are on the latest version';

  @override
  String get updateDownloading => 'Downloading update...';

  @override
  String get updateVerifyFailed =>
      'Checksum mismatch. The update was rejected.';

  @override
  String updateInstallFailed(String reason) {
    return 'The installer could not be started: $reason';
  }

  @override
  String get updateIosLink => 'Open the iOS link';

  @override
  String get updateUnavailable => 'The server has no published app.';

  @override
  String get appVersionLabel => 'App version';

  @override
  String get updatePermission =>
      'Allow installs from this source and try again.';

  @override
  String moreCount(int count) {
    return '$count more';
  }

  @override
  String get selectionNoRights => 'Some items do not allow this action.';

  @override
  String get reorderKeyboardHint => 'Use the arrow keys to navigate.';

  @override
  String get scopeLibrary => 'Whole library';

  @override
  String get allUsers => 'All users';

  @override
  String get allUsersHint => 'Personal spaces of everyone';

  @override
  String get privateSpaceBanner =>
      'You are viewing another user\'s personal space. This access is recorded in the audit log.';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get fullAccessInactiveTitle => 'Full access is inactive';

  @override
  String get fullAccessInactiveHint =>
      'Your account has full access, but it only works while two-factor authentication (2FA) is enabled. Turn on 2FA to activate it.';

  @override
  String get fullAccessYouHave => 'You have full access';

  @override
  String get fullAccessYouHaveHint =>
      'You can see and change the personal spaces of all users. Entering them is recorded in the audit log.';

  @override
  String get privacyWhoCanSee => 'Who can see every personal space';

  @override
  String get privacyWhoCanSeeHint =>
      'These accounts have full access to the library, including the personal spaces of all users.';

  @override
  String get privacyNobody => 'No such accounts';

  @override
  String get privacyActive => 'active';

  @override
  String get privacyDormant => 'inactive (no 2FA)';

  @override
  String get backupVaultBlocked =>
      'Backup is paused: the backup folder is inside a locked folder (vault). Choose another backup folder.';

  @override
  String get biometricDisabled => 'Fingerprint/face unlock turned off';

  @override
  String get biometricEnableBody =>
      'Unlock this folder with your fingerprint or face on this device instead of typing the password. The key is kept in the secure hardware of this device and is released only after biometric authentication.';

  @override
  String get biometricEnableFailed => 'Could not enable biometric unlock';

  @override
  String get biometricEnableTitle =>
      'Enable fingerprint/face unlock on this device?';

  @override
  String get biometricEnabled => 'Fingerprint/face unlock enabled';

  @override
  String get biometricEnabledOnDevice => 'Enabled on this device';

  @override
  String get biometricFailed => 'Biometric unlock failed. Use the password.';

  @override
  String get biometricInvalidated =>
      'Your biometric data changed, so the stored key was invalidated. Unlock with the password; you can enable biometric unlock again afterwards.';

  @override
  String get biometricLockedOut =>
      'Too many failed attempts. Use the password.';

  @override
  String get biometricOffHint =>
      'Unlock with fingerprint or face on this device';

  @override
  String biometricPromptTitle(String name) {
    return 'Unlock $name';
  }

  @override
  String get biometricRevoked =>
      'This device was removed from the folder on the server. Unlock with the password.';

  @override
  String get biometricUnlock => 'Fingerprint / face unlock';

  @override
  String get compactLayout => 'Compact layout';

  @override
  String get compactLayoutHint => 'Smaller gaps and denser lists and app bars';

  @override
  String confirmDeleteSelection(String summary) {
    return 'Move $summary to the trash?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Just now';

  @override
  String get deletePermanently => 'Delete permanently';

  @override
  String get dontAskAgain => 'Don\'t ask again';

  @override
  String get enable => 'Enable';

  @override
  String get notNow => 'Not now';

  @override
  String get encryptNow => 'Encrypt now';

  @override
  String get errUseVaultApi =>
      'This folder is a locked folder; open it from the folder list.';

  @override
  String get errVaultBadSecret => 'Wrong password or recovery key.';

  @override
  String get errVaultBusy =>
      'The folder is being encrypted or decrypted. Try again when it finishes.';

  @override
  String get errVaultLocked => 'The folder is locked. Unlock it first.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders and $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders',
      one: '1 folder',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Import ($count)';
  }

  @override
  String get lastUsed => 'Last used';

  @override
  String get leavesVaultTitle => 'This leaves the locked folder';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count decrypted photos will be',
      one: 'The decrypted photo will be',
    );
    return '$_temp0 written outside the locked folder and will no longer be protected by it.';
  }

  @override
  String get lockBgImmediately => 'Immediately';

  @override
  String get lockBgOneMinute => 'After 1 minute';

  @override
  String get lockBgServer => 'Follow the server timeout';

  @override
  String get lockOnBackground => 'Lock when the app goes to the background';

  @override
  String get lockThisFolder => 'Lock this folder';

  @override
  String lockFolderTitle(String name) {
    return 'Lock \"$name\"';
  }

  @override
  String get lockFolderIntro =>
      'The folder becomes a vault: its content is encrypted on the server and only you can open it.';

  @override
  String get lockConseq1 =>
      'Photos in it disappear from the timeline, search, map, places, people, memories and favorites.';

  @override
  String get lockConseq2 =>
      'It cannot be shared, linked or added to albums. Existing shares and links must be removed first.';

  @override
  String get lockConseq3 =>
      'Administrators and full-access users cannot open it.';

  @override
  String get lockConseq4 =>
      'If you lose both the password and the recovery key, the content cannot be recovered.';

  @override
  String get lockConseq5 =>
      'Existing content is encrypted in the background; the folder is read-only until that finishes.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Passwords don\'t match';

  @override
  String get recoveryKey => 'Recovery key';

  @override
  String get recoveryKeyExplain =>
      'This recovery key unlocks the folder if you forget the password. It is shown only once. Store it somewhere safe, outside this phone.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'PhotoRack recovery key for \"$name\"';
  }

  @override
  String get recoveryKeySavedConfirm => 'I saved the recovery key';

  @override
  String get recoveryKeyTitle => 'Recovery key';

  @override
  String get required => 'Required';

  @override
  String get revokeAccess => 'Revoke';

  @override
  String get revokeOthersAction => 'Sign out all other sessions';

  @override
  String get revokeOthersBody =>
      'Every other device and browser signed in to your account will have to sign in again.';

  @override
  String get revokeOthersTitle => 'Sign out all other sessions?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions signed out',
      one: '1 session signed out',
      zero: 'No other sessions were active',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Run in background';

  @override
  String get saveFile => 'Save file';

  @override
  String get sessionApiClient => 'API client';

  @override
  String get sessionApp => 'PhotoRack app';

  @override
  String sessionAppOn(String device) {
    return 'PhotoRack app on $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser on $os';
  }

  @override
  String get sessionWeb => 'Web browser';

  @override
  String get strengthEmpty => 'Enter a password';

  @override
  String get strengthWeak => 'Weak';

  @override
  String get strengthFair => 'Fair';

  @override
  String get strengthGood => 'Good';

  @override
  String get strengthStrong => 'Strong';

  @override
  String get unlock => 'Unlock';

  @override
  String unlockTitle(String name) {
    return 'Unlock \"$name\"';
  }

  @override
  String get unlockWithBiometrics => 'Use fingerprint / face';

  @override
  String get usePassword => 'Use password';

  @override
  String get useRecoveryKey => 'Use recovery key';

  @override
  String get vaultAutoLock => 'Auto-lock';

  @override
  String get vaultAutoLockHint => 'Locks after this much inactivity';

  @override
  String vaultAutoLockIn(String time) {
    return 'Auto-lock in $time';
  }

  @override
  String get vaultChangePassword => 'Change password';

  @override
  String get vaultCreating => 'Locking folder...';

  @override
  String get vaultCurrentPassword => 'Current password';

  @override
  String get vaultDecryptAction => 'Decrypt';

  @override
  String get vaultDecryptBody =>
      'All content is decrypted and the folder becomes a normal folder again. It will be visible to the people it is shared with again and to indexing.';

  @override
  String get vaultDecryptHint => 'Turn it back into a normal folder';

  @override
  String get vaultDecryptTitle => 'Decrypt and unlock folder permanently';

  @override
  String get vaultDecrypted => 'The folder is a normal folder again';

  @override
  String get vaultDecrypting => 'Decrypting...';

  @override
  String get vaultDeleteConfirmBody =>
      'Items deleted from a locked folder are NOT moved to the trash. This cannot be undone.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'Permanently delete $summary?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '\"$name\" and ALL its content will be destroyed. There is no trash and no way back.';
  }

  @override
  String get vaultDeleteFinalTitle => 'Delete the locked folder forever?';

  @override
  String get vaultDeleteHint => 'Destroys the folder and everything in it';

  @override
  String get vaultDeleteNameMismatch => 'The name doesn\'t match';

  @override
  String get vaultDeleteTitle => 'Delete permanently';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Type \"$name\" to confirm';
  }

  @override
  String vaultDeleted(String summary) {
    return '$summary deleted permanently';
  }

  @override
  String get vaultDeletedForever => 'The locked folder was deleted';

  @override
  String get vaultDevices => 'Devices with biometric unlock';

  @override
  String get vaultEmpty => 'This locked folder is empty';

  @override
  String get vaultEmptyHint =>
      'Upload photos or import them from your library.';

  @override
  String get vaultEncrypting => 'Encrypting...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary will be decrypted into $dest. They will no longer be protected.';
  }

  @override
  String get vaultExportCopy => 'Copy out';

  @override
  String get vaultExportHere => 'Export here';

  @override
  String get vaultExportMove => 'Move out';

  @override
  String get vaultExportOut => 'Export to library...';

  @override
  String get vaultExportTo => 'Export to folder';

  @override
  String get vaultExportToDevice => 'Save to device gallery';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items exported',
      one: '1 item exported',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Exporting...';

  @override
  String get vaultImportCopy => 'Copy (keep the original)';

  @override
  String get vaultImportCopyHint =>
      'The unencrypted original stays in the library';

  @override
  String get vaultImportFromLibrary => 'Import from library';

  @override
  String get vaultImportMove => 'Move (recommended)';

  @override
  String get vaultImportMoveHint => 'The original is removed from the library';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count items',
      one: 'Import 1 item',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items imported',
      one: '1 item imported',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Importing...';

  @override
  String get vaultJobFailed => 'The operation failed';

  @override
  String get vaultLockFolderAction => 'Lock folder';

  @override
  String get vaultLockNow => 'Lock now';

  @override
  String get vaultLocked => 'Locked';

  @override
  String get vaultUnlocked => 'Unlocked';

  @override
  String get vaultNewPassword => 'New password';

  @override
  String get vaultNoDevices => 'No devices enrolled';

  @override
  String get vaultOwnerOnly => 'Only the owner can open this locked folder';

  @override
  String get vaultPassword => 'Password';

  @override
  String get vaultPasswordChanged => 'Password changed';

  @override
  String get vaultPasswordConfirm => 'Confirm password';

  @override
  String vaultPasswordHint(int min) {
    return 'Choose a strong password of at least $min characters. You will need it to open the folder.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unencrypted files were found in this folder',
      one: '1 unencrypted file was found in this folder',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'The folder is read-only until this finishes.';

  @override
  String get vaultRevokeDeviceBody =>
      'This device will no longer be able to unlock the folder with biometrics.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'Revoke \"$name\"?';
  }

  @override
  String get vaultRootName => 'Locked folder';

  @override
  String get vaultRotateKey => 'Rotate recovery key';

  @override
  String get vaultRotateKeyAction => 'Create new key';

  @override
  String get vaultRotateKeyHint => 'The old recovery key stops working';

  @override
  String get vaultSetPassword => 'Set a password';

  @override
  String get vaultSettings => 'Locked folder settings';

  @override
  String get errInsufficientStorage =>
      'The server is out of storage space. Free up space on the server and try again.';

  @override
  String get errVaultCorrupt =>
      'This folder is damaged and cannot be read. Contact the administrator.';

  @override
  String get vaultPasswordNeededTitle =>
      'Enter the folder password to continue';

  @override
  String get mapTruncated => 'Only the newest 50,000 places are shown';

  @override
  String get addToFavorites => 'Add to favorites';

  @override
  String get removeFromFavorites => 'Remove from favorites';

  @override
  String get favoritesFolders => 'Folders';

  @override
  String get favoritesCardHint => 'Photos, videos and folders you marked';

  @override
  String get linkedFolders => 'Linked folders';

  @override
  String get folderMissing => 'Missing';

  @override
  String get folderMissingHint => 'This folder no longer exists.';

  @override
  String get removeLink => 'Remove link';

  @override
  String get removeLinkConfirm =>
      'The folder stays where it is; only the link to this album is removed. Photos added individually stay in the album.';

  @override
  String get linkRemoved => 'Link removed';

  @override
  String get albumFolderModeTitle => 'How to add the folders';

  @override
  String get albumFolderLink =>
      'Link the folder (new photos appear automatically)';

  @override
  String get albumFolderSnapshot => 'Only current photos';

  @override
  String get albumIncludeSubfolders => 'Include subfolders';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders linked to the album',
      one: '1 folder linked to the album',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Added to favorites';

  @override
  String get favoritesRemovedFolders => 'Removed from favorites';

  @override
  String get favoritesFoldersEmptyHint =>
      'Tap the heart on a photo or a folder to add it here.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'This server runs PhotoRack $version, older than the $min this app needs. Some features may not work. Ask the administrator to update the server.';
  }

  @override
  String get serverApiNewerWarning =>
      'This server uses a newer API than this app understands. Please update the app.';

  @override
  String get storageUnavailableWarning =>
      'The server cannot access the photo library right now. Browsing may fail and nothing can be changed until an administrator fixes it.';

  @override
  String get serverBuildLabel => 'Server build';

  @override
  String get folderCoverMenu => 'Use as folder cover';

  @override
  String get folderCoverTitle => 'Use as folder cover';

  @override
  String get folderCoverHint =>
      'Choose the folder this photo should represent. Every folder on its branch can use it, up to the top of the space.';

  @override
  String get folderCoverCurrent => 'current';

  @override
  String get folderCoverNone =>
      'You cannot change the cover of any folder on this branch.';

  @override
  String folderCoverSet(String name) {
    return 'This photo is now the cover of \"$name\"';
  }

  @override
  String get folderCoverReset => 'Use automatic cover';

  @override
  String folderCoverResetDone(String name) {
    return '\"$name\" uses its automatic cover again';
  }

  @override
  String get findAlbum => 'Find an album';

  @override
  String get backupCameraHint =>
      'Photos and videos taken with the camera (recommended)';

  @override
  String get backupAllPhotosHint =>
      'Everything on the phone: also screenshots, images from Viber, WhatsApp and other apps, and downloads';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Uploaded: $uploaded · Already on the server: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return 'Upload $count files?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '$send photos and videos from this phone are not on the server and will be uploaded. $placed more are already on the server; they will only be put into the backup folder, without uploading.\n\nIf you already copied these photos to the server another way, cancel and check that the copy is in the library.';
  }

  @override
  String get backupLargeGo => 'Upload';

  @override
  String get backupTargetPick => 'Backup folder';

  @override
  String get backupTargetHere => 'Back up here';

  @override
  String get backupTargetPersonalOnly =>
      'Choose a folder in your personal space';

  @override
  String get backupLayout => 'Subfolders';

  @override
  String get backupLayoutYearMonth => 'Year and month (2024/05)';

  @override
  String get backupLayoutYear => 'Year (2024)';

  @override
  String get backupLayoutNone => 'None, all in one folder';

  @override
  String get backupLayoutHint =>
      'Applies to new uploads; files already backed up stay where they are.';

  @override
  String get viewerShowTools => 'Show tools';

  @override
  String get viewerOpenRaw => 'Open the RAW file';

  @override
  String get viewerBackFromRaw => 'Back to the photo';

  @override
  String get viewerHideTools => 'Hide tools';

  @override
  String get accountsTitle => 'Servers and accounts';

  @override
  String get accountAdd => 'Add a server or account';

  @override
  String get accountSignedOut => 'Signed out: tap to sign in';

  @override
  String get accountBackupHere => 'Phone backup goes here';

  @override
  String get accountRemove => 'Remove from this phone';

  @override
  String accountRemoveConfirm(String name, String url) {
    return 'Remove $name ($url) from this phone? You are signed out of it and the record of what this phone backed up there is forgotten. Nothing is deleted on the server.';
  }

  @override
  String get accountSignInThere => 'Sign in there';

  @override
  String get changeAddress => 'Change address';

  @override
  String get changeAddressHint =>
      'The new address of this server, for example after a domain change. Sign-in, backup and settings stay.';

  @override
  String get addressChanged => 'Address changed';

  @override
  String get addressUnreachable =>
      'No PhotoRack server answers at this address.';

  @override
  String get addressOtherServer =>
      'This address leads to another PhotoRack server. You can add it as another account.';

  @override
  String get addressCannotVerify =>
      'It cannot be checked that this is the same server (it needs PhotoRack 1.6.0 or newer and the old address must still answer). You can sign in at the new address instead.';

  @override
  String get backupServer => 'Backup goes to';

  @override
  String get backupServerPick => 'Which server receives the phone backup?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Set on $name: switch to that account to change it';
  }

  @override
  String get personUsePhoto => 'Use as their photo';

  @override
  String get personPhotoSet => 'Photo set';

  @override
  String get peopleMergeChoose =>
      'Choose the person to keep. The others are merged into it.';

  @override
  String get peopleMergeInto => 'Merge into another person';

  @override
  String get peopleMergeSelected => 'Merge selected';

  @override
  String get peopleSelect => 'Select';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by calls this person $name';
  }

  @override
  String get personNameUse => 'Use the name';

  @override
  String get inboxTitle => 'Notifications';

  @override
  String get inboxEmpty => 'No notifications.';

  @override
  String get inboxMarkAll => 'Mark all as read';

  @override
  String get inboxClear => 'Clear';

  @override
  String inboxShare(String by, String name) {
    return '$by shared the folder $name with you';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by shared the album $name with you';
  }

  @override
  String get inboxNewPeople => 'New people were found in your photos';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by added photos to $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Your link $name was opened';
  }

  @override
  String get twoStepChoose => 'How do you want to get the codes?';

  @override
  String get twoStepApp => 'Authenticator app';

  @override
  String get twoStepAppHint =>
      'A code from an app such as Aegis or Google Authenticator. The safest; needed for full access.';

  @override
  String get twoStepEmail => 'E-mail';

  @override
  String get twoStepEmailHint => 'A code is mailed to you at every sign-in.';

  @override
  String get twoStepEmailIntro =>
      'At every sign-in a 6-digit code will be sent to this address.';

  @override
  String get twoStepAddress => 'E-mail address';

  @override
  String get twoStepSendCode => 'Send a code';

  @override
  String twoStepSent(String addr) {
    return 'We sent a code to $addr.';
  }

  @override
  String get twoStepSendAgain => 'Send again';

  @override
  String twoStepLoginHint(String addr) {
    return 'We sent a 6-digit code to $addr. Enter it here, or a recovery code.';
  }

  @override
  String get twoStepMailWait =>
      'A code was sent a moment ago: check your e-mail (and the spam folder).';

  @override
  String get twoStepMailFailed =>
      'The code could not be sent by e-mail. Try again in a moment, or use a recovery code.';

  @override
  String twoStepOnEmail(String addr) {
    return 'Two-step verification is on: the codes are sent to $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'Full access needs the authenticator app: codes by e-mail are not enough. Turn off two-step verification and set it up again with the app.';

  @override
  String get vaultLockOnLeave => 'When I leave it (asks every time)';

  @override
  String get vaultLocksOnLeave => 'Locks when you leave';

  @override
  String get vaultPinTitle => 'PIN or pattern';

  @override
  String get vaultPinOffHint =>
      'Open this locked folder with its own PIN or pattern on this device';

  @override
  String get vaultPinOnPin => 'On: PIN on this device';

  @override
  String get vaultPinOnPattern => 'On: pattern on this device';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'Pattern';

  @override
  String get vaultPinEnter => 'Enter a PIN (at least 4 digits)';

  @override
  String get vaultPinRepeat => 'Enter the PIN again';

  @override
  String get vaultPatternDraw => 'Draw a pattern (at least 4 dots)';

  @override
  String get vaultPatternRepeat => 'Draw the pattern again';

  @override
  String get vaultPinMismatch => 'They do not match. Try again.';

  @override
  String get vaultPatternTooShort => 'Join at least 4 dots.';

  @override
  String get vaultPinSetupHint =>
      'Only for this locked folder on this device. After 5 wrong tries it is removed and the password is needed.';

  @override
  String get vaultPinEnabled => 'PIN unlock is on';

  @override
  String get vaultPinDisabled => 'PIN unlock is off';

  @override
  String vaultPinWrong(int n) {
    return 'Wrong. Tries left: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Too many wrong tries: unlock with the password and set the PIN again.';

  @override
  String get vaultUsePin => 'Use PIN';

  @override
  String get vaultUsePattern => 'Use pattern';

  @override
  String get vaultPinUnlockHint => 'Enter the PIN';

  @override
  String get vaultPatternUnlockHint => 'Draw the pattern';

  @override
  String get castToTv => 'Cast to TV';

  @override
  String get castChooseTv => 'Choose a TV';

  @override
  String get castSearching => 'Looking for TVs…';

  @override
  String get castNoneFound =>
      'No TV found yet. Check that the TV is on, that it is on the same Wi-Fi network as the phone, and that no VPN is running.';

  @override
  String get castUnavailable =>
      'Casting could not start. Check that Google Play services is installed and up to date.';

  @override
  String castShowingOn(String name) {
    return 'Showing on $name';
  }

  @override
  String get castStop => 'Stop casting';

  @override
  String get castPreparing => 'Preparing the video for the TV…';

  @override
  String get castUnsupported => 'This file cannot be shown on the TV';

  @override
  String get castFailed => 'Could not send it to the TV';

  @override
  String get castConnectFailed => 'Could not connect to the TV';

  @override
  String get castPlay => 'Play';

  @override
  String get castPause => 'Pause';

  @override
  String get castBack10 => 'Back 10 seconds';

  @override
  String get castForward10 => 'Forward 10 seconds';

  @override
  String inboxBackupFailed(String name) {
    return 'The backup $name failed';
  }

  @override
  String get themeColors => 'Colors';

  @override
  String get themeHint =>
      'The colors belong to your account: they are the same in every browser and in the app. The rest is adjusted to them so that everything stays readable. Viewing a photo stays dark.';

  @override
  String get loginPicMenu => 'Use on the sign-in page';

  @override
  String get loginPicConfirm =>
      'Everybody who opens the sign-in page will see this photo, also without an account.';

  @override
  String get loginPicSet => 'The picture is on the sign-in page';

  @override
  String get themeOwnAccent => 'Own accent color';

  @override
  String get themeOwnBgLight => 'Background in light mode';

  @override
  String get themeOwnBgDark => 'Background in dark mode';

  @override
  String get themeNameGreen => 'Green';

  @override
  String get themeNameOcean => 'Ocean';

  @override
  String get themeNameViolet => 'Violet';

  @override
  String get themeNameRose => 'Rose';

  @override
  String get themeNameTerracotta => 'Terracotta';

  @override
  String get themeNameGold => 'Gold';

  @override
  String get themeNameGraphite => 'Graphite';

  @override
  String get colorHue => 'Hue';

  @override
  String get colorSaturation => 'Saturation';

  @override
  String get colorLightness => 'Lightness';

  @override
  String get shareSaveIn => 'New photos are saved in';

  @override
  String get shareSaveHere => 'Save here';

  @override
  String get shareSaveHint =>
      'What is already on the server is not uploaded again.';

  @override
  String get shareNoAlbum => 'Only save, without an album';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items are on the server',
      one: '1 item is on the server',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items were already in the album',
      one: '1 item was already in the album',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items were not added',
      one: '1 item was not added',
    );
    return '$_temp0: already in the album, or its owner cannot see the folder they are saved in.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'This album belongs to $name. It shows only photos that $name can see, so save them in a folder you both have access to.';
  }

  @override
  String get sharePickFolder => 'Choose a folder';

  @override
  String get shareOpenAlbum => 'Open album';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Restoring the location of photos $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Photos on the server with their location restored: $count';
  }
}
