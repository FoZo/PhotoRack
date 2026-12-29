// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get languageName => 'Українська';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Скасувати';

  @override
  String get back => 'Назад';

  @override
  String get retry => 'Повторити';

  @override
  String get save => 'Зберегти';

  @override
  String get delete => 'Видалити';

  @override
  String get create => 'Створити';

  @override
  String get copy => 'Копіювати';

  @override
  String get copied => 'Скопійовано';

  @override
  String get share => 'Поділитися';

  @override
  String get rename => 'Перейменувати';

  @override
  String get edit => 'Редагувати';

  @override
  String get more => 'Більше';

  @override
  String get info => 'Інформація';

  @override
  String get done => 'Готово';

  @override
  String get never => 'Ніколи';

  @override
  String get select => 'Вибрати';

  @override
  String get selectAll => 'Вибрати все';

  @override
  String get reset => 'Скинути';

  @override
  String get discard => 'Відкинути';

  @override
  String get continueLabel => 'Продовжити';

  @override
  String get verify => 'Перевірити';

  @override
  String get date => 'Дата';

  @override
  String get folder => 'Папка';

  @override
  String get location => 'Розташування';

  @override
  String get dimensions => 'Подробиці';

  @override
  String get version => 'Версія';

  @override
  String get admin => 'адміністратор';

  @override
  String selectedCount(int count) {
    return 'Вибрано: $count';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента',
      many: '$count елементів',
      few: '$count елементи',
      one: '$count елемент',
      zero: 'Порожньо',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папки',
      many: '$count папок',
      few: '$count папки',
      one: '$count папка',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня',
      many: '$count днів',
      few: '$count дні',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Хронологія';

  @override
  String get navFolders => 'Папки';

  @override
  String get navBackup => 'Резервне копіювання';

  @override
  String get navMore => 'Більше';

  @override
  String get errNetwork =>
      'Не вдається з\'єднатися із сервером. Перевірте підключення й адресу сервера.';

  @override
  String get errGeneric => 'Щось пішло не так.';

  @override
  String get errForbidden => 'У вас немає дозволу на цю дію.';

  @override
  String get errNotFound => 'Не знайдено.';

  @override
  String get errQuota => 'Квоту сховища перевищено.';

  @override
  String get errUnsupported => 'Цей тип файлу не підтримується.';

  @override
  String errTooMany(int seconds) {
    return 'Забагато спроб. Спробуйте ще раз через $seconds с.';
  }

  @override
  String get errIpBlocked => 'Цю адресу заблокував адміністратор сервера.';

  @override
  String get errIpNotAllowed =>
      'Цей обліковий запис не можна використовувати з цієї адреси. Дозволені адреси налаштовуються у вебзастосунку.';

  @override
  String get errCaptcha =>
      'Перевірка під час входу не вдалася. Спробуйте ще раз.';

  @override
  String get errInvalidName =>
      'Недійсна назва. Не використовуйте \"/\" або крапку на початку.';

  @override
  String get errInvalidUrl => 'Введіть дійсну адресу сервера.';

  @override
  String get errNoToken => 'Сервер не повернув токен сеансу.';

  @override
  String get errGalleryPermission =>
      'Доступ до фотогалереї заборонено. Дозвольте його в налаштуваннях системи.';

  @override
  String get galleryLimitedTitle => 'Застосунок бачить не всі фото';

  @override
  String get galleryLimitedText =>
      'Android дає йому лише вибрані вами фото або жодного. Щоб вибрати альбоми й копіювати все, дозвольте доступ до всіх фото: Дозволи > Фото та відео > Дозволити всі.';

  @override
  String get connectToServer => 'Підключіться до свого сервера';

  @override
  String get connectHint => 'Введіть адресу свого сервера PhotoRack.';

  @override
  String get serverUrl => 'Адреса сервера';

  @override
  String get httpWarning =>
      'Це з\'єднання не зашифроване (http). Ваш пароль і фото можуть бути перехоплені. Використовуйте його лише в довіреній локальній мережі.';

  @override
  String get signIn => 'Увійти';

  @override
  String get username => 'Ім\'я користувача';

  @override
  String get password => 'Пароль';

  @override
  String get showPassword => 'Показати пароль';

  @override
  String get hidePassword => 'Сховати пароль';

  @override
  String get server2faNote => 'Цей сервер вимагає двофакторну автентифікацію.';

  @override
  String get twoFaTitle => 'Двофакторна автентифікація';

  @override
  String get twoFaLoginHint =>
      'Введіть 6-значний код із застосунку автентифікації або код відновлення.';

  @override
  String get twoFaCodeOrRecovery => 'Код або код відновлення';

  @override
  String get twoFaCode => '6-значний код';

  @override
  String get twoFaRequiredTitle => 'Налаштуйте двофакторну автентифікацію';

  @override
  String get twoFaRequiredBody =>
      'Сервер вимагає двофакторну автентифікацію. Налаштуйте її зараз, щоб і далі користуватися PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'Підтвердьте пароль, щоб створити секретний ключ для застосунку автентифікації.';

  @override
  String get twoFaScanInstructions =>
      'Відскануйте QR-код застосунком автентифікації або введіть секретний ключ вручну. Потім введіть 6-значний код.';

  @override
  String get twoFaSecretLabel => 'Секретний ключ';

  @override
  String get verifyAndEnable => 'Перевірити й увімкнути';

  @override
  String get currentPassword => 'Поточний пароль';

  @override
  String get recoveryCodesTitle => 'Коди відновлення';

  @override
  String get recoveryCodesHint =>
      'Зберігайте ці коди в надійному місці. Кожен можна використати один раз, якщо ви втратите доступ до застосунку автентифікації. Більше їх не буде показано.';

  @override
  String get recoverySaved => 'Я зберіг коди';

  @override
  String get logout => 'Вийти';

  @override
  String get logoutConfirm => 'Вийти на цьому пристрої?';

  @override
  String get scope => 'Простір';

  @override
  String get scopeAll => 'Усі фото';

  @override
  String get scopePersonal => 'Особисте';

  @override
  String get scopeShared => 'Спільне';

  @override
  String get search => 'Пошук';

  @override
  String get timelineEmpty => 'Фото ще немає';

  @override
  String get timelineEmptyHint =>
      'Завантажте фото або ввімкніть резервне копіювання, щоб побачити їх тут.';

  @override
  String get fastScroller => 'Швидка прокрутка';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years року тому',
      many: '$years років тому',
      few: '$years роки тому',
      one: '$years рік тому',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Усі папки';

  @override
  String get newFolder => 'Нова папка';

  @override
  String get folderName => 'Назва папки';

  @override
  String get noSubfolders => 'Тут немає вкладених папок';

  @override
  String get folderEmpty => 'Ця папка порожня';

  @override
  String get folderEmptyHint => 'Завантажте фото кнопкою нижче.';

  @override
  String get sort => 'Сортування';

  @override
  String get sortDate => 'Дата';

  @override
  String get sortName => 'Назва';

  @override
  String get sortSize => 'Розмір';

  @override
  String get ascending => 'за зростанням';

  @override
  String get descending => 'за спаданням';

  @override
  String get upload => 'Завантажити';

  @override
  String get uploadHere => 'Завантажити сюди';

  @override
  String get moveTo => 'Перемістити до...';

  @override
  String get copyTo => 'Копіювати до...';

  @override
  String get moveHere => 'Перемістити сюди';

  @override
  String get copyHere => 'Копіювати сюди';

  @override
  String get shareWithUser => 'Поділитися з користувачем';

  @override
  String get searchUsers => 'Пошук користувачів';

  @override
  String get alreadySharedWith => 'Надано доступ';

  @override
  String get stopSharing => 'Припинити спільний доступ';

  @override
  String get permRead => 'Лише перегляд';

  @override
  String get permWrite => 'Може редагувати';

  @override
  String sharedWith(String name) {
    return 'Надано доступ: $name';
  }

  @override
  String get createLink => 'Створити публічне посилання';

  @override
  String get manageLinks => 'Публічні посилання';

  @override
  String get linkCreated => 'Посилання створено';

  @override
  String get allowDownload => 'Дозволити звантаження';

  @override
  String get linkExpires => 'Діє до';

  @override
  String get linkPasswordOptional => 'Пароль (необов\'язково)';

  @override
  String get passwordProtected => 'Захищено паролем';

  @override
  String get noLinks => 'Для цієї папки немає публічних посилань.';

  @override
  String get downloadZip => 'Звантажити як ZIP';

  @override
  String get preparingZip => 'Готуємо ZIP-архів...';

  @override
  String get downloading => 'Звантаження...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Видалити $count елемента?',
      many: 'Видалити $count елементів?',
      few: 'Видалити $count елементи?',
      one: 'Видалити $count елемент?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return 'Видалити «$name»?';
  }

  @override
  String get deleteGoesToTrash =>
      'Елементи переміщуються в кошик, і їх можна відновити.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента переміщено в кошик',
      many: '$count елементів переміщено в кошик',
      few: '$count елементи переміщено в кошик',
      one: '$count елемент переміщено в кошик',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Переміщено $count елемента',
      many: 'Переміщено $count елементів',
      few: 'Переміщено $count елементи',
      one: 'Переміщено $count елемент',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Скопійовано $count елемента',
      many: 'Скопійовано $count елементів',
      few: 'Скопійовано $count елементи',
      one: 'Скопійовано $count елемент',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return 'Не вдалося: $count';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента збережено в галерею',
      many: '$count елементів збережено в галерею',
      few: '$count елементи збережено в галерею',
      one: '$count елемент збережено в галерею',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Зберегти на пристрій';

  @override
  String get favorite => 'Обране';

  @override
  String get showInFolder => 'Показати в папці';

  @override
  String get editDate => 'Змінити дату';

  @override
  String get videoFailed => 'Не вдалося підготувати відео до відтворення.';

  @override
  String get videoWatch1080 => 'Дивитися в 1080p';

  @override
  String videoProcessing(int percent) {
    return 'Підготовка відео... $percent%';
  }

  @override
  String get saveChanges => 'Зберегти зміни';

  @override
  String get saveOverwrite => 'Замінити оригінал';

  @override
  String get saveOverwriteHint => 'Оригінал потрапить у кошик.';

  @override
  String get saveCopy => 'Зберегти як копію';

  @override
  String get saveCopyHint => 'Створює новий файл поруч з оригіналом.';

  @override
  String get saving => 'Збереження...';

  @override
  String get discardChanges => 'Відкинути зміни?';

  @override
  String get rotateLeft => 'Повернути ліворуч';

  @override
  String get rotateRight => 'Повернути праворуч';

  @override
  String get flipHorizontal => 'Віддзеркалити горизонтально';

  @override
  String get flipVertical => 'Віддзеркалити вертикально';

  @override
  String get toolRotate => 'Поворот';

  @override
  String get toolCrop => 'Обрізати';

  @override
  String get toolAdjust => 'Корекція';

  @override
  String get cropFree => 'Довільно';

  @override
  String get brightness => 'Яскравість';

  @override
  String get contrast => 'Контраст';

  @override
  String get saturation => 'Насиченість';

  @override
  String get mute => 'Без звуку';

  @override
  String trimLength(String duration) {
    return 'Тривалість $duration';
  }

  @override
  String get pickMedia => 'Виберіть фото й відео';

  @override
  String get allPhotos => 'Усі фото';

  @override
  String get noDeviceMedia => 'На цьому пристрої немає фото чи відео';

  @override
  String uploadCount(int count) {
    return 'Завантажити ($count)';
  }

  @override
  String get uploading => 'Завантаження';

  @override
  String get uploadFinished => 'Завантаження завершено';

  @override
  String uploadingFile(int index, int total) {
    return 'Файл $index з $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count помилки',
      many: '$count помилок',
      few: '$count помилки',
      one: '$count помилка',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Резервне копіювання цього пристрою';

  @override
  String get backupNoAlbums => 'Виберіть альбоми для резервного копіювання';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Вибрано $count альбому',
      many: 'Вибрано $count альбомів',
      few: 'Вибрано $count альбоми',
      one: 'Вибрано $count альбом',
      zero: 'Альбоми не вибрано',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Альбоми для резервного копіювання';

  @override
  String get chooseAlbumsHint =>
      'Фото й відео з вибраних альбомів завантажуються на ваш сервер.';

  @override
  String get backupTotal => 'На пристрої';

  @override
  String get backupDone => 'Скопійовано';

  @override
  String get backupRemaining => 'Залишилося';

  @override
  String get backupNow => 'Створити копію зараз';

  @override
  String get backupIdle => 'Готово до роботи';

  @override
  String get backupCancelled => 'Резервне копіювання скасовано';

  @override
  String get backupFinished => 'Усе скопійовано';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count помилки',
      many: '$count помилками',
      few: '$count помилками',
      one: '$count помилкою',
    );
    return 'Завершено з $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Резервне копіювання зупинено: $reason';
  }

  @override
  String get backupAlreadyRunning => 'Резервне копіювання вже триває.';

  @override
  String get backupPhaseScanning => 'Сканування пристрою...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Підготовка файлів $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Порівняння із сервером...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Завантаження $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не вдалося скопіювати $count файлу',
      many: 'Не вдалося скопіювати $count файлів',
      few: 'Не вдалося скопіювати $count файли',
      one: 'Не вдалося скопіювати $count файл',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Налаштування резервного копіювання';

  @override
  String get backupWifiOnly => 'Лише через Wi-Fi';

  @override
  String get backupChargingOnly => 'Лише під час заряджання';

  @override
  String get backupIncludeVideos => 'Разом із відео';

  @override
  String get backupBackground => 'Фонове резервне копіювання';

  @override
  String get backupBackgroundHint =>
      'Запускається періодично, навіть коли застосунок закрито. Точний час визначає система.';

  @override
  String get backupBatteryTitle => 'Android може зупиняти резервне копіювання';

  @override
  String get backupBatteryText =>
      'Дозвольте PhotoRack використовувати батарею без обмежень, щоб копіювання тривало з вимкненим екраном і у фоні.';

  @override
  String get backupBatterySamsung =>
      'Samsung: також відкрийте Налаштування → Батарея → Обмеження використання у фоновому режимі й перевірте, що PhotoRack немає серед «Програм у режимі сну» чи «Програм у режимі глибокого сну».';

  @override
  String get backupBatteryAllow => 'Дозволити';

  @override
  String get backupBatterySettings => 'Налаштування програми';

  @override
  String get deviceName => 'Назва пристрою';

  @override
  String get backupTarget => 'Папка на сервері';

  @override
  String get backupFolderName => 'Назва папки для резервних копій';

  @override
  String get constraintsNotMet => 'Умови резервного копіювання не виконано';

  @override
  String get notOnWifi => 'Ви не підключені до Wi-Fi.';

  @override
  String get notCharging => 'Пристрій не заряджається.';

  @override
  String get runAnyway => 'Однаково запустити';

  @override
  String get backupNotifTitle => 'Резервне копіювання PhotoRack';

  @override
  String get backupNotifChannel => 'Перебіг резервного копіювання';

  @override
  String backupNotifUploading(int done, int total) {
    return 'Завантажено $done з $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Скопійовано $count файлу',
      many: 'Скопійовано $count файлів',
      few: 'Скопійовано $count файли',
      one: 'Скопійовано $count файл',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return 'Скопійовано: $count, не вдалося: $errors';
  }

  @override
  String get backupNotifFailed =>
      'Резервне копіювання зупинено. Його буде повторено пізніше.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Копіювання зупинено: $reason. Повторна спроба пізніше.';
  }

  @override
  String get favorites => 'Обране';

  @override
  String get favoritesEmpty => 'В обраному поки порожньо';

  @override
  String get favoritesEmptyHint =>
      'Торкніться сердечка на фото чи папці, щоб додати їх сюди.';

  @override
  String get searchFieldHint => 'Назва файлу, папка або камера';

  @override
  String get searchHint => 'Шукайте за назвою або виберіть фільтр';

  @override
  String get searchNoResults => 'Нічого не знайдено';

  @override
  String get typeImages => 'Фото';

  @override
  String get typeVideos => 'Відео';

  @override
  String get typeAll => 'Усі';

  @override
  String get mediaTypeFilter => 'Тип';

  @override
  String get includeSubfolders => 'Включити підпапки';

  @override
  String get dateRange => 'Діапазон дат';

  @override
  String get memories => 'Спогади';

  @override
  String get memoriesEmpty => 'Сьогодні спогадів немає';

  @override
  String get memoriesEmptyHint =>
      'Тут з\'являться фото, зроблені цього дня в попередні роки.';

  @override
  String get sharedWithMe => 'Надано мені';

  @override
  String get sharedByMe => 'Надано мною';

  @override
  String get sharedEmpty => 'Поки нічим не поділено';

  @override
  String get sharedEmptyHint =>
      'Тут з\'являться папки, якими з вами поділилися інші.';

  @override
  String get trash => 'Кошик';

  @override
  String get trashEmpty => 'Кошик порожній';

  @override
  String get trashEmptyHint =>
      'Видалені елементи зберігаються тут, доки їх не буде остаточно видалено.';

  @override
  String get restore => 'Відновити';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Відновлено $count елемента',
      many: 'Відновлено $count елементів',
      few: 'Відновлено $count елементи',
      one: 'Відновлено $count елемент',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Видалити назавжди';

  @override
  String get emptyTrash => 'Очистити кошик';

  @override
  String get emptyTrashConfirm => 'Остаточно видалити все з кошика?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Остаточно видалити $count елемента?',
      many: 'Остаточно видалити $count елементів?',
      few: 'Остаточно видалити $count елементи?',
      one: 'Остаточно видалити $count елемент?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'Цю дію не можна скасувати.';

  @override
  String get settings => 'Налаштування';

  @override
  String get settingsServer => 'Сервер';

  @override
  String get settingsAccount => 'Обліковий запис';

  @override
  String get settingsLibrary => 'Бібліотека';

  @override
  String get settingsAppearance => 'Вигляд';

  @override
  String get settingsStorage => 'Сховище';

  @override
  String get changePassword => 'Змінити пароль';

  @override
  String get newPassword => 'Новий пароль';

  @override
  String get repeatPassword => 'Повторіть новий пароль';

  @override
  String get passwordMin => 'Щонайменше 10 символів';

  @override
  String get passwordsDiffer => 'Паролі не збігаються';

  @override
  String get passwordChanged => 'Пароль змінено. Інші сеанси завершено.';

  @override
  String get twoFaOn => 'Увімкнено';

  @override
  String get twoFaOff => 'Вимкнено';

  @override
  String get twoFaEnable => 'Увімкнути двофакторну автентифікацію';

  @override
  String get twoFaDisable => 'Вимкнути двофакторну автентифікацію';

  @override
  String get twoFaDisabled => 'Двофакторну автентифікацію вимкнено';

  @override
  String get regenerateRecovery => 'Створити нові коди відновлення';

  @override
  String get sessions => 'Активні сеанси';

  @override
  String get thisDevice => 'Цей пристрій';

  @override
  String get lastSeen => 'Остання активність';

  @override
  String get revoke => 'Завершити цей сеанс';

  @override
  String get visibilityFilter => 'Видимі типи файлів';

  @override
  String get visibilityHint =>
      'Приховані файли залишаються на сервері й ніколи не видаляються. Вони просто не показуються.';

  @override
  String visibilityCustom(int count) {
    return 'Видимих розширень: $count';
  }

  @override
  String get presetAll => 'Усі';

  @override
  String get presetOnlyJpeg => 'Лише JPEG';

  @override
  String get presetNoRaw => 'Без RAW';

  @override
  String get catImages => 'Зображення';

  @override
  String get catRaw => 'Фото RAW';

  @override
  String get catVideos => 'Відео';

  @override
  String extCount(int visible, int total) {
    return '$visible з $total';
  }

  @override
  String get rawPairs => 'Фото з RAW-файлом';

  @override
  String get rawPairsHint =>
      'Коли RAW-файл і JPEG, HEIC, PNG чи інше зображення мають однакову назву в одній теці, показувати:';

  @override
  String get rawPairsJpeg =>
      'Зображення (JPEG, HEIC, ...), RAW — для завантаження';

  @override
  String get rawPairsRaw => 'RAW-файл';

  @override
  String get rawPairsBoth => 'Обидва файли';

  @override
  String get defaultView => 'Початковий екран';

  @override
  String get language => 'Мова';

  @override
  String get theme => 'Тема';

  @override
  String get themeSystem => 'Системна';

  @override
  String get themeLight => 'Світла';

  @override
  String get themeDark => 'Темна';

  @override
  String get clearCache => 'Очистити кеш зображень';

  @override
  String get cacheCleared => 'Кеш очищено';

  @override
  String get resetBackupState => 'Скинути стан резервного копіювання';

  @override
  String get resetBackupStateHint =>
      'Забути, які файли вже скопійовано. Файли, що вже є на сервері, буде виявлено знову, нічого не завантажиться двічі.';

  @override
  String get errBadRequest => 'Недійсний запит.';

  @override
  String get errUnauthorized =>
      'Ваш сеанс завершився або облікові дані неправильні.';

  @override
  String get errMfaRequired => 'Потрібен код двофакторної автентифікації.';

  @override
  String get errMfaEnrollment =>
      'Спершу налаштуйте двофакторну автентифікацію.';

  @override
  String get errConflict =>
      'Конфлікт: елемент із такою самою назвою або станом уже існує.';

  @override
  String get errTooLarge => 'Файл завеликий.';

  @override
  String get errInternal => 'Помилка сервера. Спробуйте пізніше.';

  @override
  String get errFacesDisabled => 'Розпізнавання облич на сервері не ввімкнено.';

  @override
  String get rightsTitle => 'Дозволи';

  @override
  String get rightRead => 'Перегляд і звантаження';

  @override
  String get rightCreate => 'Додавання файлів';

  @override
  String get rightEdit => 'Редагування';

  @override
  String get rightMove => 'Переміщення й перейменування';

  @override
  String get rightDelete => 'Видалення';

  @override
  String get rightShare => 'Доступ за посиланням';

  @override
  String get presetViewer => 'Глядач';

  @override
  String get presetContributor => 'Учасник';

  @override
  String get presetEditor => 'Редактор';

  @override
  String get presetManager => 'Менеджер';

  @override
  String get presetCustom => 'Власний';

  @override
  String get traverseOnlyTitle => 'Немає доступу до цієї папки';

  @override
  String get traverseOnlyHint =>
      'Ви можете лише перейти до вкладених папок, до яких маєте доступ.';

  @override
  String get noRightsHere => 'Тут вам не дозволено це робити.';

  @override
  String get shareFolderTitle => 'Поділитися папкою';

  @override
  String get shareWithUserTab => 'Користувач';

  @override
  String get shareWithGroupTab => 'Група';

  @override
  String get searchGroups => 'Пошук груп';

  @override
  String get noGroups => 'Груп не знайдено';

  @override
  String viaGroup(String name) {
    return 'через групу $name';
  }

  @override
  String get shareRightsUpdated => 'Дозволи оновлено';

  @override
  String groupLabel(String name) {
    return 'Група: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'від $owner';
  }

  @override
  String get albums => 'Альбоми';

  @override
  String get albumsMine => 'Мої';

  @override
  String get albumsShared => 'Надано мені';

  @override
  String get albumsEmpty => 'Альбомів ще немає';

  @override
  String get albumsEmptyHint =>
      'Створіть альбом і додайте фото з будь-якої папки.';

  @override
  String get newAlbum => 'Новий альбом';

  @override
  String get albumName => 'Назва альбому';

  @override
  String get albumCreated => 'Альбом створено';

  @override
  String get albumEmpty => 'Цей альбом порожній';

  @override
  String get albumEmptyHint => 'Додайте фото з хронології або папок.';

  @override
  String get addToAlbum => 'Додати до альбому';

  @override
  String get chooseAlbum => 'Виберіть альбом';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента додано до альбому',
      many: '$count елементів додано до альбому',
      few: '$count елементи додано до альбому',
      one: '$count елемент додано до альбому',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Прибрати з альбому';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента прибрано з альбому',
      many: '$count елементів прибрано з альбому',
      few: '$count елементи прибрано з альбому',
      one: '$count елемент прибрано з альбому',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Прибрати з альбому? Файли не зачіпаються.';

  @override
  String get renameAlbum => 'Перейменувати альбом';

  @override
  String get deleteAlbum => 'Видалити альбом';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Видалити альбом «$name»? Файли не зачіпаються.';
  }

  @override
  String get shareAlbum => 'Поділитися альбомом';

  @override
  String get albumPublicLink => 'Публічне посилання на альбом';

  @override
  String albumOwnerLabel(String name) {
    return 'Власник: $name';
  }

  @override
  String get albumPermView => 'Лише перегляд';

  @override
  String get albumPermWrite => 'Може додавати й прибирати';

  @override
  String get inAlbums => 'В альбомах';

  @override
  String get albumDownload => 'Звантажити альбом як ZIP';

  @override
  String get setAsCover => 'Зробити обкладинкою';

  @override
  String get coverSet => 'Обкладинку оновлено';

  @override
  String get people => 'Люди';

  @override
  String get peopleEmpty => 'Людей ще не розпізнано';

  @override
  String get peopleEmptyHint =>
      'Обличчя групуються автоматично після обробки фото.';

  @override
  String get personUnnamed => 'Без імені';

  @override
  String get personSimilarTitle => 'Можливо, та сама людина';

  @override
  String get personSimilarMerge => 'Об\'єднати';

  @override
  String get personSimilarNot => 'Не він';

  @override
  String get peopleShowUnnamed => 'Показати без імені';

  @override
  String get peopleNoNamed => 'Ще немає людей з іменами';

  @override
  String get peopleNoNamedHint =>
      'Дайте людям імена, щоб бачити їх тут. Інших теж знайдено: покажіть їх через «Показати без імені».';

  @override
  String get personSortNewest => 'Спершу нові';

  @override
  String get personSortOldest => 'Спершу старі';

  @override
  String get personSortAlbum => 'За альбомами';

  @override
  String get personSortFolder => 'За папками';

  @override
  String get personNoAlbum => 'Не в альбомі';

  @override
  String get personNoFolder => 'Лише через спільні альбоми';

  @override
  String get personGroupOrder => 'Порядок груп';

  @override
  String get personGroupName => 'За назвою';

  @override
  String get personGroupCount => 'Спершу з найбільшою кількістю фото';

  @override
  String get renamePerson => 'Указати ім\'я';

  @override
  String get personName => 'Ім\'я';

  @override
  String get mergePerson => 'Об\'єднати з...';

  @override
  String get mergeChoose => 'Виберіть особу для об\'єднання';

  @override
  String get peopleActionsHint =>
      'Торкніться людини, щоб побачити її фото. Утримуйте, щоб дати ім\'я, об\'єднати або приховати.';

  @override
  String get mergeDone => 'Людей об\'єднано';

  @override
  String mergeConfirm(String source, String target) {
    return 'Об\'єднати «$source» з «$target»?';
  }

  @override
  String get hidePerson => 'Приховати цю особу';

  @override
  String get unhidePerson => 'Показати цю особу';

  @override
  String get showHiddenPeople => 'Показати прихованих';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count обличчя',
      many: '$count облич',
      few: '$count обличчя',
      one: '$count обличчя',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Обличчя на цьому фото';

  @override
  String get assignFace => 'Змінити особу';

  @override
  String get assignFaceNew => 'Нова особа...';

  @override
  String get unassignFace => 'Відв\'язати від особи';

  @override
  String get faceUpdated => 'Обличчя оновлено';

  @override
  String get noFaces => 'Облич не виявлено';

  @override
  String get choosePerson => 'Виберіть особу';

  @override
  String get places => 'Місця';

  @override
  String get map => 'Карта';

  @override
  String get mapEmpty => 'Немає фото з GPS-координатами';

  @override
  String get placesEmpty => 'Місць ще немає';

  @override
  String get placesEmptyHint =>
      'Місця визначаються за GPS-координатами ваших фото.';

  @override
  String get geonamesAttribution => 'Назви місць: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© учасники OpenStreetMap';

  @override
  String get openPlaces => 'Огляд за місцями';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото',
      many: '$count фото',
      few: '$count фото',
      one: '$count фото',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count міста',
      many: '$count міст',
      few: '$count міста',
      one: '$count місто',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Місце';

  @override
  String get previous => 'Попереднє';

  @override
  String get next => 'Наступне';

  @override
  String get zoomIn => 'Збільшити';

  @override
  String get zoomOut => 'Зменшити';

  @override
  String get zoomFit => 'За розміром екрана';

  @override
  String get slideshowPlay => 'Почати слайд-шоу';

  @override
  String get slideshowPause => 'Призупинити слайд-шоу';

  @override
  String get slideshowInterval => 'Інтервал слайд-шоу';

  @override
  String secondsN(int n) {
    return '$n с';
  }

  @override
  String get filmstrip => 'Стрічка мініатюр';

  @override
  String get rotated => 'Фото повернуто';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Закрити';

  @override
  String get copiedTo => 'Скопійовано';

  @override
  String get downloadOriginal => 'Звантажити оригінал';

  @override
  String get renamedOk => 'Перейменовано';

  @override
  String get dateChanged => 'Дату змінено';

  @override
  String get viewerHelp =>
      'Стрілки: навігація. Пробіл: слайд-шоу або пауза. Esc: закрити.';

  @override
  String get zoomYears => 'Роки';

  @override
  String get zoomMonths => 'Місяці';

  @override
  String get zoomDays => 'Дні';

  @override
  String get timelineZoom => 'Масштаб хронології';

  @override
  String get updateAvailable => 'Доступна нова версія';

  @override
  String updateBody(String version, String current) {
    return 'Версія $version готова до встановлення (встановлено: $current).';
  }

  @override
  String get updateDownload => 'Звантажити й установити';

  @override
  String get updateLater => 'Пізніше';

  @override
  String get checkUpdates => 'Перевірити оновлення';

  @override
  String get upToDate => 'У вас остання версія';

  @override
  String get updateDownloading => 'Звантаження оновлення...';

  @override
  String get updateVerifyFailed =>
      'Контрольна сума не збігається. Оновлення відхилено.';

  @override
  String updateInstallFailed(String reason) {
    return 'Не вдалося запустити інсталятор: $reason';
  }

  @override
  String get updateIosLink => 'Відкрити посилання для iOS';

  @override
  String get updateUnavailable => 'На сервері немає опублікованого застосунку.';

  @override
  String get appVersionLabel => 'Версія застосунку';

  @override
  String get updatePermission =>
      'Дозвольте встановлення з цього джерела й спробуйте ще раз.';

  @override
  String moreCount(int count) {
    return 'Ще $count';
  }

  @override
  String get selectionNoRights => 'Деякі елементи не дозволяють цю дію.';

  @override
  String get reorderKeyboardHint =>
      'Використовуйте клавіші зі стрілками для навігації.';

  @override
  String get scopeLibrary => 'Уся бібліотека';

  @override
  String get allUsers => 'Усі користувачі';

  @override
  String get allUsersHint => 'Особисті простори всіх користувачів';

  @override
  String get privateSpaceBanner =>
      'Ви переглядаєте особистий простір іншого користувача. Цей доступ записується в журнал аудиту.';

  @override
  String get settingsPrivacy => 'Конфіденційність';

  @override
  String get fullAccessInactiveTitle => 'Повний доступ неактивний';

  @override
  String get fullAccessInactiveHint =>
      'Ваш обліковий запис має повний доступ, але він діє лише тоді, коли ввімкнено двофакторну автентифікацію (2FA). Увімкніть 2FA, щоб активувати його.';

  @override
  String get fullAccessYouHave => 'У вас повний доступ';

  @override
  String get fullAccessYouHaveHint =>
      'Ви можете бачити й змінювати особисті простори всіх користувачів. Вхід до них записується в журнал аудиту.';

  @override
  String get privacyWhoCanSee => 'Хто бачить усі особисті простори';

  @override
  String get privacyWhoCanSeeHint =>
      'Ці облікові записи мають повний доступ до бібліотеки, зокрема до особистих просторів усіх користувачів.';

  @override
  String get privacyNobody => 'Таких облікових записів немає';

  @override
  String get privacyActive => 'активний';

  @override
  String get privacyDormant => 'неактивний (немає 2FA)';

  @override
  String get backupVaultBlocked =>
      'Резервне копіювання призупинено: папка резервних копій розміщена в заблокованій папці (сейфі). Виберіть іншу папку для резервних копій.';

  @override
  String get biometricDisabled =>
      'Розблокування відбитком пальця / обличчям вимкнено';

  @override
  String get biometricEnableBody =>
      'Розблоковуйте цю папку на цьому пристрої відбитком пальця або обличчям замість введення пароля. Ключ зберігається в захищеному апаратному сховищі цього пристрою й видається лише після біометричної автентифікації.';

  @override
  String get biometricEnableFailed =>
      'Не вдалося ввімкнути біометричне розблокування';

  @override
  String get biometricEnableTitle =>
      'Увімкнути розблокування відбитком пальця / обличчям на цьому пристрої?';

  @override
  String get biometricEnabled =>
      'Розблокування відбитком пальця / обличчям увімкнено';

  @override
  String get biometricEnabledOnDevice => 'Увімкнено на цьому пристрої';

  @override
  String get biometricFailed =>
      'Біометричне розблокування не вдалося. Використайте пароль.';

  @override
  String get biometricInvalidated =>
      'Ваші біометричні дані змінилися, тому збережений ключ став недійсним. Розблокуйте паролем; потім можна знову ввімкнути біометричне розблокування.';

  @override
  String get biometricLockedOut =>
      'Забагато невдалих спроб. Використайте пароль.';

  @override
  String get biometricOffHint =>
      'Розблоковувати відбитком пальця або обличчям на цьому пристрої';

  @override
  String biometricPromptTitle(String name) {
    return 'Розблокувати $name';
  }

  @override
  String get biometricRevoked =>
      'Цей пристрій видалено з папки на сервері. Розблокуйте паролем.';

  @override
  String get biometricUnlock => 'Розблокування відбитком пальця / обличчям';

  @override
  String get compactLayout => 'Компактний вигляд';

  @override
  String get compactLayoutHint =>
      'Менші відступи, щільніші списки й панелі застосунку';

  @override
  String confirmDeleteSelection(String summary) {
    return 'Перемістити $summary в кошик?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня тому',
      many: '$count днів тому',
      few: '$count дні тому',
      one: '$count день тому',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count години тому',
      many: '$count годин тому',
      few: '$count години тому',
      one: '$count годину тому',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count хвилини тому',
      many: '$count хвилин тому',
      few: '$count хвилини тому',
      one: '$count хвилину тому',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Щойно';

  @override
  String get deletePermanently => 'Видалити назавжди';

  @override
  String get dontAskAgain => 'Більше не питати';

  @override
  String get enable => 'Увімкнути';

  @override
  String get notNow => 'Не зараз';

  @override
  String get encryptNow => 'Зашифрувати зараз';

  @override
  String get errUseVaultApi =>
      'Ця папка є сейфом; відкрийте її зі списку папок.';

  @override
  String get errVaultBadSecret => 'Неправильний пароль або ключ відновлення.';

  @override
  String get errVaultBusy =>
      'Папка зараз шифрується або розшифровується. Спробуйте ще раз, коли це завершиться.';

  @override
  String get errVaultLocked => 'Папку заблоковано. Спершу розблокуйте її.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders і $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папки',
      many: '$count папок',
      few: '$count папки',
      one: '$count папку',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елемента',
      many: '$count елементів',
      few: '$count елементи',
      one: '$count елемент',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Імпортувати ($count)';
  }

  @override
  String get lastUsed => 'Востаннє використано';

  @override
  String get leavesVaultTitle => 'Це залишить сейф';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count розшифрованого фото',
      many: '$count розшифрованих фото',
      few: '$count розшифровані фото',
      one: '$count розшифроване фото',
    );
    return '$_temp0 буде записано поза сейфом, і сейф більше не захищатиме їх.';
  }

  @override
  String get lockBgImmediately => 'Негайно';

  @override
  String get lockBgOneMinute => 'Через 1 хвилину';

  @override
  String get lockBgServer => 'Як налаштовано на сервері';

  @override
  String get lockOnBackground => 'Блокувати, коли застосунок переходить у фон';

  @override
  String get lockThisFolder => 'Заблокувати цю папку';

  @override
  String lockFolderTitle(String name) {
    return 'Заблокувати «$name»';
  }

  @override
  String get lockFolderIntro =>
      'Папка стане сейфом: її вміст буде зашифровано на сервері, і відкрити його зможете лише ви.';

  @override
  String get lockConseq1 =>
      'Фото з неї зникнуть із хронології, пошуку, карти, місць, людей, спогадів і обраного.';

  @override
  String get lockConseq2 =>
      'Нею не можна буде поділитися, створити посилання чи додати її до альбомів. Спершу потрібно видалити наявний спільний доступ і посилання.';

  @override
  String get lockConseq3 =>
      'Адміністратори й користувачі з повним доступом не зможуть її відкрити.';

  @override
  String get lockConseq4 =>
      'Якщо ви втратите і пароль, і ключ відновлення, вміст не можна буде відновити.';

  @override
  String get lockConseq5 =>
      'Наявний вміст шифрується у фоновому режимі; доки це не завершиться, папка доступна лише для читання.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count хвилини',
      many: '$count хвилин',
      few: '$count хвилини',
      one: '$count хвилина',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Паролі не збігаються';

  @override
  String get recoveryKey => 'Ключ відновлення';

  @override
  String get recoveryKeyExplain =>
      'Цей ключ відновлення розблоковує папку, якщо ви забудете пароль. Його показано лише один раз. Зберігайте його в надійному місці поза цим телефоном.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'Ключ відновлення PhotoRack для «$name»';
  }

  @override
  String get recoveryKeySavedConfirm => 'Я зберіг ключ відновлення';

  @override
  String get recoveryKeyTitle => 'Ключ відновлення';

  @override
  String get required => 'Обов\'язково';

  @override
  String get revokeAccess => 'Відкликати';

  @override
  String get revokeOthersAction => 'Завершити всі інші сеанси';

  @override
  String get revokeOthersBody =>
      'На всіх інших пристроях і в браузерах, де виконано вхід у ваш обліковий запис, потрібно буде увійти знову.';

  @override
  String get revokeOthersTitle => 'Завершити всі інші сеанси?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Завершено $count сеансу',
      many: 'Завершено $count сеансів',
      few: 'Завершено $count сеанси',
      one: 'Завершено $count сеанс',
      zero: 'Інших активних сеансів не було',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Виконувати у фоні';

  @override
  String get saveFile => 'Зберегти файл';

  @override
  String get sessionApiClient => 'API-клієнт';

  @override
  String get sessionApp => 'Застосунок PhotoRack';

  @override
  String sessionAppOn(String device) {
    return 'Застосунок PhotoRack на $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser на $os';
  }

  @override
  String get sessionWeb => 'Веббраузер';

  @override
  String get strengthEmpty => 'Введіть пароль';

  @override
  String get strengthWeak => 'Слабкий';

  @override
  String get strengthFair => 'Посередній';

  @override
  String get strengthGood => 'Добрий';

  @override
  String get strengthStrong => 'Надійний';

  @override
  String get unlock => 'Розблокувати';

  @override
  String unlockTitle(String name) {
    return 'Розблокувати «$name»';
  }

  @override
  String get unlockWithBiometrics => 'Відбиток пальця / обличчя';

  @override
  String get usePassword => 'Використати пароль';

  @override
  String get useRecoveryKey => 'Використати ключ відновлення';

  @override
  String get vaultAutoLock => 'Автоблокування';

  @override
  String get vaultAutoLockHint => 'Блокується після такого часу бездіяльності';

  @override
  String vaultAutoLockIn(String time) {
    return 'Автоблокування через $time';
  }

  @override
  String get vaultChangePassword => 'Змінити пароль';

  @override
  String get vaultCreating => 'Блокування папки...';

  @override
  String get vaultCurrentPassword => 'Поточний пароль';

  @override
  String get vaultDecryptAction => 'Розшифрувати';

  @override
  String get vaultDecryptBody =>
      'Увесь вміст буде розшифровано, і папка знову стане звичайною. Її знову бачитимуть люди, з якими нею поділилися, і вона знову індексуватиметься.';

  @override
  String get vaultDecryptHint => 'Перетворити її назад на звичайну папку';

  @override
  String get vaultDecryptTitle => 'Розшифрувати й назавжди розблокувати папку';

  @override
  String get vaultDecrypted => 'Папка знову звичайна';

  @override
  String get vaultDecrypting => 'Розшифрування...';

  @override
  String get vaultDeleteConfirmBody =>
      'Елементи, видалені із сейфа, НЕ переміщуються в кошик. Цю дію не можна скасувати.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'Остаточно видалити $summary?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '«$name» і ВЕСЬ вміст буде знищено. Немає ні кошика, ні шляху назад.';
  }

  @override
  String get vaultDeleteFinalTitle => 'Видалити сейф назавжди?';

  @override
  String get vaultDeleteHint => 'Знищує папку й усе, що в ній';

  @override
  String get vaultDeleteNameMismatch => 'Назва не збігається';

  @override
  String get vaultDeleteTitle => 'Видалити назавжди';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Введіть «$name» для підтвердження';
  }

  @override
  String vaultDeleted(String summary) {
    return '$summary: видалено назавжди';
  }

  @override
  String get vaultDeletedForever => 'Сейф видалено';

  @override
  String get vaultDevices => 'Пристрої з біометричним розблокуванням';

  @override
  String get vaultEmpty => 'Цей сейф порожній';

  @override
  String get vaultEmptyHint =>
      'Завантажте фото або імпортуйте їх із бібліотеки.';

  @override
  String get vaultEncrypting => 'Шифрування...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary буде розшифровано в $dest. Вони більше не будуть захищені.';
  }

  @override
  String get vaultExportCopy => 'Копіювати назовні';

  @override
  String get vaultExportHere => 'Експортувати сюди';

  @override
  String get vaultExportMove => 'Перемістити назовні';

  @override
  String get vaultExportOut => 'Експортувати в бібліотеку...';

  @override
  String get vaultExportTo => 'Експортувати в папку';

  @override
  String get vaultExportToDevice => 'Зберегти в галерею пристрою';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Експортовано $count елемента',
      many: 'Експортовано $count елементів',
      few: 'Експортовано $count елементи',
      one: 'Експортовано $count елемент',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Експортування...';

  @override
  String get vaultImportCopy => 'Копіювати (залишити оригінал)';

  @override
  String get vaultImportCopyHint =>
      'Незашифрований оригінал залишиться в бібліотеці';

  @override
  String get vaultImportFromLibrary => 'Імпортувати з бібліотеки';

  @override
  String get vaultImportMove => 'Перемістити (рекомендовано)';

  @override
  String get vaultImportMoveHint => 'Оригінал буде видалено з бібліотеки';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Імпортувати $count елемента',
      many: 'Імпортувати $count елементів',
      few: 'Імпортувати $count елементи',
      one: 'Імпортувати $count елемент',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Імпортовано $count елемента',
      many: 'Імпортовано $count елементів',
      few: 'Імпортовано $count елементи',
      one: 'Імпортовано $count елемент',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Імпортування...';

  @override
  String get vaultJobFailed => 'Операція не вдалася';

  @override
  String get vaultLockFolderAction => 'Заблокувати папку';

  @override
  String get vaultLockNow => 'Заблокувати зараз';

  @override
  String get vaultLocked => 'Заблоковано';

  @override
  String get vaultUnlocked => 'Розблоковано';

  @override
  String get vaultNewPassword => 'Новий пароль';

  @override
  String get vaultNoDevices => 'Немає зареєстрованих пристроїв';

  @override
  String get vaultOwnerOnly => 'Відкрити цей сейф може лише власник';

  @override
  String get vaultPassword => 'Пароль';

  @override
  String get vaultPasswordChanged => 'Пароль змінено';

  @override
  String get vaultPasswordConfirm => 'Підтвердьте пароль';

  @override
  String vaultPasswordHint(int min) {
    return 'Виберіть надійний пароль щонайменше з $min символів. Він знадобиться, щоб відкрити папку.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'У цій папці знайдено $count незашифрованого файлу',
      many: 'У цій папці знайдено $count незашифрованих файлів',
      few: 'У цій папці знайдено $count незашифровані файли',
      one: 'У цій папці знайдено $count незашифрований файл',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'Доки це не завершиться, папка доступна лише для читання.';

  @override
  String get vaultRevokeDeviceBody =>
      'Цей пристрій більше не зможе розблоковувати папку біометрією.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'Відкликати «$name»?';
  }

  @override
  String get vaultRootName => 'Сейф';

  @override
  String get vaultRotateKey => 'Замінити ключ відновлення';

  @override
  String get vaultRotateKeyAction => 'Створити новий ключ';

  @override
  String get vaultRotateKeyHint => 'Старий ключ відновлення перестане діяти';

  @override
  String get vaultSetPassword => 'Установіть пароль';

  @override
  String get vaultSettings => 'Налаштування сейфа';

  @override
  String get errInsufficientStorage =>
      'На сервері закінчилося місце. Звільніть місце на сервері й спробуйте ще раз.';

  @override
  String get errVaultCorrupt =>
      'Ця папка пошкоджена, і її неможливо прочитати. Зверніться до адміністратора.';

  @override
  String get vaultPasswordNeededTitle => 'Введіть пароль папки, щоб продовжити';

  @override
  String get mapTruncated => 'Показано лише 50 000 найновіших місць';

  @override
  String get addToFavorites => 'Додати до обраного';

  @override
  String get removeFromFavorites => 'Прибрати з обраного';

  @override
  String get favoritesFolders => 'Папки';

  @override
  String get favoritesCardHint => 'Позначені вами фото, відео й папки';

  @override
  String get linkedFolders => 'Пов\'язані папки';

  @override
  String get folderMissing => 'Відсутня';

  @override
  String get folderMissingHint => 'Цієї папки більше не існує.';

  @override
  String get removeLink => 'Видалити зв\'язок';

  @override
  String get removeLinkConfirm =>
      'Папка залишиться на місці; буде видалено лише її зв\'язок із цим альбомом. Фото, додані окремо, залишаться в альбомі.';

  @override
  String get linkRemoved => 'Зв\'язок видалено';

  @override
  String get albumFolderModeTitle => 'Як додати папки';

  @override
  String get albumFolderLink =>
      'Пов\'язати папку (нові фото з\'являтимуться автоматично)';

  @override
  String get albumFolderSnapshot => 'Лише поточні фото';

  @override
  String get albumIncludeSubfolders => 'Разом із вкладеними папками';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папки пов\'язано з альбомом',
      many: '$count папок пов\'язано з альбомом',
      few: '$count папки пов\'язано з альбомом',
      one: '$count папку пов\'язано з альбомом',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Додано до обраного';

  @override
  String get favoritesRemovedFolders => 'Прибрано з обраного';

  @override
  String get favoritesFoldersEmptyHint =>
      'Торкніться сердечка на фото чи папці, щоб додати їх сюди.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'На цьому сервері працює PhotoRack $version, старіша за версію $min, потрібну цьому застосунку. Деякі функції можуть не працювати. Попросіть адміністратора оновити сервер.';
  }

  @override
  String get serverApiNewerWarning =>
      'Цей сервер використовує новіший API, ніж розуміє цей застосунок. Оновіть застосунок.';

  @override
  String get storageUnavailableWarning =>
      'Сервер зараз не має доступу до фотобібліотеки. Перегляд може не працювати, і нічого не можна змінити, доки адміністратор не виправить проблему.';

  @override
  String get serverBuildLabel => 'Збірка сервера';

  @override
  String get folderCoverMenu => 'Зробити обкладинкою папки';

  @override
  String get folderCoverTitle => 'Зробити обкладинкою папки';

  @override
  String get folderCoverHint =>
      'Виберіть папку, яку має представляти це фото. Його може використати будь-яка папка на цій гілці, аж до верхнього рівня простору.';

  @override
  String get folderCoverCurrent => 'поточна';

  @override
  String get folderCoverNone =>
      'Ви не можете змінити обкладинку жодної папки на цій гілці.';

  @override
  String folderCoverSet(String name) {
    return 'Тепер це фото — обкладинка «$name»';
  }

  @override
  String get folderCoverReset => 'Використовувати автоматичну обкладинку';

  @override
  String folderCoverResetDone(String name) {
    return '«$name» знову використовує автоматичну обкладинку';
  }

  @override
  String get findAlbum => 'Знайти альбом';

  @override
  String get backupCameraHint => 'Фото й відео, зняті камерою (рекомендовано)';

  @override
  String get backupAllPhotosHint =>
      'Усе на телефоні: також знімки екрана, зображення з Viber, WhatsApp та інших застосунків і звантаження';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Завантажено: $uploaded · Вже на сервері: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return 'Завантажити файли ($count)?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return 'Фото та відео з цього телефона, яких немає на сервері, буде завантажено: $send. Ще $placed вже є на сервері; їх лише буде поміщено в папку резервних копій, без завантаження.\n\nЯкщо ви вже скопіювали ці фото на сервер іншим способом, скасуйте й перевірте, що копія є в бібліотеці.';
  }

  @override
  String get backupLargeGo => 'Завантажити';

  @override
  String get backupTargetPick => 'Папка резервних копій';

  @override
  String get backupTargetHere => 'Зберігати сюди';

  @override
  String get backupTargetPersonalOnly =>
      'Виберіть папку у своєму особистому просторі';

  @override
  String get backupLayout => 'Підпапки';

  @override
  String get backupLayoutYearMonth => 'Рік і місяць (2024/05)';

  @override
  String get backupLayoutYear => 'Рік (2024)';

  @override
  String get backupLayoutNone => 'Немає, усе в одній папці';

  @override
  String get backupLayoutHint =>
      'Стосується нових завантажень; уже збережені файли лишаються на місці.';

  @override
  String get viewerShowTools => 'Показати інструменти';

  @override
  String get viewerOpenRaw => 'Відкрити файл RAW';

  @override
  String get viewerBackFromRaw => 'Назад до фото';

  @override
  String get viewerHideTools => 'Сховати інструменти';

  @override
  String get accountsTitle => 'Сервери та облікові записи';

  @override
  String get accountAdd => 'Додати сервер або обліковий запис';

  @override
  String get accountSignedOut => 'Вихід виконано: торкніться, щоб увійти';

  @override
  String get accountBackupHere => 'Резервна копія телефона йде сюди';

  @override
  String get accountRemove => 'Видалити з цього телефона';

  @override
  String accountRemoveConfirm(String name, String url) {
    return 'Видалити $name ($url) з цього телефона? Ви вийдете з облікового запису, а запис про те, що цей телефон туди скопіював, буде забуто. На сервері нічого не видаляється.';
  }

  @override
  String get accountSignInThere => 'Увійти туди';

  @override
  String get changeAddress => 'Змінити адресу';

  @override
  String get changeAddressHint =>
      'Нова адреса цього сервера, наприклад після зміни домену. Вхід, резервне копіювання та налаштування залишаються.';

  @override
  String get addressChanged => 'Адресу змінено';

  @override
  String get addressUnreachable =>
      'За цією адресою не відповідає сервер PhotoRack.';

  @override
  String get addressOtherServer =>
      'Ця адреса веде на інший сервер PhotoRack. Його можна додати як окремий обліковий запис.';

  @override
  String get addressCannotVerify =>
      'Неможливо перевірити, що це той самий сервер (потрібен PhotoRack 1.6.0 або новіший, і стара адреса має ще відповідати). Натомість можна увійти за новою адресою.';

  @override
  String get backupServer => 'Резервна копія на';

  @override
  String get backupServerPick => 'Який сервер отримує резервну копію телефона?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Задається в $name: перейдіть до цього облікового запису, щоб змінити';
  }

  @override
  String get personUsePhoto => 'Зробити фото людини';

  @override
  String get personPhotoSet => 'Фото встановлено';

  @override
  String get peopleMergeChoose =>
      'Виберіть особу, яку слід залишити. Інших буде об\'єднано з нею.';

  @override
  String get peopleMergeInto => 'Об\'єднати з іншою особою';

  @override
  String get peopleMergeSelected => 'Об\'єднати вибраних';

  @override
  String get peopleSelect => 'Вибрати';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by називає цю людину $name';
  }

  @override
  String get personNameUse => 'Використати ім\'я';

  @override
  String get inboxTitle => 'Сповіщення';

  @override
  String get inboxEmpty => 'Сповіщень немає.';

  @override
  String get inboxMarkAll => 'Позначити всі як прочитані';

  @override
  String get inboxClear => 'Очистити';

  @override
  String inboxShare(String by, String name) {
    return '$by поділився(-лася) з вами папкою $name';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by поділився(-лася) з вами альбомом $name';
  }

  @override
  String get inboxNewPeople => 'У ваших фото знайдено нових людей';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by додав(ла) фото до $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Ваше посилання $name відкрито';
  }

  @override
  String get twoStepChoose => 'Як ви хочете отримувати коди?';

  @override
  String get twoStepApp => 'Застосунок-автентифікатор';

  @override
  String get twoStepAppHint =>
      'Код із застосунку на кшталт Aegis чи Google Authenticator. Найнадійніше; потрібно для повного доступу.';

  @override
  String get twoStepEmail => 'Ел. пошта';

  @override
  String get twoStepEmailHint =>
      'Під час кожного входу вам надсилається код поштою.';

  @override
  String get twoStepEmailIntro =>
      'Під час кожного входу на цю адресу надходитиме 6-значний код.';

  @override
  String get twoStepAddress => 'Адреса ел. пошти';

  @override
  String get twoStepSendCode => 'Надіслати код';

  @override
  String twoStepSent(String addr) {
    return 'Ми надіслали код на $addr.';
  }

  @override
  String get twoStepSendAgain => 'Надіслати ще раз';

  @override
  String twoStepLoginHint(String addr) {
    return 'Ми надіслали 6-значний код на $addr. Введіть його тут або код відновлення.';
  }

  @override
  String get twoStepMailWait =>
      'Код щойно надіслано: перевірте пошту (і папку «Спам»).';

  @override
  String get twoStepMailFailed =>
      'Не вдалося надіслати код поштою. Спробуйте трохи згодом або скористайтеся кодом відновлення.';

  @override
  String twoStepOnEmail(String addr) {
    return 'Двоетапну перевірку ввімкнено: коди надходять на $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'Для повного доступу потрібен застосунок-автентифікатор: кодів поштою недостатньо. Вимкніть двоетапну перевірку й увімкніть її знову із застосунком.';

  @override
  String get vaultLockOnLeave => 'Під час кожного виходу (питати щоразу)';

  @override
  String get vaultLocksOnLeave => 'Блокується під час виходу';

  @override
  String get vaultPinTitle => 'PIN-код або графічний ключ';

  @override
  String get vaultPinOffHint =>
      'Відкривати цю заблоковану папку на цьому пристрої власним PIN-кодом або графічним ключем';

  @override
  String get vaultPinOnPin => 'Увімкнено: PIN-код на цьому пристрої';

  @override
  String get vaultPinOnPattern => 'Увімкнено: графічний ключ на цьому пристрої';

  @override
  String get vaultPinKindPin => 'PIN-код';

  @override
  String get vaultPinKindPattern => 'Графічний ключ';

  @override
  String get vaultPinEnter => 'Введіть PIN-код (щонайменше 4 цифри)';

  @override
  String get vaultPinRepeat => 'Введіть PIN-код ще раз';

  @override
  String get vaultPatternDraw => 'Намалюйте ключ (щонайменше 4 точки)';

  @override
  String get vaultPatternRepeat => 'Намалюйте ключ ще раз';

  @override
  String get vaultPinMismatch => 'Не збігаються. Спробуйте ще раз.';

  @override
  String get vaultPatternTooShort => 'З’єднайте щонайменше 4 точки.';

  @override
  String get vaultPinSetupHint =>
      'Лише для цієї заблокованої папки на цьому пристрої. Після 5 хибних спроб його буде видалено, і знадобиться пароль.';

  @override
  String get vaultPinEnabled => 'Розблокування PIN-кодом увімкнено';

  @override
  String get vaultPinDisabled => 'Розблокування PIN-кодом вимкнено';

  @override
  String vaultPinWrong(int n) {
    return 'Неправильно. Залишилось спроб: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Забагато хибних спроб: розблокуйте паролем і задайте PIN-код знову.';

  @override
  String get vaultUsePin => 'PIN-кодом';

  @override
  String get vaultUsePattern => 'Графічним ключем';

  @override
  String get vaultPinUnlockHint => 'Введіть PIN-код';

  @override
  String get vaultPatternUnlockHint => 'Намалюйте ключ';

  @override
  String get castToTv => 'Показати на телевізорі';

  @override
  String get castChooseTv => 'Виберіть телевізор';

  @override
  String get castSearching => 'Пошук телевізорів…';

  @override
  String get castNoneFound =>
      'Телевізор ще не знайдено. Перевірте, чи він увімкнений, чи в тій самій мережі Wi-Fi, що й телефон, і чи вимкнено VPN.';

  @override
  String get castUnavailable =>
      'Не вдалося запустити трансляцію. Перевірте, чи сервіси Google Play встановлено й оновлено.';

  @override
  String castShowingOn(String name) {
    return 'Показується на $name';
  }

  @override
  String get castStop => 'Зупинити трансляцію';

  @override
  String get castPreparing => 'Відео готується для телевізора…';

  @override
  String get castUnsupported => 'Цей файл не можна показати на телевізорі';

  @override
  String get castFailed => 'Не вдалося надіслати на телевізор';

  @override
  String get castConnectFailed => 'Не вдалося підключитися до телевізора';

  @override
  String get castPlay => 'Відтворити';

  @override
  String get castPause => 'Пауза';

  @override
  String get castBack10 => 'Назад на 10 секунд';

  @override
  String get castForward10 => 'Вперед на 10 секунд';

  @override
  String inboxBackupFailed(String name) {
    return 'Не вдалося створити резервну копію $name';
  }

  @override
  String get themeColors => 'Кольори';

  @override
  String get themeHint =>
      'Кольори належать вашому обліковому запису: вони однакові в кожному браузері та в застосунку. Решта підлаштовується під них, щоб усе було читабельним. Перегляд фотографії лишається темним.';

  @override
  String get loginPicMenu => 'Помістити на сторінку входу';

  @override
  String get loginPicConfirm =>
      'Кожен, хто відкриє сторінку входу, побачить цю фотографію, навіть без облікового запису.';

  @override
  String get loginPicSet => 'Зображення тепер на сторінці входу';

  @override
  String get themeOwnAccent => 'Власний основний колір';

  @override
  String get themeOwnBgLight => 'Тло у світлому режимі';

  @override
  String get themeOwnBgDark => 'Тло в темному режимі';

  @override
  String get themeNameGreen => 'Зелена';

  @override
  String get themeNameOcean => 'Океан';

  @override
  String get themeNameViolet => 'Фіолетова';

  @override
  String get themeNameRose => 'Троянда';

  @override
  String get themeNameTerracotta => 'Теракота';

  @override
  String get themeNameGold => 'Золото';

  @override
  String get themeNameGraphite => 'Графіт';

  @override
  String get colorHue => 'Відтінок';

  @override
  String get colorSaturation => 'Насиченість';

  @override
  String get colorLightness => 'Світлість';

  @override
  String get shareSaveIn => 'Нові фото зберігаються в';

  @override
  String get shareSaveHere => 'Зберегти тут';

  @override
  String get shareSaveHint =>
      'Те, що вже є на сервері, повторно не завантажується.';

  @override
  String get shareNoAlbum => 'Лише зберегти, без альбому';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елементів на сервері',
      few: '$count елементи на сервері',
      one: '$count елемент на сервері',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елементів уже були в альбомі',
      few: '$count елементи вже були в альбомі',
      one: '$count елемент уже був в альбомі',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елементів не додано',
      few: '$count елементи не додано',
      one: '$count елемент не додано',
    );
    return '$_temp0: вони вже в альбомі, або його власник не бачить папку, у якій їх збережено.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Власник цього альбому: $name. У ньому видно лише фото, доступні власнику, тому збережіть їх у папці, до якої маєте доступ ви обоє.';
  }

  @override
  String get sharePickFolder => 'Вибрати папку';

  @override
  String get shareOpenAlbum => 'Відкрити альбом';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Відновлення місця зйомки $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Фото на сервері з відновленим місцем зйомки: $count';
  }
}
