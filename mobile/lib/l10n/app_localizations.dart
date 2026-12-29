import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_bg.dart';
import 'app_localizations_de.dart';
import 'app_localizations_el.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ro.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_uk.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('bg'),
    Locale('de'),
    Locale('el'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('hi'),
    Locale('it'),
    Locale('ja'),
    Locale('nl'),
    Locale('pl'),
    Locale('pt'),
    Locale('ro'),
    Locale('ru'),
    Locale('tr'),
    Locale('uk'),
    Locale('zh'),
  ];

  /// This language's name in itself, as shown in the list of languages
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageName;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @info.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get info;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @folder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @dimensions.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get dimensions;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'administrator'**
  String get admin;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedCount(int count);

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Empty} =1{1 item} other{{count} items}}'**
  String itemsCount(int count);

  /// Number of subfolders, shown on a folder that has no items of its own.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} folder} other{{count} folders}}'**
  String foldersCount(int count);

  /// No description provided for @daysCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String daysCount(int count);

  /// No description provided for @navTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get navTimeline;

  /// No description provided for @navFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get navFolders;

  /// No description provided for @navBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get navBackup;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach the server. Check your connection and the server address.'**
  String get errNetwork;

  /// No description provided for @errGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errGeneric;

  /// No description provided for @errForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to do that.'**
  String get errForbidden;

  /// No description provided for @errNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found.'**
  String get errNotFound;

  /// No description provided for @errQuota.
  ///
  /// In en, this message translates to:
  /// **'Storage quota exceeded.'**
  String get errQuota;

  /// No description provided for @errUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file type is not supported.'**
  String get errUnsupported;

  /// No description provided for @errTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds} s.'**
  String errTooMany(int seconds);

  /// No description provided for @errIpBlocked.
  ///
  /// In en, this message translates to:
  /// **'This address is blocked by the administrator of the server.'**
  String get errIpBlocked;

  /// No description provided for @errIpNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This account cannot be used from this address. The allowed addresses are set in the web app.'**
  String get errIpNotAllowed;

  /// No description provided for @errCaptcha.
  ///
  /// In en, this message translates to:
  /// **'The sign-in check failed. Please try again.'**
  String get errCaptcha;

  /// No description provided for @errInvalidName.
  ///
  /// In en, this message translates to:
  /// **'Invalid name. Do not use \"/\" or a leading dot.'**
  String get errInvalidName;

  /// No description provided for @errInvalidUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid server address.'**
  String get errInvalidUrl;

  /// No description provided for @errNoToken.
  ///
  /// In en, this message translates to:
  /// **'The server did not return a session token.'**
  String get errNoToken;

  /// No description provided for @errGalleryPermission.
  ///
  /// In en, this message translates to:
  /// **'Access to the photo library was denied. Allow it in the system settings.'**
  String get errGalleryPermission;

  /// No description provided for @galleryLimitedTitle.
  ///
  /// In en, this message translates to:
  /// **'The app does not see all photos'**
  String get galleryLimitedTitle;

  /// No description provided for @galleryLimitedText.
  ///
  /// In en, this message translates to:
  /// **'Android gives it only the photos you selected, or none. To choose albums and back up everything, allow all photos: Permissions > Photos and videos > Allow all.'**
  String get galleryLimitedText;

  /// No description provided for @connectToServer.
  ///
  /// In en, this message translates to:
  /// **'Connect to your server'**
  String get connectToServer;

  /// No description provided for @connectHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the address of your PhotoRack server.'**
  String get connectHint;

  /// No description provided for @serverUrl.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get serverUrl;

  /// No description provided for @httpWarning.
  ///
  /// In en, this message translates to:
  /// **'This connection is not encrypted (http). Your password and photos can be intercepted. Use it only on a trusted local network.'**
  String get httpWarning;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @server2faNote.
  ///
  /// In en, this message translates to:
  /// **'This server requires two-factor authentication.'**
  String get server2faNote;

  /// No description provided for @twoFaTitle.
  ///
  /// In en, this message translates to:
  /// **'Two-factor authentication'**
  String get twoFaTitle;

  /// No description provided for @twoFaLoginHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from your authenticator app or a recovery code.'**
  String get twoFaLoginHint;

  /// No description provided for @twoFaCodeOrRecovery.
  ///
  /// In en, this message translates to:
  /// **'Code or recovery code'**
  String get twoFaCodeOrRecovery;

  /// No description provided for @twoFaCode.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get twoFaCode;

  /// No description provided for @twoFaRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up two-factor authentication'**
  String get twoFaRequiredTitle;

  /// No description provided for @twoFaRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'The server requires two-factor authentication. Set it up now to continue using PhotoRack.'**
  String get twoFaRequiredBody;

  /// No description provided for @twoFaSetupIntro.
  ///
  /// In en, this message translates to:
  /// **'Confirm your password to generate a secret for your authenticator app.'**
  String get twoFaSetupIntro;

  /// No description provided for @twoFaScanInstructions.
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code with an authenticator app, or enter the secret manually. Then type the 6-digit code.'**
  String get twoFaScanInstructions;

  /// No description provided for @twoFaSecretLabel.
  ///
  /// In en, this message translates to:
  /// **'Secret key'**
  String get twoFaSecretLabel;

  /// No description provided for @verifyAndEnable.
  ///
  /// In en, this message translates to:
  /// **'Verify and enable'**
  String get verifyAndEnable;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @recoveryCodesTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery codes'**
  String get recoveryCodesTitle;

  /// No description provided for @recoveryCodesHint.
  ///
  /// In en, this message translates to:
  /// **'Store these codes safely. Each can be used once if you lose access to your authenticator app. They will not be shown again.'**
  String get recoveryCodesHint;

  /// No description provided for @recoverySaved.
  ///
  /// In en, this message translates to:
  /// **'I have saved the codes'**
  String get recoverySaved;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Log out of this device?'**
  String get logoutConfirm;

  /// No description provided for @scope.
  ///
  /// In en, this message translates to:
  /// **'Scope'**
  String get scope;

  /// No description provided for @scopeAll.
  ///
  /// In en, this message translates to:
  /// **'All photos'**
  String get scopeAll;

  /// No description provided for @scopePersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get scopePersonal;

  /// No description provided for @scopeShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get scopeShared;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @timelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No photos yet'**
  String get timelineEmpty;

  /// No description provided for @timelineEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Upload photos or turn on backup to see them here.'**
  String get timelineEmptyHint;

  /// No description provided for @fastScroller.
  ///
  /// In en, this message translates to:
  /// **'Fast scroll'**
  String get fastScroller;

  /// No description provided for @yearsAgo.
  ///
  /// In en, this message translates to:
  /// **'{years, plural, =1{1 year ago} other{{years} years ago}}'**
  String yearsAgo(int years);

  /// No description provided for @rootFolder.
  ///
  /// In en, this message translates to:
  /// **'All folders'**
  String get rootFolder;

  /// No description provided for @newFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolder;

  /// No description provided for @folderName.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderName;

  /// No description provided for @noSubfolders.
  ///
  /// In en, this message translates to:
  /// **'No subfolders here'**
  String get noSubfolders;

  /// No description provided for @folderEmpty.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty'**
  String get folderEmpty;

  /// No description provided for @folderEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Upload photos with the button below.'**
  String get folderEmptyHint;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @sortDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get sortDate;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// No description provided for @sortSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get sortSize;

  /// No description provided for @ascending.
  ///
  /// In en, this message translates to:
  /// **'ascending'**
  String get ascending;

  /// No description provided for @descending.
  ///
  /// In en, this message translates to:
  /// **'descending'**
  String get descending;

  /// No description provided for @upload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get upload;

  /// No description provided for @uploadHere.
  ///
  /// In en, this message translates to:
  /// **'Upload here'**
  String get uploadHere;

  /// No description provided for @moveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to...'**
  String get moveTo;

  /// No description provided for @copyTo.
  ///
  /// In en, this message translates to:
  /// **'Copy to...'**
  String get copyTo;

  /// No description provided for @moveHere.
  ///
  /// In en, this message translates to:
  /// **'Move here'**
  String get moveHere;

  /// No description provided for @copyHere.
  ///
  /// In en, this message translates to:
  /// **'Copy here'**
  String get copyHere;

  /// No description provided for @shareWithUser.
  ///
  /// In en, this message translates to:
  /// **'Share with a user'**
  String get shareWithUser;

  /// No description provided for @searchUsers.
  ///
  /// In en, this message translates to:
  /// **'Search users'**
  String get searchUsers;

  /// No description provided for @alreadySharedWith.
  ///
  /// In en, this message translates to:
  /// **'Shared with'**
  String get alreadySharedWith;

  /// No description provided for @stopSharing.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get stopSharing;

  /// No description provided for @permRead.
  ///
  /// In en, this message translates to:
  /// **'Read only'**
  String get permRead;

  /// No description provided for @permWrite.
  ///
  /// In en, this message translates to:
  /// **'Can edit'**
  String get permWrite;

  /// No description provided for @sharedWith.
  ///
  /// In en, this message translates to:
  /// **'Shared with {name}'**
  String sharedWith(String name);

  /// No description provided for @createLink.
  ///
  /// In en, this message translates to:
  /// **'Create public link'**
  String get createLink;

  /// No description provided for @manageLinks.
  ///
  /// In en, this message translates to:
  /// **'Public links'**
  String get manageLinks;

  /// No description provided for @linkCreated.
  ///
  /// In en, this message translates to:
  /// **'Link created'**
  String get linkCreated;

  /// No description provided for @allowDownload.
  ///
  /// In en, this message translates to:
  /// **'Allow download'**
  String get allowDownload;

  /// No description provided for @linkExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get linkExpires;

  /// No description provided for @linkPasswordOptional.
  ///
  /// In en, this message translates to:
  /// **'Password (optional)'**
  String get linkPasswordOptional;

  /// No description provided for @passwordProtected.
  ///
  /// In en, this message translates to:
  /// **'Password protected'**
  String get passwordProtected;

  /// No description provided for @noLinks.
  ///
  /// In en, this message translates to:
  /// **'There are no public links for this folder.'**
  String get noLinks;

  /// No description provided for @downloadZip.
  ///
  /// In en, this message translates to:
  /// **'Download as ZIP'**
  String get downloadZip;

  /// No description provided for @preparingZip.
  ///
  /// In en, this message translates to:
  /// **'Preparing ZIP archive...'**
  String get preparingZip;

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading...'**
  String get downloading;

  /// No description provided for @confirmDeleteItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 item?} other{Delete {count} items?}}'**
  String confirmDeleteItems(int count);

  /// No description provided for @confirmDeleteOne.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String confirmDeleteOne(String name);

  /// No description provided for @deleteGoesToTrash.
  ///
  /// In en, this message translates to:
  /// **'Items are moved to the trash and can be restored.'**
  String get deleteGoesToTrash;

  /// No description provided for @movedToTrash.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item moved to trash} other{{count} items moved to trash}}'**
  String movedToTrash(int count);

  /// No description provided for @movedItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item moved} other{{count} items moved}}'**
  String movedItems(int count);

  /// No description provided for @copiedItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item copied} other{{count} items copied}}'**
  String copiedItems(int count);

  /// No description provided for @someFailed.
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String someFailed(int count);

  /// No description provided for @savedToDevice.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item saved to your gallery} other{{count} items saved to your gallery}}'**
  String savedToDevice(int count);

  /// No description provided for @saveToDevice.
  ///
  /// In en, this message translates to:
  /// **'Save to device'**
  String get saveToDevice;

  /// No description provided for @favorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get favorite;

  /// No description provided for @showInFolder.
  ///
  /// In en, this message translates to:
  /// **'Show in folder'**
  String get showInFolder;

  /// No description provided for @editDate.
  ///
  /// In en, this message translates to:
  /// **'Edit date'**
  String get editDate;

  /// No description provided for @videoFailed.
  ///
  /// In en, this message translates to:
  /// **'The video could not be prepared for playback.'**
  String get videoFailed;

  /// No description provided for @videoWatch1080.
  ///
  /// In en, this message translates to:
  /// **'Watch in 1080p'**
  String get videoWatch1080;

  /// No description provided for @videoProcessing.
  ///
  /// In en, this message translates to:
  /// **'Preparing video... {percent}%'**
  String videoProcessing(int percent);

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @saveOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Replace original'**
  String get saveOverwrite;

  /// No description provided for @saveOverwriteHint.
  ///
  /// In en, this message translates to:
  /// **'The original goes to the trash.'**
  String get saveOverwriteHint;

  /// No description provided for @saveCopy.
  ///
  /// In en, this message translates to:
  /// **'Save as copy'**
  String get saveCopy;

  /// No description provided for @saveCopyHint.
  ///
  /// In en, this message translates to:
  /// **'Creates a new file next to the original.'**
  String get saveCopyHint;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get saving;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardChanges;

  /// No description provided for @rotateLeft.
  ///
  /// In en, this message translates to:
  /// **'Rotate left'**
  String get rotateLeft;

  /// No description provided for @rotateRight.
  ///
  /// In en, this message translates to:
  /// **'Rotate right'**
  String get rotateRight;

  /// No description provided for @flipHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Flip horizontally'**
  String get flipHorizontal;

  /// No description provided for @flipVertical.
  ///
  /// In en, this message translates to:
  /// **'Flip vertically'**
  String get flipVertical;

  /// No description provided for @toolRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get toolRotate;

  /// No description provided for @toolCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get toolCrop;

  /// No description provided for @toolAdjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get toolAdjust;

  /// No description provided for @cropFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get cropFree;

  /// No description provided for @brightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get brightness;

  /// No description provided for @contrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get contrast;

  /// No description provided for @saturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get saturation;

  /// No description provided for @mute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// No description provided for @trimLength.
  ///
  /// In en, this message translates to:
  /// **'Length {duration}'**
  String trimLength(String duration);

  /// No description provided for @pickMedia.
  ///
  /// In en, this message translates to:
  /// **'Choose photos and videos'**
  String get pickMedia;

  /// No description provided for @allPhotos.
  ///
  /// In en, this message translates to:
  /// **'All photos'**
  String get allPhotos;

  /// No description provided for @noDeviceMedia.
  ///
  /// In en, this message translates to:
  /// **'No photos or videos on this device'**
  String get noDeviceMedia;

  /// No description provided for @uploadCount.
  ///
  /// In en, this message translates to:
  /// **'Upload ({count})'**
  String uploadCount(int count);

  /// No description provided for @uploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading'**
  String get uploading;

  /// No description provided for @uploadFinished.
  ///
  /// In en, this message translates to:
  /// **'Upload finished'**
  String get uploadFinished;

  /// No description provided for @uploadingFile.
  ///
  /// In en, this message translates to:
  /// **'File {index} of {total}'**
  String uploadingFile(int index, int total);

  /// No description provided for @uploadErrors.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 error} other{{count} errors}}'**
  String uploadErrors(int count);

  /// No description provided for @backupEnable.
  ///
  /// In en, this message translates to:
  /// **'Back up this device'**
  String get backupEnable;

  /// No description provided for @backupNoAlbums.
  ///
  /// In en, this message translates to:
  /// **'Choose albums to back up'**
  String get backupNoAlbums;

  /// No description provided for @backupAlbumsSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No albums selected} =1{1 album selected} other{{count} albums selected}}'**
  String backupAlbumsSelected(int count);

  /// No description provided for @chooseAlbums.
  ///
  /// In en, this message translates to:
  /// **'Albums to back up'**
  String get chooseAlbums;

  /// No description provided for @chooseAlbumsHint.
  ///
  /// In en, this message translates to:
  /// **'Photos and videos in selected albums are uploaded to your server.'**
  String get chooseAlbumsHint;

  /// No description provided for @backupTotal.
  ///
  /// In en, this message translates to:
  /// **'On device'**
  String get backupTotal;

  /// No description provided for @backupDone.
  ///
  /// In en, this message translates to:
  /// **'Backed up'**
  String get backupDone;

  /// No description provided for @backupRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get backupRemaining;

  /// No description provided for @backupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupNow;

  /// No description provided for @backupIdle.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get backupIdle;

  /// No description provided for @backupCancelled.
  ///
  /// In en, this message translates to:
  /// **'Backup cancelled'**
  String get backupCancelled;

  /// No description provided for @backupFinished.
  ///
  /// In en, this message translates to:
  /// **'Everything is backed up'**
  String get backupFinished;

  /// No description provided for @backupFinishedErrors.
  ///
  /// In en, this message translates to:
  /// **'Finished with {count, plural, =1{1 error} other{{count} errors}}'**
  String backupFinishedErrors(int count);

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup stopped: {reason}'**
  String backupFailed(String reason);

  /// No description provided for @backupAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'A backup is already running.'**
  String get backupAlreadyRunning;

  /// No description provided for @backupPhaseScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning the device...'**
  String get backupPhaseScanning;

  /// No description provided for @backupPhaseHashing.
  ///
  /// In en, this message translates to:
  /// **'Preparing files {done} / {total}'**
  String backupPhaseHashing(int done, int total);

  /// No description provided for @backupPhaseChecking.
  ///
  /// In en, this message translates to:
  /// **'Comparing with the server...'**
  String get backupPhaseChecking;

  /// No description provided for @backupPhaseUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading {done} / {total}'**
  String backupPhaseUploading(int done, int total);

  /// No description provided for @backupErrors.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file failed} other{{count} files failed}}'**
  String backupErrors(int count);

  /// No description provided for @backupSettings.
  ///
  /// In en, this message translates to:
  /// **'Backup settings'**
  String get backupSettings;

  /// No description provided for @backupWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi only'**
  String get backupWifiOnly;

  /// No description provided for @backupChargingOnly.
  ///
  /// In en, this message translates to:
  /// **'Only while charging'**
  String get backupChargingOnly;

  /// No description provided for @backupIncludeVideos.
  ///
  /// In en, this message translates to:
  /// **'Include videos'**
  String get backupIncludeVideos;

  /// No description provided for @backupBackground.
  ///
  /// In en, this message translates to:
  /// **'Background backup'**
  String get backupBackground;

  /// No description provided for @backupBackgroundHint.
  ///
  /// In en, this message translates to:
  /// **'Runs periodically even when the app is closed. The system decides the exact timing.'**
  String get backupBackgroundHint;

  /// No description provided for @backupBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Android may stop the backup'**
  String get backupBatteryTitle;

  /// No description provided for @backupBatteryText.
  ///
  /// In en, this message translates to:
  /// **'Allow PhotoRack to use the battery without restrictions, so that the backup keeps running with the screen off and in the background.'**
  String get backupBatteryText;

  /// No description provided for @backupBatterySamsung.
  ///
  /// In en, this message translates to:
  /// **'Samsung: also open Settings → Battery → Background usage limits and make sure PhotoRack is not in Sleeping apps or Deep sleeping apps.'**
  String get backupBatterySamsung;

  /// No description provided for @backupBatteryAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get backupBatteryAllow;

  /// No description provided for @backupBatterySettings.
  ///
  /// In en, this message translates to:
  /// **'App settings'**
  String get backupBatterySettings;

  /// No description provided for @deviceName.
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get deviceName;

  /// No description provided for @backupTarget.
  ///
  /// In en, this message translates to:
  /// **'Server folder'**
  String get backupTarget;

  /// No description provided for @backupFolderName.
  ///
  /// In en, this message translates to:
  /// **'Backup folder name'**
  String get backupFolderName;

  /// No description provided for @constraintsNotMet.
  ///
  /// In en, this message translates to:
  /// **'Backup conditions are not met'**
  String get constraintsNotMet;

  /// No description provided for @notOnWifi.
  ///
  /// In en, this message translates to:
  /// **'You are not connected to Wi-Fi.'**
  String get notOnWifi;

  /// No description provided for @notCharging.
  ///
  /// In en, this message translates to:
  /// **'The device is not charging.'**
  String get notCharging;

  /// No description provided for @runAnyway.
  ///
  /// In en, this message translates to:
  /// **'Run anyway'**
  String get runAnyway;

  /// No description provided for @backupNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'PhotoRack backup'**
  String get backupNotifTitle;

  /// No description provided for @backupNotifChannel.
  ///
  /// In en, this message translates to:
  /// **'Backup progress'**
  String get backupNotifChannel;

  /// No description provided for @backupNotifUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploaded {done} of {total}'**
  String backupNotifUploading(int done, int total);

  /// No description provided for @backupNotifDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file backed up} other{{count} files backed up}}'**
  String backupNotifDone(int count);

  /// No description provided for @backupNotifDoneErrors.
  ///
  /// In en, this message translates to:
  /// **'{count} backed up, {errors} failed'**
  String backupNotifDoneErrors(int count, int errors);

  /// No description provided for @backupNotifFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup stopped. It will retry later.'**
  String get backupNotifFailed;

  /// No description provided for @backupNotifFailedReason.
  ///
  /// In en, this message translates to:
  /// **'Backup stopped: {reason}. It will try again later.'**
  String backupNotifFailedReason(String reason);

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @favoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get favoritesEmpty;

  /// No description provided for @favoritesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a photo or a folder to add it here.'**
  String get favoritesEmptyHint;

  /// No description provided for @searchFieldHint.
  ///
  /// In en, this message translates to:
  /// **'File name, folder or camera'**
  String get searchFieldHint;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or pick a filter'**
  String get searchHint;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get searchNoResults;

  /// No description provided for @typeImages.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get typeImages;

  /// No description provided for @typeVideos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get typeVideos;

  /// No description provided for @typeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get typeAll;

  /// No description provided for @mediaTypeFilter.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get mediaTypeFilter;

  /// No description provided for @includeSubfolders.
  ///
  /// In en, this message translates to:
  /// **'Include subfolders'**
  String get includeSubfolders;

  /// No description provided for @dateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get dateRange;

  /// No description provided for @memories.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get memories;

  /// No description provided for @memoriesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No memories today'**
  String get memoriesEmpty;

  /// No description provided for @memoriesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Photos taken on this day in previous years appear here.'**
  String get memoriesEmptyHint;

  /// No description provided for @sharedWithMe.
  ///
  /// In en, this message translates to:
  /// **'Shared with me'**
  String get sharedWithMe;

  /// No description provided for @sharedByMe.
  ///
  /// In en, this message translates to:
  /// **'Shared by me'**
  String get sharedByMe;

  /// No description provided for @sharedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is shared yet'**
  String get sharedEmpty;

  /// No description provided for @sharedEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Folders other people share with you appear here.'**
  String get sharedEmptyHint;

  /// No description provided for @trash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trash;

  /// No description provided for @trashEmpty.
  ///
  /// In en, this message translates to:
  /// **'The trash is empty'**
  String get trashEmpty;

  /// No description provided for @trashEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Deleted items stay here until they are purged.'**
  String get trashEmptyHint;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoredItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item restored} other{{count} items restored}}'**
  String restoredItems(int count);

  /// No description provided for @deleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get deleteForever;

  /// No description provided for @emptyTrash.
  ///
  /// In en, this message translates to:
  /// **'Empty trash'**
  String get emptyTrash;

  /// No description provided for @emptyTrashConfirm.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete everything in the trash?'**
  String get emptyTrashConfirm;

  /// No description provided for @purgeConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Permanently delete 1 item?} other{Permanently delete {count} items?}}'**
  String purgeConfirm(int count);

  /// No description provided for @cannotUndo.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get cannotUndo;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settingsServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsServer;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get settingsLibrary;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsStorage;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @repeatPassword.
  ///
  /// In en, this message translates to:
  /// **'Repeat new password'**
  String get repeatPassword;

  /// No description provided for @passwordMin.
  ///
  /// In en, this message translates to:
  /// **'At least 10 characters'**
  String get passwordMin;

  /// No description provided for @passwordsDiffer.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDiffer;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Other sessions were signed out.'**
  String get passwordChanged;

  /// No description provided for @twoFaOn.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get twoFaOn;

  /// No description provided for @twoFaOff.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get twoFaOff;

  /// No description provided for @twoFaEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable two-factor authentication'**
  String get twoFaEnable;

  /// No description provided for @twoFaDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable two-factor authentication'**
  String get twoFaDisable;

  /// No description provided for @twoFaDisabled.
  ///
  /// In en, this message translates to:
  /// **'Two-factor authentication disabled'**
  String get twoFaDisabled;

  /// No description provided for @regenerateRecovery.
  ///
  /// In en, this message translates to:
  /// **'Generate new recovery codes'**
  String get regenerateRecovery;

  /// No description provided for @sessions.
  ///
  /// In en, this message translates to:
  /// **'Active sessions'**
  String get sessions;

  /// No description provided for @thisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get thisDevice;

  /// No description provided for @lastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last active'**
  String get lastSeen;

  /// No description provided for @revoke.
  ///
  /// In en, this message translates to:
  /// **'Sign out this session'**
  String get revoke;

  /// No description provided for @visibilityFilter.
  ///
  /// In en, this message translates to:
  /// **'Visible file types'**
  String get visibilityFilter;

  /// No description provided for @visibilityHint.
  ///
  /// In en, this message translates to:
  /// **'Hidden files stay on the server and are never deleted. They are just not listed.'**
  String get visibilityHint;

  /// No description provided for @visibilityCustom.
  ///
  /// In en, this message translates to:
  /// **'{count} extensions visible'**
  String visibilityCustom(int count);

  /// No description provided for @presetAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get presetAll;

  /// No description provided for @presetOnlyJpeg.
  ///
  /// In en, this message translates to:
  /// **'Only JPEG'**
  String get presetOnlyJpeg;

  /// No description provided for @presetNoRaw.
  ///
  /// In en, this message translates to:
  /// **'No RAW'**
  String get presetNoRaw;

  /// No description provided for @catImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get catImages;

  /// No description provided for @catRaw.
  ///
  /// In en, this message translates to:
  /// **'RAW photos'**
  String get catRaw;

  /// No description provided for @catVideos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get catVideos;

  /// No description provided for @extCount.
  ///
  /// In en, this message translates to:
  /// **'{visible} of {total}'**
  String extCount(int visible, int total);

  /// No description provided for @rawPairs.
  ///
  /// In en, this message translates to:
  /// **'Photos with a RAW file'**
  String get rawPairs;

  /// No description provided for @rawPairsHint.
  ///
  /// In en, this message translates to:
  /// **'When a RAW file and a JPEG, HEIC, PNG or other image have the same name in the same folder, show:'**
  String get rawPairsHint;

  /// No description provided for @rawPairsJpeg.
  ///
  /// In en, this message translates to:
  /// **'The image (JPEG, HEIC, ...), with the RAW as a download'**
  String get rawPairsJpeg;

  /// No description provided for @rawPairsRaw.
  ///
  /// In en, this message translates to:
  /// **'The RAW file'**
  String get rawPairsRaw;

  /// No description provided for @rawPairsBoth.
  ///
  /// In en, this message translates to:
  /// **'Both files'**
  String get rawPairsBoth;

  /// No description provided for @defaultView.
  ///
  /// In en, this message translates to:
  /// **'Start screen'**
  String get defaultView;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @clearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear image cache'**
  String get clearCache;

  /// No description provided for @cacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared'**
  String get cacheCleared;

  /// No description provided for @resetBackupState.
  ///
  /// In en, this message translates to:
  /// **'Reset backup state'**
  String get resetBackupState;

  /// No description provided for @resetBackupStateHint.
  ///
  /// In en, this message translates to:
  /// **'Forget which files were backed up. Files already on the server are detected again, nothing is uploaded twice.'**
  String get resetBackupStateHint;

  /// No description provided for @errBadRequest.
  ///
  /// In en, this message translates to:
  /// **'Invalid request.'**
  String get errBadRequest;

  /// No description provided for @errUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your session expired or the credentials are wrong.'**
  String get errUnauthorized;

  /// No description provided for @errMfaRequired.
  ///
  /// In en, this message translates to:
  /// **'A two-factor code is required.'**
  String get errMfaRequired;

  /// No description provided for @errMfaEnrollment.
  ///
  /// In en, this message translates to:
  /// **'Set up two-factor authentication first.'**
  String get errMfaEnrollment;

  /// No description provided for @errConflict.
  ///
  /// In en, this message translates to:
  /// **'Conflict: an item with the same name or state already exists.'**
  String get errConflict;

  /// No description provided for @errTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The file is too large.'**
  String get errTooLarge;

  /// No description provided for @errInternal.
  ///
  /// In en, this message translates to:
  /// **'Server error. Try again later.'**
  String get errInternal;

  /// No description provided for @errFacesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Face recognition is not enabled on the server.'**
  String get errFacesDisabled;

  /// No description provided for @rightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get rightsTitle;

  /// No description provided for @rightRead.
  ///
  /// In en, this message translates to:
  /// **'View and download'**
  String get rightRead;

  /// No description provided for @rightCreate.
  ///
  /// In en, this message translates to:
  /// **'Add files'**
  String get rightCreate;

  /// No description provided for @rightEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get rightEdit;

  /// No description provided for @rightMove.
  ///
  /// In en, this message translates to:
  /// **'Move and rename'**
  String get rightMove;

  /// No description provided for @rightDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get rightDelete;

  /// No description provided for @rightShare.
  ///
  /// In en, this message translates to:
  /// **'Share with link'**
  String get rightShare;

  /// No description provided for @presetViewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get presetViewer;

  /// No description provided for @presetContributor.
  ///
  /// In en, this message translates to:
  /// **'Contributor'**
  String get presetContributor;

  /// No description provided for @presetEditor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get presetEditor;

  /// No description provided for @presetManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get presetManager;

  /// No description provided for @presetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get presetCustom;

  /// No description provided for @traverseOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'No access to this folder'**
  String get traverseOnlyTitle;

  /// No description provided for @traverseOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'You can only continue into the subfolders you have access to.'**
  String get traverseOnlyHint;

  /// No description provided for @noRightsHere.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to do this here.'**
  String get noRightsHere;

  /// No description provided for @shareFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Share folder'**
  String get shareFolderTitle;

  /// No description provided for @shareWithUserTab.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get shareWithUserTab;

  /// No description provided for @shareWithGroupTab.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get shareWithGroupTab;

  /// No description provided for @searchGroups.
  ///
  /// In en, this message translates to:
  /// **'Search groups'**
  String get searchGroups;

  /// No description provided for @noGroups.
  ///
  /// In en, this message translates to:
  /// **'No groups found'**
  String get noGroups;

  /// No description provided for @viaGroup.
  ///
  /// In en, this message translates to:
  /// **'via group {name}'**
  String viaGroup(String name);

  /// No description provided for @shareRightsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Permissions updated'**
  String get shareRightsUpdated;

  /// No description provided for @groupLabel.
  ///
  /// In en, this message translates to:
  /// **'Group: {name}'**
  String groupLabel(String name);

  /// No description provided for @sharedByOwner.
  ///
  /// In en, this message translates to:
  /// **'from {owner}'**
  String sharedByOwner(String owner);

  /// No description provided for @albums.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get albums;

  /// No description provided for @albumsMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get albumsMine;

  /// No description provided for @albumsShared.
  ///
  /// In en, this message translates to:
  /// **'Shared with me'**
  String get albumsShared;

  /// No description provided for @albumsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No albums yet'**
  String get albumsEmpty;

  /// No description provided for @albumsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Create an album and add photos from any folder.'**
  String get albumsEmptyHint;

  /// No description provided for @newAlbum.
  ///
  /// In en, this message translates to:
  /// **'New album'**
  String get newAlbum;

  /// No description provided for @albumName.
  ///
  /// In en, this message translates to:
  /// **'Album name'**
  String get albumName;

  /// No description provided for @albumCreated.
  ///
  /// In en, this message translates to:
  /// **'Album created'**
  String get albumCreated;

  /// No description provided for @albumEmpty.
  ///
  /// In en, this message translates to:
  /// **'This album is empty'**
  String get albumEmpty;

  /// No description provided for @albumEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add photos from the timeline or folders.'**
  String get albumEmptyHint;

  /// No description provided for @addToAlbum.
  ///
  /// In en, this message translates to:
  /// **'Add to album'**
  String get addToAlbum;

  /// No description provided for @chooseAlbum.
  ///
  /// In en, this message translates to:
  /// **'Choose an album'**
  String get chooseAlbum;

  /// No description provided for @addedToAlbum.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item added to the album} other{{count} items added to the album}}'**
  String addedToAlbum(int count);

  /// No description provided for @removeFromAlbum.
  ///
  /// In en, this message translates to:
  /// **'Remove from album'**
  String get removeFromAlbum;

  /// No description provided for @removedFromAlbum.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item removed from the album} other{{count} items removed from the album}}'**
  String removedFromAlbum(int count);

  /// No description provided for @removeFromAlbumConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove from the album? The files stay untouched.'**
  String get removeFromAlbumConfirm;

  /// No description provided for @renameAlbum.
  ///
  /// In en, this message translates to:
  /// **'Rename album'**
  String get renameAlbum;

  /// No description provided for @deleteAlbum.
  ///
  /// In en, this message translates to:
  /// **'Delete album'**
  String get deleteAlbum;

  /// No description provided for @deleteAlbumConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete album \"{name}\"? The files stay untouched.'**
  String deleteAlbumConfirm(String name);

  /// No description provided for @shareAlbum.
  ///
  /// In en, this message translates to:
  /// **'Share album'**
  String get shareAlbum;

  /// No description provided for @albumPublicLink.
  ///
  /// In en, this message translates to:
  /// **'Public album link'**
  String get albumPublicLink;

  /// No description provided for @albumOwnerLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner: {name}'**
  String albumOwnerLabel(String name);

  /// No description provided for @albumPermView.
  ///
  /// In en, this message translates to:
  /// **'View only'**
  String get albumPermView;

  /// No description provided for @albumPermWrite.
  ///
  /// In en, this message translates to:
  /// **'Can add and remove'**
  String get albumPermWrite;

  /// No description provided for @inAlbums.
  ///
  /// In en, this message translates to:
  /// **'In albums'**
  String get inAlbums;

  /// No description provided for @albumDownload.
  ///
  /// In en, this message translates to:
  /// **'Download album as ZIP'**
  String get albumDownload;

  /// No description provided for @setAsCover.
  ///
  /// In en, this message translates to:
  /// **'Set as cover'**
  String get setAsCover;

  /// No description provided for @coverSet.
  ///
  /// In en, this message translates to:
  /// **'Cover updated'**
  String get coverSet;

  /// No description provided for @people.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get people;

  /// No description provided for @peopleEmpty.
  ///
  /// In en, this message translates to:
  /// **'No people recognised yet'**
  String get peopleEmpty;

  /// No description provided for @peopleEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Faces are grouped automatically once photos have been processed.'**
  String get peopleEmptyHint;

  /// No description provided for @personUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Unnamed'**
  String get personUnnamed;

  /// No description provided for @personSimilarTitle.
  ///
  /// In en, this message translates to:
  /// **'Maybe the same person'**
  String get personSimilarTitle;

  /// No description provided for @personSimilarMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get personSimilarMerge;

  /// No description provided for @personSimilarNot.
  ///
  /// In en, this message translates to:
  /// **'Not them'**
  String get personSimilarNot;

  /// No description provided for @peopleShowUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Show unnamed'**
  String get peopleShowUnnamed;

  /// No description provided for @peopleNoNamed.
  ///
  /// In en, this message translates to:
  /// **'No named people yet'**
  String get peopleNoNamed;

  /// No description provided for @peopleNoNamedHint.
  ///
  /// In en, this message translates to:
  /// **'Name people to see them here first. The others are found too: show them with Show unnamed.'**
  String get peopleNoNamedHint;

  /// No description provided for @personSortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get personSortNewest;

  /// No description provided for @personSortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get personSortOldest;

  /// No description provided for @personSortAlbum.
  ///
  /// In en, this message translates to:
  /// **'By album'**
  String get personSortAlbum;

  /// No description provided for @personSortFolder.
  ///
  /// In en, this message translates to:
  /// **'By folder'**
  String get personSortFolder;

  /// No description provided for @personNoAlbum.
  ///
  /// In en, this message translates to:
  /// **'Not in an album'**
  String get personNoAlbum;

  /// No description provided for @personNoFolder.
  ///
  /// In en, this message translates to:
  /// **'Shared through albums only'**
  String get personNoFolder;

  /// No description provided for @personGroupOrder.
  ///
  /// In en, this message translates to:
  /// **'Order of the groups'**
  String get personGroupOrder;

  /// No description provided for @personGroupName.
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get personGroupName;

  /// No description provided for @personGroupCount.
  ///
  /// In en, this message translates to:
  /// **'Most photos first'**
  String get personGroupCount;

  /// No description provided for @renamePerson.
  ///
  /// In en, this message translates to:
  /// **'Set name'**
  String get renamePerson;

  /// No description provided for @personName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get personName;

  /// No description provided for @mergePerson.
  ///
  /// In en, this message translates to:
  /// **'Merge with...'**
  String get mergePerson;

  /// No description provided for @mergeChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a person to merge in'**
  String get mergeChoose;

  /// Hint above the people grid: tap opens a person, long press shows rename/merge/hide.
  ///
  /// In en, this message translates to:
  /// **'Tap a person to see their photos. Press and hold to name, merge or hide.'**
  String get peopleActionsHint;

  /// No description provided for @mergeDone.
  ///
  /// In en, this message translates to:
  /// **'People merged'**
  String get mergeDone;

  /// No description provided for @mergeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Merge \"{source}\" into \"{target}\"?'**
  String mergeConfirm(String source, String target);

  /// No description provided for @hidePerson.
  ///
  /// In en, this message translates to:
  /// **'Hide this person'**
  String get hidePerson;

  /// No description provided for @unhidePerson.
  ///
  /// In en, this message translates to:
  /// **'Show this person'**
  String get unhidePerson;

  /// No description provided for @showHiddenPeople.
  ///
  /// In en, this message translates to:
  /// **'Show hidden'**
  String get showHiddenPeople;

  /// No description provided for @facesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 face} other{{count} faces}}'**
  String facesCount(int count);

  /// No description provided for @facesInPhoto.
  ///
  /// In en, this message translates to:
  /// **'Faces in this photo'**
  String get facesInPhoto;

  /// No description provided for @assignFace.
  ///
  /// In en, this message translates to:
  /// **'Change person'**
  String get assignFace;

  /// No description provided for @assignFaceNew.
  ///
  /// In en, this message translates to:
  /// **'New person...'**
  String get assignFaceNew;

  /// No description provided for @unassignFace.
  ///
  /// In en, this message translates to:
  /// **'Remove from person'**
  String get unassignFace;

  /// No description provided for @faceUpdated.
  ///
  /// In en, this message translates to:
  /// **'Face updated'**
  String get faceUpdated;

  /// No description provided for @noFaces.
  ///
  /// In en, this message translates to:
  /// **'No faces detected'**
  String get noFaces;

  /// No description provided for @choosePerson.
  ///
  /// In en, this message translates to:
  /// **'Choose a person'**
  String get choosePerson;

  /// No description provided for @places.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get places;

  /// No description provided for @map.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get map;

  /// No description provided for @mapEmpty.
  ///
  /// In en, this message translates to:
  /// **'No photos with GPS coordinates'**
  String get mapEmpty;

  /// No description provided for @placesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No places yet'**
  String get placesEmpty;

  /// No description provided for @placesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Places are derived from the GPS coordinates of your photos.'**
  String get placesEmptyHint;

  /// No description provided for @geonamesAttribution.
  ///
  /// In en, this message translates to:
  /// **'Place names: GeoNames (CC BY 4.0)'**
  String get geonamesAttribution;

  /// No description provided for @osmAttribution.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap contributors'**
  String get osmAttribution;

  /// No description provided for @openPlaces.
  ///
  /// In en, this message translates to:
  /// **'Browse by place'**
  String get openPlaces;

  /// No description provided for @mapPhotosHere.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String mapPhotosHere(int count);

  /// No description provided for @placeCities.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 city} other{{count} cities}}'**
  String placeCities(int count);

  /// No description provided for @placeLabel.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get placeLabel;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOut;

  /// No description provided for @zoomFit.
  ///
  /// In en, this message translates to:
  /// **'Fit to screen'**
  String get zoomFit;

  /// No description provided for @slideshowPlay.
  ///
  /// In en, this message translates to:
  /// **'Start slideshow'**
  String get slideshowPlay;

  /// No description provided for @slideshowPause.
  ///
  /// In en, this message translates to:
  /// **'Pause slideshow'**
  String get slideshowPause;

  /// No description provided for @slideshowInterval.
  ///
  /// In en, this message translates to:
  /// **'Slideshow interval'**
  String get slideshowInterval;

  /// No description provided for @secondsN.
  ///
  /// In en, this message translates to:
  /// **'{n} s'**
  String secondsN(int n);

  /// No description provided for @filmstrip.
  ///
  /// In en, this message translates to:
  /// **'Filmstrip'**
  String get filmstrip;

  /// No description provided for @rotated.
  ///
  /// In en, this message translates to:
  /// **'Photo rotated'**
  String get rotated;

  /// No description provided for @viewerCounter.
  ///
  /// In en, this message translates to:
  /// **'{index} / {total}'**
  String viewerCounter(int index, int total);

  /// No description provided for @closeInfo.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeInfo;

  /// No description provided for @copiedTo.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copiedTo;

  /// No description provided for @downloadOriginal.
  ///
  /// In en, this message translates to:
  /// **'Download original'**
  String get downloadOriginal;

  /// No description provided for @renamedOk.
  ///
  /// In en, this message translates to:
  /// **'Renamed'**
  String get renamedOk;

  /// No description provided for @dateChanged.
  ///
  /// In en, this message translates to:
  /// **'Date changed'**
  String get dateChanged;

  /// No description provided for @viewerHelp.
  ///
  /// In en, this message translates to:
  /// **'Arrows: navigate. Space: slideshow or pause. Esc: close.'**
  String get viewerHelp;

  /// No description provided for @zoomYears.
  ///
  /// In en, this message translates to:
  /// **'Years'**
  String get zoomYears;

  /// No description provided for @zoomMonths.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get zoomMonths;

  /// No description provided for @zoomDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get zoomDays;

  /// No description provided for @timelineZoom.
  ///
  /// In en, this message translates to:
  /// **'Timeline zoom'**
  String get timelineZoom;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'A new version is available'**
  String get updateAvailable;

  /// No description provided for @updateBody.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is ready to install (installed: {current}).'**
  String updateBody(String version, String current);

  /// No description provided for @updateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download and install'**
  String get updateDownload;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @checkUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkUpdates;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'You are on the latest version'**
  String get upToDate;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading update...'**
  String get updateDownloading;

  /// No description provided for @updateVerifyFailed.
  ///
  /// In en, this message translates to:
  /// **'Checksum mismatch. The update was rejected.'**
  String get updateVerifyFailed;

  /// No description provided for @updateInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'The installer could not be started: {reason}'**
  String updateInstallFailed(String reason);

  /// No description provided for @updateIosLink.
  ///
  /// In en, this message translates to:
  /// **'Open the iOS link'**
  String get updateIosLink;

  /// No description provided for @updateUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The server has no published app.'**
  String get updateUnavailable;

  /// No description provided for @appVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get appVersionLabel;

  /// No description provided for @updatePermission.
  ///
  /// In en, this message translates to:
  /// **'Allow installs from this source and try again.'**
  String get updatePermission;

  /// No description provided for @moreCount.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String moreCount(int count);

  /// No description provided for @selectionNoRights.
  ///
  /// In en, this message translates to:
  /// **'Some items do not allow this action.'**
  String get selectionNoRights;

  /// No description provided for @reorderKeyboardHint.
  ///
  /// In en, this message translates to:
  /// **'Use the arrow keys to navigate.'**
  String get reorderKeyboardHint;

  /// No description provided for @scopeLibrary.
  ///
  /// In en, this message translates to:
  /// **'Whole library'**
  String get scopeLibrary;

  /// No description provided for @allUsers.
  ///
  /// In en, this message translates to:
  /// **'All users'**
  String get allUsers;

  /// No description provided for @allUsersHint.
  ///
  /// In en, this message translates to:
  /// **'Personal spaces of everyone'**
  String get allUsersHint;

  /// No description provided for @privateSpaceBanner.
  ///
  /// In en, this message translates to:
  /// **'You are viewing another user\'s personal space. This access is recorded in the audit log.'**
  String get privateSpaceBanner;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// No description provided for @fullAccessInactiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Full access is inactive'**
  String get fullAccessInactiveTitle;

  /// No description provided for @fullAccessInactiveHint.
  ///
  /// In en, this message translates to:
  /// **'Your account has full access, but it only works while two-factor authentication (2FA) is enabled. Turn on 2FA to activate it.'**
  String get fullAccessInactiveHint;

  /// No description provided for @fullAccessYouHave.
  ///
  /// In en, this message translates to:
  /// **'You have full access'**
  String get fullAccessYouHave;

  /// No description provided for @fullAccessYouHaveHint.
  ///
  /// In en, this message translates to:
  /// **'You can see and change the personal spaces of all users. Entering them is recorded in the audit log.'**
  String get fullAccessYouHaveHint;

  /// No description provided for @privacyWhoCanSee.
  ///
  /// In en, this message translates to:
  /// **'Who can see every personal space'**
  String get privacyWhoCanSee;

  /// No description provided for @privacyWhoCanSeeHint.
  ///
  /// In en, this message translates to:
  /// **'These accounts have full access to the library, including the personal spaces of all users.'**
  String get privacyWhoCanSeeHint;

  /// No description provided for @privacyNobody.
  ///
  /// In en, this message translates to:
  /// **'No such accounts'**
  String get privacyNobody;

  /// No description provided for @privacyActive.
  ///
  /// In en, this message translates to:
  /// **'active'**
  String get privacyActive;

  /// No description provided for @privacyDormant.
  ///
  /// In en, this message translates to:
  /// **'inactive (no 2FA)'**
  String get privacyDormant;

  /// No description provided for @backupVaultBlocked.
  ///
  /// In en, this message translates to:
  /// **'Backup is paused: the backup folder is inside a locked folder (vault). Choose another backup folder.'**
  String get backupVaultBlocked;

  /// No description provided for @biometricDisabled.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint/face unlock turned off'**
  String get biometricDisabled;

  /// No description provided for @biometricEnableBody.
  ///
  /// In en, this message translates to:
  /// **'Unlock this folder with your fingerprint or face on this device instead of typing the password. The key is kept in the secure hardware of this device and is released only after biometric authentication.'**
  String get biometricEnableBody;

  /// No description provided for @biometricEnableFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not enable biometric unlock'**
  String get biometricEnableFailed;

  /// No description provided for @biometricEnableTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable fingerprint/face unlock on this device?'**
  String get biometricEnableTitle;

  /// No description provided for @biometricEnabled.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint/face unlock enabled'**
  String get biometricEnabled;

  /// No description provided for @biometricEnabledOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Enabled on this device'**
  String get biometricEnabledOnDevice;

  /// No description provided for @biometricFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock failed. Use the password.'**
  String get biometricFailed;

  /// No description provided for @biometricInvalidated.
  ///
  /// In en, this message translates to:
  /// **'Your biometric data changed, so the stored key was invalidated. Unlock with the password; you can enable biometric unlock again afterwards.'**
  String get biometricInvalidated;

  /// No description provided for @biometricLockedOut.
  ///
  /// In en, this message translates to:
  /// **'Too many failed attempts. Use the password.'**
  String get biometricLockedOut;

  /// No description provided for @biometricOffHint.
  ///
  /// In en, this message translates to:
  /// **'Unlock with fingerprint or face on this device'**
  String get biometricOffHint;

  /// No description provided for @biometricPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock {name}'**
  String biometricPromptTitle(String name);

  /// No description provided for @biometricRevoked.
  ///
  /// In en, this message translates to:
  /// **'This device was removed from the folder on the server. Unlock with the password.'**
  String get biometricRevoked;

  /// No description provided for @biometricUnlock.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint / face unlock'**
  String get biometricUnlock;

  /// No description provided for @compactLayout.
  ///
  /// In en, this message translates to:
  /// **'Compact layout'**
  String get compactLayout;

  /// No description provided for @compactLayoutHint.
  ///
  /// In en, this message translates to:
  /// **'Smaller gaps and denser lists and app bars'**
  String get compactLayoutHint;

  /// No description provided for @confirmDeleteSelection.
  ///
  /// In en, this message translates to:
  /// **'Move {summary} to the trash?'**
  String confirmDeleteSelection(String summary);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String daysAgo(int count);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String hoursAgo(int count);

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute ago} other{{count} minutes ago}}'**
  String minutesAgo(int count);

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @deletePermanently.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get deletePermanently;

  /// No description provided for @dontAskAgain.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask again'**
  String get dontAskAgain;

  /// No description provided for @enable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enable;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @encryptNow.
  ///
  /// In en, this message translates to:
  /// **'Encrypt now'**
  String get encryptNow;

  /// No description provided for @errUseVaultApi.
  ///
  /// In en, this message translates to:
  /// **'This folder is a locked folder; open it from the folder list.'**
  String get errUseVaultApi;

  /// No description provided for @errVaultBadSecret.
  ///
  /// In en, this message translates to:
  /// **'Wrong password or recovery key.'**
  String get errVaultBadSecret;

  /// No description provided for @errVaultBusy.
  ///
  /// In en, this message translates to:
  /// **'The folder is being encrypted or decrypted. Try again when it finishes.'**
  String get errVaultBusy;

  /// No description provided for @errVaultLocked.
  ///
  /// In en, this message translates to:
  /// **'The folder is locked. Unlock it first.'**
  String get errVaultLocked;

  /// No description provided for @foldersAndItems.
  ///
  /// In en, this message translates to:
  /// **'{folders} and {items}'**
  String foldersAndItems(String folders, String items);

  /// No description provided for @foldersN.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 folder} other{{count} folders}}'**
  String foldersN(int count);

  /// No description provided for @itemsN.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemsN(int count);

  /// No description provided for @importCount.
  ///
  /// In en, this message translates to:
  /// **'Import ({count})'**
  String importCount(int count);

  /// No description provided for @lastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get lastUsed;

  /// No description provided for @leavesVaultTitle.
  ///
  /// In en, this message translates to:
  /// **'This leaves the locked folder'**
  String get leavesVaultTitle;

  /// No description provided for @leavesVaultBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The decrypted photo will be} other{{count} decrypted photos will be}} written outside the locked folder and will no longer be protected by it.'**
  String leavesVaultBody(int count);

  /// No description provided for @lockBgImmediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get lockBgImmediately;

  /// No description provided for @lockBgOneMinute.
  ///
  /// In en, this message translates to:
  /// **'After 1 minute'**
  String get lockBgOneMinute;

  /// No description provided for @lockBgServer.
  ///
  /// In en, this message translates to:
  /// **'Follow the server timeout'**
  String get lockBgServer;

  /// No description provided for @lockOnBackground.
  ///
  /// In en, this message translates to:
  /// **'Lock when the app goes to the background'**
  String get lockOnBackground;

  /// No description provided for @lockThisFolder.
  ///
  /// In en, this message translates to:
  /// **'Lock this folder'**
  String get lockThisFolder;

  /// No description provided for @lockFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock \"{name}\"'**
  String lockFolderTitle(String name);

  /// No description provided for @lockFolderIntro.
  ///
  /// In en, this message translates to:
  /// **'The folder becomes a vault: its content is encrypted on the server and only you can open it.'**
  String get lockFolderIntro;

  /// No description provided for @lockConseq1.
  ///
  /// In en, this message translates to:
  /// **'Photos in it disappear from the timeline, search, map, places, people, memories and favorites.'**
  String get lockConseq1;

  /// No description provided for @lockConseq2.
  ///
  /// In en, this message translates to:
  /// **'It cannot be shared, linked or added to albums. Existing shares and links must be removed first.'**
  String get lockConseq2;

  /// No description provided for @lockConseq3.
  ///
  /// In en, this message translates to:
  /// **'Administrators and full-access users cannot open it.'**
  String get lockConseq3;

  /// No description provided for @lockConseq4.
  ///
  /// In en, this message translates to:
  /// **'If you lose both the password and the recovery key, the content cannot be recovered.'**
  String get lockConseq4;

  /// No description provided for @lockConseq5.
  ///
  /// In en, this message translates to:
  /// **'Existing content is encrypted in the background; the folder is read-only until that finishes.'**
  String get lockConseq5;

  /// No description provided for @minutesN.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String minutesN(int count);

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords don\'t match'**
  String get passwordsDontMatch;

  /// No description provided for @recoveryKey.
  ///
  /// In en, this message translates to:
  /// **'Recovery key'**
  String get recoveryKey;

  /// No description provided for @recoveryKeyExplain.
  ///
  /// In en, this message translates to:
  /// **'This recovery key unlocks the folder if you forget the password. It is shown only once. Store it somewhere safe, outside this phone.'**
  String get recoveryKeyExplain;

  /// No description provided for @recoveryKeyFileHeader.
  ///
  /// In en, this message translates to:
  /// **'PhotoRack recovery key for \"{name}\"'**
  String recoveryKeyFileHeader(String name);

  /// No description provided for @recoveryKeySavedConfirm.
  ///
  /// In en, this message translates to:
  /// **'I saved the recovery key'**
  String get recoveryKeySavedConfirm;

  /// No description provided for @recoveryKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery key'**
  String get recoveryKeyTitle;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @revokeAccess.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get revokeAccess;

  /// No description provided for @revokeOthersAction.
  ///
  /// In en, this message translates to:
  /// **'Sign out all other sessions'**
  String get revokeOthersAction;

  /// No description provided for @revokeOthersBody.
  ///
  /// In en, this message translates to:
  /// **'Every other device and browser signed in to your account will have to sign in again.'**
  String get revokeOthersBody;

  /// No description provided for @revokeOthersTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out all other sessions?'**
  String get revokeOthersTitle;

  /// No description provided for @revokedOthers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No other sessions were active} =1{1 session signed out} other{{count} sessions signed out}}'**
  String revokedOthers(int count);

  /// No description provided for @runInBackground.
  ///
  /// In en, this message translates to:
  /// **'Run in background'**
  String get runInBackground;

  /// No description provided for @saveFile.
  ///
  /// In en, this message translates to:
  /// **'Save file'**
  String get saveFile;

  /// No description provided for @sessionApiClient.
  ///
  /// In en, this message translates to:
  /// **'API client'**
  String get sessionApiClient;

  /// No description provided for @sessionApp.
  ///
  /// In en, this message translates to:
  /// **'PhotoRack app'**
  String get sessionApp;

  /// No description provided for @sessionAppOn.
  ///
  /// In en, this message translates to:
  /// **'PhotoRack app on {device}'**
  String sessionAppOn(String device);

  /// No description provided for @sessionBrowserOn.
  ///
  /// In en, this message translates to:
  /// **'{browser} on {os}'**
  String sessionBrowserOn(String browser, String os);

  /// No description provided for @sessionWeb.
  ///
  /// In en, this message translates to:
  /// **'Web browser'**
  String get sessionWeb;

  /// No description provided for @strengthEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter a password'**
  String get strengthEmpty;

  /// No description provided for @strengthWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get strengthWeak;

  /// No description provided for @strengthFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get strengthFair;

  /// No description provided for @strengthGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get strengthGood;

  /// No description provided for @strengthStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get strengthStrong;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @unlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock \"{name}\"'**
  String unlockTitle(String name);

  /// No description provided for @unlockWithBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint / face'**
  String get unlockWithBiometrics;

  /// No description provided for @usePassword.
  ///
  /// In en, this message translates to:
  /// **'Use password'**
  String get usePassword;

  /// No description provided for @useRecoveryKey.
  ///
  /// In en, this message translates to:
  /// **'Use recovery key'**
  String get useRecoveryKey;

  /// No description provided for @vaultAutoLock.
  ///
  /// In en, this message translates to:
  /// **'Auto-lock'**
  String get vaultAutoLock;

  /// No description provided for @vaultAutoLockHint.
  ///
  /// In en, this message translates to:
  /// **'Locks after this much inactivity'**
  String get vaultAutoLockHint;

  /// No description provided for @vaultAutoLockIn.
  ///
  /// In en, this message translates to:
  /// **'Auto-lock in {time}'**
  String vaultAutoLockIn(String time);

  /// No description provided for @vaultChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get vaultChangePassword;

  /// No description provided for @vaultCreating.
  ///
  /// In en, this message translates to:
  /// **'Locking folder...'**
  String get vaultCreating;

  /// No description provided for @vaultCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get vaultCurrentPassword;

  /// No description provided for @vaultDecryptAction.
  ///
  /// In en, this message translates to:
  /// **'Decrypt'**
  String get vaultDecryptAction;

  /// No description provided for @vaultDecryptBody.
  ///
  /// In en, this message translates to:
  /// **'All content is decrypted and the folder becomes a normal folder again. It will be visible to the people it is shared with again and to indexing.'**
  String get vaultDecryptBody;

  /// No description provided for @vaultDecryptHint.
  ///
  /// In en, this message translates to:
  /// **'Turn it back into a normal folder'**
  String get vaultDecryptHint;

  /// No description provided for @vaultDecryptTitle.
  ///
  /// In en, this message translates to:
  /// **'Decrypt and unlock folder permanently'**
  String get vaultDecryptTitle;

  /// No description provided for @vaultDecrypted.
  ///
  /// In en, this message translates to:
  /// **'The folder is a normal folder again'**
  String get vaultDecrypted;

  /// No description provided for @vaultDecrypting.
  ///
  /// In en, this message translates to:
  /// **'Decrypting...'**
  String get vaultDecrypting;

  /// No description provided for @vaultDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Items deleted from a locked folder are NOT moved to the trash. This cannot be undone.'**
  String get vaultDeleteConfirmBody;

  /// No description provided for @vaultDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {summary}?'**
  String vaultDeleteConfirmTitle(String summary);

  /// No description provided for @vaultDeleteFinalBody.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" and ALL its content will be destroyed. There is no trash and no way back.'**
  String vaultDeleteFinalBody(String name);

  /// No description provided for @vaultDeleteFinalTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the locked folder forever?'**
  String get vaultDeleteFinalTitle;

  /// No description provided for @vaultDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'Destroys the folder and everything in it'**
  String get vaultDeleteHint;

  /// No description provided for @vaultDeleteNameMismatch.
  ///
  /// In en, this message translates to:
  /// **'The name doesn\'t match'**
  String get vaultDeleteNameMismatch;

  /// No description provided for @vaultDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get vaultDeleteTitle;

  /// No description provided for @vaultDeleteTypeName.
  ///
  /// In en, this message translates to:
  /// **'Type \"{name}\" to confirm'**
  String vaultDeleteTypeName(String name);

  /// No description provided for @vaultDeleted.
  ///
  /// In en, this message translates to:
  /// **'{summary} deleted permanently'**
  String vaultDeleted(String summary);

  /// No description provided for @vaultDeletedForever.
  ///
  /// In en, this message translates to:
  /// **'The locked folder was deleted'**
  String get vaultDeletedForever;

  /// No description provided for @vaultDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices with biometric unlock'**
  String get vaultDevices;

  /// No description provided for @vaultEmpty.
  ///
  /// In en, this message translates to:
  /// **'This locked folder is empty'**
  String get vaultEmpty;

  /// No description provided for @vaultEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Upload photos or import them from your library.'**
  String get vaultEmptyHint;

  /// No description provided for @vaultEncrypting.
  ///
  /// In en, this message translates to:
  /// **'Encrypting...'**
  String get vaultEncrypting;

  /// No description provided for @vaultExportBody.
  ///
  /// In en, this message translates to:
  /// **'{summary} will be decrypted into {dest}. They will no longer be protected.'**
  String vaultExportBody(String summary, String dest);

  /// No description provided for @vaultExportCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy out'**
  String get vaultExportCopy;

  /// No description provided for @vaultExportHere.
  ///
  /// In en, this message translates to:
  /// **'Export here'**
  String get vaultExportHere;

  /// No description provided for @vaultExportMove.
  ///
  /// In en, this message translates to:
  /// **'Move out'**
  String get vaultExportMove;

  /// No description provided for @vaultExportOut.
  ///
  /// In en, this message translates to:
  /// **'Export to library...'**
  String get vaultExportOut;

  /// No description provided for @vaultExportTo.
  ///
  /// In en, this message translates to:
  /// **'Export to folder'**
  String get vaultExportTo;

  /// No description provided for @vaultExportToDevice.
  ///
  /// In en, this message translates to:
  /// **'Save to device gallery'**
  String get vaultExportToDevice;

  /// No description provided for @vaultExported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item exported} other{{count} items exported}}'**
  String vaultExported(int count);

  /// No description provided for @vaultExporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting...'**
  String get vaultExporting;

  /// No description provided for @vaultImportCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy (keep the original)'**
  String get vaultImportCopy;

  /// No description provided for @vaultImportCopyHint.
  ///
  /// In en, this message translates to:
  /// **'The unencrypted original stays in the library'**
  String get vaultImportCopyHint;

  /// No description provided for @vaultImportFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Import from library'**
  String get vaultImportFromLibrary;

  /// No description provided for @vaultImportMove.
  ///
  /// In en, this message translates to:
  /// **'Move (recommended)'**
  String get vaultImportMove;

  /// No description provided for @vaultImportMoveHint.
  ///
  /// In en, this message translates to:
  /// **'The original is removed from the library'**
  String get vaultImportMoveHint;

  /// No description provided for @vaultImportTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Import 1 item} other{Import {count} items}}'**
  String vaultImportTitle(int count);

  /// No description provided for @vaultImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item imported} other{{count} items imported}}'**
  String vaultImported(int count);

  /// No description provided for @vaultImporting.
  ///
  /// In en, this message translates to:
  /// **'Importing...'**
  String get vaultImporting;

  /// No description provided for @vaultJobFailed.
  ///
  /// In en, this message translates to:
  /// **'The operation failed'**
  String get vaultJobFailed;

  /// No description provided for @vaultLockFolderAction.
  ///
  /// In en, this message translates to:
  /// **'Lock folder'**
  String get vaultLockFolderAction;

  /// No description provided for @vaultLockNow.
  ///
  /// In en, this message translates to:
  /// **'Lock now'**
  String get vaultLockNow;

  /// No description provided for @vaultLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get vaultLocked;

  /// No description provided for @vaultUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get vaultUnlocked;

  /// No description provided for @vaultNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get vaultNewPassword;

  /// No description provided for @vaultNoDevices.
  ///
  /// In en, this message translates to:
  /// **'No devices enrolled'**
  String get vaultNoDevices;

  /// No description provided for @vaultOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the owner can open this locked folder'**
  String get vaultOwnerOnly;

  /// No description provided for @vaultPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get vaultPassword;

  /// No description provided for @vaultPasswordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get vaultPasswordChanged;

  /// No description provided for @vaultPasswordConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get vaultPasswordConfirm;

  /// No description provided for @vaultPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a strong password of at least {min} characters. You will need it to open the folder.'**
  String vaultPasswordHint(int min);

  /// No description provided for @vaultPlaintextFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unencrypted file was found in this folder} other{{count} unencrypted files were found in this folder}}'**
  String vaultPlaintextFound(int count);

  /// No description provided for @vaultReadOnlyDuringJob.
  ///
  /// In en, this message translates to:
  /// **'The folder is read-only until this finishes.'**
  String get vaultReadOnlyDuringJob;

  /// No description provided for @vaultRevokeDeviceBody.
  ///
  /// In en, this message translates to:
  /// **'This device will no longer be able to unlock the folder with biometrics.'**
  String get vaultRevokeDeviceBody;

  /// No description provided for @vaultRevokeDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Revoke \"{name}\"?'**
  String vaultRevokeDeviceTitle(String name);

  /// No description provided for @vaultRootName.
  ///
  /// In en, this message translates to:
  /// **'Locked folder'**
  String get vaultRootName;

  /// No description provided for @vaultRotateKey.
  ///
  /// In en, this message translates to:
  /// **'Rotate recovery key'**
  String get vaultRotateKey;

  /// No description provided for @vaultRotateKeyAction.
  ///
  /// In en, this message translates to:
  /// **'Create new key'**
  String get vaultRotateKeyAction;

  /// No description provided for @vaultRotateKeyHint.
  ///
  /// In en, this message translates to:
  /// **'The old recovery key stops working'**
  String get vaultRotateKeyHint;

  /// No description provided for @vaultSetPassword.
  ///
  /// In en, this message translates to:
  /// **'Set a password'**
  String get vaultSetPassword;

  /// No description provided for @vaultSettings.
  ///
  /// In en, this message translates to:
  /// **'Locked folder settings'**
  String get vaultSettings;

  /// No description provided for @errInsufficientStorage.
  ///
  /// In en, this message translates to:
  /// **'The server is out of storage space. Free up space on the server and try again.'**
  String get errInsufficientStorage;

  /// No description provided for @errVaultCorrupt.
  ///
  /// In en, this message translates to:
  /// **'This folder is damaged and cannot be read. Contact the administrator.'**
  String get errVaultCorrupt;

  /// No description provided for @vaultPasswordNeededTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the folder password to continue'**
  String get vaultPasswordNeededTitle;

  /// No description provided for @mapTruncated.
  ///
  /// In en, this message translates to:
  /// **'Only the newest 50,000 places are shown'**
  String get mapTruncated;

  /// No description provided for @addToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addToFavorites;

  /// No description provided for @removeFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFromFavorites;

  /// No description provided for @favoritesFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get favoritesFolders;

  /// No description provided for @favoritesCardHint.
  ///
  /// In en, this message translates to:
  /// **'Photos, videos and folders you marked'**
  String get favoritesCardHint;

  /// No description provided for @linkedFolders.
  ///
  /// In en, this message translates to:
  /// **'Linked folders'**
  String get linkedFolders;

  /// No description provided for @folderMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get folderMissing;

  /// No description provided for @folderMissingHint.
  ///
  /// In en, this message translates to:
  /// **'This folder no longer exists.'**
  String get folderMissingHint;

  /// No description provided for @removeLink.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get removeLink;

  /// No description provided for @removeLinkConfirm.
  ///
  /// In en, this message translates to:
  /// **'The folder stays where it is; only the link to this album is removed. Photos added individually stay in the album.'**
  String get removeLinkConfirm;

  /// No description provided for @linkRemoved.
  ///
  /// In en, this message translates to:
  /// **'Link removed'**
  String get linkRemoved;

  /// No description provided for @albumFolderModeTitle.
  ///
  /// In en, this message translates to:
  /// **'How to add the folders'**
  String get albumFolderModeTitle;

  /// No description provided for @albumFolderLink.
  ///
  /// In en, this message translates to:
  /// **'Link the folder (new photos appear automatically)'**
  String get albumFolderLink;

  /// No description provided for @albumFolderSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Only current photos'**
  String get albumFolderSnapshot;

  /// No description provided for @albumIncludeSubfolders.
  ///
  /// In en, this message translates to:
  /// **'Include subfolders'**
  String get albumIncludeSubfolders;

  /// No description provided for @folderLinkedToAlbum.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 folder linked to the album} other{{count} folders linked to the album}}'**
  String folderLinkedToAlbum(int count);

  /// No description provided for @favoritesAddedFolders.
  ///
  /// In en, this message translates to:
  /// **'Added to favorites'**
  String get favoritesAddedFolders;

  /// No description provided for @favoritesRemovedFolders.
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites'**
  String get favoritesRemovedFolders;

  /// No description provided for @favoritesFoldersEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a photo or a folder to add it here.'**
  String get favoritesFoldersEmptyHint;

  /// No description provided for @serverTooOldWarning.
  ///
  /// In en, this message translates to:
  /// **'This server runs PhotoRack {version}, older than the {min} this app needs. Some features may not work. Ask the administrator to update the server.'**
  String serverTooOldWarning(String version, String min);

  /// No description provided for @serverApiNewerWarning.
  ///
  /// In en, this message translates to:
  /// **'This server uses a newer API than this app understands. Please update the app.'**
  String get serverApiNewerWarning;

  /// No description provided for @storageUnavailableWarning.
  ///
  /// In en, this message translates to:
  /// **'The server cannot access the photo library right now. Browsing may fail and nothing can be changed until an administrator fixes it.'**
  String get storageUnavailableWarning;

  /// No description provided for @serverBuildLabel.
  ///
  /// In en, this message translates to:
  /// **'Server build'**
  String get serverBuildLabel;

  /// No description provided for @folderCoverMenu.
  ///
  /// In en, this message translates to:
  /// **'Use as folder cover'**
  String get folderCoverMenu;

  /// No description provided for @folderCoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Use as folder cover'**
  String get folderCoverTitle;

  /// No description provided for @folderCoverHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the folder this photo should represent. Every folder on its branch can use it, up to the top of the space.'**
  String get folderCoverHint;

  /// No description provided for @folderCoverCurrent.
  ///
  /// In en, this message translates to:
  /// **'current'**
  String get folderCoverCurrent;

  /// No description provided for @folderCoverNone.
  ///
  /// In en, this message translates to:
  /// **'You cannot change the cover of any folder on this branch.'**
  String get folderCoverNone;

  /// No description provided for @folderCoverSet.
  ///
  /// In en, this message translates to:
  /// **'This photo is now the cover of \"{name}\"'**
  String folderCoverSet(String name);

  /// No description provided for @folderCoverReset.
  ///
  /// In en, this message translates to:
  /// **'Use automatic cover'**
  String get folderCoverReset;

  /// No description provided for @folderCoverResetDone.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" uses its automatic cover again'**
  String folderCoverResetDone(String name);

  /// No description provided for @findAlbum.
  ///
  /// In en, this message translates to:
  /// **'Find an album'**
  String get findAlbum;

  /// No description provided for @backupCameraHint.
  ///
  /// In en, this message translates to:
  /// **'Photos and videos taken with the camera (recommended)'**
  String get backupCameraHint;

  /// No description provided for @backupAllPhotosHint.
  ///
  /// In en, this message translates to:
  /// **'Everything on the phone: also screenshots, images from Viber, WhatsApp and other apps, and downloads'**
  String get backupAllPhotosHint;

  /// No description provided for @backupRunSummary.
  ///
  /// In en, this message translates to:
  /// **'Uploaded: {uploaded} · Already on the server: {already}'**
  String backupRunSummary(int uploaded, int already);

  /// No description provided for @backupLargeTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload {count} files?'**
  String backupLargeTitle(int count);

  /// No description provided for @backupLargeBody.
  ///
  /// In en, this message translates to:
  /// **'{send} photos and videos from this phone are not on the server and will be uploaded. {placed} more are already on the server; they will only be put into the backup folder, without uploading.\n\nIf you already copied these photos to the server another way, cancel and check that the copy is in the library.'**
  String backupLargeBody(int send, int placed);

  /// No description provided for @backupLargeGo.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get backupLargeGo;

  /// No description provided for @backupTargetPick.
  ///
  /// In en, this message translates to:
  /// **'Backup folder'**
  String get backupTargetPick;

  /// No description provided for @backupTargetHere.
  ///
  /// In en, this message translates to:
  /// **'Back up here'**
  String get backupTargetHere;

  /// No description provided for @backupTargetPersonalOnly.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder in your personal space'**
  String get backupTargetPersonalOnly;

  /// No description provided for @backupLayout.
  ///
  /// In en, this message translates to:
  /// **'Subfolders'**
  String get backupLayout;

  /// No description provided for @backupLayoutYearMonth.
  ///
  /// In en, this message translates to:
  /// **'Year and month (2024/05)'**
  String get backupLayoutYearMonth;

  /// No description provided for @backupLayoutYear.
  ///
  /// In en, this message translates to:
  /// **'Year (2024)'**
  String get backupLayoutYear;

  /// No description provided for @backupLayoutNone.
  ///
  /// In en, this message translates to:
  /// **'None, all in one folder'**
  String get backupLayoutNone;

  /// No description provided for @backupLayoutHint.
  ///
  /// In en, this message translates to:
  /// **'Applies to new uploads; files already backed up stay where they are.'**
  String get backupLayoutHint;

  /// No description provided for @viewerShowTools.
  ///
  /// In en, this message translates to:
  /// **'Show tools'**
  String get viewerShowTools;

  /// No description provided for @viewerOpenRaw.
  ///
  /// In en, this message translates to:
  /// **'Open the RAW file'**
  String get viewerOpenRaw;

  /// No description provided for @viewerBackFromRaw.
  ///
  /// In en, this message translates to:
  /// **'Back to the photo'**
  String get viewerBackFromRaw;

  /// No description provided for @viewerHideTools.
  ///
  /// In en, this message translates to:
  /// **'Hide tools'**
  String get viewerHideTools;

  /// No description provided for @accountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Servers and accounts'**
  String get accountsTitle;

  /// No description provided for @accountAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a server or account'**
  String get accountAdd;

  /// No description provided for @accountSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out: tap to sign in'**
  String get accountSignedOut;

  /// No description provided for @accountBackupHere.
  ///
  /// In en, this message translates to:
  /// **'Phone backup goes here'**
  String get accountBackupHere;

  /// No description provided for @accountRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from this phone'**
  String get accountRemove;

  /// No description provided for @accountRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} ({url}) from this phone? You are signed out of it and the record of what this phone backed up there is forgotten. Nothing is deleted on the server.'**
  String accountRemoveConfirm(String name, String url);

  /// No description provided for @accountSignInThere.
  ///
  /// In en, this message translates to:
  /// **'Sign in there'**
  String get accountSignInThere;

  /// No description provided for @changeAddress.
  ///
  /// In en, this message translates to:
  /// **'Change address'**
  String get changeAddress;

  /// No description provided for @changeAddressHint.
  ///
  /// In en, this message translates to:
  /// **'The new address of this server, for example after a domain change. Sign-in, backup and settings stay.'**
  String get changeAddressHint;

  /// No description provided for @addressChanged.
  ///
  /// In en, this message translates to:
  /// **'Address changed'**
  String get addressChanged;

  /// No description provided for @addressUnreachable.
  ///
  /// In en, this message translates to:
  /// **'No PhotoRack server answers at this address.'**
  String get addressUnreachable;

  /// No description provided for @addressOtherServer.
  ///
  /// In en, this message translates to:
  /// **'This address leads to another PhotoRack server. You can add it as another account.'**
  String get addressOtherServer;

  /// No description provided for @addressCannotVerify.
  ///
  /// In en, this message translates to:
  /// **'It cannot be checked that this is the same server (it needs PhotoRack 1.6.0 or newer and the old address must still answer). You can sign in at the new address instead.'**
  String get addressCannotVerify;

  /// No description provided for @backupServer.
  ///
  /// In en, this message translates to:
  /// **'Backup goes to'**
  String get backupServer;

  /// No description provided for @backupServerPick.
  ///
  /// In en, this message translates to:
  /// **'Which server receives the phone backup?'**
  String get backupServerPick;

  /// No description provided for @backupTargetOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'Set on {name}: switch to that account to change it'**
  String backupTargetOtherAccount(String name);

  /// No description provided for @personUsePhoto.
  ///
  /// In en, this message translates to:
  /// **'Use as their photo'**
  String get personUsePhoto;

  /// No description provided for @personPhotoSet.
  ///
  /// In en, this message translates to:
  /// **'Photo set'**
  String get personPhotoSet;

  /// No description provided for @peopleMergeChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose the person to keep. The others are merged into it.'**
  String get peopleMergeChoose;

  /// No description provided for @peopleMergeInto.
  ///
  /// In en, this message translates to:
  /// **'Merge into another person'**
  String get peopleMergeInto;

  /// No description provided for @peopleMergeSelected.
  ///
  /// In en, this message translates to:
  /// **'Merge selected'**
  String get peopleMergeSelected;

  /// No description provided for @peopleSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get peopleSelect;

  /// No description provided for @personNameSuggestedBy.
  ///
  /// In en, this message translates to:
  /// **'{by} calls this person {name}'**
  String personNameSuggestedBy(String by, String name);

  /// No description provided for @personNameUse.
  ///
  /// In en, this message translates to:
  /// **'Use the name'**
  String get personNameUse;

  /// No description provided for @inboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get inboxTitle;

  /// No description provided for @inboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications.'**
  String get inboxEmpty;

  /// No description provided for @inboxMarkAll.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get inboxMarkAll;

  /// No description provided for @inboxClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get inboxClear;

  /// No description provided for @inboxShare.
  ///
  /// In en, this message translates to:
  /// **'{by} shared the folder {name} with you'**
  String inboxShare(String by, String name);

  /// No description provided for @inboxAlbumShare.
  ///
  /// In en, this message translates to:
  /// **'{by} shared the album {name} with you'**
  String inboxAlbumShare(String by, String name);

  /// No description provided for @inboxNewPeople.
  ///
  /// In en, this message translates to:
  /// **'New people were found in your photos'**
  String get inboxNewPeople;

  /// No description provided for @inboxSharedAdd.
  ///
  /// In en, this message translates to:
  /// **'{by} added photos to {name}'**
  String inboxSharedAdd(String by, String name);

  /// No description provided for @inboxLinkOpened.
  ///
  /// In en, this message translates to:
  /// **'Your link {name} was opened'**
  String inboxLinkOpened(String name);

  /// No description provided for @twoStepChoose.
  ///
  /// In en, this message translates to:
  /// **'How do you want to get the codes?'**
  String get twoStepChoose;

  /// No description provided for @twoStepApp.
  ///
  /// In en, this message translates to:
  /// **'Authenticator app'**
  String get twoStepApp;

  /// No description provided for @twoStepAppHint.
  ///
  /// In en, this message translates to:
  /// **'A code from an app such as Aegis or Google Authenticator. The safest; needed for full access.'**
  String get twoStepAppHint;

  /// No description provided for @twoStepEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail'**
  String get twoStepEmail;

  /// No description provided for @twoStepEmailHint.
  ///
  /// In en, this message translates to:
  /// **'A code is mailed to you at every sign-in.'**
  String get twoStepEmailHint;

  /// No description provided for @twoStepEmailIntro.
  ///
  /// In en, this message translates to:
  /// **'At every sign-in a 6-digit code will be sent to this address.'**
  String get twoStepEmailIntro;

  /// No description provided for @twoStepAddress.
  ///
  /// In en, this message translates to:
  /// **'E-mail address'**
  String get twoStepAddress;

  /// No description provided for @twoStepSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send a code'**
  String get twoStepSendCode;

  /// No description provided for @twoStepSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {addr}.'**
  String twoStepSent(String addr);

  /// No description provided for @twoStepSendAgain.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get twoStepSendAgain;

  /// No description provided for @twoStepLoginHint.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {addr}. Enter it here, or a recovery code.'**
  String twoStepLoginHint(String addr);

  /// No description provided for @twoStepMailWait.
  ///
  /// In en, this message translates to:
  /// **'A code was sent a moment ago: check your e-mail (and the spam folder).'**
  String get twoStepMailWait;

  /// No description provided for @twoStepMailFailed.
  ///
  /// In en, this message translates to:
  /// **'The code could not be sent by e-mail. Try again in a moment, or use a recovery code.'**
  String get twoStepMailFailed;

  /// No description provided for @twoStepOnEmail.
  ///
  /// In en, this message translates to:
  /// **'Two-step verification is on: the codes are sent to {addr}.'**
  String twoStepOnEmail(String addr);

  /// No description provided for @twoStepFullNeedsApp.
  ///
  /// In en, this message translates to:
  /// **'Full access needs the authenticator app: codes by e-mail are not enough. Turn off two-step verification and set it up again with the app.'**
  String get twoStepFullNeedsApp;

  /// No description provided for @vaultLockOnLeave.
  ///
  /// In en, this message translates to:
  /// **'When I leave it (asks every time)'**
  String get vaultLockOnLeave;

  /// No description provided for @vaultLocksOnLeave.
  ///
  /// In en, this message translates to:
  /// **'Locks when you leave'**
  String get vaultLocksOnLeave;

  /// No description provided for @vaultPinTitle.
  ///
  /// In en, this message translates to:
  /// **'PIN or pattern'**
  String get vaultPinTitle;

  /// No description provided for @vaultPinOffHint.
  ///
  /// In en, this message translates to:
  /// **'Open this locked folder with its own PIN or pattern on this device'**
  String get vaultPinOffHint;

  /// No description provided for @vaultPinOnPin.
  ///
  /// In en, this message translates to:
  /// **'On: PIN on this device'**
  String get vaultPinOnPin;

  /// No description provided for @vaultPinOnPattern.
  ///
  /// In en, this message translates to:
  /// **'On: pattern on this device'**
  String get vaultPinOnPattern;

  /// No description provided for @vaultPinKindPin.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get vaultPinKindPin;

  /// No description provided for @vaultPinKindPattern.
  ///
  /// In en, this message translates to:
  /// **'Pattern'**
  String get vaultPinKindPattern;

  /// No description provided for @vaultPinEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter a PIN (at least 4 digits)'**
  String get vaultPinEnter;

  /// No description provided for @vaultPinRepeat.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN again'**
  String get vaultPinRepeat;

  /// No description provided for @vaultPatternDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw a pattern (at least 4 dots)'**
  String get vaultPatternDraw;

  /// No description provided for @vaultPatternRepeat.
  ///
  /// In en, this message translates to:
  /// **'Draw the pattern again'**
  String get vaultPatternRepeat;

  /// No description provided for @vaultPinMismatch.
  ///
  /// In en, this message translates to:
  /// **'They do not match. Try again.'**
  String get vaultPinMismatch;

  /// No description provided for @vaultPatternTooShort.
  ///
  /// In en, this message translates to:
  /// **'Join at least 4 dots.'**
  String get vaultPatternTooShort;

  /// No description provided for @vaultPinSetupHint.
  ///
  /// In en, this message translates to:
  /// **'Only for this locked folder on this device. After 5 wrong tries it is removed and the password is needed.'**
  String get vaultPinSetupHint;

  /// No description provided for @vaultPinEnabled.
  ///
  /// In en, this message translates to:
  /// **'PIN unlock is on'**
  String get vaultPinEnabled;

  /// No description provided for @vaultPinDisabled.
  ///
  /// In en, this message translates to:
  /// **'PIN unlock is off'**
  String get vaultPinDisabled;

  /// No description provided for @vaultPinWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong. Tries left: {n}'**
  String vaultPinWrong(int n);

  /// No description provided for @vaultPinRemoved.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong tries: unlock with the password and set the PIN again.'**
  String get vaultPinRemoved;

  /// No description provided for @vaultUsePin.
  ///
  /// In en, this message translates to:
  /// **'Use PIN'**
  String get vaultUsePin;

  /// No description provided for @vaultUsePattern.
  ///
  /// In en, this message translates to:
  /// **'Use pattern'**
  String get vaultUsePattern;

  /// No description provided for @vaultPinUnlockHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN'**
  String get vaultPinUnlockHint;

  /// No description provided for @vaultPatternUnlockHint.
  ///
  /// In en, this message translates to:
  /// **'Draw the pattern'**
  String get vaultPatternUnlockHint;

  /// No description provided for @castToTv.
  ///
  /// In en, this message translates to:
  /// **'Cast to TV'**
  String get castToTv;

  /// No description provided for @castChooseTv.
  ///
  /// In en, this message translates to:
  /// **'Choose a TV'**
  String get castChooseTv;

  /// No description provided for @castSearching.
  ///
  /// In en, this message translates to:
  /// **'Looking for TVs…'**
  String get castSearching;

  /// No description provided for @castNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No TV found yet. Check that the TV is on, that it is on the same Wi-Fi network as the phone, and that no VPN is running.'**
  String get castNoneFound;

  /// No description provided for @castUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Casting could not start. Check that Google Play services is installed and up to date.'**
  String get castUnavailable;

  /// No description provided for @castShowingOn.
  ///
  /// In en, this message translates to:
  /// **'Showing on {name}'**
  String castShowingOn(String name);

  /// No description provided for @castStop.
  ///
  /// In en, this message translates to:
  /// **'Stop casting'**
  String get castStop;

  /// No description provided for @castPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing the video for the TV…'**
  String get castPreparing;

  /// No description provided for @castUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file cannot be shown on the TV'**
  String get castUnsupported;

  /// No description provided for @castFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send it to the TV'**
  String get castFailed;

  /// No description provided for @castConnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the TV'**
  String get castConnectFailed;

  /// No description provided for @castPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get castPlay;

  /// No description provided for @castPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get castPause;

  /// No description provided for @castBack10.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get castBack10;

  /// No description provided for @castForward10.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get castForward10;

  /// No description provided for @inboxBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup {name} failed'**
  String inboxBackupFailed(String name);

  /// No description provided for @themeColors.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get themeColors;

  /// No description provided for @themeHint.
  ///
  /// In en, this message translates to:
  /// **'The colors belong to your account: they are the same in every browser and in the app. The rest is adjusted to them so that everything stays readable. Viewing a photo stays dark.'**
  String get themeHint;

  /// No description provided for @loginPicMenu.
  ///
  /// In en, this message translates to:
  /// **'Use on the sign-in page'**
  String get loginPicMenu;

  /// No description provided for @loginPicConfirm.
  ///
  /// In en, this message translates to:
  /// **'Everybody who opens the sign-in page will see this photo, also without an account.'**
  String get loginPicConfirm;

  /// No description provided for @loginPicSet.
  ///
  /// In en, this message translates to:
  /// **'The picture is on the sign-in page'**
  String get loginPicSet;

  /// No description provided for @themeOwnAccent.
  ///
  /// In en, this message translates to:
  /// **'Own accent color'**
  String get themeOwnAccent;

  /// No description provided for @themeOwnBgLight.
  ///
  /// In en, this message translates to:
  /// **'Background in light mode'**
  String get themeOwnBgLight;

  /// No description provided for @themeOwnBgDark.
  ///
  /// In en, this message translates to:
  /// **'Background in dark mode'**
  String get themeOwnBgDark;

  /// No description provided for @themeNameGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get themeNameGreen;

  /// No description provided for @themeNameOcean.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get themeNameOcean;

  /// No description provided for @themeNameViolet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get themeNameViolet;

  /// No description provided for @themeNameRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get themeNameRose;

  /// No description provided for @themeNameTerracotta.
  ///
  /// In en, this message translates to:
  /// **'Terracotta'**
  String get themeNameTerracotta;

  /// No description provided for @themeNameGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get themeNameGold;

  /// No description provided for @themeNameGraphite.
  ///
  /// In en, this message translates to:
  /// **'Graphite'**
  String get themeNameGraphite;

  /// No description provided for @colorHue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get colorHue;

  /// No description provided for @colorSaturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get colorSaturation;

  /// No description provided for @colorLightness.
  ///
  /// In en, this message translates to:
  /// **'Lightness'**
  String get colorLightness;

  /// No description provided for @shareSaveIn.
  ///
  /// In en, this message translates to:
  /// **'New photos are saved in'**
  String get shareSaveIn;

  /// No description provided for @shareSaveHere.
  ///
  /// In en, this message translates to:
  /// **'Save here'**
  String get shareSaveHere;

  /// No description provided for @shareSaveHint.
  ///
  /// In en, this message translates to:
  /// **'What is already on the server is not uploaded again.'**
  String get shareSaveHint;

  /// No description provided for @shareNoAlbum.
  ///
  /// In en, this message translates to:
  /// **'Only save, without an album'**
  String get shareNoAlbum;

  /// No description provided for @shareSaved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item is on the server} other{{count} items are on the server}}'**
  String shareSaved(int count);

  /// No description provided for @shareAlreadyIn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item was already in the album} other{{count} items were already in the album}}'**
  String shareAlreadyIn(int count);

  /// No description provided for @shareNotAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item was not added} other{{count} items were not added}}: already in the album, or its owner cannot see the folder they are saved in.'**
  String shareNotAdded(int count);

  /// No description provided for @shareOtherAlbum.
  ///
  /// In en, this message translates to:
  /// **'This album belongs to {name}. It shows only photos that {name} can see, so save them in a folder you both have access to.'**
  String shareOtherAlbum(String name);

  /// No description provided for @sharePickFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder'**
  String get sharePickFolder;

  /// No description provided for @shareOpenAlbum.
  ///
  /// In en, this message translates to:
  /// **'Open album'**
  String get shareOpenAlbum;

  /// No description provided for @backupPhasePlaces.
  ///
  /// In en, this message translates to:
  /// **'Restoring the location of photos {done} / {total}'**
  String backupPhasePlaces(int done, int total);

  /// No description provided for @backupPlacesDone.
  ///
  /// In en, this message translates to:
  /// **'Photos on the server with their location restored: {count}'**
  String backupPlacesDone(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'bg',
    'de',
    'el',
    'en',
    'es',
    'fr',
    'hi',
    'it',
    'ja',
    'nl',
    'pl',
    'pt',
    'ro',
    'ru',
    'tr',
    'uk',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'bg':
      return AppLocalizationsBg();
    case 'de':
      return AppLocalizationsDe();
    case 'el':
      return AppLocalizationsEl();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'hi':
      return AppLocalizationsHi();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'nl':
      return AppLocalizationsNl();
    case 'pl':
      return AppLocalizationsPl();
    case 'pt':
      return AppLocalizationsPt();
    case 'ro':
      return AppLocalizationsRo();
    case 'ru':
      return AppLocalizationsRu();
    case 'tr':
      return AppLocalizationsTr();
    case 'uk':
      return AppLocalizationsUk();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
