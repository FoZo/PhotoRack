// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bulgarian (`bg`).
class AppLocalizationsBg extends AppLocalizations {
  AppLocalizationsBg([String locale = 'bg']) : super(locale);

  @override
  String get languageName => 'Български';

  @override
  String get ok => 'Добре';

  @override
  String get cancel => 'Отказ';

  @override
  String get back => 'Назад';

  @override
  String get retry => 'Опитай отново';

  @override
  String get save => 'Запази';

  @override
  String get delete => 'Изтрий';

  @override
  String get create => 'Създай';

  @override
  String get copy => 'Копирай';

  @override
  String get copied => 'Копирано';

  @override
  String get share => 'Сподели';

  @override
  String get rename => 'Преименувай';

  @override
  String get edit => 'Редактирай';

  @override
  String get more => 'Още';

  @override
  String get info => 'Информация';

  @override
  String get done => 'Готово';

  @override
  String get never => 'Никога';

  @override
  String get select => 'Избери';

  @override
  String get selectAll => 'Избери всички';

  @override
  String get reset => 'Нулирай';

  @override
  String get discard => 'Отхвърли';

  @override
  String get continueLabel => 'Продължи';

  @override
  String get verify => 'Потвърди';

  @override
  String get date => 'Дата';

  @override
  String get folder => 'Папка';

  @override
  String get location => 'Местоположение';

  @override
  String get dimensions => 'Подробности';

  @override
  String get version => 'Версия';

  @override
  String get admin => 'администратор';

  @override
  String selectedCount(int count) {
    return '$count избрани';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента',
      one: '1 елемент',
      zero: 'Празна',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папки',
      one: '$count папка',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дни',
      one: '1 ден',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Хронология';

  @override
  String get navFolders => 'Папки';

  @override
  String get navBackup => 'Резервно копие';

  @override
  String get navMore => 'Още';

  @override
  String get errNetwork =>
      'Сървърът не може да бъде достигнат. Проверете връзката и адреса на сървъра.';

  @override
  String get errGeneric => 'Нещо се обърка.';

  @override
  String get errForbidden => 'Нямате права за това действие.';

  @override
  String get errNotFound => 'Не е намерено.';

  @override
  String get errQuota => 'Квотата за място е надвишена.';

  @override
  String get errUnsupported => 'Този тип файл не се поддържа.';

  @override
  String errTooMany(int seconds) {
    return 'Твърде много опити. Опитайте отново след $seconds с.';
  }

  @override
  String get errIpBlocked =>
      'Този адрес е блокиран от администратора на сървъра.';

  @override
  String get errIpNotAllowed =>
      'Този профил не може да се ползва от този адрес. Разрешените адреси се сменят в уеб приложението.';

  @override
  String get errCaptcha => 'Проверката при вход не успя. Опитайте отново.';

  @override
  String get errInvalidName =>
      'Невалидно име. Не използвайте \"/\" или точка в началото.';

  @override
  String get errInvalidUrl => 'Въведете валиден адрес на сървъра.';

  @override
  String get errNoToken => 'Сървърът не върна токен за сесия.';

  @override
  String get errGalleryPermission =>
      'Достъпът до галерията е отказан. Разрешете го от системните настройки.';

  @override
  String get galleryLimitedTitle => 'Приложението не вижда всички снимки';

  @override
  String get galleryLimitedText =>
      'Android му дава само избраните от вас снимки или нито една. За да изберете албуми и да се копира всичко, разрешете достъп до всички снимки: Разрешения > Снимки и видеоклипове > Разрешаване на всички.';

  @override
  String get connectToServer => 'Свържете се със сървъра си';

  @override
  String get connectHint => 'Въведете адреса на вашия PhotoRack сървър.';

  @override
  String get serverUrl => 'Адрес на сървъра';

  @override
  String get httpWarning =>
      'Тази връзка не е криптирана (http). Паролата и снимките ви могат да бъдат прихванати. Използвайте я само в доверена локална мрежа.';

  @override
  String get signIn => 'Вход';

  @override
  String get username => 'Потребителско име';

  @override
  String get password => 'Парола';

  @override
  String get showPassword => 'Покажи паролата';

  @override
  String get hidePassword => 'Скрий паролата';

  @override
  String get server2faNote => 'Този сървър изисква двуфакторно удостоверяване.';

  @override
  String get twoFaTitle => 'Двуфакторно удостоверяване';

  @override
  String get twoFaLoginHint =>
      'Въведете 6-цифрения код от приложението за удостоверяване или код за възстановяване.';

  @override
  String get twoFaCodeOrRecovery => 'Код или код за възстановяване';

  @override
  String get twoFaCode => '6-цифрен код';

  @override
  String get twoFaRequiredTitle => 'Настройте двуфакторно удостоверяване';

  @override
  String get twoFaRequiredBody =>
      'Сървърът изисква двуфакторно удостоверяване. Настройте го сега, за да продължите да ползвате PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'Потвърдете паролата си, за да генерирате тайна за приложението за удостоверяване.';

  @override
  String get twoFaScanInstructions =>
      'Сканирайте QR кода с приложение за удостоверяване или въведете тайния ключ ръчно. След това въведете 6-цифрения код.';

  @override
  String get twoFaSecretLabel => 'Таен ключ';

  @override
  String get verifyAndEnable => 'Потвърди и включи';

  @override
  String get currentPassword => 'Текуща парола';

  @override
  String get recoveryCodesTitle => 'Кодове за възстановяване';

  @override
  String get recoveryCodesHint =>
      'Пазете тези кодове на сигурно място. Всеки може да се ползва веднъж, ако загубите достъп до приложението за удостоверяване. Няма да бъдат показани отново.';

  @override
  String get recoverySaved => 'Запазих кодовете';

  @override
  String get logout => 'Изход';

  @override
  String get logoutConfirm => 'Изход от това устройство?';

  @override
  String get scope => 'Обхват';

  @override
  String get scopeAll => 'Всички снимки';

  @override
  String get scopePersonal => 'Лични';

  @override
  String get scopeShared => 'Споделени';

  @override
  String get search => 'Търсене';

  @override
  String get timelineEmpty => 'Още няма снимки';

  @override
  String get timelineEmptyHint =>
      'Качете снимки или включете резервното копиране, за да ги видите тук.';

  @override
  String get fastScroller => 'Бързо превъртане';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'Преди $years години',
      one: 'Преди 1 година',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Всички папки';

  @override
  String get newFolder => 'Нова папка';

  @override
  String get folderName => 'Име на папка';

  @override
  String get noSubfolders => 'Тук няма подпапки';

  @override
  String get folderEmpty => 'Тази папка е празна';

  @override
  String get folderEmptyHint => 'Качете снимки с бутона по-долу.';

  @override
  String get sort => 'Подредба';

  @override
  String get sortDate => 'Дата';

  @override
  String get sortName => 'Име';

  @override
  String get sortSize => 'Размер';

  @override
  String get ascending => 'възходящо';

  @override
  String get descending => 'низходящо';

  @override
  String get upload => 'Качи';

  @override
  String get uploadHere => 'Качи тук';

  @override
  String get moveTo => 'Премести в...';

  @override
  String get copyTo => 'Копирай в...';

  @override
  String get moveHere => 'Премести тук';

  @override
  String get copyHere => 'Копирай тук';

  @override
  String get shareWithUser => 'Сподели с потребител';

  @override
  String get searchUsers => 'Търсене на потребители';

  @override
  String get alreadySharedWith => 'Споделена с';

  @override
  String get stopSharing => 'Спри споделянето';

  @override
  String get permRead => 'Само четене';

  @override
  String get permWrite => 'Може да редактира';

  @override
  String sharedWith(String name) {
    return 'Споделено с $name';
  }

  @override
  String get createLink => 'Създай публична връзка';

  @override
  String get manageLinks => 'Публични връзки';

  @override
  String get linkCreated => 'Връзката е създадена';

  @override
  String get allowDownload => 'Позволи сваляне';

  @override
  String get linkExpires => 'Изтича';

  @override
  String get linkPasswordOptional => 'Парола (по избор)';

  @override
  String get passwordProtected => 'Защитена с парола';

  @override
  String get noLinks => 'Няма публични връзки за тази папка.';

  @override
  String get downloadZip => 'Свали като ZIP';

  @override
  String get preparingZip => 'Подготовка на ZIP архив...';

  @override
  String get downloading => 'Изтегляне...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Да се изтрият ли $count елемента?',
      one: 'Да се изтрие ли 1 елемент?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return 'Да се изтрие ли \"$name\"?';
  }

  @override
  String get deleteGoesToTrash =>
      'Елементите се преместват в кошчето и могат да бъдат възстановени.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента са преместени в кошчето',
      one: '1 елемент е преместен в кошчето',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента са преместени',
      one: '1 елемент е преместен',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента са копирани',
      one: '1 елемент е копиран',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return '$count неуспешни';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента са запазени в галерията',
      one: '1 елемент е запазен в галерията',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Запази на устройството';

  @override
  String get favorite => 'Любими';

  @override
  String get showInFolder => 'Покажи в папката';

  @override
  String get editDate => 'Промени датата';

  @override
  String get videoFailed =>
      'Видеото не може да бъде подготвено за възпроизвеждане.';

  @override
  String get videoWatch1080 => 'Гледане в 1080p';

  @override
  String videoProcessing(int percent) {
    return 'Подготовка на видеото... $percent%';
  }

  @override
  String get saveChanges => 'Запази промените';

  @override
  String get saveOverwrite => 'Замени оригинала';

  @override
  String get saveOverwriteHint => 'Оригиналът се премества в кошчето.';

  @override
  String get saveCopy => 'Запази като копие';

  @override
  String get saveCopyHint => 'Създава нов файл до оригинала.';

  @override
  String get saving => 'Запазване...';

  @override
  String get discardChanges => 'Да се отхвърлят ли промените?';

  @override
  String get rotateLeft => 'Завърти наляво';

  @override
  String get rotateRight => 'Завърти надясно';

  @override
  String get flipHorizontal => 'Обърни хоризонтално';

  @override
  String get flipVertical => 'Обърни вертикално';

  @override
  String get toolRotate => 'Завъртане';

  @override
  String get toolCrop => 'Изрязване';

  @override
  String get toolAdjust => 'Корекции';

  @override
  String get cropFree => 'Свободно';

  @override
  String get brightness => 'Яркост';

  @override
  String get contrast => 'Контраст';

  @override
  String get saturation => 'Наситеност';

  @override
  String get mute => 'Без звук';

  @override
  String trimLength(String duration) {
    return 'Дължина $duration';
  }

  @override
  String get pickMedia => 'Изберете снимки и видеа';

  @override
  String get allPhotos => 'Всички снимки';

  @override
  String get noDeviceMedia => 'На устройството няма снимки или видеа';

  @override
  String uploadCount(int count) {
    return 'Качи ($count)';
  }

  @override
  String get uploading => 'Качване';

  @override
  String get uploadFinished => 'Качването приключи';

  @override
  String uploadingFile(int index, int total) {
    return 'Файл $index от $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count грешки',
      one: '1 грешка',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Резервно копиране на устройството';

  @override
  String get backupNoAlbums => 'Изберете албуми за копиране';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Избрани са $count албума',
      one: 'Избран е 1 албум',
      zero: 'Няма избрани албуми',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Албуми за копиране';

  @override
  String get chooseAlbumsHint =>
      'Снимките и видеата от избраните албуми се качват на сървъра ви.';

  @override
  String get backupTotal => 'На устройството';

  @override
  String get backupDone => 'Копирани';

  @override
  String get backupRemaining => 'Остават';

  @override
  String get backupNow => 'Копирай сега';

  @override
  String get backupIdle => 'Готово за копиране';

  @override
  String get backupCancelled => 'Копирането е отказано';

  @override
  String get backupFinished => 'Всичко е копирано';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count грешки',
      one: '1 грешка',
    );
    return 'Завършено с $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Копирането е спряно: $reason';
  }

  @override
  String get backupAlreadyRunning => 'Вече тече копиране.';

  @override
  String get backupPhaseScanning => 'Сканиране на устройството...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Подготовка на файлове $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Сравняване със сървъра...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Качване $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файла са неуспешни',
      one: '1 файл е неуспешен',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Настройки на копирането';

  @override
  String get backupWifiOnly => 'Само през Wi-Fi';

  @override
  String get backupChargingOnly => 'Само при зареждане';

  @override
  String get backupIncludeVideos => 'Включи видеата';

  @override
  String get backupBackground => 'Копиране във фонов режим';

  @override
  String get backupBackgroundHint =>
      'Работи периодично и при затворено приложение. Точното време се определя от системата.';

  @override
  String get backupBatteryTitle => 'Android може да спира архивирането';

  @override
  String get backupBatteryText =>
      'Разрешете на PhotoRack да ползва батерията без ограничения, за да продължава архивирането при заключен екран и на заден план.';

  @override
  String get backupBatterySamsung =>
      'Samsung: отворете и Настройки → Батерия → Ограничения за използване във фонов режим и проверете, че PhotoRack не е в „Приложения в спящ режим“ или „Приложения в дълбок спящ режим“.';

  @override
  String get backupBatteryAllow => 'Разреши';

  @override
  String get backupBatterySettings => 'Настройки на приложението';

  @override
  String get deviceName => 'Име на устройството';

  @override
  String get backupTarget => 'Папка на сървъра';

  @override
  String get backupFolderName => 'Име на папката за копия';

  @override
  String get constraintsNotMet => 'Условията за копиране не са изпълнени';

  @override
  String get notOnWifi => 'Не сте свързани към Wi-Fi.';

  @override
  String get notCharging => 'Устройството не се зарежда.';

  @override
  String get runAnyway => 'Продължи въпреки това';

  @override
  String get backupNotifTitle => 'Копиране на PhotoRack';

  @override
  String get backupNotifChannel => 'Напредък на копирането';

  @override
  String backupNotifUploading(int done, int total) {
    return 'Качени $done от $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файла са копирани',
      one: '1 файл е копиран',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count копирани, $errors неуспешни';
  }

  @override
  String get backupNotifFailed =>
      'Копирането е спряно. Ще опита отново по-късно.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Копирането е спряно: $reason. Ще опита отново по-късно.';
  }

  @override
  String get favorites => 'Любими';

  @override
  String get favoritesEmpty => 'Още няма любими';

  @override
  String get favoritesEmptyHint =>
      'Докоснете сърцето на снимка или папка, за да я добавите тук.';

  @override
  String get searchFieldHint => 'Име на файл, папка или камера';

  @override
  String get searchHint => 'Търсете по име или изберете филтър';

  @override
  String get searchNoResults => 'Няма резултати';

  @override
  String get typeImages => 'Снимки';

  @override
  String get typeVideos => 'Видеа';

  @override
  String get typeAll => 'Всички';

  @override
  String get mediaTypeFilter => 'Вид';

  @override
  String get includeSubfolders => 'Включи подпапките';

  @override
  String get dateRange => 'Период';

  @override
  String get memories => 'Спомени';

  @override
  String get memoriesEmpty => 'Днес няма спомени';

  @override
  String get memoriesEmptyHint =>
      'Снимките от този ден в предишни години се показват тук.';

  @override
  String get sharedWithMe => 'Споделени с мен';

  @override
  String get sharedByMe => 'Споделени от мен';

  @override
  String get sharedEmpty => 'Още няма споделени папки';

  @override
  String get sharedEmptyHint => 'Папките, споделени с вас, се показват тук.';

  @override
  String get trash => 'Кошче';

  @override
  String get trashEmpty => 'Кошчето е празно';

  @override
  String get trashEmptyHint =>
      'Изтритите елементи остават тук, докато бъдат премахнати окончателно.';

  @override
  String get restore => 'Възстанови';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента са възстановени',
      one: '1 елемент е възстановен',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Изтрий окончателно';

  @override
  String get emptyTrash => 'Изпразни кошчето';

  @override
  String get emptyTrashConfirm =>
      'Да се изтрие ли окончателно всичко в кошчето?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Да се изтрият ли окончателно $count елемента?',
      one: 'Да се изтрие ли окончателно 1 елемент?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'Това действие е необратимо.';

  @override
  String get settings => 'Настройки';

  @override
  String get settingsServer => 'Сървър';

  @override
  String get settingsAccount => 'Акаунт';

  @override
  String get settingsLibrary => 'Библиотека';

  @override
  String get settingsAppearance => 'Външен вид';

  @override
  String get settingsStorage => 'Съхранение';

  @override
  String get changePassword => 'Смяна на паролата';

  @override
  String get newPassword => 'Нова парола';

  @override
  String get repeatPassword => 'Повторете новата парола';

  @override
  String get passwordMin => 'Поне 10 символа';

  @override
  String get passwordsDiffer => 'Паролите не съвпадат';

  @override
  String get passwordChanged =>
      'Паролата е сменена. Останалите сесии са прекратени.';

  @override
  String get twoFaOn => 'Включено';

  @override
  String get twoFaOff => 'Изключено';

  @override
  String get twoFaEnable => 'Включване на двуфакторно удостоверяване';

  @override
  String get twoFaDisable => 'Изключване на двуфакторно удостоверяване';

  @override
  String get twoFaDisabled => 'Двуфакторното удостоверяване е изключено';

  @override
  String get regenerateRecovery => 'Генерирай нови кодове за възстановяване';

  @override
  String get sessions => 'Активни сесии';

  @override
  String get thisDevice => 'Това устройство';

  @override
  String get lastSeen => 'Последна активност';

  @override
  String get revoke => 'Прекрати сесията';

  @override
  String get visibilityFilter => 'Видими типове файлове';

  @override
  String get visibilityHint =>
      'Скритите файлове остават на сървъра и никога не се изтриват. Просто не се показват.';

  @override
  String visibilityCustom(int count) {
    return '$count разширения са видими';
  }

  @override
  String get presetAll => 'Всички';

  @override
  String get presetOnlyJpeg => 'Само JPEG';

  @override
  String get presetNoRaw => 'Без RAW';

  @override
  String get catImages => 'Изображения';

  @override
  String get catRaw => 'RAW снимки';

  @override
  String get catVideos => 'Видеа';

  @override
  String extCount(int visible, int total) {
    return '$visible от $total';
  }

  @override
  String get rawPairs => 'Снимки с RAW файл';

  @override
  String get rawPairsHint =>
      'Когато RAW файл и JPEG, HEIC, PNG или друго изображение имат едно и също име в една папка, показвай:';

  @override
  String get rawPairsJpeg =>
      'Изображението (JPEG, HEIC, ...), а RAW файлът е за изтегляне';

  @override
  String get rawPairsRaw => 'RAW файла';

  @override
  String get rawPairsBoth => 'И двата файла';

  @override
  String get defaultView => 'Начален екран';

  @override
  String get language => 'Език';

  @override
  String get theme => 'Тема';

  @override
  String get themeSystem => 'Системна';

  @override
  String get themeLight => 'Светла';

  @override
  String get themeDark => 'Тъмна';

  @override
  String get clearCache => 'Изчисти кеша на изображенията';

  @override
  String get cacheCleared => 'Кешът е изчистен';

  @override
  String get resetBackupState => 'Нулирай състоянието на копирането';

  @override
  String get resetBackupStateHint =>
      'Забравя кои файлове са копирани. Файловете, които вече са на сървъра, се разпознават отново и нищо не се качва два пъти.';

  @override
  String get errBadRequest => 'Невалидна заявка.';

  @override
  String get errUnauthorized =>
      'Сесията е изтекла или данните за вход са грешни.';

  @override
  String get errMfaRequired => 'Нужен е код за двуфакторно удостоверяване.';

  @override
  String get errMfaEnrollment => 'Първо настройте двуфакторно удостоверяване.';

  @override
  String get errConflict =>
      'Конфликт: елемент със същото име или състояние вече съществува.';

  @override
  String get errTooLarge => 'Файлът е твърде голям.';

  @override
  String get errInternal => 'Грешка в сървъра. Опитайте отново по-късно.';

  @override
  String get errFacesDisabled =>
      'Разпознаването на лица не е включено на сървъра.';

  @override
  String get rightsTitle => 'Права';

  @override
  String get rightRead => 'Преглед и сваляне';

  @override
  String get rightCreate => 'Добавяне на файлове';

  @override
  String get rightEdit => 'Редактиране';

  @override
  String get rightMove => 'Преместване и преименуване';

  @override
  String get rightDelete => 'Изтриване';

  @override
  String get rightShare => 'Споделяне с връзка';

  @override
  String get presetViewer => 'Наблюдател';

  @override
  String get presetContributor => 'Сътрудник';

  @override
  String get presetEditor => 'Редактор';

  @override
  String get presetManager => 'Мениджър';

  @override
  String get presetCustom => 'По избор';

  @override
  String get traverseOnlyTitle => 'Нямате достъп до тази папка';

  @override
  String get traverseOnlyHint =>
      'Можете да преминете само към подпапките, до които имате достъп.';

  @override
  String get noRightsHere => 'Нямате право на това действие тук.';

  @override
  String get shareFolderTitle => 'Споделяне на папка';

  @override
  String get shareWithUserTab => 'Потребител';

  @override
  String get shareWithGroupTab => 'Група';

  @override
  String get searchGroups => 'Търсене на групи';

  @override
  String get noGroups => 'Няма намерени групи';

  @override
  String viaGroup(String name) {
    return 'чрез групата $name';
  }

  @override
  String get shareRightsUpdated => 'Правата са обновени';

  @override
  String groupLabel(String name) {
    return 'Група: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'от $owner';
  }

  @override
  String get albums => 'Албуми';

  @override
  String get albumsMine => 'Мои';

  @override
  String get albumsShared => 'Споделени с мен';

  @override
  String get albumsEmpty => 'Още нямате албуми';

  @override
  String get albumsEmptyHint =>
      'Създайте албум и добавете снимки от всякакви папки.';

  @override
  String get newAlbum => 'Нов албум';

  @override
  String get albumName => 'Име на албум';

  @override
  String get albumCreated => 'Албумът е създаден';

  @override
  String get albumEmpty => 'Албумът е празен';

  @override
  String get albumEmptyHint =>
      'Добавете снимки от хронологията или от папките.';

  @override
  String get addToAlbum => 'Добави в албум';

  @override
  String get chooseAlbum => 'Изберете албум';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента са добавени в албума',
      one: '1 елемент е добавен в албума',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Премахни от албума';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента са премахнати от албума',
      one: '1 елемент е премахнат от албума',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Да се премахнат ли от албума? Файловете остават непроменени.';

  @override
  String get renameAlbum => 'Преименувай албума';

  @override
  String get deleteAlbum => 'Изтрий албума';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Да се изтрие ли албумът \"$name\"? Файловете остават непроменени.';
  }

  @override
  String get shareAlbum => 'Сподели албума';

  @override
  String get albumPublicLink => 'Публична връзка към албума';

  @override
  String albumOwnerLabel(String name) {
    return 'Собственик: $name';
  }

  @override
  String get albumPermView => 'Само преглед';

  @override
  String get albumPermWrite => 'Може да добавя и премахва';

  @override
  String get inAlbums => 'В албуми';

  @override
  String get albumDownload => 'Свали албума като ZIP';

  @override
  String get setAsCover => 'Задай като корица';

  @override
  String get coverSet => 'Корицата е сменена';

  @override
  String get people => 'Хора';

  @override
  String get peopleEmpty => 'Още няма разпознати хора';

  @override
  String get peopleEmptyHint =>
      'Лицата се групират автоматично, след като снимките бъдат обработени.';

  @override
  String get personUnnamed => 'Без име';

  @override
  String get personSimilarTitle => 'Може би е същият човек';

  @override
  String get personSimilarMerge => 'Слей';

  @override
  String get personSimilarNot => 'Не е';

  @override
  String get peopleShowUnnamed => 'Покажи неименуваните';

  @override
  String get peopleNoNamed => 'Все още няма именувани хора';

  @override
  String get peopleNoNamedHint =>
      'Дай имена на хората, за да ги виждаш тук. Останалите също са намерени: покажи ги с „Покажи неименуваните“.';

  @override
  String get personSortNewest => 'Първо най-новите';

  @override
  String get personSortOldest => 'Първо най-старите';

  @override
  String get personSortAlbum => 'По албуми';

  @override
  String get personSortFolder => 'По папки';

  @override
  String get personNoAlbum => 'Не са в албум';

  @override
  String get personNoFolder => 'Само чрез споделени албуми';

  @override
  String get personGroupOrder => 'Подредба на групите';

  @override
  String get personGroupName => 'По име';

  @override
  String get personGroupCount => 'Първо с най-много снимки';

  @override
  String get renamePerson => 'Задай име';

  @override
  String get personName => 'Име';

  @override
  String get mergePerson => 'Обедини с...';

  @override
  String get mergeChoose => 'Изберете човек за обединяване';

  @override
  String get peopleActionsHint =>
      'Докоснете човек, за да видите снимките му. Задръжте, за да му дадете име, да го обедините или скриете.';

  @override
  String get mergeDone => 'Хората са обединени';

  @override
  String mergeConfirm(String source, String target) {
    return 'Да се обединят ли \"$source\" в \"$target\"?';
  }

  @override
  String get hidePerson => 'Скрий този човек';

  @override
  String get unhidePerson => 'Покажи този човек';

  @override
  String get showHiddenPeople => 'Покажи скритите';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count лица',
      one: '1 лице',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Лица на снимката';

  @override
  String get assignFace => 'Смени човека';

  @override
  String get assignFaceNew => 'Нов човек...';

  @override
  String get unassignFace => 'Премахни от човека';

  @override
  String get faceUpdated => 'Лицето е обновено';

  @override
  String get noFaces => 'Няма разпознати лица';

  @override
  String get choosePerson => 'Изберете човек';

  @override
  String get places => 'Места';

  @override
  String get map => 'Карта';

  @override
  String get mapEmpty => 'Няма снимки с GPS координати';

  @override
  String get placesEmpty => 'Още няма места';

  @override
  String get placesEmptyHint =>
      'Местата се определят от GPS координатите на снимките.';

  @override
  String get geonamesAttribution => 'Имена на места: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© OpenStreetMap contributors';

  @override
  String get openPlaces => 'Виж по места';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count снимки',
      one: '1 снимка',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count града',
      one: '1 град',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Място';

  @override
  String get previous => 'Предишна';

  @override
  String get next => 'Следваща';

  @override
  String get zoomIn => 'Увеличи';

  @override
  String get zoomOut => 'Намали';

  @override
  String get zoomFit => 'По размер на екрана';

  @override
  String get slideshowPlay => 'Старт на слайдшоу';

  @override
  String get slideshowPause => 'Пауза на слайдшоуто';

  @override
  String get slideshowInterval => 'Интервал на слайдшоуто';

  @override
  String secondsN(int n) {
    return '$n с';
  }

  @override
  String get filmstrip => 'Лента с миниатюри';

  @override
  String get rotated => 'Снимката е завъртяна';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Затвори';

  @override
  String get copiedTo => 'Копирано';

  @override
  String get downloadOriginal => 'Свали оригинала';

  @override
  String get renamedOk => 'Преименувано';

  @override
  String get dateChanged => 'Датата е променена';

  @override
  String get viewerHelp =>
      'Стрелки: навигация. Интервал: слайдшоу или пауза. Esc: затваряне.';

  @override
  String get zoomYears => 'Години';

  @override
  String get zoomMonths => 'Месеци';

  @override
  String get zoomDays => 'Дни';

  @override
  String get timelineZoom => 'Мащаб на хронологията';

  @override
  String get updateAvailable => 'Налична е нова версия';

  @override
  String updateBody(String version, String current) {
    return 'Версия $version е готова за инсталиране (инсталирана: $current).';
  }

  @override
  String get updateDownload => 'Изтегли и инсталирай';

  @override
  String get updateLater => 'По-късно';

  @override
  String get checkUpdates => 'Провери за обновления';

  @override
  String get upToDate => 'Използвате последната версия';

  @override
  String get updateDownloading => 'Изтегляне на обновление...';

  @override
  String get updateVerifyFailed =>
      'Контролната сума не съвпада. Обновлението е отхвърлено.';

  @override
  String updateInstallFailed(String reason) {
    return 'Инсталаторът не може да бъде стартиран: $reason';
  }

  @override
  String get updateIosLink => 'Отвори връзката за iOS';

  @override
  String get updateUnavailable => 'Сървърът няма публикувано приложение.';

  @override
  String get appVersionLabel => 'Версия на приложението';

  @override
  String get updatePermission =>
      'Разрешете инсталиране от този източник и опитайте отново.';

  @override
  String moreCount(int count) {
    return 'още $count';
  }

  @override
  String get selectionNoRights => 'Някои елементи не позволяват това действие.';

  @override
  String get reorderKeyboardHint => 'Използвайте стрелките за навигация.';

  @override
  String get scopeLibrary => 'Цялата библиотека';

  @override
  String get allUsers => 'Всички потребители';

  @override
  String get allUsersHint => 'Личните пространства на всички';

  @override
  String get privateSpaceBanner =>
      'Разглеждате личното пространство на друг потребител. Достъпът се записва в журнала.';

  @override
  String get settingsPrivacy => 'Поверителност';

  @override
  String get fullAccessInactiveTitle => 'Пълният достъп е неактивен';

  @override
  String get fullAccessInactiveHint =>
      'Профилът ви има пълен достъп, но той действа само при включена двустепенна проверка (2FA). Включете 2FA, за да го активирате.';

  @override
  String get fullAccessYouHave => 'Имате пълен достъп';

  @override
  String get fullAccessYouHaveHint =>
      'Виждате и можете да променяте личните пространства на всички потребители. Влизането в тях се записва в журнала.';

  @override
  String get privacyWhoCanSee => 'Кой може да вижда всички лични пространства';

  @override
  String get privacyWhoCanSeeHint =>
      'Тези профили имат пълен достъп до библиотеката, включително до личните пространства на всички потребители.';

  @override
  String get privacyNobody => 'Няма такива профили';

  @override
  String get privacyActive => 'активен';

  @override
  String get privacyDormant => 'неактивен (без 2FA)';

  @override
  String get backupVaultBlocked =>
      'Архивирането е спряно: папката за архив е вътре в заключена папка (сейф). Изберете друга папка за архив.';

  @override
  String get biometricDisabled => 'Отключването с отпечатък/лице е изключено';

  @override
  String get biometricEnableBody =>
      'Отключвайте тази папка с отпечатък или лице на това устройство вместо с парола. Ключът се пази в защитения хардуер на устройството и се отключва само след биометрично удостоверяване.';

  @override
  String get biometricEnableFailed =>
      'Неуспешно включване на биометрично отключване';

  @override
  String get biometricEnableTitle =>
      'Да включа ли отключване с отпечатък/лице на това устройство?';

  @override
  String get biometricEnabled => 'Отключването с отпечатък/лице е включено';

  @override
  String get biometricEnabledOnDevice => 'Включено на това устройство';

  @override
  String get biometricFailed =>
      'Биометричното отключване не успя. Използвайте паролата.';

  @override
  String get biometricInvalidated =>
      'Биометричните данни са променени и запазеният ключ е анулиран. Отключете с парола; след това можете отново да включите биометричното отключване.';

  @override
  String get biometricLockedOut =>
      'Твърде много неуспешни опити. Използвайте паролата.';

  @override
  String get biometricOffHint =>
      'Отключване с отпечатък или лице на това устройство';

  @override
  String biometricPromptTitle(String name) {
    return 'Отключване на $name';
  }

  @override
  String get biometricRevoked =>
      'Това устройство е премахнато от папката на сървъра. Отключете с парола.';

  @override
  String get biometricUnlock => 'Отключване с отпечатък / лице';

  @override
  String get compactLayout => 'Компактен изглед';

  @override
  String get compactLayoutHint =>
      'По-малки разстояния, по-гъсти списъци и ленти';

  @override
  String confirmDeleteSelection(String summary) {
    return 'Да преместя $summary в кошчето?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'преди $count дни',
      one: 'преди 1 ден',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'преди $count часа',
      one: 'преди 1 час',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'преди $count минути',
      one: 'преди 1 минута',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Току-що';

  @override
  String get deletePermanently => 'Изтрий окончателно';

  @override
  String get dontAskAgain => 'Не питай отново';

  @override
  String get enable => 'Включи';

  @override
  String get notNow => 'Не сега';

  @override
  String get encryptNow => 'Криптирай сега';

  @override
  String get errUseVaultApi =>
      'Тази папка е заключена; отворете я от списъка с папки.';

  @override
  String get errVaultBadSecret => 'Грешна парола или ключ за възстановяване.';

  @override
  String get errVaultBusy =>
      'Папката се криптира или декриптира. Опитайте отново, когато приключи.';

  @override
  String get errVaultLocked => 'Папката е заключена. Първо я отключете.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders и $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папки',
      one: '1 папка',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента',
      one: '1 елемент',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Импортирай ($count)';
  }

  @override
  String get lastUsed => 'Последно използвано';

  @override
  String get leavesVaultTitle => 'Това изважда файловете от заключената папка';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count декриптирани снимки ще бъдат записани',
      one: 'Декриптираната снимка ще бъде записана',
    );
    return '$_temp0 извън заключената папка и вече няма да е защитена от нея.';
  }

  @override
  String get lockBgImmediately => 'Веднага';

  @override
  String get lockBgOneMinute => 'След 1 минута';

  @override
  String get lockBgServer => 'Според таймаута на сървъра';

  @override
  String get lockOnBackground => 'Заключване при минимизиране на приложението';

  @override
  String get lockThisFolder => 'Заключи тази папка';

  @override
  String lockFolderTitle(String name) {
    return 'Заключване на \"$name\"';
  }

  @override
  String get lockFolderIntro =>
      'Папката става сейф: съдържанието ѝ се криптира на сървъра и само вие можете да я отворите.';

  @override
  String get lockConseq1 =>
      'Снимките в нея изчезват от лентата, търсенето, картата, местата, хората, спомените и любимите.';

  @override
  String get lockConseq2 =>
      'Не може да се споделя, да има връзки или да се добавя към албуми. Първо трябва да махнете съществуващите споделяния и връзки.';

  @override
  String get lockConseq3 =>
      'Администраторите и потребителите с пълен достъп не могат да я отворят.';

  @override
  String get lockConseq4 =>
      'Ако загубите и паролата, и ключа за възстановяване, съдържанието не може да се възстанови.';

  @override
  String get lockConseq5 =>
      'Съществуващото съдържание се криптира на заден план; папката е само за четене, докато приключи.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минути',
      one: '1 минута',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Паролите не съвпадат';

  @override
  String get recoveryKey => 'Ключ за възстановяване';

  @override
  String get recoveryKeyExplain =>
      'Този ключ за възстановяване отключва папката, ако забравите паролата. Показва се само веднъж. Запазете го на сигурно място, извън този телефон.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'PhotoRack ключ за възстановяване на \"$name\"';
  }

  @override
  String get recoveryKeySavedConfirm => 'Запазих ключа за възстановяване';

  @override
  String get recoveryKeyTitle => 'Ключ за възстановяване';

  @override
  String get required => 'Задължително';

  @override
  String get revokeAccess => 'Премахни';

  @override
  String get revokeOthersAction => 'Изход от всички други сесии';

  @override
  String get revokeOthersBody =>
      'Всички други устройства и браузъри, влезли в профила ви, ще трябва да влязат отново.';

  @override
  String get revokeOthersTitle => 'Изход от всички други сесии?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сесии са прекратени',
      one: '1 сесия е прекратена',
      zero: 'Няма други активни сесии',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Продължи на заден план';

  @override
  String get saveFile => 'Запази файл';

  @override
  String get sessionApiClient => 'API клиент';

  @override
  String get sessionApp => 'Приложение PhotoRack';

  @override
  String sessionAppOn(String device) {
    return 'Приложение PhotoRack на $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser на $os';
  }

  @override
  String get sessionWeb => 'Уеб браузър';

  @override
  String get strengthEmpty => 'Въведете парола';

  @override
  String get strengthWeak => 'Слаба';

  @override
  String get strengthFair => 'Средна';

  @override
  String get strengthGood => 'Добра';

  @override
  String get strengthStrong => 'Силна';

  @override
  String get unlock => 'Отключи';

  @override
  String unlockTitle(String name) {
    return 'Отключване на \"$name\"';
  }

  @override
  String get unlockWithBiometrics => 'Отключи с отпечатък / лице';

  @override
  String get usePassword => 'Използвай парола';

  @override
  String get useRecoveryKey => 'Използвай ключ за възстановяване';

  @override
  String get vaultAutoLock => 'Автоматично заключване';

  @override
  String get vaultAutoLockHint => 'Заключва се след толкова неактивност';

  @override
  String vaultAutoLockIn(String time) {
    return 'Автоматично заключване след $time';
  }

  @override
  String get vaultChangePassword => 'Смяна на парола';

  @override
  String get vaultCreating => 'Заключване на папката...';

  @override
  String get vaultCurrentPassword => 'Текуща парола';

  @override
  String get vaultDecryptAction => 'Декриптирай';

  @override
  String get vaultDecryptBody =>
      'Цялото съдържание се декриптира и папката отново става обикновена. Ще е видима за хората, с които се споделя, и ще се индексира.';

  @override
  String get vaultDecryptHint => 'Върни я към обикновена папка';

  @override
  String get vaultDecryptTitle => 'Декриптиране и премахване на заключването';

  @override
  String get vaultDecrypted => 'Папката отново е обикновена';

  @override
  String get vaultDecrypting => 'Декриптиране...';

  @override
  String get vaultDeleteConfirmBody =>
      'Изтритите от заключена папка елементи НЕ отиват в кошчето. Това не може да се отмени.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'Да изтрия ли окончателно $summary?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '\"$name\" и ЦЯЛОТО ѝ съдържание ще бъдат унищожени. Няма кошче и връщане назад.';
  }

  @override
  String get vaultDeleteFinalTitle =>
      'Да изтрия ли заключената папка завинаги?';

  @override
  String get vaultDeleteHint => 'Унищожава папката и всичко в нея';

  @override
  String get vaultDeleteNameMismatch => 'Името не съвпада';

  @override
  String get vaultDeleteTitle => 'Изтриване завинаги';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Въведете \"$name\" за потвърждение';
  }

  @override
  String vaultDeleted(String summary) {
    return '$summary е изтрито окончателно';
  }

  @override
  String get vaultDeletedForever => 'Заключената папка е изтрита';

  @override
  String get vaultDevices => 'Устройства с биометрично отключване';

  @override
  String get vaultEmpty => 'Тази заключена папка е празна';

  @override
  String get vaultEmptyHint =>
      'Качете снимки или ги импортирайте от библиотеката.';

  @override
  String get vaultEncrypting => 'Криптиране...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary ще бъдат декриптирани в $dest. Вече няма да са защитени.';
  }

  @override
  String get vaultExportCopy => 'Копирай навън';

  @override
  String get vaultExportHere => 'Експортирай тук';

  @override
  String get vaultExportMove => 'Премести навън';

  @override
  String get vaultExportOut => 'Експорт в библиотеката...';

  @override
  String get vaultExportTo => 'Експорт в папка';

  @override
  String get vaultExportToDevice => 'Запази в галерията на устройството';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента са експортирани',
      one: '1 елемент е експортиран',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Експортиране...';

  @override
  String get vaultImportCopy => 'Копирай (оригиналът остава)';

  @override
  String get vaultImportCopyHint =>
      'Некриптираният оригинал остава в библиотеката';

  @override
  String get vaultImportFromLibrary => 'Импорт от библиотеката';

  @override
  String get vaultImportMove => 'Премести (препоръчително)';

  @override
  String get vaultImportMoveHint => 'Оригиналът се премахва от библиотеката';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Импорт на $count елемента',
      one: 'Импорт на 1 елемент',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента са импортирани',
      one: '1 елемент е импортиран',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Импортиране...';

  @override
  String get vaultJobFailed => 'Операцията не успя';

  @override
  String get vaultLockFolderAction => 'Заключи папката';

  @override
  String get vaultLockNow => 'Заключи сега';

  @override
  String get vaultLocked => 'Заключена';

  @override
  String get vaultUnlocked => 'Отключена';

  @override
  String get vaultNewPassword => 'Нова парола';

  @override
  String get vaultNoDevices => 'Няма регистрирани устройства';

  @override
  String get vaultOwnerOnly =>
      'Само собственикът може да отвори тази заключена папка';

  @override
  String get vaultPassword => 'Парола';

  @override
  String get vaultPasswordChanged => 'Паролата е сменена';

  @override
  String get vaultPasswordConfirm => 'Потвърдете паролата';

  @override
  String vaultPasswordHint(int min) {
    return 'Изберете силна парола от поне $min символа. Ще ви трябва, за да отваряте папката.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'В тази папка са намерени $count некриптирани файла',
      one: 'В тази папка е намерен 1 некриптиран файл',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'Папката е само за четене, докато това приключи.';

  @override
  String get vaultRevokeDeviceBody =>
      'Това устройство вече няма да може да отключва папката с биометрия.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'Да премахна ли \"$name\"?';
  }

  @override
  String get vaultRootName => 'Заключена папка';

  @override
  String get vaultRotateKey => 'Нов ключ за възстановяване';

  @override
  String get vaultRotateKeyAction => 'Създай нов ключ';

  @override
  String get vaultRotateKeyHint => 'Старият ключ спира да работи';

  @override
  String get vaultSetPassword => 'Задайте парола';

  @override
  String get vaultSettings => 'Настройки на заключената папка';

  @override
  String get errInsufficientStorage =>
      'Сървърът няма достатъчно място. Освободете място на сървъра и опитайте отново.';

  @override
  String get errVaultCorrupt =>
      'Тази папка е повредена и не може да бъде прочетена. Свържете се с администратора.';

  @override
  String get vaultPasswordNeededTitle =>
      'Въведете паролата на папката, за да продължите';

  @override
  String get mapTruncated => 'Показани са само най-новите 50 000 места';

  @override
  String get addToFavorites => 'Добави в любими';

  @override
  String get removeFromFavorites => 'Премахни от любими';

  @override
  String get favoritesFolders => 'Папки';

  @override
  String get favoritesCardHint => 'Снимки, видеа и папки, които сте отбелязали';

  @override
  String get linkedFolders => 'Свързани папки';

  @override
  String get folderMissing => 'Липсва';

  @override
  String get folderMissingHint => 'Тази папка вече не съществува.';

  @override
  String get removeLink => 'Премахни връзката';

  @override
  String get removeLinkConfirm =>
      'Папката остава на мястото си; премахва се само връзката с албума. Снимките, добавени поотделно, остават в албума.';

  @override
  String get linkRemoved => 'Връзката е премахната';

  @override
  String get albumFolderModeTitle => 'Как да се добавят папките';

  @override
  String get albumFolderLink =>
      'Свържи папката (новите снимки се появяват автоматично)';

  @override
  String get albumFolderSnapshot => 'Само сегашните снимки';

  @override
  String get albumIncludeSubfolders => 'Включи подпапките';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папки са свързани с албума',
      one: '1 папка е свързана с албума',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Добавено в любими';

  @override
  String get favoritesRemovedFolders => 'Премахнато от любими';

  @override
  String get favoritesFoldersEmptyHint =>
      'Докоснете сърцето на снимка или папка, за да я добавите тук.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'Този сървър работи с PhotoRack $version, по-стара от $min, която приложението изисква. Някои функции може да не работят. Помолете администратора да обнови сървъра.';
  }

  @override
  String get serverApiNewerWarning =>
      'Този сървър използва по-нов API, който приложението не разбира. Моля, обновете приложението.';

  @override
  String get storageUnavailableWarning =>
      'Сървърът в момента няма достъп до библиотеката със снимки. Разглеждането може да не работи и нищо не може да се променя, докато администратор не го поправи.';

  @override
  String get serverBuildLabel => 'Компилация на сървъра';

  @override
  String get folderCoverMenu => 'Корица на папка';

  @override
  String get folderCoverTitle => 'Корица на папка';

  @override
  String get folderCoverHint =>
      'Избери на коя папка снимката да е корица. Може да е всяка папка по клона ѝ, чак до началото на пространството.';

  @override
  String get folderCoverCurrent => 'текуща';

  @override
  String get folderCoverNone =>
      'Нямаш право да сменяш корицата на папките по този клон.';

  @override
  String folderCoverSet(String name) {
    return 'Снимката вече е корица на „$name“';
  }

  @override
  String get folderCoverReset => 'Автоматична корица';

  @override
  String folderCoverResetDone(String name) {
    return '„$name“ отново е с автоматична корица';
  }

  @override
  String get findAlbum => 'Намерете албум';

  @override
  String get backupCameraHint =>
      'Снимките и видеата от камерата (препоръчително)';

  @override
  String get backupAllPhotosHint =>
      'Всичко на телефона: и скрийншоти, и изображения от Viber, WhatsApp и други приложения, и изтеглени файлове';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Качени: $uploaded · Вече на сървъра: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return 'Да се качат ли $count файла?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '$send снимки и видеа от този телефон ги няма на сървъра и ще бъдат качени. Още $placed вече са на сървъра; те само ще бъдат сложени в папката за резервни копия, без качване.\n\nАко вече сте копирали тези снимки на сървъра по друг начин, откажете и проверете дали копието е в библиотеката.';
  }

  @override
  String get backupLargeGo => 'Качи';

  @override
  String get backupTargetPick => 'Папка за резервни копия';

  @override
  String get backupTargetHere => 'Архивирай тук';

  @override
  String get backupTargetPersonalOnly =>
      'Изберете папка в личното си пространство';

  @override
  String get backupLayout => 'Подпапки';

  @override
  String get backupLayoutYearMonth => 'Година и месец (2024/05)';

  @override
  String get backupLayoutYear => 'Година (2024)';

  @override
  String get backupLayoutNone => 'Без, всичко в една папка';

  @override
  String get backupLayoutHint =>
      'Важи за новите качвания; вече архивираните файлове остават, където са.';

  @override
  String get viewerShowTools => 'Покажи инструментите';

  @override
  String get viewerOpenRaw => 'Отвори RAW файла';

  @override
  String get viewerBackFromRaw => 'Обратно към снимката';

  @override
  String get viewerHideTools => 'Скрий инструментите';

  @override
  String get accountsTitle => 'Сървъри и акаунти';

  @override
  String get accountAdd => 'Добави сървър или акаунт';

  @override
  String get accountSignedOut => 'Излязъл: докоснете, за да влезете';

  @override
  String get accountBackupHere => 'Резервното копие отива тук';

  @override
  String get accountRemove => 'Премахни от телефона';

  @override
  String accountRemoveConfirm(String name, String url) {
    return 'Да се премахне ли $name ($url) от телефона? Ще излезете от акаунта и записът какво е качено от този телефон там ще бъде забравен. Нищо не се изтрива на сървъра.';
  }

  @override
  String get accountSignInThere => 'Влез там';

  @override
  String get changeAddress => 'Смени адреса';

  @override
  String get changeAddressHint =>
      'Новият адрес на този сървър, например след смяна на домейна. Входът, резервното копие и настройките остават.';

  @override
  String get addressChanged => 'Адресът е сменен';

  @override
  String get addressUnreachable =>
      'На този адрес не отговаря PhotoRack сървър.';

  @override
  String get addressOtherServer =>
      'Този адрес води до друг PhotoRack сървър. Можете да го добавите като отделен акаунт.';

  @override
  String get addressCannotVerify =>
      'Не може да се провери, че това е същият сървър (нужен е PhotoRack 1.6.0 или по-нов, а старият адрес трябва още да отговаря). Можете вместо това да влезете на новия адрес.';

  @override
  String get backupServer => 'Резервно копие към';

  @override
  String get backupServerPick =>
      'Кой сървър да получава резервното копие на телефона?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Задава се в $name: превключете към този акаунт, за да го смените';
  }

  @override
  String get personUsePhoto => 'Да е снимката на човека';

  @override
  String get personPhotoSet => 'Снимката е зададена';

  @override
  String get peopleMergeChoose =>
      'Изберете човека, който да остане. Останалите се сливат в него.';

  @override
  String get peopleMergeInto => 'Слей с друг човек';

  @override
  String get peopleMergeSelected => 'Слей избраните';

  @override
  String get peopleSelect => 'Избор';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by нарича този човек $name';
  }

  @override
  String get personNameUse => 'Използвай името';

  @override
  String get inboxTitle => 'Известия';

  @override
  String get inboxEmpty => 'Няма известия.';

  @override
  String get inboxMarkAll => 'Отбележи всички като прочетени';

  @override
  String get inboxClear => 'Изчисти';

  @override
  String inboxShare(String by, String name) {
    return '$by сподели с вас папката $name';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by сподели с вас албума $name';
  }

  @override
  String get inboxNewPeople => 'В снимките ви има нови хора';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by добави снимки в $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Вашият линк $name беше отворен';
  }

  @override
  String get twoStepChoose => 'Как искате да получавате кодовете?';

  @override
  String get twoStepApp => 'Приложение за кодове';

  @override
  String get twoStepAppHint =>
      'Код от приложение като Aegis или Google Authenticator. Най-сигурно; нужно е за пълен достъп.';

  @override
  String get twoStepEmail => 'Имейл';

  @override
  String get twoStepEmailHint => 'При всеки вход ви се изпраща код по имейл.';

  @override
  String get twoStepEmailIntro =>
      'При всеки вход на този адрес ще се изпраща 6-цифрен код.';

  @override
  String get twoStepAddress => 'Имейл адрес';

  @override
  String get twoStepSendCode => 'Изпрати код';

  @override
  String twoStepSent(String addr) {
    return 'Изпратихме код на $addr.';
  }

  @override
  String get twoStepSendAgain => 'Изпрати отново';

  @override
  String twoStepLoginHint(String addr) {
    return 'Изпратихме 6-цифрен код на $addr. Въведете го тук или код за възстановяване.';
  }

  @override
  String get twoStepMailWait =>
      'Код беше изпратен преди малко: проверете пощата си (и папката за спам).';

  @override
  String get twoStepMailFailed =>
      'Кодът не можа да се изпрати по имейл. Опитайте пак след малко или използвайте код за възстановяване.';

  @override
  String twoStepOnEmail(String addr) {
    return 'Двустепенната проверка е включена: кодовете се изпращат на $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'Пълният достъп изисква приложение за кодове: кодовете по имейл не стигат. Изключете двустепенната проверка и я включете отново с приложение.';

  @override
  String get vaultLockOnLeave => 'При всяко излизане (пита всеки път)';

  @override
  String get vaultLocksOnLeave => 'Заключва се при излизане';

  @override
  String get vaultPinTitle => 'PIN или шаблон';

  @override
  String get vaultPinOffHint =>
      'Отваряне на тази заключена папка със собствен PIN или шаблон на това устройство';

  @override
  String get vaultPinOnPin => 'Включено: PIN на това устройство';

  @override
  String get vaultPinOnPattern => 'Включено: шаблон на това устройство';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'Шаблон';

  @override
  String get vaultPinEnter => 'Въведете PIN (поне 4 цифри)';

  @override
  String get vaultPinRepeat => 'Въведете PIN-а отново';

  @override
  String get vaultPatternDraw => 'Нарисувайте шаблон (поне 4 точки)';

  @override
  String get vaultPatternRepeat => 'Нарисувайте шаблона отново';

  @override
  String get vaultPinMismatch => 'Не съвпадат. Опитайте отново.';

  @override
  String get vaultPatternTooShort => 'Свържете поне 4 точки.';

  @override
  String get vaultPinSetupHint =>
      'Само за тази заключена папка на това устройство. След 5 грешни опита се премахва и трябва паролата.';

  @override
  String get vaultPinEnabled => 'Отключването с PIN е включено';

  @override
  String get vaultPinDisabled => 'Отключването с PIN е изключено';

  @override
  String vaultPinWrong(int n) {
    return 'Грешно. Оставащи опити: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Твърде много грешни опити: отключете с паролата и задайте PIN отново.';

  @override
  String get vaultUsePin => 'С PIN';

  @override
  String get vaultUsePattern => 'Със шаблон';

  @override
  String get vaultPinUnlockHint => 'Въведете PIN-а';

  @override
  String get vaultPatternUnlockHint => 'Нарисувайте шаблона';

  @override
  String get castToTv => 'Пусни на телевизора';

  @override
  String get castChooseTv => 'Изберете телевизор';

  @override
  String get castSearching => 'Търсене на телевизори…';

  @override
  String get castNoneFound =>
      'Още не е намерен телевизор. Проверете дали е включен, дали е в същата Wi-Fi мрежа като телефона и дали няма пуснат VPN.';

  @override
  String get castUnavailable =>
      'Кастването не можа да се стартира. Проверете дали услугите за Google Play са инсталирани и обновени.';

  @override
  String castShowingOn(String name) {
    return 'Показва се на $name';
  }

  @override
  String get castStop => 'Спри кастването';

  @override
  String get castPreparing => 'Видеото се подготвя за телевизора…';

  @override
  String get castUnsupported => 'Този файл не може да се покаже на телевизора';

  @override
  String get castFailed => 'Не успя да се изпрати към телевизора';

  @override
  String get castConnectFailed => 'Неуспешна връзка с телевизора';

  @override
  String get castPlay => 'Пусни';

  @override
  String get castPause => 'Пауза';

  @override
  String get castBack10 => 'Назад 10 секунди';

  @override
  String get castForward10 => 'Напред 10 секунди';

  @override
  String inboxBackupFailed(String name) {
    return 'Резервното копие $name не успя';
  }

  @override
  String get themeColors => 'Цветове';

  @override
  String get themeHint =>
      'Цветовете са към профила ви: еднакви са във всеки браузър и в приложението. Останалото се нагласява спрямо тях, за да се чете всичко. Прегледът на снимка остава тъмен.';

  @override
  String get loginPicMenu => 'Сложи на страницата за вход';

  @override
  String get loginPicConfirm =>
      'Всеки, който отвори страницата за вход, ще вижда тази снимка, и без профил.';

  @override
  String get loginPicSet => 'Снимката е на страницата за вход';

  @override
  String get themeOwnAccent => 'Собствен основен цвят';

  @override
  String get themeOwnBgLight => 'Фон в светъл режим';

  @override
  String get themeOwnBgDark => 'Фон в тъмен режим';

  @override
  String get themeNameGreen => 'Зелена';

  @override
  String get themeNameOcean => 'Океан';

  @override
  String get themeNameViolet => 'Виолетова';

  @override
  String get themeNameRose => 'Роза';

  @override
  String get themeNameTerracotta => 'Теракота';

  @override
  String get themeNameGold => 'Злато';

  @override
  String get themeNameGraphite => 'Графит';

  @override
  String get colorHue => 'Нюанс';

  @override
  String get colorSaturation => 'Наситеност';

  @override
  String get colorLightness => 'Светлота';

  @override
  String get shareSaveIn => 'Новите снимки се записват в';

  @override
  String get shareSaveHere => 'Запиши тук';

  @override
  String get shareSaveHint => 'Каквото вече е на сървъра, не се качва отново.';

  @override
  String get shareNoAlbum => 'Само запиши, без албум';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента са на сървъра',
      one: '1 елемент е на сървъра',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента вече бяха в албума',
      one: '1 елемент вече беше в албума',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента не са добавени',
      one: '1 елемент не е добавен',
    );
    return '$_temp0: вече са в албума или собственикът му не вижда папката, в която са записани.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Албумът е на $name. В него се показват само снимки, които $name вижда, затова ги запишете в папка, до която и двамата имате достъп.';
  }

  @override
  String get sharePickFolder => 'Избор на папка';

  @override
  String get shareOpenAlbum => 'Отвори албума';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Връщане на местоположението на снимките $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Снимки на сървъра с върнато местоположение: $count';
  }
}
