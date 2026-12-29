// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get languageName => 'Русский';

  @override
  String get ok => 'ОК';

  @override
  String get cancel => 'Отмена';

  @override
  String get back => 'Назад';

  @override
  String get retry => 'Повторить';

  @override
  String get save => 'Сохранить';

  @override
  String get delete => 'Удалить';

  @override
  String get create => 'Создать';

  @override
  String get copy => 'Копировать';

  @override
  String get copied => 'Скопировано';

  @override
  String get share => 'Поделиться';

  @override
  String get rename => 'Переименовать';

  @override
  String get edit => 'Изменить';

  @override
  String get more => 'Ещё';

  @override
  String get info => 'Сведения';

  @override
  String get done => 'Готово';

  @override
  String get never => 'Никогда';

  @override
  String get select => 'Выбрать';

  @override
  String get selectAll => 'Выбрать все';

  @override
  String get reset => 'Сбросить';

  @override
  String get discard => 'Отменить';

  @override
  String get continueLabel => 'Продолжить';

  @override
  String get verify => 'Проверить';

  @override
  String get date => 'Дата';

  @override
  String get folder => 'Папка';

  @override
  String get location => 'Место';

  @override
  String get dimensions => 'Подробности';

  @override
  String get version => 'Версия';

  @override
  String get admin => 'администратор';

  @override
  String selectedCount(int count) {
    return 'Выбрано: $count';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта',
      many: '$count объектов',
      few: '$count объекта',
      one: '$count объект',
      zero: 'Пусто',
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
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Хронология';

  @override
  String get navFolders => 'Папки';

  @override
  String get navBackup => 'Резервное копирование';

  @override
  String get navMore => 'Ещё';

  @override
  String get errNetwork =>
      'Нет связи с сервером. Проверьте подключение и адрес сервера.';

  @override
  String get errGeneric => 'Что-то пошло не так.';

  @override
  String get errForbidden => 'У вас нет прав на это действие.';

  @override
  String get errNotFound => 'Не найдено.';

  @override
  String get errQuota => 'Квота хранилища превышена.';

  @override
  String get errUnsupported => 'Этот тип файлов не поддерживается.';

  @override
  String errTooMany(int seconds) {
    return 'Слишком много попыток. Повторите через $seconds с.';
  }

  @override
  String get errIpBlocked => 'Этот адрес заблокирован администратором сервера.';

  @override
  String get errIpNotAllowed =>
      'Этот аккаунт нельзя использовать с этого адреса. Разрешённые адреса задаются в веб-интерфейсе.';

  @override
  String get errCaptcha =>
      'Проверка при входе не пройдена. Попробуйте ещё раз.';

  @override
  String get errInvalidName =>
      'Недопустимое имя. Не используйте «/» и точку в начале.';

  @override
  String get errInvalidUrl => 'Введите правильный адрес сервера.';

  @override
  String get errNoToken => 'Сервер не вернул токен сеанса.';

  @override
  String get errGalleryPermission =>
      'Доступ к фотографиям запрещён. Разрешите его в настройках системы.';

  @override
  String get galleryLimitedTitle => 'Приложение видит не все фото';

  @override
  String get galleryLimitedText =>
      'Android даёт ему только выбранные вами фото или ни одного. Чтобы выбрать альбомы и копировать всё, разрешите доступ ко всем фото: Разрешения > Фото и видео > Разрешить все.';

  @override
  String get connectToServer => 'Подключение к серверу';

  @override
  String get connectHint => 'Введите адрес вашего сервера PhotoRack.';

  @override
  String get serverUrl => 'Адрес сервера';

  @override
  String get httpWarning =>
      'Это подключение не зашифровано (http). Ваш пароль и фото могут быть перехвачены. Используйте его только в доверенной локальной сети.';

  @override
  String get signIn => 'Войти';

  @override
  String get username => 'Имя пользователя';

  @override
  String get password => 'Пароль';

  @override
  String get showPassword => 'Показать пароль';

  @override
  String get hidePassword => 'Скрыть пароль';

  @override
  String get server2faNote =>
      'Этот сервер требует двухфакторную аутентификацию.';

  @override
  String get twoFaTitle => 'Двухфакторная аутентификация';

  @override
  String get twoFaLoginHint =>
      'Введите 6-значный код из приложения-аутентификатора или код восстановления.';

  @override
  String get twoFaCodeOrRecovery => 'Код или код восстановления';

  @override
  String get twoFaCode => '6-значный код';

  @override
  String get twoFaRequiredTitle => 'Настройка двухфакторной аутентификации';

  @override
  String get twoFaRequiredBody =>
      'Сервер требует двухфакторную аутентификацию. Настройте её сейчас, чтобы продолжить пользоваться PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'Подтвердите пароль, чтобы создать секрет для приложения-аутентификатора.';

  @override
  String get twoFaScanInstructions =>
      'Отсканируйте QR-код приложением-аутентификатором или введите секрет вручную. Затем введите 6-значный код.';

  @override
  String get twoFaSecretLabel => 'Секретный ключ';

  @override
  String get verifyAndEnable => 'Проверить и включить';

  @override
  String get currentPassword => 'Текущий пароль';

  @override
  String get recoveryCodesTitle => 'Коды восстановления';

  @override
  String get recoveryCodesHint =>
      'Храните эти коды в надёжном месте. Каждый можно использовать один раз, если вы потеряете доступ к приложению-аутентификатору. Больше они показаны не будут.';

  @override
  String get recoverySaved => 'Коды сохранены';

  @override
  String get logout => 'Выйти';

  @override
  String get logoutConfirm => 'Выйти на этом устройстве?';

  @override
  String get scope => 'Область';

  @override
  String get scopeAll => 'Все фото';

  @override
  String get scopePersonal => 'Личное';

  @override
  String get scopeShared => 'Общее';

  @override
  String get search => 'Поиск';

  @override
  String get timelineEmpty => 'Пока нет фото';

  @override
  String get timelineEmptyHint =>
      'Загрузите фото или включите резервное копирование, чтобы увидеть их здесь.';

  @override
  String get fastScroller => 'Быстрая прокрутка';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years года назад',
      many: '$years лет назад',
      few: '$years года назад',
      one: '$years год назад',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Все папки';

  @override
  String get newFolder => 'Новая папка';

  @override
  String get folderName => 'Название папки';

  @override
  String get noSubfolders => 'Здесь нет вложенных папок';

  @override
  String get folderEmpty => 'Эта папка пуста';

  @override
  String get folderEmptyHint => 'Загрузите фото кнопкой ниже.';

  @override
  String get sort => 'Сортировка';

  @override
  String get sortDate => 'Дата';

  @override
  String get sortName => 'Имя';

  @override
  String get sortSize => 'Размер';

  @override
  String get ascending => 'по возрастанию';

  @override
  String get descending => 'по убыванию';

  @override
  String get upload => 'Загрузить';

  @override
  String get uploadHere => 'Загрузить сюда';

  @override
  String get moveTo => 'Переместить в...';

  @override
  String get copyTo => 'Копировать в...';

  @override
  String get moveHere => 'Переместить сюда';

  @override
  String get copyHere => 'Копировать сюда';

  @override
  String get shareWithUser => 'Поделиться с пользователем';

  @override
  String get searchUsers => 'Поиск пользователей';

  @override
  String get alreadySharedWith => 'Доступ есть у';

  @override
  String get stopSharing => 'Закрыть доступ';

  @override
  String get permRead => 'Только просмотр';

  @override
  String get permWrite => 'Может изменять';

  @override
  String sharedWith(String name) {
    return 'Доступ: $name';
  }

  @override
  String get createLink => 'Создать публичную ссылку';

  @override
  String get manageLinks => 'Публичные ссылки';

  @override
  String get linkCreated => 'Ссылка создана';

  @override
  String get allowDownload => 'Разрешить скачивание';

  @override
  String get linkExpires => 'Действует до';

  @override
  String get linkPasswordOptional => 'Пароль (необязательно)';

  @override
  String get passwordProtected => 'Защищена паролем';

  @override
  String get noLinks => 'У этой папки нет публичных ссылок.';

  @override
  String get downloadZip => 'Скачать как ZIP';

  @override
  String get preparingZip => 'Подготовка ZIP-архива...';

  @override
  String get downloading => 'Скачивание...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалить $count объекта?',
      many: 'Удалить $count объектов?',
      few: 'Удалить $count объекта?',
      one: 'Удалить $count объект?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return 'Удалить «$name»?';
  }

  @override
  String get deleteGoesToTrash =>
      'Объекты перемещаются в корзину, их можно восстановить.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта перемещено в корзину',
      many: '$count объектов перемещено в корзину',
      few: '$count объекта перемещены в корзину',
      one: '$count объект перемещён в корзину',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта перемещено',
      many: '$count объектов перемещено',
      few: '$count объекта перемещены',
      one: '$count объект перемещён',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта скопировано',
      many: '$count объектов скопировано',
      few: '$count объекта скопированы',
      one: '$count объект скопирован',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return 'Ошибок: $count';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта сохранено в галерею',
      many: '$count объектов сохранено в галерею',
      few: '$count объекта сохранены в галерею',
      one: '$count объект сохранён в галерею',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Сохранить на устройство';

  @override
  String get favorite => 'В избранное';

  @override
  String get showInFolder => 'Показать в папке';

  @override
  String get editDate => 'Изменить дату';

  @override
  String get videoFailed => 'Не удалось подготовить видео к воспроизведению.';

  @override
  String get videoWatch1080 => 'Смотреть в 1080p';

  @override
  String videoProcessing(int percent) {
    return 'Подготовка видео... $percent%';
  }

  @override
  String get saveChanges => 'Сохранить изменения';

  @override
  String get saveOverwrite => 'Заменить оригинал';

  @override
  String get saveOverwriteHint => 'Оригинал попадёт в корзину.';

  @override
  String get saveCopy => 'Сохранить копию';

  @override
  String get saveCopyHint => 'Создаёт новый файл рядом с оригиналом.';

  @override
  String get saving => 'Сохранение...';

  @override
  String get discardChanges => 'Отменить изменения?';

  @override
  String get rotateLeft => 'Повернуть влево';

  @override
  String get rotateRight => 'Повернуть вправо';

  @override
  String get flipHorizontal => 'Отразить по горизонтали';

  @override
  String get flipVertical => 'Отразить по вертикали';

  @override
  String get toolRotate => 'Поворот';

  @override
  String get toolCrop => 'Обрезка';

  @override
  String get toolAdjust => 'Коррекция';

  @override
  String get cropFree => 'Свободно';

  @override
  String get brightness => 'Яркость';

  @override
  String get contrast => 'Контраст';

  @override
  String get saturation => 'Насыщенность';

  @override
  String get mute => 'Без звука';

  @override
  String trimLength(String duration) {
    return 'Длительность $duration';
  }

  @override
  String get pickMedia => 'Выберите фото и видео';

  @override
  String get allPhotos => 'Все фото';

  @override
  String get noDeviceMedia => 'На этом устройстве нет фото и видео';

  @override
  String uploadCount(int count) {
    return 'Загрузить ($count)';
  }

  @override
  String get uploading => 'Загрузка';

  @override
  String get uploadFinished => 'Загрузка завершена';

  @override
  String uploadingFile(int index, int total) {
    return 'Файл $index из $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ошибки',
      many: '$count ошибок',
      few: '$count ошибки',
      one: '$count ошибка',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Резервное копирование этого устройства';

  @override
  String get backupNoAlbums => 'Выберите альбомы для резервного копирования';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выбрано $count альбома',
      many: 'Выбрано $count альбомов',
      few: 'Выбрано $count альбома',
      one: 'Выбран $count альбом',
      zero: 'Альбомы не выбраны',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Альбомы для резервного копирования';

  @override
  String get chooseAlbumsHint =>
      'Фото и видео из выбранных альбомов загружаются на ваш сервер.';

  @override
  String get backupTotal => 'На устройстве';

  @override
  String get backupDone => 'Скопировано';

  @override
  String get backupRemaining => 'Осталось';

  @override
  String get backupNow => 'Создать копию сейчас';

  @override
  String get backupIdle => 'Готово к работе';

  @override
  String get backupCancelled => 'Резервное копирование отменено';

  @override
  String get backupFinished => 'Всё скопировано';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ошибки',
      many: '$count ошибок',
      few: '$count ошибки',
      one: '$count ошибка',
    );
    return 'Завершено: $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Резервное копирование остановлено: $reason';
  }

  @override
  String get backupAlreadyRunning => 'Резервное копирование уже выполняется.';

  @override
  String get backupPhaseScanning => 'Сканирование устройства...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Подготовка файлов $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Сравнение с сервером...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Загрузка $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ошибка: $count файла',
      many: 'Ошибка: $count файлов',
      few: 'Ошибка: $count файла',
      one: 'Ошибка: $count файл',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Настройки резервного копирования';

  @override
  String get backupWifiOnly => 'Только по Wi-Fi';

  @override
  String get backupChargingOnly => 'Только во время зарядки';

  @override
  String get backupIncludeVideos => 'Включая видео';

  @override
  String get backupBackground => 'Фоновое резервное копирование';

  @override
  String get backupBackgroundHint =>
      'Запускается периодически, даже когда приложение закрыто. Точное время выбирает система.';

  @override
  String get backupBatteryTitle =>
      'Android может останавливать резервное копирование';

  @override
  String get backupBatteryText =>
      'Разрешите PhotoRack использовать батарею без ограничений, чтобы копирование продолжалось при выключенном экране и в фоне.';

  @override
  String get backupBatterySamsung =>
      'Samsung: также откройте Настройки → Аккумулятор → Ограничения на использование в фоновом режиме и убедитесь, что PhotoRack нет в списках «Приложения в спящем режиме» и «Приложения в режиме глубокого сна».';

  @override
  String get backupBatteryAllow => 'Разрешить';

  @override
  String get backupBatterySettings => 'Настройки приложения';

  @override
  String get deviceName => 'Название устройства';

  @override
  String get backupTarget => 'Папка на сервере';

  @override
  String get backupFolderName => 'Название папки для копий';

  @override
  String get constraintsNotMet => 'Условия резервного копирования не выполнены';

  @override
  String get notOnWifi => 'Вы не подключены к Wi-Fi.';

  @override
  String get notCharging => 'Устройство не заряжается.';

  @override
  String get runAnyway => 'Всё равно запустить';

  @override
  String get backupNotifTitle => 'Резервное копирование PhotoRack';

  @override
  String get backupNotifChannel => 'Ход резервного копирования';

  @override
  String backupNotifUploading(int done, int total) {
    return 'Загружено $done из $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Скопировано $count файла',
      many: 'Скопировано $count файлов',
      few: 'Скопировано $count файла',
      one: 'Скопирован $count файл',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return 'Скопировано: $count, ошибок: $errors';
  }

  @override
  String get backupNotifFailed =>
      'Резервное копирование остановлено. Оно повторится позже.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Копирование остановлено: $reason. Повторная попытка позже.';
  }

  @override
  String get favorites => 'Избранное';

  @override
  String get favoritesEmpty => 'В избранном пока пусто';

  @override
  String get favoritesEmptyHint =>
      'Нажмите на сердечко у фото или папки, чтобы добавить их сюда.';

  @override
  String get searchFieldHint => 'Имя файла, папка или камера';

  @override
  String get searchHint => 'Ищите по названию или выберите фильтр';

  @override
  String get searchNoResults => 'Ничего не найдено';

  @override
  String get typeImages => 'Фото';

  @override
  String get typeVideos => 'Видео';

  @override
  String get typeAll => 'Все';

  @override
  String get mediaTypeFilter => 'Тип';

  @override
  String get includeSubfolders => 'Включить подпапки';

  @override
  String get dateRange => 'Период';

  @override
  String get memories => 'Воспоминания';

  @override
  String get memoriesEmpty => 'Сегодня воспоминаний нет';

  @override
  String get memoriesEmptyHint =>
      'Здесь появятся фото, снятые в этот день в прошлые годы.';

  @override
  String get sharedWithMe => 'Доступные мне';

  @override
  String get sharedByMe => 'Мои общие';

  @override
  String get sharedEmpty => 'Пока ничего нет';

  @override
  String get sharedEmptyHint =>
      'Здесь появятся папки, которыми с вами поделились другие.';

  @override
  String get trash => 'Корзина';

  @override
  String get trashEmpty => 'Корзина пуста';

  @override
  String get trashEmptyHint =>
      'Удалённые объекты хранятся здесь, пока не будут окончательно удалены.';

  @override
  String get restore => 'Восстановить';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта восстановлено',
      many: '$count объектов восстановлено',
      few: '$count объекта восстановлены',
      one: '$count объект восстановлен',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Удалить навсегда';

  @override
  String get emptyTrash => 'Очистить корзину';

  @override
  String get emptyTrashConfirm => 'Удалить навсегда всё содержимое корзины?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалить навсегда $count объекта?',
      many: 'Удалить навсегда $count объектов?',
      few: 'Удалить навсегда $count объекта?',
      one: 'Удалить навсегда $count объект?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'Это действие нельзя отменить.';

  @override
  String get settings => 'Настройки';

  @override
  String get settingsServer => 'Сервер';

  @override
  String get settingsAccount => 'Аккаунт';

  @override
  String get settingsLibrary => 'Библиотека';

  @override
  String get settingsAppearance => 'Оформление';

  @override
  String get settingsStorage => 'Хранилище';

  @override
  String get changePassword => 'Сменить пароль';

  @override
  String get newPassword => 'Новый пароль';

  @override
  String get repeatPassword => 'Повторите новый пароль';

  @override
  String get passwordMin => 'Не менее 10 символов';

  @override
  String get passwordsDiffer => 'Пароли не совпадают';

  @override
  String get passwordChanged => 'Пароль изменён. Другие сеансы завершены.';

  @override
  String get twoFaOn => 'Включена';

  @override
  String get twoFaOff => 'Выключена';

  @override
  String get twoFaEnable => 'Включить двухфакторную аутентификацию';

  @override
  String get twoFaDisable => 'Выключить двухфакторную аутентификацию';

  @override
  String get twoFaDisabled => 'Двухфакторная аутентификация выключена';

  @override
  String get regenerateRecovery => 'Создать новые коды восстановления';

  @override
  String get sessions => 'Активные сеансы';

  @override
  String get thisDevice => 'Это устройство';

  @override
  String get lastSeen => 'Последняя активность';

  @override
  String get revoke => 'Завершить этот сеанс';

  @override
  String get visibilityFilter => 'Видимые типы файлов';

  @override
  String get visibilityHint =>
      'Скрытые файлы остаются на сервере и никогда не удаляются. Они просто не показываются.';

  @override
  String visibilityCustom(int count) {
    return 'Видимых расширений: $count';
  }

  @override
  String get presetAll => 'Все';

  @override
  String get presetOnlyJpeg => 'Только JPEG';

  @override
  String get presetNoRaw => 'Без RAW';

  @override
  String get catImages => 'Изображения';

  @override
  String get catRaw => 'RAW-фото';

  @override
  String get catVideos => 'Видео';

  @override
  String extCount(int visible, int total) {
    return '$visible из $total';
  }

  @override
  String get rawPairs => 'Фото с RAW-файлом';

  @override
  String get rawPairsHint =>
      'Когда RAW-файл и JPEG, HEIC, PNG или другое изображение называются одинаково в одной папке, показывать:';

  @override
  String get rawPairsJpeg =>
      'Изображение (JPEG, HEIC, ...), RAW — для скачивания';

  @override
  String get rawPairsRaw => 'RAW-файл';

  @override
  String get rawPairsBoth => 'Оба файла';

  @override
  String get defaultView => 'Стартовый экран';

  @override
  String get language => 'Язык';

  @override
  String get theme => 'Тема';

  @override
  String get themeSystem => 'Системная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get clearCache => 'Очистить кеш изображений';

  @override
  String get cacheCleared => 'Кеш очищен';

  @override
  String get resetBackupState => 'Сбросить состояние резервного копирования';

  @override
  String get resetBackupStateHint =>
      'Забыть, какие файлы уже скопированы. Файлы, которые уже есть на сервере, будут найдены снова, ничего не загрузится дважды.';

  @override
  String get errBadRequest => 'Некорректный запрос.';

  @override
  String get errUnauthorized => 'Сеанс истёк или данные для входа неверны.';

  @override
  String get errMfaRequired => 'Требуется код двухфакторной аутентификации.';

  @override
  String get errMfaEnrollment =>
      'Сначала настройте двухфакторную аутентификацию.';

  @override
  String get errConflict =>
      'Конфликт: объект с таким же именем или состоянием уже существует.';

  @override
  String get errTooLarge => 'Файл слишком большой.';

  @override
  String get errInternal => 'Ошибка сервера. Попробуйте позже.';

  @override
  String get errFacesDisabled => 'Распознавание лиц на сервере не включено.';

  @override
  String get rightsTitle => 'Права';

  @override
  String get rightRead => 'Просмотр и скачивание';

  @override
  String get rightCreate => 'Добавление файлов';

  @override
  String get rightEdit => 'Редактирование';

  @override
  String get rightMove => 'Перемещение и переименование';

  @override
  String get rightDelete => 'Удаление';

  @override
  String get rightShare => 'Доступ по ссылке';

  @override
  String get presetViewer => 'Зритель';

  @override
  String get presetContributor => 'Участник';

  @override
  String get presetEditor => 'Редактор';

  @override
  String get presetManager => 'Менеджер';

  @override
  String get presetCustom => 'Особый';

  @override
  String get traverseOnlyTitle => 'Нет доступа к этой папке';

  @override
  String get traverseOnlyHint =>
      'Можно только перейти во вложенные папки, к которым у вас есть доступ.';

  @override
  String get noRightsHere => 'Здесь вам это делать нельзя.';

  @override
  String get shareFolderTitle => 'Поделиться папкой';

  @override
  String get shareWithUserTab => 'Пользователь';

  @override
  String get shareWithGroupTab => 'Группа';

  @override
  String get searchGroups => 'Поиск групп';

  @override
  String get noGroups => 'Группы не найдены';

  @override
  String viaGroup(String name) {
    return 'через группу $name';
  }

  @override
  String get shareRightsUpdated => 'Права обновлены';

  @override
  String groupLabel(String name) {
    return 'Группа: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'от $owner';
  }

  @override
  String get albums => 'Альбомы';

  @override
  String get albumsMine => 'Мои';

  @override
  String get albumsShared => 'Доступные мне';

  @override
  String get albumsEmpty => 'Альбомов пока нет';

  @override
  String get albumsEmptyHint =>
      'Создайте альбом и добавьте в него фото из любых папок.';

  @override
  String get newAlbum => 'Новый альбом';

  @override
  String get albumName => 'Название альбома';

  @override
  String get albumCreated => 'Альбом создан';

  @override
  String get albumEmpty => 'Этот альбом пуст';

  @override
  String get albumEmptyHint => 'Добавьте фото из хронологии или папок.';

  @override
  String get addToAlbum => 'Добавить в альбом';

  @override
  String get chooseAlbum => 'Выберите альбом';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта добавлено в альбом',
      many: '$count объектов добавлено в альбом',
      few: '$count объекта добавлены в альбом',
      one: '$count объект добавлен в альбом',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Убрать из альбома';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта убрано из альбома',
      many: '$count объектов убрано из альбома',
      few: '$count объекта убраны из альбома',
      one: '$count объект убран из альбома',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Убрать из альбома? Файлы не затрагиваются.';

  @override
  String get renameAlbum => 'Переименовать альбом';

  @override
  String get deleteAlbum => 'Удалить альбом';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Удалить альбом «$name»? Файлы не затрагиваются.';
  }

  @override
  String get shareAlbum => 'Поделиться альбомом';

  @override
  String get albumPublicLink => 'Публичная ссылка на альбом';

  @override
  String albumOwnerLabel(String name) {
    return 'Владелец: $name';
  }

  @override
  String get albumPermView => 'Только просмотр';

  @override
  String get albumPermWrite => 'Может добавлять и убирать';

  @override
  String get inAlbums => 'В альбомах';

  @override
  String get albumDownload => 'Скачать альбом как ZIP';

  @override
  String get setAsCover => 'Сделать обложкой';

  @override
  String get coverSet => 'Обложка обновлена';

  @override
  String get people => 'Люди';

  @override
  String get peopleEmpty => 'Пока никто не распознан';

  @override
  String get peopleEmptyHint =>
      'Лица группируются автоматически после обработки фото.';

  @override
  String get personUnnamed => 'Без имени';

  @override
  String get personSimilarTitle => 'Возможно, тот же человек';

  @override
  String get personSimilarMerge => 'Объединить';

  @override
  String get personSimilarNot => 'Не он';

  @override
  String get peopleShowUnnamed => 'Показать без имени';

  @override
  String get peopleNoNamed => 'Пока нет людей с именами';

  @override
  String get peopleNoNamedHint =>
      'Дайте людям имена, чтобы видеть их здесь. Остальные тоже найдены: покажите их с помощью «Показать без имени».';

  @override
  String get personSortNewest => 'Сначала новые';

  @override
  String get personSortOldest => 'Сначала старые';

  @override
  String get personSortAlbum => 'По альбомам';

  @override
  String get personSortFolder => 'По папкам';

  @override
  String get personNoAlbum => 'Не в альбоме';

  @override
  String get personNoFolder => 'Только через общие альбомы';

  @override
  String get personGroupOrder => 'Порядок групп';

  @override
  String get personGroupName => 'По названию';

  @override
  String get personGroupCount => 'Сначала с наибольшим числом фото';

  @override
  String get renamePerson => 'Указать имя';

  @override
  String get personName => 'Имя';

  @override
  String get mergePerson => 'Объединить с...';

  @override
  String get mergeChoose => 'Выберите, кого присоединить';

  @override
  String get peopleActionsHint =>
      'Нажмите на человека, чтобы увидеть его фото. Удерживайте, чтобы дать имя, объединить или скрыть.';

  @override
  String get mergeDone => 'Люди объединены';

  @override
  String mergeConfirm(String source, String target) {
    return 'Объединить «$source» с «$target»?';
  }

  @override
  String get hidePerson => 'Скрыть этого человека';

  @override
  String get unhidePerson => 'Показать этого человека';

  @override
  String get showHiddenPeople => 'Показать скрытых';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count лица',
      many: '$count лиц',
      few: '$count лица',
      one: '$count лицо',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Лица на этом фото';

  @override
  String get assignFace => 'Изменить человека';

  @override
  String get assignFaceNew => 'Новый человек...';

  @override
  String get unassignFace => 'Отвязать от человека';

  @override
  String get faceUpdated => 'Лицо обновлено';

  @override
  String get noFaces => 'Лица не найдены';

  @override
  String get choosePerson => 'Выберите человека';

  @override
  String get places => 'Места';

  @override
  String get map => 'Карта';

  @override
  String get mapEmpty => 'Нет фото с GPS-координатами';

  @override
  String get placesEmpty => 'Мест пока нет';

  @override
  String get placesEmptyHint =>
      'Места определяются по GPS-координатам ваших фото.';

  @override
  String get geonamesAttribution => 'Названия мест: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© участники OpenStreetMap';

  @override
  String get openPlaces => 'Обзор по местам';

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
      other: '$count города',
      many: '$count городов',
      few: '$count города',
      one: '$count город',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Место';

  @override
  String get previous => 'Назад';

  @override
  String get next => 'Далее';

  @override
  String get zoomIn => 'Увеличить';

  @override
  String get zoomOut => 'Уменьшить';

  @override
  String get zoomFit => 'По размеру экрана';

  @override
  String get slideshowPlay => 'Начать слайд-шоу';

  @override
  String get slideshowPause => 'Приостановить слайд-шоу';

  @override
  String get slideshowInterval => 'Интервал слайд-шоу';

  @override
  String secondsN(int n) {
    return '$n с';
  }

  @override
  String get filmstrip => 'Лента миниатюр';

  @override
  String get rotated => 'Фото повёрнуто';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Закрыть';

  @override
  String get copiedTo => 'Скопировано';

  @override
  String get downloadOriginal => 'Скачать оригинал';

  @override
  String get renamedOk => 'Переименовано';

  @override
  String get dateChanged => 'Дата изменена';

  @override
  String get viewerHelp =>
      'Стрелки: переход. Пробел: слайд-шоу или пауза. Esc: закрыть.';

  @override
  String get zoomYears => 'Годы';

  @override
  String get zoomMonths => 'Месяцы';

  @override
  String get zoomDays => 'Дни';

  @override
  String get timelineZoom => 'Масштаб хронологии';

  @override
  String get updateAvailable => 'Доступна новая версия';

  @override
  String updateBody(String version, String current) {
    return 'Версия $version готова к установке (установлена: $current).';
  }

  @override
  String get updateDownload => 'Скачать и установить';

  @override
  String get updateLater => 'Позже';

  @override
  String get checkUpdates => 'Проверить обновления';

  @override
  String get upToDate => 'У вас последняя версия';

  @override
  String get updateDownloading => 'Скачивание обновления...';

  @override
  String get updateVerifyFailed =>
      'Контрольная сумма не совпадает. Обновление отклонено.';

  @override
  String updateInstallFailed(String reason) {
    return 'Не удалось запустить установщик: $reason';
  }

  @override
  String get updateIosLink => 'Открыть ссылку для iOS';

  @override
  String get updateUnavailable => 'На сервере нет опубликованного приложения.';

  @override
  String get appVersionLabel => 'Версия приложения';

  @override
  String get updatePermission =>
      'Разрешите установку из этого источника и повторите попытку.';

  @override
  String moreCount(int count) {
    return 'Ещё $count';
  }

  @override
  String get selectionNoRights =>
      'Некоторые объекты не допускают это действие.';

  @override
  String get reorderKeyboardHint =>
      'Используйте клавиши со стрелками для перемещения.';

  @override
  String get scopeLibrary => 'Вся библиотека';

  @override
  String get allUsers => 'Все пользователи';

  @override
  String get allUsersHint => 'Личные пространства всех пользователей';

  @override
  String get privateSpaceBanner =>
      'Вы просматриваете личное пространство другого пользователя. Это обращение записывается в журнал аудита.';

  @override
  String get settingsPrivacy => 'Конфиденциальность';

  @override
  String get fullAccessInactiveTitle => 'Полный доступ неактивен';

  @override
  String get fullAccessInactiveHint =>
      'У вашего аккаунта есть полный доступ, но он работает, только пока включена двухфакторная аутентификация (2FA). Включите 2FA, чтобы его активировать.';

  @override
  String get fullAccessYouHave => 'У вас полный доступ';

  @override
  String get fullAccessYouHaveHint =>
      'Вы можете видеть и изменять личные пространства всех пользователей. Вход в них записывается в журнал аудита.';

  @override
  String get privacyWhoCanSee => 'Кто видит все личные пространства';

  @override
  String get privacyWhoCanSeeHint =>
      'У этих аккаунтов полный доступ к библиотеке, включая личные пространства всех пользователей.';

  @override
  String get privacyNobody => 'Таких аккаунтов нет';

  @override
  String get privacyActive => 'активен';

  @override
  String get privacyDormant => 'неактивен (нет 2FA)';

  @override
  String get backupVaultBlocked =>
      'Резервное копирование приостановлено: папка для копий находится в заблокированной папке (сейфе). Выберите другую папку.';

  @override
  String get biometricDisabled => 'Разблокировка отпечатком/лицом выключена';

  @override
  String get biometricEnableBody =>
      'Разблокируйте эту папку на этом устройстве отпечатком пальца или лицом вместо ввода пароля. Ключ хранится в защищённом модуле устройства и выдаётся только после биометрической проверки.';

  @override
  String get biometricEnableFailed =>
      'Не удалось включить биометрическую разблокировку';

  @override
  String get biometricEnableTitle =>
      'Включить разблокировку отпечатком/лицом на этом устройстве?';

  @override
  String get biometricEnabled => 'Разблокировка отпечатком/лицом включена';

  @override
  String get biometricEnabledOnDevice => 'Включено на этом устройстве';

  @override
  String get biometricFailed =>
      'Биометрическая разблокировка не удалась. Используйте пароль.';

  @override
  String get biometricInvalidated =>
      'Ваши биометрические данные изменились, поэтому сохранённый ключ стал недействительным. Разблокируйте паролем; затем биометрическую разблокировку можно включить снова.';

  @override
  String get biometricLockedOut =>
      'Слишком много неудачных попыток. Используйте пароль.';

  @override
  String get biometricOffHint =>
      'Разблокировка отпечатком или лицом на этом устройстве';

  @override
  String biometricPromptTitle(String name) {
    return 'Разблокировать $name';
  }

  @override
  String get biometricRevoked =>
      'Это устройство было удалено из папки на сервере. Разблокируйте паролем.';

  @override
  String get biometricUnlock => 'Разблокировка отпечатком / лицом';

  @override
  String get compactLayout => 'Компактный вид';

  @override
  String get compactLayoutHint => 'Меньше отступы, плотнее списки и панели';

  @override
  String confirmDeleteSelection(String summary) {
    return 'Переместить в корзину: $summary?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня назад',
      many: '$count дней назад',
      few: '$count дня назад',
      one: '$count день назад',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count часа назад',
      many: '$count часов назад',
      few: '$count часа назад',
      one: '$count час назад',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минуты назад',
      many: '$count минут назад',
      few: '$count минуты назад',
      one: '$count минуту назад',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Только что';

  @override
  String get deletePermanently => 'Удалить навсегда';

  @override
  String get dontAskAgain => 'Больше не спрашивать';

  @override
  String get enable => 'Включить';

  @override
  String get notNow => 'Не сейчас';

  @override
  String get encryptNow => 'Зашифровать сейчас';

  @override
  String get errUseVaultApi =>
      'Это заблокированная папка; откройте её из списка папок.';

  @override
  String get errVaultBadSecret => 'Неверный пароль или ключ восстановления.';

  @override
  String get errVaultBusy =>
      'Папка шифруется или расшифровывается. Повторите, когда операция завершится.';

  @override
  String get errVaultLocked => 'Папка заблокирована. Сначала разблокируйте её.';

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
      many: '$count папок',
      few: '$count папки',
      one: '$count папка',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта',
      many: '$count объектов',
      few: '$count объекта',
      one: '$count объект',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Импортировать ($count)';
  }

  @override
  String get lastUsed => 'Последнее использование';

  @override
  String get leavesVaultTitle => 'Данные покинут заблокированную папку';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count расшифрованного фото будут записаны',
      many: '$count расшифрованных фото будут записаны',
      few: '$count расшифрованных фото будут записаны',
      one: '$count расшифрованное фото будет записано',
    );
    return '$_temp0 вне заблокированной папки и больше не будут ею защищены.';
  }

  @override
  String get lockBgImmediately => 'Сразу';

  @override
  String get lockBgOneMinute => 'Через 1 минуту';

  @override
  String get lockBgServer => 'По таймауту сервера';

  @override
  String get lockOnBackground => 'Блокировать, когда приложение уходит в фон';

  @override
  String get lockThisFolder => 'Заблокировать эту папку';

  @override
  String lockFolderTitle(String name) {
    return 'Заблокировать «$name»';
  }

  @override
  String get lockFolderIntro =>
      'Папка станет сейфом: её содержимое шифруется на сервере, и открыть её сможете только вы.';

  @override
  String get lockConseq1 =>
      'Фото из неё исчезнут из хронологии, поиска, карты, мест, людей, воспоминаний и избранного.';

  @override
  String get lockConseq2 =>
      'Ею нельзя поделиться, создать на неё ссылку или добавить её в альбомы. Существующий общий доступ и ссылки нужно сначала удалить.';

  @override
  String get lockConseq3 =>
      'Администраторы и пользователи с полным доступом не смогут её открыть.';

  @override
  String get lockConseq4 =>
      'Если вы потеряете и пароль, и ключ восстановления, содержимое восстановить будет невозможно.';

  @override
  String get lockConseq5 =>
      'Существующее содержимое шифруется в фоне; до завершения папка доступна только для чтения.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минуты',
      many: '$count минут',
      few: '$count минуты',
      one: '$count минута',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Пароли не совпадают';

  @override
  String get recoveryKey => 'Ключ восстановления';

  @override
  String get recoveryKeyExplain =>
      'Этот ключ восстановления разблокирует папку, если вы забудете пароль. Он показывается только один раз. Храните его в надёжном месте, не на этом телефоне.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'Ключ восстановления PhotoRack для «$name»';
  }

  @override
  String get recoveryKeySavedConfirm => 'Ключ восстановления сохранён';

  @override
  String get recoveryKeyTitle => 'Ключ восстановления';

  @override
  String get required => 'Обязательно';

  @override
  String get revokeAccess => 'Отозвать';

  @override
  String get revokeOthersAction => 'Завершить все остальные сеансы';

  @override
  String get revokeOthersBody =>
      'Все остальные устройства и браузеры, где выполнен вход в ваш аккаунт, должны будут войти снова.';

  @override
  String get revokeOthersTitle => 'Завершить все остальные сеансы?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Завершено $count сеанса',
      many: 'Завершено $count сеансов',
      few: 'Завершено $count сеанса',
      one: 'Завершён $count сеанс',
      zero: 'Других активных сеансов не было',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Выполнять в фоне';

  @override
  String get saveFile => 'Сохранить файл';

  @override
  String get sessionApiClient => 'API-клиент';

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
  String get sessionWeb => 'Веб-браузер';

  @override
  String get strengthEmpty => 'Введите пароль';

  @override
  String get strengthWeak => 'Слабый';

  @override
  String get strengthFair => 'Средний';

  @override
  String get strengthGood => 'Хороший';

  @override
  String get strengthStrong => 'Надёжный';

  @override
  String get unlock => 'Разблокировать';

  @override
  String unlockTitle(String name) {
    return 'Разблокировать «$name»';
  }

  @override
  String get unlockWithBiometrics => 'Отпечаток / лицо';

  @override
  String get usePassword => 'Использовать пароль';

  @override
  String get useRecoveryKey => 'Использовать ключ восстановления';

  @override
  String get vaultAutoLock => 'Автоблокировка';

  @override
  String get vaultAutoLockHint =>
      'Блокировать после такого времени бездействия';

  @override
  String vaultAutoLockIn(String time) {
    return 'Автоблокировка через $time';
  }

  @override
  String get vaultChangePassword => 'Сменить пароль';

  @override
  String get vaultCreating => 'Блокировка папки...';

  @override
  String get vaultCurrentPassword => 'Текущий пароль';

  @override
  String get vaultDecryptAction => 'Расшифровать';

  @override
  String get vaultDecryptBody =>
      'Всё содержимое расшифровывается, и папка снова становится обычной. Она снова будет видна тем, с кем ею поделились, и индексированию.';

  @override
  String get vaultDecryptHint => 'Снова сделать её обычной папкой';

  @override
  String get vaultDecryptTitle =>
      'Расшифровать и разблокировать папку навсегда';

  @override
  String get vaultDecrypted => 'Папка снова обычная';

  @override
  String get vaultDecrypting => 'Расшифровка...';

  @override
  String get vaultDeleteConfirmBody =>
      'Объекты, удалённые из заблокированной папки, НЕ попадают в корзину. Это действие нельзя отменить.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'Удалить навсегда: $summary?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '«$name» и ВСЁ её содержимое будут уничтожены. Корзины нет, пути назад нет.';
  }

  @override
  String get vaultDeleteFinalTitle => 'Удалить заблокированную папку навсегда?';

  @override
  String get vaultDeleteHint => 'Уничтожает папку и всё её содержимое';

  @override
  String get vaultDeleteNameMismatch => 'Название не совпадает';

  @override
  String get vaultDeleteTitle => 'Удалить навсегда';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Введите «$name» для подтверждения';
  }

  @override
  String vaultDeleted(String summary) {
    return 'Удалено навсегда: $summary';
  }

  @override
  String get vaultDeletedForever => 'Заблокированная папка удалена';

  @override
  String get vaultDevices => 'Устройства с биометрической разблокировкой';

  @override
  String get vaultEmpty => 'Эта заблокированная папка пуста';

  @override
  String get vaultEmptyHint =>
      'Загрузите фото или импортируйте их из библиотеки.';

  @override
  String get vaultEncrypting => 'Шифрование...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary: будет расшифровано в $dest. Эти данные больше не будут защищены.';
  }

  @override
  String get vaultExportCopy => 'Скопировать наружу';

  @override
  String get vaultExportHere => 'Экспортировать сюда';

  @override
  String get vaultExportMove => 'Переместить наружу';

  @override
  String get vaultExportOut => 'Экспорт в библиотеку...';

  @override
  String get vaultExportTo => 'Экспорт в папку';

  @override
  String get vaultExportToDevice => 'Сохранить в галерею устройства';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта экспортировано',
      many: '$count объектов экспортировано',
      few: '$count объекта экспортированы',
      one: '$count объект экспортирован',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Экспорт...';

  @override
  String get vaultImportCopy => 'Копировать (оставить оригинал)';

  @override
  String get vaultImportCopyHint =>
      'Незашифрованный оригинал остаётся в библиотеке';

  @override
  String get vaultImportFromLibrary => 'Импорт из библиотеки';

  @override
  String get vaultImportMove => 'Переместить (рекомендуется)';

  @override
  String get vaultImportMoveHint => 'Оригинал удаляется из библиотеки';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Импортировать $count объекта',
      many: 'Импортировать $count объектов',
      few: 'Импортировать $count объекта',
      one: 'Импортировать $count объект',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта импортировано',
      many: '$count объектов импортировано',
      few: '$count объекта импортированы',
      one: '$count объект импортирован',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Импорт...';

  @override
  String get vaultJobFailed => 'Операция не удалась';

  @override
  String get vaultLockFolderAction => 'Заблокировать папку';

  @override
  String get vaultLockNow => 'Заблокировать сейчас';

  @override
  String get vaultLocked => 'Заблокирована';

  @override
  String get vaultUnlocked => 'Разблокирована';

  @override
  String get vaultNewPassword => 'Новый пароль';

  @override
  String get vaultNoDevices => 'Нет подключённых устройств';

  @override
  String get vaultOwnerOnly =>
      'Эту заблокированную папку может открыть только владелец';

  @override
  String get vaultPassword => 'Пароль';

  @override
  String get vaultPasswordChanged => 'Пароль изменён';

  @override
  String get vaultPasswordConfirm => 'Подтвердите пароль';

  @override
  String vaultPasswordHint(int min) {
    return 'Выберите надёжный пароль не короче $min символов. Он понадобится, чтобы открыть папку.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'В этой папке найдено $count незашифрованного файла',
      many: 'В этой папке найдено $count незашифрованных файлов',
      few: 'В этой папке найдено $count незашифрованных файла',
      one: 'В этой папке найден $count незашифрованный файл',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'До завершения папка доступна только для чтения.';

  @override
  String get vaultRevokeDeviceBody =>
      'Это устройство больше не сможет разблокировать папку с помощью биометрии.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'Отозвать «$name»?';
  }

  @override
  String get vaultRootName => 'Заблокированная папка';

  @override
  String get vaultRotateKey => 'Заменить ключ восстановления';

  @override
  String get vaultRotateKeyAction => 'Создать новый ключ';

  @override
  String get vaultRotateKeyHint =>
      'Старый ключ восстановления перестанет действовать';

  @override
  String get vaultSetPassword => 'Задайте пароль';

  @override
  String get vaultSettings => 'Настройки заблокированной папки';

  @override
  String get errInsufficientStorage =>
      'На сервере закончилось место. Освободите место на сервере и повторите попытку.';

  @override
  String get errVaultCorrupt =>
      'Эта папка повреждена и не читается. Обратитесь к администратору.';

  @override
  String get vaultPasswordNeededTitle =>
      'Введите пароль папки, чтобы продолжить';

  @override
  String get mapTruncated => 'Показаны только 50 000 новейших мест';

  @override
  String get addToFavorites => 'Добавить в избранное';

  @override
  String get removeFromFavorites => 'Убрать из избранного';

  @override
  String get favoritesFolders => 'Папки';

  @override
  String get favoritesCardHint => 'Отмеченные вами фото, видео и папки';

  @override
  String get linkedFolders => 'Связанные папки';

  @override
  String get folderMissing => 'Отсутствует';

  @override
  String get folderMissingHint => 'Этой папки больше не существует.';

  @override
  String get removeLink => 'Удалить связь';

  @override
  String get removeLinkConfirm =>
      'Папка остаётся на месте, удаляется только её связь с этим альбомом. Фото, добавленные по отдельности, остаются в альбоме.';

  @override
  String get linkRemoved => 'Связь удалена';

  @override
  String get albumFolderModeTitle => 'Как добавить папки';

  @override
  String get albumFolderLink =>
      'Связать папку (новые фото появятся автоматически)';

  @override
  String get albumFolderSnapshot => 'Только текущие фото';

  @override
  String get albumIncludeSubfolders => 'Включая вложенные папки';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папки связано с альбомом',
      many: '$count папок связано с альбомом',
      few: '$count папки связаны с альбомом',
      one: '$count папка связана с альбомом',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Добавлено в избранное';

  @override
  String get favoritesRemovedFolders => 'Убрано из избранного';

  @override
  String get favoritesFoldersEmptyHint =>
      'Нажмите на сердечко у фото или папки, чтобы добавить их сюда.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'На этом сервере работает PhotoRack $version, а этому приложению нужна версия не ниже $min. Некоторые функции могут не работать. Попросите администратора обновить сервер.';
  }

  @override
  String get serverApiNewerWarning =>
      'Этот сервер использует более новый API, чем понимает приложение. Обновите приложение.';

  @override
  String get storageUnavailableWarning =>
      'Сервер сейчас не имеет доступа к фотобиблиотеке. Просмотр может не работать, и ничего нельзя изменить, пока администратор не устранит проблему.';

  @override
  String get serverBuildLabel => 'Сборка сервера';

  @override
  String get folderCoverMenu => 'Сделать обложкой папки';

  @override
  String get folderCoverTitle => 'Сделать обложкой папки';

  @override
  String get folderCoverHint =>
      'Выберите папку, которую будет представлять это фото. Его может использовать любая папка на этой ветке, вплоть до верхнего уровня пространства.';

  @override
  String get folderCoverCurrent => 'текущая';

  @override
  String get folderCoverNone =>
      'Вы не можете менять обложку ни одной папки на этой ветке.';

  @override
  String folderCoverSet(String name) {
    return 'Это фото теперь обложка «$name»';
  }

  @override
  String get folderCoverReset => 'Автоматическая обложка';

  @override
  String folderCoverResetDone(String name) {
    return '«$name» снова использует автоматическую обложку';
  }

  @override
  String get findAlbum => 'Найти альбом';

  @override
  String get backupCameraHint => 'Фото и видео, снятые камерой (рекомендуется)';

  @override
  String get backupAllPhotosHint =>
      'Всё на телефоне: также скриншоты, изображения из Viber, WhatsApp и других приложений и загрузки';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Загружено: $uploaded · Уже на сервере: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return 'Загрузить файлы ($count)?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return 'Фото и видео с этого телефона, которых нет на сервере, будут загружены: $send. Ещё $placed уже есть на сервере; они будут только помещены в папку резервных копий, без загрузки.\n\nЕсли вы уже скопировали эти фото на сервер другим способом, отмените и проверьте, что копия есть в библиотеке.';
  }

  @override
  String get backupLargeGo => 'Загрузить';

  @override
  String get backupTargetPick => 'Папка резервных копий';

  @override
  String get backupTargetHere => 'Сохранять сюда';

  @override
  String get backupTargetPersonalOnly =>
      'Выберите папку в своём личном пространстве';

  @override
  String get backupLayout => 'Подпапки';

  @override
  String get backupLayoutYearMonth => 'Год и месяц (2024/05)';

  @override
  String get backupLayoutYear => 'Год (2024)';

  @override
  String get backupLayoutNone => 'Нет, всё в одной папке';

  @override
  String get backupLayoutHint =>
      'Касается новых загрузок; уже сохранённые файлы остаются на месте.';

  @override
  String get viewerShowTools => 'Показать инструменты';

  @override
  String get viewerOpenRaw => 'Открыть RAW-файл';

  @override
  String get viewerBackFromRaw => 'Назад к фото';

  @override
  String get viewerHideTools => 'Скрыть инструменты';

  @override
  String get accountsTitle => 'Серверы и аккаунты';

  @override
  String get accountAdd => 'Добавить сервер или аккаунт';

  @override
  String get accountSignedOut => 'Выход выполнен: нажмите, чтобы войти';

  @override
  String get accountBackupHere => 'Резервная копия телефона идёт сюда';

  @override
  String get accountRemove => 'Удалить с этого телефона';

  @override
  String accountRemoveConfirm(String name, String url) {
    return 'Удалить $name ($url) с этого телефона? Вы выйдете из аккаунта, а запись о том, что этот телефон туда скопировал, будет забыта. На сервере ничего не удаляется.';
  }

  @override
  String get accountSignInThere => 'Войти туда';

  @override
  String get changeAddress => 'Сменить адрес';

  @override
  String get changeAddressHint =>
      'Новый адрес этого сервера, например после смены домена. Вход, резервное копирование и настройки сохраняются.';

  @override
  String get addressChanged => 'Адрес изменён';

  @override
  String get addressUnreachable =>
      'По этому адресу не отвечает сервер PhotoRack.';

  @override
  String get addressOtherServer =>
      'Этот адрес ведёт на другой сервер PhotoRack. Его можно добавить как отдельный аккаунт.';

  @override
  String get addressCannotVerify =>
      'Невозможно проверить, что это тот же сервер (нужен PhotoRack 1.6.0 или новее, и старый адрес должен ещё отвечать). Вместо этого можно войти по новому адресу.';

  @override
  String get backupServer => 'Резервная копия на';

  @override
  String get backupServerPick =>
      'Какой сервер получает резервную копию телефона?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Задаётся в $name: переключитесь на этот аккаунт, чтобы изменить';
  }

  @override
  String get personUsePhoto => 'Сделать фото человека';

  @override
  String get personPhotoSet => 'Фото установлено';

  @override
  String get peopleMergeChoose =>
      'Выберите, кого оставить. Остальные будут объединены с ним.';

  @override
  String get peopleMergeInto => 'Объединить с другим человеком';

  @override
  String get peopleMergeSelected => 'Объединить выбранных';

  @override
  String get peopleSelect => 'Выбрать';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by называет этого человека $name';
  }

  @override
  String get personNameUse => 'Использовать имя';

  @override
  String get inboxTitle => 'Уведомления';

  @override
  String get inboxEmpty => 'Уведомлений нет.';

  @override
  String get inboxMarkAll => 'Отметить все как прочитанные';

  @override
  String get inboxClear => 'Очистить';

  @override
  String inboxShare(String by, String name) {
    return '$by поделился(-ась) с вами папкой $name';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by поделился(-ась) с вами альбомом $name';
  }

  @override
  String get inboxNewPeople => 'В ваших фото найдены новые люди';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by добавил(а) фото в $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Ваша ссылка $name была открыта';
  }

  @override
  String get twoStepChoose => 'Как вы хотите получать коды?';

  @override
  String get twoStepApp => 'Приложение-аутентификатор';

  @override
  String get twoStepAppHint =>
      'Код из приложения вроде Aegis или Google Authenticator. Надёжнее всего; нужно для полного доступа.';

  @override
  String get twoStepEmail => 'Эл. почта';

  @override
  String get twoStepEmailHint =>
      'При каждом входе вам отправляется код по почте.';

  @override
  String get twoStepEmailIntro =>
      'При каждом входе на этот адрес будет приходить 6-значный код.';

  @override
  String get twoStepAddress => 'Адрес эл. почты';

  @override
  String get twoStepSendCode => 'Отправить код';

  @override
  String twoStepSent(String addr) {
    return 'Мы отправили код на $addr.';
  }

  @override
  String get twoStepSendAgain => 'Отправить ещё раз';

  @override
  String twoStepLoginHint(String addr) {
    return 'Мы отправили 6-значный код на $addr. Введите его здесь или код восстановления.';
  }

  @override
  String get twoStepMailWait =>
      'Код был отправлен только что: проверьте почту (и папку «Спам»).';

  @override
  String get twoStepMailFailed =>
      'Не удалось отправить код по почте. Попробуйте чуть позже или используйте код восстановления.';

  @override
  String twoStepOnEmail(String addr) {
    return 'Двухэтапная проверка включена: коды приходят на $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'Для полного доступа нужно приложение-аутентификатор: кодов по почте недостаточно. Отключите двухэтапную проверку и включите её снова с приложением.';

  @override
  String get vaultLockOnLeave => 'При каждом выходе (спрашивать каждый раз)';

  @override
  String get vaultLocksOnLeave => 'Блокируется при выходе';

  @override
  String get vaultPinTitle => 'PIN-код или графический ключ';

  @override
  String get vaultPinOffHint =>
      'Открывать эту заблокированную папку на этом устройстве собственным PIN-кодом или графическим ключом';

  @override
  String get vaultPinOnPin => 'Вкл.: PIN-код на этом устройстве';

  @override
  String get vaultPinOnPattern => 'Вкл.: графический ключ на этом устройстве';

  @override
  String get vaultPinKindPin => 'PIN-код';

  @override
  String get vaultPinKindPattern => 'Графический ключ';

  @override
  String get vaultPinEnter => 'Введите PIN-код (не меньше 4 цифр)';

  @override
  String get vaultPinRepeat => 'Введите PIN-код ещё раз';

  @override
  String get vaultPatternDraw => 'Нарисуйте ключ (не меньше 4 точек)';

  @override
  String get vaultPatternRepeat => 'Нарисуйте ключ ещё раз';

  @override
  String get vaultPinMismatch => 'Не совпадают. Попробуйте ещё раз.';

  @override
  String get vaultPatternTooShort => 'Соедините не меньше 4 точек.';

  @override
  String get vaultPinSetupHint =>
      'Только для этой заблокированной папки на этом устройстве. После 5 неверных попыток он удаляется, и нужен пароль.';

  @override
  String get vaultPinEnabled => 'Разблокировка PIN-кодом включена';

  @override
  String get vaultPinDisabled => 'Разблокировка PIN-кодом выключена';

  @override
  String vaultPinWrong(int n) {
    return 'Неверно. Осталось попыток: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Слишком много неверных попыток: разблокируйте паролем и задайте PIN-код заново.';

  @override
  String get vaultUsePin => 'PIN-кодом';

  @override
  String get vaultUsePattern => 'Графическим ключом';

  @override
  String get vaultPinUnlockHint => 'Введите PIN-код';

  @override
  String get vaultPatternUnlockHint => 'Нарисуйте ключ';

  @override
  String get castToTv => 'Показать на телевизоре';

  @override
  String get castChooseTv => 'Выберите телевизор';

  @override
  String get castSearching => 'Поиск телевизоров…';

  @override
  String get castNoneFound =>
      'Телевизор пока не найден. Проверьте, что он включён, находится в той же сети Wi-Fi, что и телефон, и что VPN выключен.';

  @override
  String get castUnavailable =>
      'Не удалось запустить трансляцию. Проверьте, что сервисы Google Play установлены и обновлены.';

  @override
  String castShowingOn(String name) {
    return 'Показывается на $name';
  }

  @override
  String get castStop => 'Остановить трансляцию';

  @override
  String get castPreparing => 'Видео готовится для телевизора…';

  @override
  String get castUnsupported => 'Этот файл нельзя показать на телевизоре';

  @override
  String get castFailed => 'Не удалось отправить на телевизор';

  @override
  String get castConnectFailed => 'Не удалось подключиться к телевизору';

  @override
  String get castPlay => 'Воспроизвести';

  @override
  String get castPause => 'Пауза';

  @override
  String get castBack10 => 'Назад на 10 секунд';

  @override
  String get castForward10 => 'Вперёд на 10 секунд';

  @override
  String inboxBackupFailed(String name) {
    return 'Не удалось создать резервную копию $name';
  }

  @override
  String get themeColors => 'Цвета';

  @override
  String get themeHint =>
      'Цвета привязаны к вашей учётной записи: они одинаковы во всех браузерах и в приложении. Остальное подстраивается под них, чтобы всё читалось. Просмотр фотографии остаётся тёмным.';

  @override
  String get loginPicMenu => 'Поместить на страницу входа';

  @override
  String get loginPicConfirm =>
      'Каждый, кто откроет страницу входа, увидит эту фотографию, даже без учётной записи.';

  @override
  String get loginPicSet => 'Изображение теперь на странице входа';

  @override
  String get themeOwnAccent => 'Свой основной цвет';

  @override
  String get themeOwnBgLight => 'Фон в светлом режиме';

  @override
  String get themeOwnBgDark => 'Фон в тёмном режиме';

  @override
  String get themeNameGreen => 'Зелёная';

  @override
  String get themeNameOcean => 'Океан';

  @override
  String get themeNameViolet => 'Фиолетовая';

  @override
  String get themeNameRose => 'Роза';

  @override
  String get themeNameTerracotta => 'Терракота';

  @override
  String get themeNameGold => 'Золото';

  @override
  String get themeNameGraphite => 'Графит';

  @override
  String get colorHue => 'Оттенок';

  @override
  String get colorSaturation => 'Насыщенность';

  @override
  String get colorLightness => 'Светлота';

  @override
  String get shareSaveIn => 'Новые фото сохраняются в';

  @override
  String get shareSaveHere => 'Сохранить здесь';

  @override
  String get shareSaveHint =>
      'То, что уже есть на сервере, повторно не загружается.';

  @override
  String get shareNoAlbum => 'Только сохранить, без альбома';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объектов на сервере',
      few: '$count объекта на сервере',
      one: '$count объект на сервере',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объектов уже были в альбоме',
      few: '$count объекта уже были в альбоме',
      one: '$count объект уже был в альбоме',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объектов не добавлены',
      few: '$count объекта не добавлены',
      one: '$count объект не добавлен',
    );
    return '$_temp0: они уже в альбоме, или его владелец не видит папку, в которой они сохранены.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Владелец этого альбома: $name. В нём видны только фото, доступные владельцу, поэтому сохраните их в папке, к которой есть доступ у вас обоих.';
  }

  @override
  String get sharePickFolder => 'Выбрать папку';

  @override
  String get shareOpenAlbum => 'Открыть альбом';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Восстановление мест съёмки $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Фото на сервере с восстановленным местом съёмки: $count';
  }
}
