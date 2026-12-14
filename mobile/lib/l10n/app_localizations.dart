import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bg.dart';
import 'app_localizations_en.dart';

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
    Locale('bg'),
    Locale('en'),
  ];

  /// No description provided for @ok.
  ///
  /// In bg, this message translates to:
  /// **'Добре'**
  String get ok;

  /// No description provided for @cancel.
  ///
  /// In bg, this message translates to:
  /// **'Отказ'**
  String get cancel;

  /// No description provided for @back.
  ///
  /// In bg, this message translates to:
  /// **'Назад'**
  String get back;

  /// No description provided for @retry.
  ///
  /// In bg, this message translates to:
  /// **'Опитай отново'**
  String get retry;

  /// No description provided for @save.
  ///
  /// In bg, this message translates to:
  /// **'Запази'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In bg, this message translates to:
  /// **'Изтрий'**
  String get delete;

  /// No description provided for @create.
  ///
  /// In bg, this message translates to:
  /// **'Създай'**
  String get create;

  /// No description provided for @copy.
  ///
  /// In bg, this message translates to:
  /// **'Копирай'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In bg, this message translates to:
  /// **'Копирано'**
  String get copied;

  /// No description provided for @share.
  ///
  /// In bg, this message translates to:
  /// **'Сподели'**
  String get share;

  /// No description provided for @rename.
  ///
  /// In bg, this message translates to:
  /// **'Преименувай'**
  String get rename;

  /// No description provided for @edit.
  ///
  /// In bg, this message translates to:
  /// **'Редактирай'**
  String get edit;

  /// No description provided for @more.
  ///
  /// In bg, this message translates to:
  /// **'Още'**
  String get more;

  /// No description provided for @info.
  ///
  /// In bg, this message translates to:
  /// **'Информация'**
  String get info;

  /// No description provided for @done.
  ///
  /// In bg, this message translates to:
  /// **'Готово'**
  String get done;

  /// No description provided for @never.
  ///
  /// In bg, this message translates to:
  /// **'Никога'**
  String get never;

  /// No description provided for @select.
  ///
  /// In bg, this message translates to:
  /// **'Избери'**
  String get select;

  /// No description provided for @selectAll.
  ///
  /// In bg, this message translates to:
  /// **'Избери всички'**
  String get selectAll;

  /// No description provided for @reset.
  ///
  /// In bg, this message translates to:
  /// **'Нулирай'**
  String get reset;

  /// No description provided for @discard.
  ///
  /// In bg, this message translates to:
  /// **'Отхвърли'**
  String get discard;

  /// No description provided for @continueLabel.
  ///
  /// In bg, this message translates to:
  /// **'Продължи'**
  String get continueLabel;

  /// No description provided for @verify.
  ///
  /// In bg, this message translates to:
  /// **'Потвърди'**
  String get verify;

  /// No description provided for @date.
  ///
  /// In bg, this message translates to:
  /// **'Дата'**
  String get date;

  /// No description provided for @folder.
  ///
  /// In bg, this message translates to:
  /// **'Папка'**
  String get folder;

  /// No description provided for @location.
  ///
  /// In bg, this message translates to:
  /// **'Местоположение'**
  String get location;

  /// No description provided for @dimensions.
  ///
  /// In bg, this message translates to:
  /// **'Подробности'**
  String get dimensions;

  /// No description provided for @version.
  ///
  /// In bg, this message translates to:
  /// **'Версия'**
  String get version;

  /// No description provided for @admin.
  ///
  /// In bg, this message translates to:
  /// **'администратор'**
  String get admin;

  /// No description provided for @selectedCount.
  ///
  /// In bg, this message translates to:
  /// **'{count} избрани'**
  String selectedCount(int count);

  /// No description provided for @itemsCount.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =0{Празна} =1{1 елемент} other{{count} елемента}}'**
  String itemsCount(int count);

  /// No description provided for @daysCount.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 ден} other{{count} дни}}'**
  String daysCount(int count);

  /// No description provided for @navTimeline.
  ///
  /// In bg, this message translates to:
  /// **'Хронология'**
  String get navTimeline;

  /// No description provided for @navFolders.
  ///
  /// In bg, this message translates to:
  /// **'Папки'**
  String get navFolders;

  /// No description provided for @navBackup.
  ///
  /// In bg, this message translates to:
  /// **'Резервно копие'**
  String get navBackup;

  /// No description provided for @navMore.
  ///
  /// In bg, this message translates to:
  /// **'Още'**
  String get navMore;

  /// No description provided for @errNetwork.
  ///
  /// In bg, this message translates to:
  /// **'Сървърът не може да бъде достигнат. Проверете връзката и адреса на сървъра.'**
  String get errNetwork;

  /// No description provided for @errGeneric.
  ///
  /// In bg, this message translates to:
  /// **'Нещо се обърка.'**
  String get errGeneric;

  /// No description provided for @errForbidden.
  ///
  /// In bg, this message translates to:
  /// **'Нямате права за това действие.'**
  String get errForbidden;

  /// No description provided for @errNotFound.
  ///
  /// In bg, this message translates to:
  /// **'Не е намерено.'**
  String get errNotFound;

  /// No description provided for @errQuota.
  ///
  /// In bg, this message translates to:
  /// **'Квотата за място е надвишена.'**
  String get errQuota;

  /// No description provided for @errUnsupported.
  ///
  /// In bg, this message translates to:
  /// **'Този тип файл не се поддържа.'**
  String get errUnsupported;

  /// No description provided for @errTooMany.
  ///
  /// In bg, this message translates to:
  /// **'Твърде много опити. Опитайте отново след {seconds} с.'**
  String errTooMany(int seconds);

  /// No description provided for @errIpBlocked.
  ///
  /// In bg, this message translates to:
  /// **'Този адрес е блокиран от администратора на сървъра.'**
  String get errIpBlocked;

  /// No description provided for @errIpNotAllowed.
  ///
  /// In bg, this message translates to:
  /// **'Този профил не може да се ползва от този адрес. Разрешените адреси се сменят в уеб приложението.'**
  String get errIpNotAllowed;

  /// No description provided for @errCaptcha.
  ///
  /// In bg, this message translates to:
  /// **'Проверката при вход не успя. Опитайте отново.'**
  String get errCaptcha;

  /// No description provided for @errInvalidName.
  ///
  /// In bg, this message translates to:
  /// **'Невалидно име. Не използвайте \"/\" или точка в началото.'**
  String get errInvalidName;

  /// No description provided for @errInvalidUrl.
  ///
  /// In bg, this message translates to:
  /// **'Въведете валиден адрес на сървъра.'**
  String get errInvalidUrl;

  /// No description provided for @errNoToken.
  ///
  /// In bg, this message translates to:
  /// **'Сървърът не върна токен за сесия.'**
  String get errNoToken;

  /// No description provided for @errGalleryPermission.
  ///
  /// In bg, this message translates to:
  /// **'Достъпът до галерията е отказан. Разрешете го от системните настройки.'**
  String get errGalleryPermission;

  /// No description provided for @connectToServer.
  ///
  /// In bg, this message translates to:
  /// **'Свържете се със сървъра си'**
  String get connectToServer;

  /// No description provided for @connectHint.
  ///
  /// In bg, this message translates to:
  /// **'Въведете адреса на вашия PhotoRack сървър.'**
  String get connectHint;

  /// No description provided for @serverUrl.
  ///
  /// In bg, this message translates to:
  /// **'Адрес на сървъра'**
  String get serverUrl;

  /// No description provided for @httpWarning.
  ///
  /// In bg, this message translates to:
  /// **'Тази връзка не е криптирана (http). Паролата и снимките ви могат да бъдат прихванати. Използвайте я само в доверена локална мрежа.'**
  String get httpWarning;

  /// No description provided for @signIn.
  ///
  /// In bg, this message translates to:
  /// **'Вход'**
  String get signIn;

  /// No description provided for @username.
  ///
  /// In bg, this message translates to:
  /// **'Потребителско име'**
  String get username;

  /// No description provided for @password.
  ///
  /// In bg, this message translates to:
  /// **'Парола'**
  String get password;

  /// No description provided for @showPassword.
  ///
  /// In bg, this message translates to:
  /// **'Покажи паролата'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In bg, this message translates to:
  /// **'Скрий паролата'**
  String get hidePassword;

  /// No description provided for @server2faNote.
  ///
  /// In bg, this message translates to:
  /// **'Този сървър изисква двуфакторно удостоверяване.'**
  String get server2faNote;

  /// No description provided for @twoFaTitle.
  ///
  /// In bg, this message translates to:
  /// **'Двуфакторно удостоверяване'**
  String get twoFaTitle;

  /// No description provided for @twoFaLoginHint.
  ///
  /// In bg, this message translates to:
  /// **'Въведете 6-цифрения код от приложението за удостоверяване или код за възстановяване.'**
  String get twoFaLoginHint;

  /// No description provided for @twoFaCodeOrRecovery.
  ///
  /// In bg, this message translates to:
  /// **'Код или код за възстановяване'**
  String get twoFaCodeOrRecovery;

  /// No description provided for @twoFaCode.
  ///
  /// In bg, this message translates to:
  /// **'6-цифрен код'**
  String get twoFaCode;

  /// No description provided for @twoFaRequiredTitle.
  ///
  /// In bg, this message translates to:
  /// **'Настройте двуфакторно удостоверяване'**
  String get twoFaRequiredTitle;

  /// No description provided for @twoFaRequiredBody.
  ///
  /// In bg, this message translates to:
  /// **'Сървърът изисква двуфакторно удостоверяване. Настройте го сега, за да продължите да ползвате PhotoRack.'**
  String get twoFaRequiredBody;

  /// No description provided for @twoFaSetupIntro.
  ///
  /// In bg, this message translates to:
  /// **'Потвърдете паролата си, за да генерирате тайна за приложението за удостоверяване.'**
  String get twoFaSetupIntro;

  /// No description provided for @twoFaScanInstructions.
  ///
  /// In bg, this message translates to:
  /// **'Сканирайте QR кода с приложение за удостоверяване или въведете тайния ключ ръчно. След това въведете 6-цифрения код.'**
  String get twoFaScanInstructions;

  /// No description provided for @twoFaSecretLabel.
  ///
  /// In bg, this message translates to:
  /// **'Таен ключ'**
  String get twoFaSecretLabel;

  /// No description provided for @verifyAndEnable.
  ///
  /// In bg, this message translates to:
  /// **'Потвърди и включи'**
  String get verifyAndEnable;

  /// No description provided for @currentPassword.
  ///
  /// In bg, this message translates to:
  /// **'Текуща парола'**
  String get currentPassword;

  /// No description provided for @recoveryCodesTitle.
  ///
  /// In bg, this message translates to:
  /// **'Кодове за възстановяване'**
  String get recoveryCodesTitle;

  /// No description provided for @recoveryCodesHint.
  ///
  /// In bg, this message translates to:
  /// **'Пазете тези кодове на сигурно място. Всеки може да се ползва веднъж, ако загубите достъп до приложението за удостоверяване. Няма да бъдат показани отново.'**
  String get recoveryCodesHint;

  /// No description provided for @recoverySaved.
  ///
  /// In bg, this message translates to:
  /// **'Запазих кодовете'**
  String get recoverySaved;

  /// No description provided for @logout.
  ///
  /// In bg, this message translates to:
  /// **'Изход'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In bg, this message translates to:
  /// **'Изход от това устройство?'**
  String get logoutConfirm;

  /// No description provided for @scope.
  ///
  /// In bg, this message translates to:
  /// **'Обхват'**
  String get scope;

  /// No description provided for @scopeAll.
  ///
  /// In bg, this message translates to:
  /// **'Всички снимки'**
  String get scopeAll;

  /// No description provided for @scopePersonal.
  ///
  /// In bg, this message translates to:
  /// **'Лични'**
  String get scopePersonal;

  /// No description provided for @scopeShared.
  ///
  /// In bg, this message translates to:
  /// **'Споделени'**
  String get scopeShared;

  /// No description provided for @search.
  ///
  /// In bg, this message translates to:
  /// **'Търсене'**
  String get search;

  /// No description provided for @timelineEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Още няма снимки'**
  String get timelineEmpty;

  /// No description provided for @timelineEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Качете снимки или включете резервното копиране, за да ги видите тук.'**
  String get timelineEmptyHint;

  /// No description provided for @fastScroller.
  ///
  /// In bg, this message translates to:
  /// **'Бързо превъртане'**
  String get fastScroller;

  /// No description provided for @yearsAgo.
  ///
  /// In bg, this message translates to:
  /// **'{years, plural, =1{Преди 1 година} other{Преди {years} години}}'**
  String yearsAgo(int years);

  /// No description provided for @rootFolder.
  ///
  /// In bg, this message translates to:
  /// **'Всички папки'**
  String get rootFolder;

  /// No description provided for @newFolder.
  ///
  /// In bg, this message translates to:
  /// **'Нова папка'**
  String get newFolder;

  /// No description provided for @folderName.
  ///
  /// In bg, this message translates to:
  /// **'Име на папка'**
  String get folderName;

  /// No description provided for @noSubfolders.
  ///
  /// In bg, this message translates to:
  /// **'Тук няма подпапки'**
  String get noSubfolders;

  /// No description provided for @folderEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Тази папка е празна'**
  String get folderEmpty;

  /// No description provided for @folderEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Качете снимки с бутона по-долу.'**
  String get folderEmptyHint;

  /// No description provided for @sort.
  ///
  /// In bg, this message translates to:
  /// **'Подредба'**
  String get sort;

  /// No description provided for @sortDate.
  ///
  /// In bg, this message translates to:
  /// **'Дата'**
  String get sortDate;

  /// No description provided for @sortName.
  ///
  /// In bg, this message translates to:
  /// **'Име'**
  String get sortName;

  /// No description provided for @sortSize.
  ///
  /// In bg, this message translates to:
  /// **'Размер'**
  String get sortSize;

  /// No description provided for @ascending.
  ///
  /// In bg, this message translates to:
  /// **'възходящо'**
  String get ascending;

  /// No description provided for @descending.
  ///
  /// In bg, this message translates to:
  /// **'низходящо'**
  String get descending;

  /// No description provided for @upload.
  ///
  /// In bg, this message translates to:
  /// **'Качи'**
  String get upload;

  /// No description provided for @uploadHere.
  ///
  /// In bg, this message translates to:
  /// **'Качи тук'**
  String get uploadHere;

  /// No description provided for @moveTo.
  ///
  /// In bg, this message translates to:
  /// **'Премести в...'**
  String get moveTo;

  /// No description provided for @copyTo.
  ///
  /// In bg, this message translates to:
  /// **'Копирай в...'**
  String get copyTo;

  /// No description provided for @moveHere.
  ///
  /// In bg, this message translates to:
  /// **'Премести тук'**
  String get moveHere;

  /// No description provided for @copyHere.
  ///
  /// In bg, this message translates to:
  /// **'Копирай тук'**
  String get copyHere;

  /// No description provided for @shareWithUser.
  ///
  /// In bg, this message translates to:
  /// **'Сподели с потребител'**
  String get shareWithUser;

  /// No description provided for @searchUsers.
  ///
  /// In bg, this message translates to:
  /// **'Търсене на потребители'**
  String get searchUsers;

  /// No description provided for @alreadySharedWith.
  ///
  /// In bg, this message translates to:
  /// **'Споделена с'**
  String get alreadySharedWith;

  /// No description provided for @stopSharing.
  ///
  /// In bg, this message translates to:
  /// **'Спри споделянето'**
  String get stopSharing;

  /// No description provided for @permRead.
  ///
  /// In bg, this message translates to:
  /// **'Само четене'**
  String get permRead;

  /// No description provided for @permWrite.
  ///
  /// In bg, this message translates to:
  /// **'Може да редактира'**
  String get permWrite;

  /// No description provided for @sharedWith.
  ///
  /// In bg, this message translates to:
  /// **'Споделено с {name}'**
  String sharedWith(String name);

  /// No description provided for @createLink.
  ///
  /// In bg, this message translates to:
  /// **'Създай публична връзка'**
  String get createLink;

  /// No description provided for @manageLinks.
  ///
  /// In bg, this message translates to:
  /// **'Публични връзки'**
  String get manageLinks;

  /// No description provided for @linkCreated.
  ///
  /// In bg, this message translates to:
  /// **'Връзката е създадена'**
  String get linkCreated;

  /// No description provided for @allowDownload.
  ///
  /// In bg, this message translates to:
  /// **'Позволи сваляне'**
  String get allowDownload;

  /// No description provided for @linkExpires.
  ///
  /// In bg, this message translates to:
  /// **'Изтича'**
  String get linkExpires;

  /// No description provided for @linkPasswordOptional.
  ///
  /// In bg, this message translates to:
  /// **'Парола (по избор)'**
  String get linkPasswordOptional;

  /// No description provided for @passwordProtected.
  ///
  /// In bg, this message translates to:
  /// **'Защитена с парола'**
  String get passwordProtected;

  /// No description provided for @noLinks.
  ///
  /// In bg, this message translates to:
  /// **'Няма публични връзки за тази папка.'**
  String get noLinks;

  /// No description provided for @downloadZip.
  ///
  /// In bg, this message translates to:
  /// **'Свали като ZIP'**
  String get downloadZip;

  /// No description provided for @preparingZip.
  ///
  /// In bg, this message translates to:
  /// **'Подготовка на ZIP архив...'**
  String get preparingZip;

  /// No description provided for @downloading.
  ///
  /// In bg, this message translates to:
  /// **'Изтегляне...'**
  String get downloading;

  /// No description provided for @confirmDeleteItems.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{Да се изтрие ли 1 елемент?} other{Да се изтрият ли {count} елемента?}}'**
  String confirmDeleteItems(int count);

  /// No description provided for @confirmDeleteOne.
  ///
  /// In bg, this message translates to:
  /// **'Да се изтрие ли \"{name}\"?'**
  String confirmDeleteOne(String name);

  /// No description provided for @deleteGoesToTrash.
  ///
  /// In bg, this message translates to:
  /// **'Елементите се преместват в кошчето и могат да бъдат възстановени.'**
  String get deleteGoesToTrash;

  /// No description provided for @movedToTrash.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 елемент е преместен в кошчето} other{{count} елемента са преместени в кошчето}}'**
  String movedToTrash(int count);

  /// No description provided for @movedItems.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 елемент е преместен} other{{count} елемента са преместени}}'**
  String movedItems(int count);

  /// No description provided for @copiedItems.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 елемент е копиран} other{{count} елемента са копирани}}'**
  String copiedItems(int count);

  /// No description provided for @someFailed.
  ///
  /// In bg, this message translates to:
  /// **'{count} неуспешни'**
  String someFailed(int count);

  /// No description provided for @savedToDevice.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 елемент е запазен в галерията} other{{count} елемента са запазени в галерията}}'**
  String savedToDevice(int count);

  /// No description provided for @saveToDevice.
  ///
  /// In bg, this message translates to:
  /// **'Запази на устройството'**
  String get saveToDevice;

  /// No description provided for @favorite.
  ///
  /// In bg, this message translates to:
  /// **'Любими'**
  String get favorite;

  /// No description provided for @showInFolder.
  ///
  /// In bg, this message translates to:
  /// **'Покажи в папката'**
  String get showInFolder;

  /// No description provided for @editDate.
  ///
  /// In bg, this message translates to:
  /// **'Промени датата'**
  String get editDate;

  /// No description provided for @videoFailed.
  ///
  /// In bg, this message translates to:
  /// **'Видеото не може да бъде подготвено за възпроизвеждане.'**
  String get videoFailed;

  /// No description provided for @videoProcessing.
  ///
  /// In bg, this message translates to:
  /// **'Подготовка на видеото... {percent}%'**
  String videoProcessing(int percent);

  /// No description provided for @saveChanges.
  ///
  /// In bg, this message translates to:
  /// **'Запази промените'**
  String get saveChanges;

  /// No description provided for @saveOverwrite.
  ///
  /// In bg, this message translates to:
  /// **'Замени оригинала'**
  String get saveOverwrite;

  /// No description provided for @saveOverwriteHint.
  ///
  /// In bg, this message translates to:
  /// **'Оригиналът се премества в кошчето.'**
  String get saveOverwriteHint;

  /// No description provided for @saveCopy.
  ///
  /// In bg, this message translates to:
  /// **'Запази като копие'**
  String get saveCopy;

  /// No description provided for @saveCopyHint.
  ///
  /// In bg, this message translates to:
  /// **'Създава нов файл до оригинала.'**
  String get saveCopyHint;

  /// No description provided for @saving.
  ///
  /// In bg, this message translates to:
  /// **'Запазване...'**
  String get saving;

  /// No description provided for @discardChanges.
  ///
  /// In bg, this message translates to:
  /// **'Да се отхвърлят ли промените?'**
  String get discardChanges;

  /// No description provided for @rotateLeft.
  ///
  /// In bg, this message translates to:
  /// **'Завърти наляво'**
  String get rotateLeft;

  /// No description provided for @rotateRight.
  ///
  /// In bg, this message translates to:
  /// **'Завърти надясно'**
  String get rotateRight;

  /// No description provided for @flipHorizontal.
  ///
  /// In bg, this message translates to:
  /// **'Обърни хоризонтално'**
  String get flipHorizontal;

  /// No description provided for @flipVertical.
  ///
  /// In bg, this message translates to:
  /// **'Обърни вертикално'**
  String get flipVertical;

  /// No description provided for @toolRotate.
  ///
  /// In bg, this message translates to:
  /// **'Завъртане'**
  String get toolRotate;

  /// No description provided for @toolCrop.
  ///
  /// In bg, this message translates to:
  /// **'Изрязване'**
  String get toolCrop;

  /// No description provided for @toolAdjust.
  ///
  /// In bg, this message translates to:
  /// **'Корекции'**
  String get toolAdjust;

  /// No description provided for @cropFree.
  ///
  /// In bg, this message translates to:
  /// **'Свободно'**
  String get cropFree;

  /// No description provided for @brightness.
  ///
  /// In bg, this message translates to:
  /// **'Яркост'**
  String get brightness;

  /// No description provided for @contrast.
  ///
  /// In bg, this message translates to:
  /// **'Контраст'**
  String get contrast;

  /// No description provided for @saturation.
  ///
  /// In bg, this message translates to:
  /// **'Наситеност'**
  String get saturation;

  /// No description provided for @mute.
  ///
  /// In bg, this message translates to:
  /// **'Без звук'**
  String get mute;

  /// No description provided for @trimLength.
  ///
  /// In bg, this message translates to:
  /// **'Дължина {duration}'**
  String trimLength(String duration);

  /// No description provided for @pickMedia.
  ///
  /// In bg, this message translates to:
  /// **'Изберете снимки и видеа'**
  String get pickMedia;

  /// No description provided for @allPhotos.
  ///
  /// In bg, this message translates to:
  /// **'Всички снимки'**
  String get allPhotos;

  /// No description provided for @noDeviceMedia.
  ///
  /// In bg, this message translates to:
  /// **'На устройството няма снимки или видеа'**
  String get noDeviceMedia;

  /// No description provided for @uploadCount.
  ///
  /// In bg, this message translates to:
  /// **'Качи ({count})'**
  String uploadCount(int count);

  /// No description provided for @uploading.
  ///
  /// In bg, this message translates to:
  /// **'Качване'**
  String get uploading;

  /// No description provided for @uploadFinished.
  ///
  /// In bg, this message translates to:
  /// **'Качването приключи'**
  String get uploadFinished;

  /// No description provided for @uploadingFile.
  ///
  /// In bg, this message translates to:
  /// **'Файл {index} от {total}'**
  String uploadingFile(int index, int total);

  /// No description provided for @uploadErrors.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 грешка} other{{count} грешки}}'**
  String uploadErrors(int count);

  /// No description provided for @backupEnable.
  ///
  /// In bg, this message translates to:
  /// **'Резервно копиране на устройството'**
  String get backupEnable;

  /// No description provided for @backupNoAlbums.
  ///
  /// In bg, this message translates to:
  /// **'Изберете албуми за копиране'**
  String get backupNoAlbums;

  /// No description provided for @backupAlbumsSelected.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =0{Няма избрани албуми} =1{Избран е 1 албум} other{Избрани са {count} албума}}'**
  String backupAlbumsSelected(int count);

  /// No description provided for @chooseAlbums.
  ///
  /// In bg, this message translates to:
  /// **'Албуми за копиране'**
  String get chooseAlbums;

  /// No description provided for @chooseAlbumsHint.
  ///
  /// In bg, this message translates to:
  /// **'Снимките и видеата от избраните албуми се качват на сървъра ви.'**
  String get chooseAlbumsHint;

  /// No description provided for @backupTotal.
  ///
  /// In bg, this message translates to:
  /// **'На устройството'**
  String get backupTotal;

  /// No description provided for @backupDone.
  ///
  /// In bg, this message translates to:
  /// **'Копирани'**
  String get backupDone;

  /// No description provided for @backupRemaining.
  ///
  /// In bg, this message translates to:
  /// **'Остават'**
  String get backupRemaining;

  /// No description provided for @backupNow.
  ///
  /// In bg, this message translates to:
  /// **'Копирай сега'**
  String get backupNow;

  /// No description provided for @backupIdle.
  ///
  /// In bg, this message translates to:
  /// **'Готово за копиране'**
  String get backupIdle;

  /// No description provided for @backupCancelled.
  ///
  /// In bg, this message translates to:
  /// **'Копирането е отказано'**
  String get backupCancelled;

  /// No description provided for @backupFinished.
  ///
  /// In bg, this message translates to:
  /// **'Всичко е копирано'**
  String get backupFinished;

  /// No description provided for @backupFinishedErrors.
  ///
  /// In bg, this message translates to:
  /// **'Завършено с {count, plural, =1{1 грешка} other{{count} грешки}}'**
  String backupFinishedErrors(int count);

  /// No description provided for @backupFailed.
  ///
  /// In bg, this message translates to:
  /// **'Копирането е спряно: {reason}'**
  String backupFailed(String reason);

  /// No description provided for @backupAlreadyRunning.
  ///
  /// In bg, this message translates to:
  /// **'Вече тече копиране.'**
  String get backupAlreadyRunning;

  /// No description provided for @backupPhaseScanning.
  ///
  /// In bg, this message translates to:
  /// **'Сканиране на устройството...'**
  String get backupPhaseScanning;

  /// No description provided for @backupPhaseHashing.
  ///
  /// In bg, this message translates to:
  /// **'Подготовка на файлове {done} / {total}'**
  String backupPhaseHashing(int done, int total);

  /// No description provided for @backupPhaseChecking.
  ///
  /// In bg, this message translates to:
  /// **'Сравняване със сървъра...'**
  String get backupPhaseChecking;

  /// No description provided for @backupPhaseUploading.
  ///
  /// In bg, this message translates to:
  /// **'Качване {done} / {total}'**
  String backupPhaseUploading(int done, int total);

  /// No description provided for @backupErrors.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 файл е неуспешен} other{{count} файла са неуспешни}}'**
  String backupErrors(int count);

  /// No description provided for @backupSettings.
  ///
  /// In bg, this message translates to:
  /// **'Настройки на копирането'**
  String get backupSettings;

  /// No description provided for @backupWifiOnly.
  ///
  /// In bg, this message translates to:
  /// **'Само през Wi-Fi'**
  String get backupWifiOnly;

  /// No description provided for @backupChargingOnly.
  ///
  /// In bg, this message translates to:
  /// **'Само при зареждане'**
  String get backupChargingOnly;

  /// No description provided for @backupIncludeVideos.
  ///
  /// In bg, this message translates to:
  /// **'Включи видеата'**
  String get backupIncludeVideos;

  /// No description provided for @backupBackground.
  ///
  /// In bg, this message translates to:
  /// **'Копиране във фонов режим'**
  String get backupBackground;

  /// No description provided for @backupBackgroundHint.
  ///
  /// In bg, this message translates to:
  /// **'Работи периодично и при затворено приложение. Точното време се определя от системата.'**
  String get backupBackgroundHint;

  /// No description provided for @deviceName.
  ///
  /// In bg, this message translates to:
  /// **'Име на устройството'**
  String get deviceName;

  /// No description provided for @backupTarget.
  ///
  /// In bg, this message translates to:
  /// **'Папка на сървъра'**
  String get backupTarget;

  /// No description provided for @backupFolderName.
  ///
  /// In bg, this message translates to:
  /// **'Име на папката за копия'**
  String get backupFolderName;

  /// No description provided for @constraintsNotMet.
  ///
  /// In bg, this message translates to:
  /// **'Условията за копиране не са изпълнени'**
  String get constraintsNotMet;

  /// No description provided for @notOnWifi.
  ///
  /// In bg, this message translates to:
  /// **'Не сте свързани към Wi-Fi.'**
  String get notOnWifi;

  /// No description provided for @notCharging.
  ///
  /// In bg, this message translates to:
  /// **'Устройството не се зарежда.'**
  String get notCharging;

  /// No description provided for @runAnyway.
  ///
  /// In bg, this message translates to:
  /// **'Продължи въпреки това'**
  String get runAnyway;

  /// No description provided for @backupNotifTitle.
  ///
  /// In bg, this message translates to:
  /// **'Копиране на PhotoRack'**
  String get backupNotifTitle;

  /// No description provided for @backupNotifChannel.
  ///
  /// In bg, this message translates to:
  /// **'Напредък на копирането'**
  String get backupNotifChannel;

  /// No description provided for @backupNotifUploading.
  ///
  /// In bg, this message translates to:
  /// **'Качени {done} от {total}'**
  String backupNotifUploading(int done, int total);

  /// No description provided for @backupNotifDone.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 файл е копиран} other{{count} файла са копирани}}'**
  String backupNotifDone(int count);

  /// No description provided for @backupNotifDoneErrors.
  ///
  /// In bg, this message translates to:
  /// **'{count} копирани, {errors} неуспешни'**
  String backupNotifDoneErrors(int count, int errors);

  /// No description provided for @backupNotifFailed.
  ///
  /// In bg, this message translates to:
  /// **'Копирането е спряно. Ще опита отново по-късно.'**
  String get backupNotifFailed;

  /// No description provided for @favorites.
  ///
  /// In bg, this message translates to:
  /// **'Любими'**
  String get favorites;

  /// No description provided for @favoritesEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Още няма любими'**
  String get favoritesEmpty;

  /// No description provided for @favoritesEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Докоснете сърцето на снимка или папка, за да я добавите тук.'**
  String get favoritesEmptyHint;

  /// No description provided for @searchFieldHint.
  ///
  /// In bg, this message translates to:
  /// **'Име на файл, папка или камера'**
  String get searchFieldHint;

  /// No description provided for @searchHint.
  ///
  /// In bg, this message translates to:
  /// **'Търсете по име или изберете филтър'**
  String get searchHint;

  /// No description provided for @searchNoResults.
  ///
  /// In bg, this message translates to:
  /// **'Няма резултати'**
  String get searchNoResults;

  /// No description provided for @typeImages.
  ///
  /// In bg, this message translates to:
  /// **'Снимки'**
  String get typeImages;

  /// No description provided for @typeVideos.
  ///
  /// In bg, this message translates to:
  /// **'Видеа'**
  String get typeVideos;

  /// No description provided for @dateRange.
  ///
  /// In bg, this message translates to:
  /// **'Период'**
  String get dateRange;

  /// No description provided for @memories.
  ///
  /// In bg, this message translates to:
  /// **'Спомени'**
  String get memories;

  /// No description provided for @memoriesEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Днес няма спомени'**
  String get memoriesEmpty;

  /// No description provided for @memoriesEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Снимките от този ден в предишни години се показват тук.'**
  String get memoriesEmptyHint;

  /// No description provided for @sharedWithMe.
  ///
  /// In bg, this message translates to:
  /// **'Споделени с мен'**
  String get sharedWithMe;

  /// No description provided for @sharedByMe.
  ///
  /// In bg, this message translates to:
  /// **'Споделени от мен'**
  String get sharedByMe;

  /// No description provided for @sharedEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Още няма споделени папки'**
  String get sharedEmpty;

  /// No description provided for @sharedEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Папките, споделени с вас, се показват тук.'**
  String get sharedEmptyHint;

  /// No description provided for @trash.
  ///
  /// In bg, this message translates to:
  /// **'Кошче'**
  String get trash;

  /// No description provided for @trashEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Кошчето е празно'**
  String get trashEmpty;

  /// No description provided for @trashEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Изтритите елементи остават тук, докато бъдат премахнати окончателно.'**
  String get trashEmptyHint;

  /// No description provided for @restore.
  ///
  /// In bg, this message translates to:
  /// **'Възстанови'**
  String get restore;

  /// No description provided for @restoredItems.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 елемент е възстановен} other{{count} елемента са възстановени}}'**
  String restoredItems(int count);

  /// No description provided for @deleteForever.
  ///
  /// In bg, this message translates to:
  /// **'Изтрий окончателно'**
  String get deleteForever;

  /// No description provided for @emptyTrash.
  ///
  /// In bg, this message translates to:
  /// **'Изпразни кошчето'**
  String get emptyTrash;

  /// No description provided for @emptyTrashConfirm.
  ///
  /// In bg, this message translates to:
  /// **'Да се изтрие ли окончателно всичко в кошчето?'**
  String get emptyTrashConfirm;

  /// No description provided for @purgeConfirm.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{Да се изтрие ли окончателно 1 елемент?} other{Да се изтрият ли окончателно {count} елемента?}}'**
  String purgeConfirm(int count);

  /// No description provided for @cannotUndo.
  ///
  /// In bg, this message translates to:
  /// **'Това действие е необратимо.'**
  String get cannotUndo;

  /// No description provided for @settings.
  ///
  /// In bg, this message translates to:
  /// **'Настройки'**
  String get settings;

  /// No description provided for @settingsServer.
  ///
  /// In bg, this message translates to:
  /// **'Сървър'**
  String get settingsServer;

  /// No description provided for @settingsAccount.
  ///
  /// In bg, this message translates to:
  /// **'Акаунт'**
  String get settingsAccount;

  /// No description provided for @settingsLibrary.
  ///
  /// In bg, this message translates to:
  /// **'Библиотека'**
  String get settingsLibrary;

  /// No description provided for @settingsAppearance.
  ///
  /// In bg, this message translates to:
  /// **'Външен вид'**
  String get settingsAppearance;

  /// No description provided for @settingsStorage.
  ///
  /// In bg, this message translates to:
  /// **'Съхранение'**
  String get settingsStorage;

  /// No description provided for @changePassword.
  ///
  /// In bg, this message translates to:
  /// **'Смяна на паролата'**
  String get changePassword;

  /// No description provided for @newPassword.
  ///
  /// In bg, this message translates to:
  /// **'Нова парола'**
  String get newPassword;

  /// No description provided for @repeatPassword.
  ///
  /// In bg, this message translates to:
  /// **'Повторете новата парола'**
  String get repeatPassword;

  /// No description provided for @passwordMin.
  ///
  /// In bg, this message translates to:
  /// **'Поне 10 символа'**
  String get passwordMin;

  /// No description provided for @passwordsDiffer.
  ///
  /// In bg, this message translates to:
  /// **'Паролите не съвпадат'**
  String get passwordsDiffer;

  /// No description provided for @passwordChanged.
  ///
  /// In bg, this message translates to:
  /// **'Паролата е сменена. Останалите сесии са прекратени.'**
  String get passwordChanged;

  /// No description provided for @twoFaOn.
  ///
  /// In bg, this message translates to:
  /// **'Включено'**
  String get twoFaOn;

  /// No description provided for @twoFaOff.
  ///
  /// In bg, this message translates to:
  /// **'Изключено'**
  String get twoFaOff;

  /// No description provided for @twoFaEnable.
  ///
  /// In bg, this message translates to:
  /// **'Включване на двуфакторно удостоверяване'**
  String get twoFaEnable;

  /// No description provided for @twoFaDisable.
  ///
  /// In bg, this message translates to:
  /// **'Изключване на двуфакторно удостоверяване'**
  String get twoFaDisable;

  /// No description provided for @twoFaDisabled.
  ///
  /// In bg, this message translates to:
  /// **'Двуфакторното удостоверяване е изключено'**
  String get twoFaDisabled;

  /// No description provided for @regenerateRecovery.
  ///
  /// In bg, this message translates to:
  /// **'Генерирай нови кодове за възстановяване'**
  String get regenerateRecovery;

  /// No description provided for @sessions.
  ///
  /// In bg, this message translates to:
  /// **'Активни сесии'**
  String get sessions;

  /// No description provided for @thisDevice.
  ///
  /// In bg, this message translates to:
  /// **'Това устройство'**
  String get thisDevice;

  /// No description provided for @lastSeen.
  ///
  /// In bg, this message translates to:
  /// **'Последна активност'**
  String get lastSeen;

  /// No description provided for @revoke.
  ///
  /// In bg, this message translates to:
  /// **'Прекрати сесията'**
  String get revoke;

  /// No description provided for @visibilityFilter.
  ///
  /// In bg, this message translates to:
  /// **'Видими типове файлове'**
  String get visibilityFilter;

  /// No description provided for @visibilityHint.
  ///
  /// In bg, this message translates to:
  /// **'Скритите файлове остават на сървъра и никога не се изтриват. Просто не се показват.'**
  String get visibilityHint;

  /// No description provided for @visibilityCustom.
  ///
  /// In bg, this message translates to:
  /// **'{count} разширения са видими'**
  String visibilityCustom(int count);

  /// No description provided for @presetAll.
  ///
  /// In bg, this message translates to:
  /// **'Всички'**
  String get presetAll;

  /// No description provided for @presetOnlyJpeg.
  ///
  /// In bg, this message translates to:
  /// **'Само JPEG'**
  String get presetOnlyJpeg;

  /// No description provided for @presetNoRaw.
  ///
  /// In bg, this message translates to:
  /// **'Без RAW'**
  String get presetNoRaw;

  /// No description provided for @catImages.
  ///
  /// In bg, this message translates to:
  /// **'Изображения'**
  String get catImages;

  /// No description provided for @catRaw.
  ///
  /// In bg, this message translates to:
  /// **'RAW снимки'**
  String get catRaw;

  /// No description provided for @catVideos.
  ///
  /// In bg, this message translates to:
  /// **'Видеа'**
  String get catVideos;

  /// No description provided for @extCount.
  ///
  /// In bg, this message translates to:
  /// **'{visible} от {total}'**
  String extCount(int visible, int total);

  /// No description provided for @hideRawDuplicates.
  ///
  /// In bg, this message translates to:
  /// **'Скрий RAW дубликатите'**
  String get hideRawDuplicates;

  /// No description provided for @hideRawDuplicatesHint.
  ///
  /// In bg, this message translates to:
  /// **'Когато има JPEG и RAW със същото име, показвай само JPEG.'**
  String get hideRawDuplicatesHint;

  /// No description provided for @defaultView.
  ///
  /// In bg, this message translates to:
  /// **'Начален екран'**
  String get defaultView;

  /// No description provided for @language.
  ///
  /// In bg, this message translates to:
  /// **'Език'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In bg, this message translates to:
  /// **'Тема'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In bg, this message translates to:
  /// **'Системна'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In bg, this message translates to:
  /// **'Светла'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In bg, this message translates to:
  /// **'Тъмна'**
  String get themeDark;

  /// No description provided for @clearCache.
  ///
  /// In bg, this message translates to:
  /// **'Изчисти кеша на изображенията'**
  String get clearCache;

  /// No description provided for @cacheCleared.
  ///
  /// In bg, this message translates to:
  /// **'Кешът е изчистен'**
  String get cacheCleared;

  /// No description provided for @resetBackupState.
  ///
  /// In bg, this message translates to:
  /// **'Нулирай състоянието на копирането'**
  String get resetBackupState;

  /// No description provided for @resetBackupStateHint.
  ///
  /// In bg, this message translates to:
  /// **'Забравя кои файлове са копирани. Файловете, които вече са на сървъра, се разпознават отново и нищо не се качва два пъти.'**
  String get resetBackupStateHint;

  /// No description provided for @errBadRequest.
  ///
  /// In bg, this message translates to:
  /// **'Невалидна заявка.'**
  String get errBadRequest;

  /// No description provided for @errUnauthorized.
  ///
  /// In bg, this message translates to:
  /// **'Сесията е изтекла или данните за вход са грешни.'**
  String get errUnauthorized;

  /// No description provided for @errMfaRequired.
  ///
  /// In bg, this message translates to:
  /// **'Нужен е код за двуфакторно удостоверяване.'**
  String get errMfaRequired;

  /// No description provided for @errMfaEnrollment.
  ///
  /// In bg, this message translates to:
  /// **'Първо настройте двуфакторно удостоверяване.'**
  String get errMfaEnrollment;

  /// No description provided for @errConflict.
  ///
  /// In bg, this message translates to:
  /// **'Конфликт: елемент със същото име или състояние вече съществува.'**
  String get errConflict;

  /// No description provided for @errTooLarge.
  ///
  /// In bg, this message translates to:
  /// **'Файлът е твърде голям.'**
  String get errTooLarge;

  /// No description provided for @errInternal.
  ///
  /// In bg, this message translates to:
  /// **'Грешка в сървъра. Опитайте отново по-късно.'**
  String get errInternal;

  /// No description provided for @errFacesDisabled.
  ///
  /// In bg, this message translates to:
  /// **'Разпознаването на лица не е включено на сървъра.'**
  String get errFacesDisabled;

  /// No description provided for @rightsTitle.
  ///
  /// In bg, this message translates to:
  /// **'Права'**
  String get rightsTitle;

  /// No description provided for @rightRead.
  ///
  /// In bg, this message translates to:
  /// **'Преглед и сваляне'**
  String get rightRead;

  /// No description provided for @rightCreate.
  ///
  /// In bg, this message translates to:
  /// **'Добавяне на файлове'**
  String get rightCreate;

  /// No description provided for @rightEdit.
  ///
  /// In bg, this message translates to:
  /// **'Редактиране'**
  String get rightEdit;

  /// No description provided for @rightMove.
  ///
  /// In bg, this message translates to:
  /// **'Преместване и преименуване'**
  String get rightMove;

  /// No description provided for @rightDelete.
  ///
  /// In bg, this message translates to:
  /// **'Изтриване'**
  String get rightDelete;

  /// No description provided for @rightShare.
  ///
  /// In bg, this message translates to:
  /// **'Споделяне с връзка'**
  String get rightShare;

  /// No description provided for @presetViewer.
  ///
  /// In bg, this message translates to:
  /// **'Наблюдател'**
  String get presetViewer;

  /// No description provided for @presetContributor.
  ///
  /// In bg, this message translates to:
  /// **'Сътрудник'**
  String get presetContributor;

  /// No description provided for @presetEditor.
  ///
  /// In bg, this message translates to:
  /// **'Редактор'**
  String get presetEditor;

  /// No description provided for @presetManager.
  ///
  /// In bg, this message translates to:
  /// **'Мениджър'**
  String get presetManager;

  /// No description provided for @presetCustom.
  ///
  /// In bg, this message translates to:
  /// **'По избор'**
  String get presetCustom;

  /// No description provided for @traverseOnlyTitle.
  ///
  /// In bg, this message translates to:
  /// **'Нямате достъп до тази папка'**
  String get traverseOnlyTitle;

  /// No description provided for @traverseOnlyHint.
  ///
  /// In bg, this message translates to:
  /// **'Можете да преминете само към подпапките, до които имате достъп.'**
  String get traverseOnlyHint;

  /// No description provided for @noRightsHere.
  ///
  /// In bg, this message translates to:
  /// **'Нямате право на това действие тук.'**
  String get noRightsHere;

  /// No description provided for @shareFolderTitle.
  ///
  /// In bg, this message translates to:
  /// **'Споделяне на папка'**
  String get shareFolderTitle;

  /// No description provided for @shareWithUserTab.
  ///
  /// In bg, this message translates to:
  /// **'Потребител'**
  String get shareWithUserTab;

  /// No description provided for @shareWithGroupTab.
  ///
  /// In bg, this message translates to:
  /// **'Група'**
  String get shareWithGroupTab;

  /// No description provided for @searchGroups.
  ///
  /// In bg, this message translates to:
  /// **'Търсене на групи'**
  String get searchGroups;

  /// No description provided for @noGroups.
  ///
  /// In bg, this message translates to:
  /// **'Няма намерени групи'**
  String get noGroups;

  /// No description provided for @viaGroup.
  ///
  /// In bg, this message translates to:
  /// **'чрез групата {name}'**
  String viaGroup(String name);

  /// No description provided for @shareRightsUpdated.
  ///
  /// In bg, this message translates to:
  /// **'Правата са обновени'**
  String get shareRightsUpdated;

  /// No description provided for @groupLabel.
  ///
  /// In bg, this message translates to:
  /// **'Група: {name}'**
  String groupLabel(String name);

  /// No description provided for @sharedByOwner.
  ///
  /// In bg, this message translates to:
  /// **'от {owner}'**
  String sharedByOwner(String owner);

  /// No description provided for @albums.
  ///
  /// In bg, this message translates to:
  /// **'Албуми'**
  String get albums;

  /// No description provided for @albumsMine.
  ///
  /// In bg, this message translates to:
  /// **'Мои'**
  String get albumsMine;

  /// No description provided for @albumsShared.
  ///
  /// In bg, this message translates to:
  /// **'Споделени с мен'**
  String get albumsShared;

  /// No description provided for @albumsEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Още нямате албуми'**
  String get albumsEmpty;

  /// No description provided for @albumsEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Създайте албум и добавете снимки от всякакви папки.'**
  String get albumsEmptyHint;

  /// No description provided for @newAlbum.
  ///
  /// In bg, this message translates to:
  /// **'Нов албум'**
  String get newAlbum;

  /// No description provided for @albumName.
  ///
  /// In bg, this message translates to:
  /// **'Име на албум'**
  String get albumName;

  /// No description provided for @albumCreated.
  ///
  /// In bg, this message translates to:
  /// **'Албумът е създаден'**
  String get albumCreated;

  /// No description provided for @albumEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Албумът е празен'**
  String get albumEmpty;

  /// No description provided for @albumEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Добавете снимки от хронологията или от папките.'**
  String get albumEmptyHint;

  /// No description provided for @addToAlbum.
  ///
  /// In bg, this message translates to:
  /// **'Добави в албум'**
  String get addToAlbum;

  /// No description provided for @chooseAlbum.
  ///
  /// In bg, this message translates to:
  /// **'Изберете албум'**
  String get chooseAlbum;

  /// No description provided for @addedToAlbum.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 елемент е добавен в албума} other{{count} елемента са добавени в албума}}'**
  String addedToAlbum(int count);

  /// No description provided for @removeFromAlbum.
  ///
  /// In bg, this message translates to:
  /// **'Премахни от албума'**
  String get removeFromAlbum;

  /// No description provided for @removedFromAlbum.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 елемент е премахнат от албума} other{{count} елемента са премахнати от албума}}'**
  String removedFromAlbum(int count);

  /// No description provided for @removeFromAlbumConfirm.
  ///
  /// In bg, this message translates to:
  /// **'Да се премахнат ли от албума? Файловете остават непроменени.'**
  String get removeFromAlbumConfirm;

  /// No description provided for @renameAlbum.
  ///
  /// In bg, this message translates to:
  /// **'Преименувай албума'**
  String get renameAlbum;

  /// No description provided for @deleteAlbum.
  ///
  /// In bg, this message translates to:
  /// **'Изтрий албума'**
  String get deleteAlbum;

  /// No description provided for @deleteAlbumConfirm.
  ///
  /// In bg, this message translates to:
  /// **'Да се изтрие ли албумът \"{name}\"? Файловете остават непроменени.'**
  String deleteAlbumConfirm(String name);

  /// No description provided for @shareAlbum.
  ///
  /// In bg, this message translates to:
  /// **'Сподели албума'**
  String get shareAlbum;

  /// No description provided for @albumPublicLink.
  ///
  /// In bg, this message translates to:
  /// **'Публична връзка към албума'**
  String get albumPublicLink;

  /// No description provided for @albumOwnerLabel.
  ///
  /// In bg, this message translates to:
  /// **'Собственик: {name}'**
  String albumOwnerLabel(String name);

  /// No description provided for @albumPermView.
  ///
  /// In bg, this message translates to:
  /// **'Само преглед'**
  String get albumPermView;

  /// No description provided for @albumPermWrite.
  ///
  /// In bg, this message translates to:
  /// **'Може да добавя и премахва'**
  String get albumPermWrite;

  /// No description provided for @inAlbums.
  ///
  /// In bg, this message translates to:
  /// **'В албуми'**
  String get inAlbums;

  /// No description provided for @albumDownload.
  ///
  /// In bg, this message translates to:
  /// **'Свали албума като ZIP'**
  String get albumDownload;

  /// No description provided for @setAsCover.
  ///
  /// In bg, this message translates to:
  /// **'Задай като корица'**
  String get setAsCover;

  /// No description provided for @coverSet.
  ///
  /// In bg, this message translates to:
  /// **'Корицата е сменена'**
  String get coverSet;

  /// No description provided for @people.
  ///
  /// In bg, this message translates to:
  /// **'Хора'**
  String get people;

  /// No description provided for @peopleEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Още няма разпознати хора'**
  String get peopleEmpty;

  /// No description provided for @peopleEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Лицата се групират автоматично, след като снимките бъдат обработени.'**
  String get peopleEmptyHint;

  /// No description provided for @personUnnamed.
  ///
  /// In bg, this message translates to:
  /// **'Без име'**
  String get personUnnamed;

  /// No description provided for @renamePerson.
  ///
  /// In bg, this message translates to:
  /// **'Задай име'**
  String get renamePerson;

  /// No description provided for @personName.
  ///
  /// In bg, this message translates to:
  /// **'Име'**
  String get personName;

  /// No description provided for @mergePerson.
  ///
  /// In bg, this message translates to:
  /// **'Обедини с...'**
  String get mergePerson;

  /// No description provided for @mergeChoose.
  ///
  /// In bg, this message translates to:
  /// **'Изберете човек за обединяване'**
  String get mergeChoose;

  /// No description provided for @mergeDone.
  ///
  /// In bg, this message translates to:
  /// **'Хората са обединени'**
  String get mergeDone;

  /// No description provided for @mergeConfirm.
  ///
  /// In bg, this message translates to:
  /// **'Да се обединят ли \"{source}\" в \"{target}\"?'**
  String mergeConfirm(String source, String target);

  /// No description provided for @hidePerson.
  ///
  /// In bg, this message translates to:
  /// **'Скрий този човек'**
  String get hidePerson;

  /// No description provided for @unhidePerson.
  ///
  /// In bg, this message translates to:
  /// **'Покажи този човек'**
  String get unhidePerson;

  /// No description provided for @showHiddenPeople.
  ///
  /// In bg, this message translates to:
  /// **'Покажи скритите'**
  String get showHiddenPeople;

  /// No description provided for @facesCount.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 лице} other{{count} лица}}'**
  String facesCount(int count);

  /// No description provided for @facesInPhoto.
  ///
  /// In bg, this message translates to:
  /// **'Лица на снимката'**
  String get facesInPhoto;

  /// No description provided for @assignFace.
  ///
  /// In bg, this message translates to:
  /// **'Смени човека'**
  String get assignFace;

  /// No description provided for @assignFaceNew.
  ///
  /// In bg, this message translates to:
  /// **'Нов човек...'**
  String get assignFaceNew;

  /// No description provided for @unassignFace.
  ///
  /// In bg, this message translates to:
  /// **'Премахни от човека'**
  String get unassignFace;

  /// No description provided for @faceUpdated.
  ///
  /// In bg, this message translates to:
  /// **'Лицето е обновено'**
  String get faceUpdated;

  /// No description provided for @noFaces.
  ///
  /// In bg, this message translates to:
  /// **'Няма разпознати лица'**
  String get noFaces;

  /// No description provided for @choosePerson.
  ///
  /// In bg, this message translates to:
  /// **'Изберете човек'**
  String get choosePerson;

  /// No description provided for @places.
  ///
  /// In bg, this message translates to:
  /// **'Места'**
  String get places;

  /// No description provided for @map.
  ///
  /// In bg, this message translates to:
  /// **'Карта'**
  String get map;

  /// No description provided for @mapEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Няма снимки с GPS координати'**
  String get mapEmpty;

  /// No description provided for @placesEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Още няма места'**
  String get placesEmpty;

  /// No description provided for @placesEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Местата се определят от GPS координатите на снимките.'**
  String get placesEmptyHint;

  /// No description provided for @geonamesAttribution.
  ///
  /// In bg, this message translates to:
  /// **'Имена на места: GeoNames (CC BY 4.0)'**
  String get geonamesAttribution;

  /// No description provided for @osmAttribution.
  ///
  /// In bg, this message translates to:
  /// **'© OpenStreetMap contributors'**
  String get osmAttribution;

  /// No description provided for @openPlaces.
  ///
  /// In bg, this message translates to:
  /// **'Виж по места'**
  String get openPlaces;

  /// No description provided for @mapPhotosHere.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 снимка} other{{count} снимки}}'**
  String mapPhotosHere(int count);

  /// No description provided for @placeCities.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 град} other{{count} града}}'**
  String placeCities(int count);

  /// No description provided for @placeLabel.
  ///
  /// In bg, this message translates to:
  /// **'Място'**
  String get placeLabel;

  /// No description provided for @previous.
  ///
  /// In bg, this message translates to:
  /// **'Предишна'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In bg, this message translates to:
  /// **'Следваща'**
  String get next;

  /// No description provided for @zoomIn.
  ///
  /// In bg, this message translates to:
  /// **'Увеличи'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In bg, this message translates to:
  /// **'Намали'**
  String get zoomOut;

  /// No description provided for @zoomFit.
  ///
  /// In bg, this message translates to:
  /// **'По размер на екрана'**
  String get zoomFit;

  /// No description provided for @slideshowPlay.
  ///
  /// In bg, this message translates to:
  /// **'Старт на слайдшоу'**
  String get slideshowPlay;

  /// No description provided for @slideshowPause.
  ///
  /// In bg, this message translates to:
  /// **'Пауза на слайдшоуто'**
  String get slideshowPause;

  /// No description provided for @slideshowInterval.
  ///
  /// In bg, this message translates to:
  /// **'Интервал на слайдшоуто'**
  String get slideshowInterval;

  /// No description provided for @secondsN.
  ///
  /// In bg, this message translates to:
  /// **'{n} с'**
  String secondsN(int n);

  /// No description provided for @filmstrip.
  ///
  /// In bg, this message translates to:
  /// **'Лента с миниатюри'**
  String get filmstrip;

  /// No description provided for @rotated.
  ///
  /// In bg, this message translates to:
  /// **'Снимката е завъртяна'**
  String get rotated;

  /// No description provided for @viewerCounter.
  ///
  /// In bg, this message translates to:
  /// **'{index} / {total}'**
  String viewerCounter(int index, int total);

  /// No description provided for @closeInfo.
  ///
  /// In bg, this message translates to:
  /// **'Затвори'**
  String get closeInfo;

  /// No description provided for @copiedTo.
  ///
  /// In bg, this message translates to:
  /// **'Копирано'**
  String get copiedTo;

  /// No description provided for @downloadOriginal.
  ///
  /// In bg, this message translates to:
  /// **'Свали оригинала'**
  String get downloadOriginal;

  /// No description provided for @renamedOk.
  ///
  /// In bg, this message translates to:
  /// **'Преименувано'**
  String get renamedOk;

  /// No description provided for @dateChanged.
  ///
  /// In bg, this message translates to:
  /// **'Датата е променена'**
  String get dateChanged;

  /// No description provided for @viewerHelp.
  ///
  /// In bg, this message translates to:
  /// **'Стрелки: навигация. Интервал: слайдшоу или пауза. Esc: затваряне.'**
  String get viewerHelp;

  /// No description provided for @zoomYears.
  ///
  /// In bg, this message translates to:
  /// **'Години'**
  String get zoomYears;

  /// No description provided for @zoomMonths.
  ///
  /// In bg, this message translates to:
  /// **'Месеци'**
  String get zoomMonths;

  /// No description provided for @zoomDays.
  ///
  /// In bg, this message translates to:
  /// **'Дни'**
  String get zoomDays;

  /// No description provided for @timelineZoom.
  ///
  /// In bg, this message translates to:
  /// **'Мащаб на хронологията'**
  String get timelineZoom;

  /// No description provided for @updateAvailable.
  ///
  /// In bg, this message translates to:
  /// **'Налична е нова версия'**
  String get updateAvailable;

  /// No description provided for @updateBody.
  ///
  /// In bg, this message translates to:
  /// **'Версия {version} е готова за инсталиране (инсталирана: {current}).'**
  String updateBody(String version, String current);

  /// No description provided for @updateDownload.
  ///
  /// In bg, this message translates to:
  /// **'Изтегли и инсталирай'**
  String get updateDownload;

  /// No description provided for @updateLater.
  ///
  /// In bg, this message translates to:
  /// **'По-късно'**
  String get updateLater;

  /// No description provided for @checkUpdates.
  ///
  /// In bg, this message translates to:
  /// **'Провери за обновления'**
  String get checkUpdates;

  /// No description provided for @upToDate.
  ///
  /// In bg, this message translates to:
  /// **'Използвате последната версия'**
  String get upToDate;

  /// No description provided for @updateDownloading.
  ///
  /// In bg, this message translates to:
  /// **'Изтегляне на обновление...'**
  String get updateDownloading;

  /// No description provided for @updateVerifyFailed.
  ///
  /// In bg, this message translates to:
  /// **'Контролната сума не съвпада. Обновлението е отхвърлено.'**
  String get updateVerifyFailed;

  /// No description provided for @updateInstallFailed.
  ///
  /// In bg, this message translates to:
  /// **'Инсталаторът не може да бъде стартиран: {reason}'**
  String updateInstallFailed(String reason);

  /// No description provided for @updateIosLink.
  ///
  /// In bg, this message translates to:
  /// **'Отвори връзката за iOS'**
  String get updateIosLink;

  /// No description provided for @updateUnavailable.
  ///
  /// In bg, this message translates to:
  /// **'Сървърът няма публикувано приложение.'**
  String get updateUnavailable;

  /// No description provided for @appVersionLabel.
  ///
  /// In bg, this message translates to:
  /// **'Версия на приложението'**
  String get appVersionLabel;

  /// No description provided for @updatePermission.
  ///
  /// In bg, this message translates to:
  /// **'Разрешете инсталиране от този източник и опитайте отново.'**
  String get updatePermission;

  /// No description provided for @moreCount.
  ///
  /// In bg, this message translates to:
  /// **'още {count}'**
  String moreCount(int count);

  /// No description provided for @selectionNoRights.
  ///
  /// In bg, this message translates to:
  /// **'Някои елементи не позволяват това действие.'**
  String get selectionNoRights;

  /// No description provided for @reorderKeyboardHint.
  ///
  /// In bg, this message translates to:
  /// **'Използвайте стрелките за навигация.'**
  String get reorderKeyboardHint;

  /// No description provided for @scopeLibrary.
  ///
  /// In bg, this message translates to:
  /// **'Цялата библиотека'**
  String get scopeLibrary;

  /// No description provided for @allUsers.
  ///
  /// In bg, this message translates to:
  /// **'Всички потребители'**
  String get allUsers;

  /// No description provided for @allUsersHint.
  ///
  /// In bg, this message translates to:
  /// **'Личните пространства на всички'**
  String get allUsersHint;

  /// No description provided for @privateSpaceBanner.
  ///
  /// In bg, this message translates to:
  /// **'Разглеждате личното пространство на друг потребител. Достъпът се записва в журнала.'**
  String get privateSpaceBanner;

  /// No description provided for @settingsPrivacy.
  ///
  /// In bg, this message translates to:
  /// **'Поверителност'**
  String get settingsPrivacy;

  /// No description provided for @fullAccessInactiveTitle.
  ///
  /// In bg, this message translates to:
  /// **'Пълният достъп е неактивен'**
  String get fullAccessInactiveTitle;

  /// No description provided for @fullAccessInactiveHint.
  ///
  /// In bg, this message translates to:
  /// **'Профилът ви има пълен достъп, но той действа само при включена двустепенна проверка (2FA). Включете 2FA, за да го активирате.'**
  String get fullAccessInactiveHint;

  /// No description provided for @fullAccessYouHave.
  ///
  /// In bg, this message translates to:
  /// **'Имате пълен достъп'**
  String get fullAccessYouHave;

  /// No description provided for @fullAccessYouHaveHint.
  ///
  /// In bg, this message translates to:
  /// **'Виждате и можете да променяте личните пространства на всички потребители. Влизането в тях се записва в журнала.'**
  String get fullAccessYouHaveHint;

  /// No description provided for @privacyWhoCanSee.
  ///
  /// In bg, this message translates to:
  /// **'Кой може да вижда всички лични пространства'**
  String get privacyWhoCanSee;

  /// No description provided for @privacyWhoCanSeeHint.
  ///
  /// In bg, this message translates to:
  /// **'Тези профили имат пълен достъп до библиотеката, включително до личните пространства на всички потребители.'**
  String get privacyWhoCanSeeHint;

  /// No description provided for @privacyNobody.
  ///
  /// In bg, this message translates to:
  /// **'Няма такива профили'**
  String get privacyNobody;

  /// No description provided for @privacyActive.
  ///
  /// In bg, this message translates to:
  /// **'активен'**
  String get privacyActive;

  /// No description provided for @privacyDormant.
  ///
  /// In bg, this message translates to:
  /// **'неактивен (без 2FA)'**
  String get privacyDormant;

  /// No description provided for @backupVaultBlocked.
  ///
  /// In bg, this message translates to:
  /// **'Архивирането е спряно: папката за архив е вътре в заключена папка (сейф). Изберете друга папка за архив.'**
  String get backupVaultBlocked;

  /// No description provided for @biometricDisabled.
  ///
  /// In bg, this message translates to:
  /// **'Отключването с отпечатък/лице е изключено'**
  String get biometricDisabled;

  /// No description provided for @biometricEnableBody.
  ///
  /// In bg, this message translates to:
  /// **'Отключвайте тази папка с отпечатък или лице на това устройство вместо с парола. Ключът се пази в защитения хардуер на устройството и се отключва само след биометрично удостоверяване.'**
  String get biometricEnableBody;

  /// No description provided for @biometricEnableFailed.
  ///
  /// In bg, this message translates to:
  /// **'Неуспешно включване на биометрично отключване'**
  String get biometricEnableFailed;

  /// No description provided for @biometricEnableTitle.
  ///
  /// In bg, this message translates to:
  /// **'Да включа ли отключване с отпечатък/лице на това устройство?'**
  String get biometricEnableTitle;

  /// No description provided for @biometricEnabled.
  ///
  /// In bg, this message translates to:
  /// **'Отключването с отпечатък/лице е включено'**
  String get biometricEnabled;

  /// No description provided for @biometricEnabledOnDevice.
  ///
  /// In bg, this message translates to:
  /// **'Включено на това устройство'**
  String get biometricEnabledOnDevice;

  /// No description provided for @biometricFailed.
  ///
  /// In bg, this message translates to:
  /// **'Биометричното отключване не успя. Използвайте паролата.'**
  String get biometricFailed;

  /// No description provided for @biometricInvalidated.
  ///
  /// In bg, this message translates to:
  /// **'Биометричните данни са променени и запазеният ключ е анулиран. Отключете с парола; след това можете отново да включите биометричното отключване.'**
  String get biometricInvalidated;

  /// No description provided for @biometricLockedOut.
  ///
  /// In bg, this message translates to:
  /// **'Твърде много неуспешни опити. Използвайте паролата.'**
  String get biometricLockedOut;

  /// No description provided for @biometricOffHint.
  ///
  /// In bg, this message translates to:
  /// **'Отключване с отпечатък или лице на това устройство'**
  String get biometricOffHint;

  /// No description provided for @biometricPromptTitle.
  ///
  /// In bg, this message translates to:
  /// **'Отключване на {name}'**
  String biometricPromptTitle(String name);

  /// No description provided for @biometricRevoked.
  ///
  /// In bg, this message translates to:
  /// **'Това устройство е премахнато от папката на сървъра. Отключете с парола.'**
  String get biometricRevoked;

  /// No description provided for @biometricUnlock.
  ///
  /// In bg, this message translates to:
  /// **'Отключване с отпечатък / лице'**
  String get biometricUnlock;

  /// No description provided for @compactLayout.
  ///
  /// In bg, this message translates to:
  /// **'Компактен изглед'**
  String get compactLayout;

  /// No description provided for @compactLayoutHint.
  ///
  /// In bg, this message translates to:
  /// **'По-малки разстояния, по-гъсти списъци и ленти'**
  String get compactLayoutHint;

  /// No description provided for @confirmDeleteSelection.
  ///
  /// In bg, this message translates to:
  /// **'Да преместя {summary} в кошчето?'**
  String confirmDeleteSelection(String summary);

  /// No description provided for @daysAgo.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{преди 1 ден} other{преди {count} дни}}'**
  String daysAgo(int count);

  /// No description provided for @hoursAgo.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{преди 1 час} other{преди {count} часа}}'**
  String hoursAgo(int count);

  /// No description provided for @minutesAgo.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{преди 1 минута} other{преди {count} минути}}'**
  String minutesAgo(int count);

  /// No description provided for @justNow.
  ///
  /// In bg, this message translates to:
  /// **'Току-що'**
  String get justNow;

  /// No description provided for @deletePermanently.
  ///
  /// In bg, this message translates to:
  /// **'Изтрий окончателно'**
  String get deletePermanently;

  /// No description provided for @dontAskAgain.
  ///
  /// In bg, this message translates to:
  /// **'Не питай отново'**
  String get dontAskAgain;

  /// No description provided for @enable.
  ///
  /// In bg, this message translates to:
  /// **'Включи'**
  String get enable;

  /// No description provided for @notNow.
  ///
  /// In bg, this message translates to:
  /// **'Не сега'**
  String get notNow;

  /// No description provided for @encryptNow.
  ///
  /// In bg, this message translates to:
  /// **'Криптирай сега'**
  String get encryptNow;

  /// No description provided for @errUseVaultApi.
  ///
  /// In bg, this message translates to:
  /// **'Тази папка е заключена; отворете я от списъка с папки.'**
  String get errUseVaultApi;

  /// No description provided for @errVaultBadSecret.
  ///
  /// In bg, this message translates to:
  /// **'Грешна парола или ключ за възстановяване.'**
  String get errVaultBadSecret;

  /// No description provided for @errVaultBusy.
  ///
  /// In bg, this message translates to:
  /// **'Папката се криптира или декриптира. Опитайте отново, когато приключи.'**
  String get errVaultBusy;

  /// No description provided for @errVaultLocked.
  ///
  /// In bg, this message translates to:
  /// **'Папката е заключена. Първо я отключете.'**
  String get errVaultLocked;

  /// No description provided for @foldersAndItems.
  ///
  /// In bg, this message translates to:
  /// **'{folders} и {items}'**
  String foldersAndItems(String folders, String items);

  /// No description provided for @foldersN.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 папка} other{{count} папки}}'**
  String foldersN(int count);

  /// No description provided for @itemsN.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 елемент} other{{count} елемента}}'**
  String itemsN(int count);

  /// No description provided for @importCount.
  ///
  /// In bg, this message translates to:
  /// **'Импортирай ({count})'**
  String importCount(int count);

  /// No description provided for @lastUsed.
  ///
  /// In bg, this message translates to:
  /// **'Последно използвано'**
  String get lastUsed;

  /// No description provided for @leavesVaultTitle.
  ///
  /// In bg, this message translates to:
  /// **'Това изважда файловете от заключената папка'**
  String get leavesVaultTitle;

  /// No description provided for @leavesVaultBody.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{Декриптираната снимка ще бъде записана} other{{count} декриптирани снимки ще бъдат записани}} извън заключената папка и вече няма да е защитена от нея.'**
  String leavesVaultBody(int count);

  /// No description provided for @lockBgImmediately.
  ///
  /// In bg, this message translates to:
  /// **'Веднага'**
  String get lockBgImmediately;

  /// No description provided for @lockBgOneMinute.
  ///
  /// In bg, this message translates to:
  /// **'След 1 минута'**
  String get lockBgOneMinute;

  /// No description provided for @lockBgServer.
  ///
  /// In bg, this message translates to:
  /// **'Според таймаута на сървъра'**
  String get lockBgServer;

  /// No description provided for @lockOnBackground.
  ///
  /// In bg, this message translates to:
  /// **'Заключване при минимизиране на приложението'**
  String get lockOnBackground;

  /// No description provided for @lockThisFolder.
  ///
  /// In bg, this message translates to:
  /// **'Заключи тази папка'**
  String get lockThisFolder;

  /// No description provided for @lockFolderTitle.
  ///
  /// In bg, this message translates to:
  /// **'Заключване на \"{name}\"'**
  String lockFolderTitle(String name);

  /// No description provided for @lockFolderIntro.
  ///
  /// In bg, this message translates to:
  /// **'Папката става сейф: съдържанието ѝ се криптира на сървъра и само вие можете да я отворите.'**
  String get lockFolderIntro;

  /// No description provided for @lockConseq1.
  ///
  /// In bg, this message translates to:
  /// **'Снимките в нея изчезват от лентата, търсенето, картата, местата, хората, спомените и любимите.'**
  String get lockConseq1;

  /// No description provided for @lockConseq2.
  ///
  /// In bg, this message translates to:
  /// **'Не може да се споделя, да има връзки или да се добавя към албуми. Първо трябва да махнете съществуващите споделяния и връзки.'**
  String get lockConseq2;

  /// No description provided for @lockConseq3.
  ///
  /// In bg, this message translates to:
  /// **'Администраторите и потребителите с пълен достъп не могат да я отворят.'**
  String get lockConseq3;

  /// No description provided for @lockConseq4.
  ///
  /// In bg, this message translates to:
  /// **'Ако загубите и паролата, и ключа за възстановяване, съдържанието не може да се възстанови.'**
  String get lockConseq4;

  /// No description provided for @lockConseq5.
  ///
  /// In bg, this message translates to:
  /// **'Съществуващото съдържание се криптира на заден план; папката е само за четене, докато приключи.'**
  String get lockConseq5;

  /// No description provided for @minutesN.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 минута} other{{count} минути}}'**
  String minutesN(int count);

  /// No description provided for @passwordsDontMatch.
  ///
  /// In bg, this message translates to:
  /// **'Паролите не съвпадат'**
  String get passwordsDontMatch;

  /// No description provided for @recoveryKey.
  ///
  /// In bg, this message translates to:
  /// **'Ключ за възстановяване'**
  String get recoveryKey;

  /// No description provided for @recoveryKeyExplain.
  ///
  /// In bg, this message translates to:
  /// **'Този ключ за възстановяване отключва папката, ако забравите паролата. Показва се само веднъж. Запазете го на сигурно място, извън този телефон.'**
  String get recoveryKeyExplain;

  /// No description provided for @recoveryKeyFileHeader.
  ///
  /// In bg, this message translates to:
  /// **'PhotoRack ключ за възстановяване на \"{name}\"'**
  String recoveryKeyFileHeader(String name);

  /// No description provided for @recoveryKeySavedConfirm.
  ///
  /// In bg, this message translates to:
  /// **'Запазих ключа за възстановяване'**
  String get recoveryKeySavedConfirm;

  /// No description provided for @recoveryKeyTitle.
  ///
  /// In bg, this message translates to:
  /// **'Ключ за възстановяване'**
  String get recoveryKeyTitle;

  /// No description provided for @required.
  ///
  /// In bg, this message translates to:
  /// **'Задължително'**
  String get required;

  /// No description provided for @revokeAccess.
  ///
  /// In bg, this message translates to:
  /// **'Премахни'**
  String get revokeAccess;

  /// No description provided for @revokeOthersAction.
  ///
  /// In bg, this message translates to:
  /// **'Изход от всички други сесии'**
  String get revokeOthersAction;

  /// No description provided for @revokeOthersBody.
  ///
  /// In bg, this message translates to:
  /// **'Всички други устройства и браузъри, влезли в профила ви, ще трябва да влязат отново.'**
  String get revokeOthersBody;

  /// No description provided for @revokeOthersTitle.
  ///
  /// In bg, this message translates to:
  /// **'Изход от всички други сесии?'**
  String get revokeOthersTitle;

  /// No description provided for @revokedOthers.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =0{Няма други активни сесии} =1{1 сесия е прекратена} other{{count} сесии са прекратени}}'**
  String revokedOthers(int count);

  /// No description provided for @runInBackground.
  ///
  /// In bg, this message translates to:
  /// **'Продължи на заден план'**
  String get runInBackground;

  /// No description provided for @saveFile.
  ///
  /// In bg, this message translates to:
  /// **'Запази файл'**
  String get saveFile;

  /// No description provided for @sessionApiClient.
  ///
  /// In bg, this message translates to:
  /// **'API клиент'**
  String get sessionApiClient;

  /// No description provided for @sessionApp.
  ///
  /// In bg, this message translates to:
  /// **'Приложение PhotoRack'**
  String get sessionApp;

  /// No description provided for @sessionAppOn.
  ///
  /// In bg, this message translates to:
  /// **'Приложение PhotoRack на {device}'**
  String sessionAppOn(String device);

  /// No description provided for @sessionBrowserOn.
  ///
  /// In bg, this message translates to:
  /// **'{browser} на {os}'**
  String sessionBrowserOn(String browser, String os);

  /// No description provided for @sessionWeb.
  ///
  /// In bg, this message translates to:
  /// **'Уеб браузър'**
  String get sessionWeb;

  /// No description provided for @strengthEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Въведете парола'**
  String get strengthEmpty;

  /// No description provided for @strengthWeak.
  ///
  /// In bg, this message translates to:
  /// **'Слаба'**
  String get strengthWeak;

  /// No description provided for @strengthFair.
  ///
  /// In bg, this message translates to:
  /// **'Средна'**
  String get strengthFair;

  /// No description provided for @strengthGood.
  ///
  /// In bg, this message translates to:
  /// **'Добра'**
  String get strengthGood;

  /// No description provided for @strengthStrong.
  ///
  /// In bg, this message translates to:
  /// **'Силна'**
  String get strengthStrong;

  /// No description provided for @unlock.
  ///
  /// In bg, this message translates to:
  /// **'Отключи'**
  String get unlock;

  /// No description provided for @unlockTitle.
  ///
  /// In bg, this message translates to:
  /// **'Отключване на \"{name}\"'**
  String unlockTitle(String name);

  /// No description provided for @unlockWithBiometrics.
  ///
  /// In bg, this message translates to:
  /// **'Отключи с отпечатък / лице'**
  String get unlockWithBiometrics;

  /// No description provided for @usePassword.
  ///
  /// In bg, this message translates to:
  /// **'Използвай парола'**
  String get usePassword;

  /// No description provided for @useRecoveryKey.
  ///
  /// In bg, this message translates to:
  /// **'Използвай ключ за възстановяване'**
  String get useRecoveryKey;

  /// No description provided for @vaultAutoLock.
  ///
  /// In bg, this message translates to:
  /// **'Автоматично заключване'**
  String get vaultAutoLock;

  /// No description provided for @vaultAutoLockHint.
  ///
  /// In bg, this message translates to:
  /// **'Заключва се след толкова неактивност'**
  String get vaultAutoLockHint;

  /// No description provided for @vaultAutoLockIn.
  ///
  /// In bg, this message translates to:
  /// **'Автоматично заключване след {time}'**
  String vaultAutoLockIn(String time);

  /// No description provided for @vaultChangePassword.
  ///
  /// In bg, this message translates to:
  /// **'Смяна на парола'**
  String get vaultChangePassword;

  /// No description provided for @vaultCreating.
  ///
  /// In bg, this message translates to:
  /// **'Заключване на папката...'**
  String get vaultCreating;

  /// No description provided for @vaultCurrentPassword.
  ///
  /// In bg, this message translates to:
  /// **'Текуща парола'**
  String get vaultCurrentPassword;

  /// No description provided for @vaultDecryptAction.
  ///
  /// In bg, this message translates to:
  /// **'Декриптирай'**
  String get vaultDecryptAction;

  /// No description provided for @vaultDecryptBody.
  ///
  /// In bg, this message translates to:
  /// **'Цялото съдържание се декриптира и папката отново става обикновена. Ще е видима за хората, с които се споделя, и ще се индексира.'**
  String get vaultDecryptBody;

  /// No description provided for @vaultDecryptHint.
  ///
  /// In bg, this message translates to:
  /// **'Върни я към обикновена папка'**
  String get vaultDecryptHint;

  /// No description provided for @vaultDecryptTitle.
  ///
  /// In bg, this message translates to:
  /// **'Декриптиране и премахване на заключването'**
  String get vaultDecryptTitle;

  /// No description provided for @vaultDecrypted.
  ///
  /// In bg, this message translates to:
  /// **'Папката отново е обикновена'**
  String get vaultDecrypted;

  /// No description provided for @vaultDecrypting.
  ///
  /// In bg, this message translates to:
  /// **'Декриптиране...'**
  String get vaultDecrypting;

  /// No description provided for @vaultDeleteConfirmBody.
  ///
  /// In bg, this message translates to:
  /// **'Изтритите от заключена папка елементи НЕ отиват в кошчето. Това не може да се отмени.'**
  String get vaultDeleteConfirmBody;

  /// No description provided for @vaultDeleteConfirmTitle.
  ///
  /// In bg, this message translates to:
  /// **'Да изтрия ли окончателно {summary}?'**
  String vaultDeleteConfirmTitle(String summary);

  /// No description provided for @vaultDeleteFinalBody.
  ///
  /// In bg, this message translates to:
  /// **'\"{name}\" и ЦЯЛОТО ѝ съдържание ще бъдат унищожени. Няма кошче и връщане назад.'**
  String vaultDeleteFinalBody(String name);

  /// No description provided for @vaultDeleteFinalTitle.
  ///
  /// In bg, this message translates to:
  /// **'Да изтрия ли заключената папка завинаги?'**
  String get vaultDeleteFinalTitle;

  /// No description provided for @vaultDeleteHint.
  ///
  /// In bg, this message translates to:
  /// **'Унищожава папката и всичко в нея'**
  String get vaultDeleteHint;

  /// No description provided for @vaultDeleteNameMismatch.
  ///
  /// In bg, this message translates to:
  /// **'Името не съвпада'**
  String get vaultDeleteNameMismatch;

  /// No description provided for @vaultDeleteTitle.
  ///
  /// In bg, this message translates to:
  /// **'Изтриване завинаги'**
  String get vaultDeleteTitle;

  /// No description provided for @vaultDeleteTypeName.
  ///
  /// In bg, this message translates to:
  /// **'Въведете \"{name}\" за потвърждение'**
  String vaultDeleteTypeName(String name);

  /// No description provided for @vaultDeleted.
  ///
  /// In bg, this message translates to:
  /// **'{summary} е изтрито окончателно'**
  String vaultDeleted(String summary);

  /// No description provided for @vaultDeletedForever.
  ///
  /// In bg, this message translates to:
  /// **'Заключената папка е изтрита'**
  String get vaultDeletedForever;

  /// No description provided for @vaultDevices.
  ///
  /// In bg, this message translates to:
  /// **'Устройства с биометрично отключване'**
  String get vaultDevices;

  /// No description provided for @vaultEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Тази заключена папка е празна'**
  String get vaultEmpty;

  /// No description provided for @vaultEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Качете снимки или ги импортирайте от библиотеката.'**
  String get vaultEmptyHint;

  /// No description provided for @vaultEncrypting.
  ///
  /// In bg, this message translates to:
  /// **'Криптиране...'**
  String get vaultEncrypting;

  /// No description provided for @vaultExportBody.
  ///
  /// In bg, this message translates to:
  /// **'{summary} ще бъдат декриптирани в {dest}. Вече няма да са защитени.'**
  String vaultExportBody(String summary, String dest);

  /// No description provided for @vaultExportCopy.
  ///
  /// In bg, this message translates to:
  /// **'Копирай навън'**
  String get vaultExportCopy;

  /// No description provided for @vaultExportHere.
  ///
  /// In bg, this message translates to:
  /// **'Експортирай тук'**
  String get vaultExportHere;

  /// No description provided for @vaultExportMove.
  ///
  /// In bg, this message translates to:
  /// **'Премести навън'**
  String get vaultExportMove;

  /// No description provided for @vaultExportOut.
  ///
  /// In bg, this message translates to:
  /// **'Експорт в библиотеката...'**
  String get vaultExportOut;

  /// No description provided for @vaultExportTo.
  ///
  /// In bg, this message translates to:
  /// **'Експорт в папка'**
  String get vaultExportTo;

  /// No description provided for @vaultExportToDevice.
  ///
  /// In bg, this message translates to:
  /// **'Запази в галерията на устройството'**
  String get vaultExportToDevice;

  /// No description provided for @vaultExported.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 елемент е експортиран} other{{count} елемента са експортирани}}'**
  String vaultExported(int count);

  /// No description provided for @vaultExporting.
  ///
  /// In bg, this message translates to:
  /// **'Експортиране...'**
  String get vaultExporting;

  /// No description provided for @vaultImportCopy.
  ///
  /// In bg, this message translates to:
  /// **'Копирай (оригиналът остава)'**
  String get vaultImportCopy;

  /// No description provided for @vaultImportCopyHint.
  ///
  /// In bg, this message translates to:
  /// **'Некриптираният оригинал остава в библиотеката'**
  String get vaultImportCopyHint;

  /// No description provided for @vaultImportFromLibrary.
  ///
  /// In bg, this message translates to:
  /// **'Импорт от библиотеката'**
  String get vaultImportFromLibrary;

  /// No description provided for @vaultImportMove.
  ///
  /// In bg, this message translates to:
  /// **'Премести (препоръчително)'**
  String get vaultImportMove;

  /// No description provided for @vaultImportMoveHint.
  ///
  /// In bg, this message translates to:
  /// **'Оригиналът се премахва от библиотеката'**
  String get vaultImportMoveHint;

  /// No description provided for @vaultImportTitle.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{Импорт на 1 елемент} other{Импорт на {count} елемента}}'**
  String vaultImportTitle(int count);

  /// No description provided for @vaultImported.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 елемент е импортиран} other{{count} елемента са импортирани}}'**
  String vaultImported(int count);

  /// No description provided for @vaultImporting.
  ///
  /// In bg, this message translates to:
  /// **'Импортиране...'**
  String get vaultImporting;

  /// No description provided for @vaultJobFailed.
  ///
  /// In bg, this message translates to:
  /// **'Операцията не успя'**
  String get vaultJobFailed;

  /// No description provided for @vaultLockFolderAction.
  ///
  /// In bg, this message translates to:
  /// **'Заключи папката'**
  String get vaultLockFolderAction;

  /// No description provided for @vaultLockNow.
  ///
  /// In bg, this message translates to:
  /// **'Заключи сега'**
  String get vaultLockNow;

  /// No description provided for @vaultLocked.
  ///
  /// In bg, this message translates to:
  /// **'Заключена'**
  String get vaultLocked;

  /// No description provided for @vaultUnlocked.
  ///
  /// In bg, this message translates to:
  /// **'Отключена'**
  String get vaultUnlocked;

  /// No description provided for @vaultNewPassword.
  ///
  /// In bg, this message translates to:
  /// **'Нова парола'**
  String get vaultNewPassword;

  /// No description provided for @vaultNoDevices.
  ///
  /// In bg, this message translates to:
  /// **'Няма регистрирани устройства'**
  String get vaultNoDevices;

  /// No description provided for @vaultOwnerOnly.
  ///
  /// In bg, this message translates to:
  /// **'Само собственикът може да отвори тази заключена папка'**
  String get vaultOwnerOnly;

  /// No description provided for @vaultPassword.
  ///
  /// In bg, this message translates to:
  /// **'Парола'**
  String get vaultPassword;

  /// No description provided for @vaultPasswordChanged.
  ///
  /// In bg, this message translates to:
  /// **'Паролата е сменена'**
  String get vaultPasswordChanged;

  /// No description provided for @vaultPasswordConfirm.
  ///
  /// In bg, this message translates to:
  /// **'Потвърдете паролата'**
  String get vaultPasswordConfirm;

  /// No description provided for @vaultPasswordHint.
  ///
  /// In bg, this message translates to:
  /// **'Изберете силна парола от поне {min} символа. Ще ви трябва, за да отваряте папката.'**
  String vaultPasswordHint(int min);

  /// No description provided for @vaultPlaintextFound.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{В тази папка е намерен 1 некриптиран файл} other{В тази папка са намерени {count} некриптирани файла}}'**
  String vaultPlaintextFound(int count);

  /// No description provided for @vaultReadOnlyDuringJob.
  ///
  /// In bg, this message translates to:
  /// **'Папката е само за четене, докато това приключи.'**
  String get vaultReadOnlyDuringJob;

  /// No description provided for @vaultRevokeDeviceBody.
  ///
  /// In bg, this message translates to:
  /// **'Това устройство вече няма да може да отключва папката с биометрия.'**
  String get vaultRevokeDeviceBody;

  /// No description provided for @vaultRevokeDeviceTitle.
  ///
  /// In bg, this message translates to:
  /// **'Да премахна ли \"{name}\"?'**
  String vaultRevokeDeviceTitle(String name);

  /// No description provided for @vaultRootName.
  ///
  /// In bg, this message translates to:
  /// **'Заключена папка'**
  String get vaultRootName;

  /// No description provided for @vaultRotateKey.
  ///
  /// In bg, this message translates to:
  /// **'Нов ключ за възстановяване'**
  String get vaultRotateKey;

  /// No description provided for @vaultRotateKeyAction.
  ///
  /// In bg, this message translates to:
  /// **'Създай нов ключ'**
  String get vaultRotateKeyAction;

  /// No description provided for @vaultRotateKeyHint.
  ///
  /// In bg, this message translates to:
  /// **'Старият ключ спира да работи'**
  String get vaultRotateKeyHint;

  /// No description provided for @vaultSetPassword.
  ///
  /// In bg, this message translates to:
  /// **'Задайте парола'**
  String get vaultSetPassword;

  /// No description provided for @vaultSettings.
  ///
  /// In bg, this message translates to:
  /// **'Настройки на заключената папка'**
  String get vaultSettings;

  /// No description provided for @errInsufficientStorage.
  ///
  /// In bg, this message translates to:
  /// **'Сървърът няма достатъчно място. Освободете място на сървъра и опитайте отново.'**
  String get errInsufficientStorage;

  /// No description provided for @errVaultCorrupt.
  ///
  /// In bg, this message translates to:
  /// **'Тази папка е повредена и не може да бъде прочетена. Свържете се с администратора.'**
  String get errVaultCorrupt;

  /// No description provided for @vaultPasswordNeededTitle.
  ///
  /// In bg, this message translates to:
  /// **'Въведете паролата на папката, за да продължите'**
  String get vaultPasswordNeededTitle;

  /// No description provided for @mapTruncated.
  ///
  /// In bg, this message translates to:
  /// **'Показани са само най-новите 50 000 места'**
  String get mapTruncated;

  /// No description provided for @addToFavorites.
  ///
  /// In bg, this message translates to:
  /// **'Добави в любими'**
  String get addToFavorites;

  /// No description provided for @removeFromFavorites.
  ///
  /// In bg, this message translates to:
  /// **'Премахни от любими'**
  String get removeFromFavorites;

  /// No description provided for @favoritesFolders.
  ///
  /// In bg, this message translates to:
  /// **'Папки'**
  String get favoritesFolders;

  /// No description provided for @favoritesCardHint.
  ///
  /// In bg, this message translates to:
  /// **'Снимки, видеа и папки, които сте отбелязали'**
  String get favoritesCardHint;

  /// No description provided for @linkedFolders.
  ///
  /// In bg, this message translates to:
  /// **'Свързани папки'**
  String get linkedFolders;

  /// No description provided for @folderMissing.
  ///
  /// In bg, this message translates to:
  /// **'Липсва'**
  String get folderMissing;

  /// No description provided for @folderMissingHint.
  ///
  /// In bg, this message translates to:
  /// **'Тази папка вече не съществува.'**
  String get folderMissingHint;

  /// No description provided for @removeLink.
  ///
  /// In bg, this message translates to:
  /// **'Премахни връзката'**
  String get removeLink;

  /// No description provided for @removeLinkConfirm.
  ///
  /// In bg, this message translates to:
  /// **'Папката остава на мястото си; премахва се само връзката с албума. Снимките, добавени поотделно, остават в албума.'**
  String get removeLinkConfirm;

  /// No description provided for @linkRemoved.
  ///
  /// In bg, this message translates to:
  /// **'Връзката е премахната'**
  String get linkRemoved;

  /// No description provided for @albumFolderModeTitle.
  ///
  /// In bg, this message translates to:
  /// **'Как да се добавят папките'**
  String get albumFolderModeTitle;

  /// No description provided for @albumFolderLink.
  ///
  /// In bg, this message translates to:
  /// **'Свържи папката (новите снимки се появяват автоматично)'**
  String get albumFolderLink;

  /// No description provided for @albumFolderSnapshot.
  ///
  /// In bg, this message translates to:
  /// **'Само сегашните снимки'**
  String get albumFolderSnapshot;

  /// No description provided for @albumIncludeSubfolders.
  ///
  /// In bg, this message translates to:
  /// **'Включи подпапките'**
  String get albumIncludeSubfolders;

  /// No description provided for @folderLinkedToAlbum.
  ///
  /// In bg, this message translates to:
  /// **'{count, plural, =1{1 папка е свързана с албума} other{{count} папки са свързани с албума}}'**
  String folderLinkedToAlbum(int count);

  /// No description provided for @favoritesAddedFolders.
  ///
  /// In bg, this message translates to:
  /// **'Добавено в любими'**
  String get favoritesAddedFolders;

  /// No description provided for @favoritesRemovedFolders.
  ///
  /// In bg, this message translates to:
  /// **'Премахнато от любими'**
  String get favoritesRemovedFolders;

  /// No description provided for @favoritesFoldersEmptyHint.
  ///
  /// In bg, this message translates to:
  /// **'Докоснете сърцето на снимка или папка, за да я добавите тук.'**
  String get favoritesFoldersEmptyHint;

  /// No description provided for @serverTooOldWarning.
  ///
  /// In bg, this message translates to:
  /// **'Този сървър работи с PhotoRack {version}, по-стара от {min}, която приложението изисква. Някои функции може да не работят. Помолете администратора да обнови сървъра.'**
  String serverTooOldWarning(String version, String min);

  /// No description provided for @serverApiNewerWarning.
  ///
  /// In bg, this message translates to:
  /// **'Този сървър използва по-нов API, който приложението не разбира. Моля, обновете приложението.'**
  String get serverApiNewerWarning;

  /// No description provided for @storageUnavailableWarning.
  ///
  /// In bg, this message translates to:
  /// **'Сървърът в момента няма достъп до библиотеката със снимки. Разглеждането може да не работи и нищо не може да се променя, докато администратор не го поправи.'**
  String get storageUnavailableWarning;

  /// No description provided for @serverBuildLabel.
  ///
  /// In bg, this message translates to:
  /// **'Компилация на сървъра'**
  String get serverBuildLabel;

  /// No description provided for @folderCoverMenu.
  ///
  /// In bg, this message translates to:
  /// **'Корица на папка'**
  String get folderCoverMenu;

  /// No description provided for @folderCoverTitle.
  ///
  /// In bg, this message translates to:
  /// **'Корица на папка'**
  String get folderCoverTitle;

  /// No description provided for @folderCoverHint.
  ///
  /// In bg, this message translates to:
  /// **'Избери на коя папка снимката да е корица. Може да е всяка папка по клона ѝ, чак до началото на пространството.'**
  String get folderCoverHint;

  /// No description provided for @folderCoverCurrent.
  ///
  /// In bg, this message translates to:
  /// **'текуща'**
  String get folderCoverCurrent;

  /// No description provided for @folderCoverNone.
  ///
  /// In bg, this message translates to:
  /// **'Нямаш право да сменяш корицата на папките по този клон.'**
  String get folderCoverNone;

  /// No description provided for @folderCoverSet.
  ///
  /// In bg, this message translates to:
  /// **'Снимката вече е корица на „{name}“'**
  String folderCoverSet(String name);

  /// No description provided for @folderCoverReset.
  ///
  /// In bg, this message translates to:
  /// **'Автоматична корица'**
  String get folderCoverReset;

  /// No description provided for @folderCoverResetDone.
  ///
  /// In bg, this message translates to:
  /// **'„{name}“ отново е с автоматична корица'**
  String folderCoverResetDone(String name);

  /// No description provided for @findAlbum.
  ///
  /// In bg, this message translates to:
  /// **'Намерете албум'**
  String get findAlbum;

  /// No description provided for @backupCameraHint.
  ///
  /// In bg, this message translates to:
  /// **'Снимките и видеата от камерата (препоръчително)'**
  String get backupCameraHint;

  /// No description provided for @backupAllPhotosHint.
  ///
  /// In bg, this message translates to:
  /// **'Всичко на телефона: и скрийншоти, и изображения от Viber, WhatsApp и други приложения, и изтеглени файлове'**
  String get backupAllPhotosHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bg', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bg':
      return AppLocalizationsBg();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
