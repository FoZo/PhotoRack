// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get languageName => 'Polski';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Anuluj';

  @override
  String get back => 'Wstecz';

  @override
  String get retry => 'Ponów';

  @override
  String get save => 'Zapisz';

  @override
  String get delete => 'Usuń';

  @override
  String get create => 'Utwórz';

  @override
  String get copy => 'Kopiuj';

  @override
  String get copied => 'Skopiowano';

  @override
  String get share => 'Udostępnij';

  @override
  String get rename => 'Zmień nazwę';

  @override
  String get edit => 'Edytuj';

  @override
  String get more => 'Więcej';

  @override
  String get info => 'Informacje';

  @override
  String get done => 'Gotowe';

  @override
  String get never => 'Nigdy';

  @override
  String get select => 'Zaznacz';

  @override
  String get selectAll => 'Zaznacz wszystko';

  @override
  String get reset => 'Resetuj';

  @override
  String get discard => 'Odrzuć';

  @override
  String get continueLabel => 'Dalej';

  @override
  String get verify => 'Zweryfikuj';

  @override
  String get date => 'Data';

  @override
  String get folder => 'Folder';

  @override
  String get location => 'Lokalizacja';

  @override
  String get dimensions => 'Szczegóły';

  @override
  String get version => 'Wersja';

  @override
  String get admin => 'administrator';

  @override
  String selectedCount(int count) {
    return 'Wybrano $count';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementu',
      many: '$count elementów',
      few: '$count elementy',
      one: '$count element',
      zero: 'Pusty',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folderu',
      many: '$count folderów',
      few: '$count foldery',
      one: '$count folder',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dnia',
      many: '$count dni',
      few: '$count dni',
      one: '$count dzień',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Oś czasu';

  @override
  String get navFolders => 'Foldery';

  @override
  String get navBackup => 'Kopia zapasowa';

  @override
  String get navMore => 'Więcej';

  @override
  String get errNetwork =>
      'Brak połączenia z serwerem. Sprawdź połączenie i adres serwera.';

  @override
  String get errGeneric => 'Coś poszło nie tak.';

  @override
  String get errForbidden => 'Nie masz uprawnień do wykonania tej czynności.';

  @override
  String get errNotFound => 'Nie znaleziono.';

  @override
  String get errQuota => 'Przekroczono limit miejsca.';

  @override
  String get errUnsupported => 'Ten typ pliku nie jest obsługiwany.';

  @override
  String errTooMany(int seconds) {
    return 'Zbyt wiele prób. Spróbuj ponownie za $seconds s.';
  }

  @override
  String get errIpBlocked =>
      'Ten adres został zablokowany przez administratora serwera.';

  @override
  String get errIpNotAllowed =>
      'Tego konta nie można używać z tego adresu. Dozwolone adresy ustawia się w aplikacji internetowej.';

  @override
  String get errCaptcha =>
      'Weryfikacja przy logowaniu nie powiodła się. Spróbuj ponownie.';

  @override
  String get errInvalidName =>
      'Nieprawidłowa nazwa. Nie używaj „/” ani kropki na początku.';

  @override
  String get errInvalidUrl => 'Wpisz prawidłowy adres serwera.';

  @override
  String get errNoToken => 'Serwer nie zwrócił tokenu sesji.';

  @override
  String get errGalleryPermission =>
      'Odmówiono dostępu do biblioteki zdjęć. Zezwól na niego w ustawieniach systemu.';

  @override
  String get galleryLimitedTitle => 'Aplikacja nie widzi wszystkich zdjęć';

  @override
  String get galleryLimitedText =>
      'Android daje jej tylko wybrane zdjęcia lub żadnych. Aby wybrać albumy i kopiować wszystko, zezwól na wszystkie zdjęcia: Uprawnienia > Zdjęcia i filmy > Zezwól na wszystkie.';

  @override
  String get connectToServer => 'Połącz się ze swoim serwerem';

  @override
  String get connectHint => 'Wpisz adres swojego serwera PhotoRack.';

  @override
  String get serverUrl => 'Adres serwera';

  @override
  String get httpWarning =>
      'To połączenie nie jest szyfrowane (http). Hasło i zdjęcia mogą zostać przechwycone. Używaj go tylko w zaufanej sieci lokalnej.';

  @override
  String get signIn => 'Zaloguj się';

  @override
  String get username => 'Nazwa użytkownika';

  @override
  String get password => 'Hasło';

  @override
  String get showPassword => 'Pokaż hasło';

  @override
  String get hidePassword => 'Ukryj hasło';

  @override
  String get server2faNote =>
      'Ten serwer wymaga uwierzytelniania dwuskładnikowego.';

  @override
  String get twoFaTitle => 'Uwierzytelnianie dwuskładnikowe';

  @override
  String get twoFaLoginHint =>
      'Wpisz 6-cyfrowy kod z aplikacji uwierzytelniającej lub kod odzyskiwania.';

  @override
  String get twoFaCodeOrRecovery => 'Kod lub kod odzyskiwania';

  @override
  String get twoFaCode => '6-cyfrowy kod';

  @override
  String get twoFaRequiredTitle =>
      'Skonfiguruj uwierzytelnianie dwuskładnikowe';

  @override
  String get twoFaRequiredBody =>
      'Serwer wymaga uwierzytelniania dwuskładnikowego. Skonfiguruj je teraz, aby dalej korzystać z PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'Potwierdź hasło, aby wygenerować sekret dla aplikacji uwierzytelniającej.';

  @override
  String get twoFaScanInstructions =>
      'Zeskanuj kod QR w aplikacji uwierzytelniającej lub wpisz sekret ręcznie. Następnie wpisz 6-cyfrowy kod.';

  @override
  String get twoFaSecretLabel => 'Klucz tajny';

  @override
  String get verifyAndEnable => 'Zweryfikuj i włącz';

  @override
  String get currentPassword => 'Obecne hasło';

  @override
  String get recoveryCodesTitle => 'Kody odzyskiwania';

  @override
  String get recoveryCodesHint =>
      'Przechowuj te kody w bezpiecznym miejscu. Każdego można użyć raz, jeśli stracisz dostęp do aplikacji uwierzytelniającej. Nie zostaną wyświetlone ponownie.';

  @override
  String get recoverySaved => 'Kody są zapisane';

  @override
  String get logout => 'Wyloguj się';

  @override
  String get logoutConfirm => 'Wylogować się na tym urządzeniu?';

  @override
  String get scope => 'Zakres';

  @override
  String get scopeAll => 'Wszystkie zdjęcia';

  @override
  String get scopePersonal => 'Osobiste';

  @override
  String get scopeShared => 'Udostępnione';

  @override
  String get search => 'Szukaj';

  @override
  String get timelineEmpty => 'Nie ma jeszcze zdjęć';

  @override
  String get timelineEmptyHint =>
      'Prześlij zdjęcia lub włącz kopię zapasową, aby zobaczyć je tutaj.';

  @override
  String get fastScroller => 'Szybkie przewijanie';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years roku temu',
      many: '$years lat temu',
      few: '$years lata temu',
      one: '$years rok temu',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Wszystkie foldery';

  @override
  String get newFolder => 'Nowy folder';

  @override
  String get folderName => 'Nazwa folderu';

  @override
  String get noSubfolders => 'Brak podfolderów';

  @override
  String get folderEmpty => 'Ten folder jest pusty';

  @override
  String get folderEmptyHint => 'Prześlij zdjęcia przyciskiem poniżej.';

  @override
  String get sort => 'Sortuj';

  @override
  String get sortDate => 'Data';

  @override
  String get sortName => 'Nazwa';

  @override
  String get sortSize => 'Rozmiar';

  @override
  String get ascending => 'rosnąco';

  @override
  String get descending => 'malejąco';

  @override
  String get upload => 'Prześlij';

  @override
  String get uploadHere => 'Prześlij tutaj';

  @override
  String get moveTo => 'Przenieś do...';

  @override
  String get copyTo => 'Kopiuj do...';

  @override
  String get moveHere => 'Przenieś tutaj';

  @override
  String get copyHere => 'Kopiuj tutaj';

  @override
  String get shareWithUser => 'Udostępnij użytkownikowi';

  @override
  String get searchUsers => 'Szukaj użytkowników';

  @override
  String get alreadySharedWith => 'Udostępniono';

  @override
  String get stopSharing => 'Zatrzymaj udostępnianie';

  @override
  String get permRead => 'Tylko do odczytu';

  @override
  String get permWrite => 'Może edytować';

  @override
  String sharedWith(String name) {
    return 'Udostępniono: $name';
  }

  @override
  String get createLink => 'Utwórz link publiczny';

  @override
  String get manageLinks => 'Linki publiczne';

  @override
  String get linkCreated => 'Utworzono link';

  @override
  String get allowDownload => 'Zezwól na pobieranie';

  @override
  String get linkExpires => 'Wygasa';

  @override
  String get linkPasswordOptional => 'Hasło (opcjonalnie)';

  @override
  String get passwordProtected => 'Chroniony hasłem';

  @override
  String get noLinks => 'Ten folder nie ma linków publicznych.';

  @override
  String get downloadZip => 'Pobierz jako ZIP';

  @override
  String get preparingZip => 'Przygotowywanie archiwum ZIP...';

  @override
  String get downloading => 'Pobieranie...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunąć $count elementu?',
      many: 'Usunąć $count elementów?',
      few: 'Usunąć $count elementy?',
      one: 'Usunąć $count element?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return 'Usunąć „$name”?';
  }

  @override
  String get deleteGoesToTrash =>
      'Elementy zostaną przeniesione do kosza i można je przywrócić.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przeniesiono $count elementu do kosza',
      many: 'Przeniesiono $count elementów do kosza',
      few: 'Przeniesiono $count elementy do kosza',
      one: 'Przeniesiono $count element do kosza',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przeniesiono $count elementu',
      many: 'Przeniesiono $count elementów',
      few: 'Przeniesiono $count elementy',
      one: 'Przeniesiono $count element',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Skopiowano $count elementu',
      many: 'Skopiowano $count elementów',
      few: 'Skopiowano $count elementy',
      one: 'Skopiowano $count element',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return 'Niepowodzenia: $count';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zapisano $count elementu w galerii',
      many: 'Zapisano $count elementów w galerii',
      few: 'Zapisano $count elementy w galerii',
      one: 'Zapisano $count element w galerii',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Zapisz na urządzeniu';

  @override
  String get favorite => 'Ulubione';

  @override
  String get showInFolder => 'Pokaż w folderze';

  @override
  String get editDate => 'Zmień datę';

  @override
  String get videoFailed => 'Nie udało się przygotować filmu do odtwarzania.';

  @override
  String get videoWatch1080 => 'Oglądaj w 1080p';

  @override
  String videoProcessing(int percent) {
    return 'Przygotowywanie filmu... $percent%';
  }

  @override
  String get saveChanges => 'Zapisz zmiany';

  @override
  String get saveOverwrite => 'Zastąp oryginał';

  @override
  String get saveOverwriteHint => 'Oryginał trafi do kosza.';

  @override
  String get saveCopy => 'Zapisz jako kopię';

  @override
  String get saveCopyHint => 'Tworzy nowy plik obok oryginału.';

  @override
  String get saving => 'Zapisywanie...';

  @override
  String get discardChanges => 'Odrzucić zmiany?';

  @override
  String get rotateLeft => 'Obróć w lewo';

  @override
  String get rotateRight => 'Obróć w prawo';

  @override
  String get flipHorizontal => 'Odbij w poziomie';

  @override
  String get flipVertical => 'Odbij w pionie';

  @override
  String get toolRotate => 'Obróć';

  @override
  String get toolCrop => 'Przytnij';

  @override
  String get toolAdjust => 'Dostosuj';

  @override
  String get cropFree => 'Dowolnie';

  @override
  String get brightness => 'Jasność';

  @override
  String get contrast => 'Kontrast';

  @override
  String get saturation => 'Nasycenie';

  @override
  String get mute => 'Wycisz';

  @override
  String trimLength(String duration) {
    return 'Długość $duration';
  }

  @override
  String get pickMedia => 'Wybierz zdjęcia i filmy';

  @override
  String get allPhotos => 'Wszystkie zdjęcia';

  @override
  String get noDeviceMedia => 'Brak zdjęć i filmów na tym urządzeniu';

  @override
  String uploadCount(int count) {
    return 'Prześlij ($count)';
  }

  @override
  String get uploading => 'Przesyłanie';

  @override
  String get uploadFinished => 'Przesyłanie zakończone';

  @override
  String uploadingFile(int index, int total) {
    return 'Plik $index z $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count błędu',
      many: '$count błędów',
      few: '$count błędy',
      one: '$count błąd',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Twórz kopię zapasową tego urządzenia';

  @override
  String get backupNoAlbums => 'Wybierz albumy do kopii zapasowej';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wybrano $count albumu',
      many: 'Wybrano $count albumów',
      few: 'Wybrano $count albumy',
      one: 'Wybrano $count album',
      zero: 'Nie wybrano albumów',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Albumy do kopii zapasowej';

  @override
  String get chooseAlbumsHint =>
      'Zdjęcia i filmy z wybranych albumów są przesyłane na Twój serwer.';

  @override
  String get backupTotal => 'Na urządzeniu';

  @override
  String get backupDone => 'W kopii zapasowej';

  @override
  String get backupRemaining => 'Pozostało';

  @override
  String get backupNow => 'Utwórz kopię teraz';

  @override
  String get backupIdle => 'Gotowe';

  @override
  String get backupCancelled => 'Anulowano kopię zapasową';

  @override
  String get backupFinished => 'Wszystko jest w kopii zapasowej';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count błędu',
      many: '$count błędami',
      few: '$count błędami',
      one: '$count błędem',
    );
    return 'Zakończono z $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Kopia zapasowa zatrzymana: $reason';
  }

  @override
  String get backupAlreadyRunning => 'Kopia zapasowa jest już w toku.';

  @override
  String get backupPhaseScanning => 'Skanowanie urządzenia...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Przygotowywanie plików $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Porównywanie z serwerem...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Przesyłanie $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie udało się przesłać $count pliku',
      many: 'Nie udało się przesłać $count plików',
      few: 'Nie udało się przesłać $count plików',
      one: 'Nie udało się przesłać $count pliku',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Ustawienia kopii zapasowej';

  @override
  String get backupWifiOnly => 'Tylko przez Wi-Fi';

  @override
  String get backupChargingOnly => 'Tylko podczas ładowania';

  @override
  String get backupIncludeVideos => 'Uwzględniaj filmy';

  @override
  String get backupBackground => 'Kopia zapasowa w tle';

  @override
  String get backupBackgroundHint =>
      'Uruchamiana okresowo, nawet gdy aplikacja jest zamknięta. Dokładny czas wybiera system.';

  @override
  String get backupBatteryTitle => 'Android może zatrzymywać kopię zapasową';

  @override
  String get backupBatteryText =>
      'Pozwól PhotoRack korzystać z baterii bez ograniczeń, aby kopia zapasowa trwała przy wyłączonym ekranie i w tle.';

  @override
  String get backupBatterySamsung =>
      'Samsung: otwórz też Ustawienia → Bateria → Limity użycia w tle i sprawdź, czy PhotoRack nie jest na liście Uśpione aplikacje ani Aplikacje w głębokim uśpieniu.';

  @override
  String get backupBatteryAllow => 'Zezwól';

  @override
  String get backupBatterySettings => 'Ustawienia aplikacji';

  @override
  String get deviceName => 'Nazwa urządzenia';

  @override
  String get backupTarget => 'Folder na serwerze';

  @override
  String get backupFolderName => 'Nazwa folderu kopii zapasowej';

  @override
  String get constraintsNotMet => 'Warunki kopii zapasowej nie są spełnione';

  @override
  String get notOnWifi => 'Brak połączenia z Wi-Fi.';

  @override
  String get notCharging => 'Urządzenie nie jest ładowane.';

  @override
  String get runAnyway => 'Uruchom mimo to';

  @override
  String get backupNotifTitle => 'Kopia zapasowa PhotoRack';

  @override
  String get backupNotifChannel => 'Postęp kopii zapasowej';

  @override
  String backupNotifUploading(int done, int total) {
    return 'Przesłano $done z $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pliku w kopii zapasowej',
      many: '$count plików w kopii zapasowej',
      few: '$count pliki w kopii zapasowej',
      one: '$count plik w kopii zapasowej',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return 'W kopii zapasowej: $count, niepowodzenia: $errors';
  }

  @override
  String get backupNotifFailed =>
      'Kopia zapasowa zatrzymana. Zostanie ponowiona później.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Kopia zapasowa zatrzymana: $reason. Ponowna próba później.';
  }

  @override
  String get favorites => 'Ulubione';

  @override
  String get favoritesEmpty => 'Nie ma jeszcze ulubionych';

  @override
  String get favoritesEmptyHint =>
      'Dotknij serduszka przy zdjęciu lub folderze, aby dodać je tutaj.';

  @override
  String get searchFieldHint => 'Nazwa pliku, folder lub aparat';

  @override
  String get searchHint => 'Szukaj po nazwie lub wybierz filtr';

  @override
  String get searchNoResults => 'Nic nie znaleziono';

  @override
  String get typeImages => 'Zdjęcia';

  @override
  String get typeVideos => 'Filmy';

  @override
  String get typeAll => 'Wszystko';

  @override
  String get mediaTypeFilter => 'Typ';

  @override
  String get includeSubfolders => 'Uwzględnij podfoldery';

  @override
  String get dateRange => 'Zakres dat';

  @override
  String get memories => 'Wspomnienia';

  @override
  String get memoriesEmpty => 'Brak wspomnień na dziś';

  @override
  String get memoriesEmptyHint =>
      'Tutaj pojawią się zdjęcia zrobione tego dnia w poprzednich latach.';

  @override
  String get sharedWithMe => 'Udostępnione dla mnie';

  @override
  String get sharedByMe => 'Udostępnione przeze mnie';

  @override
  String get sharedEmpty => 'Nic nie jest jeszcze udostępnione';

  @override
  String get sharedEmptyHint =>
      'Tutaj pojawią się foldery udostępnione Ci przez innych.';

  @override
  String get trash => 'Kosz';

  @override
  String get trashEmpty => 'Kosz jest pusty';

  @override
  String get trashEmptyHint =>
      'Usunięte elementy pozostają tutaj do czasu trwałego usunięcia.';

  @override
  String get restore => 'Przywróć';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przywrócono $count elementu',
      many: 'Przywrócono $count elementów',
      few: 'Przywrócono $count elementy',
      one: 'Przywrócono $count element',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Usuń trwale';

  @override
  String get emptyTrash => 'Opróżnij kosz';

  @override
  String get emptyTrashConfirm => 'Trwale usunąć całą zawartość kosza?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trwale usunąć $count elementu?',
      many: 'Trwale usunąć $count elementów?',
      few: 'Trwale usunąć $count elementy?',
      one: 'Trwale usunąć $count element?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'Tej operacji nie można cofnąć.';

  @override
  String get settings => 'Ustawienia';

  @override
  String get settingsServer => 'Serwer';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get settingsLibrary => 'Biblioteka';

  @override
  String get settingsAppearance => 'Wygląd';

  @override
  String get settingsStorage => 'Pamięć';

  @override
  String get changePassword => 'Zmień hasło';

  @override
  String get newPassword => 'Nowe hasło';

  @override
  String get repeatPassword => 'Powtórz nowe hasło';

  @override
  String get passwordMin => 'Co najmniej 10 znaków';

  @override
  String get passwordsDiffer => 'Hasła nie są zgodne';

  @override
  String get passwordChanged =>
      'Zmieniono hasło. Inne sesje zostały wylogowane.';

  @override
  String get twoFaOn => 'Włączone';

  @override
  String get twoFaOff => 'Wyłączone';

  @override
  String get twoFaEnable => 'Włącz uwierzytelnianie dwuskładnikowe';

  @override
  String get twoFaDisable => 'Wyłącz uwierzytelnianie dwuskładnikowe';

  @override
  String get twoFaDisabled => 'Wyłączono uwierzytelnianie dwuskładnikowe';

  @override
  String get regenerateRecovery => 'Wygeneruj nowe kody odzyskiwania';

  @override
  String get sessions => 'Aktywne sesje';

  @override
  String get thisDevice => 'To urządzenie';

  @override
  String get lastSeen => 'Ostatnia aktywność';

  @override
  String get revoke => 'Wyloguj tę sesję';

  @override
  String get visibilityFilter => 'Widoczne typy plików';

  @override
  String get visibilityHint =>
      'Ukryte pliki pozostają na serwerze i nigdy nie są usuwane. Po prostu nie są wyświetlane.';

  @override
  String visibilityCustom(int count) {
    return 'Widoczne rozszerzenia: $count';
  }

  @override
  String get presetAll => 'Wszystkie';

  @override
  String get presetOnlyJpeg => 'Tylko JPEG';

  @override
  String get presetNoRaw => 'Bez RAW';

  @override
  String get catImages => 'Obrazy';

  @override
  String get catRaw => 'Zdjęcia RAW';

  @override
  String get catVideos => 'Filmy';

  @override
  String extCount(int visible, int total) {
    return '$visible z $total';
  }

  @override
  String get rawPairs => 'Zdjęcia z plikiem RAW';

  @override
  String get rawPairsHint =>
      'Gdy plik RAW i JPEG, HEIC, PNG lub inny obraz mają tę samą nazwę w tym samym folderze, pokazuj:';

  @override
  String get rawPairsJpeg => 'Obraz (JPEG, HEIC, ...), RAW do pobrania';

  @override
  String get rawPairsRaw => 'Plik RAW';

  @override
  String get rawPairsBoth => 'Oba pliki';

  @override
  String get defaultView => 'Ekran startowy';

  @override
  String get language => 'Język';

  @override
  String get theme => 'Motyw';

  @override
  String get themeSystem => 'Systemowy';

  @override
  String get themeLight => 'Jasny';

  @override
  String get themeDark => 'Ciemny';

  @override
  String get clearCache => 'Wyczyść pamięć podręczną obrazów';

  @override
  String get cacheCleared => 'Wyczyszczono pamięć podręczną';

  @override
  String get resetBackupState => 'Resetuj stan kopii zapasowej';

  @override
  String get resetBackupStateHint =>
      'Zapomina, które pliki są już w kopii zapasowej. Pliki obecne na serwerze zostaną wykryte ponownie, nic nie zostanie przesłane dwukrotnie.';

  @override
  String get errBadRequest => 'Nieprawidłowe żądanie.';

  @override
  String get errUnauthorized =>
      'Sesja wygasła lub dane logowania są nieprawidłowe.';

  @override
  String get errMfaRequired =>
      'Wymagany jest kod uwierzytelniania dwuskładnikowego.';

  @override
  String get errMfaEnrollment =>
      'Najpierw skonfiguruj uwierzytelnianie dwuskładnikowe.';

  @override
  String get errConflict =>
      'Konflikt: element o tej samej nazwie lub stanie już istnieje.';

  @override
  String get errTooLarge => 'Plik jest za duży.';

  @override
  String get errInternal => 'Błąd serwera. Spróbuj ponownie później.';

  @override
  String get errFacesDisabled =>
      'Rozpoznawanie twarzy nie jest włączone na serwerze.';

  @override
  String get rightsTitle => 'Uprawnienia';

  @override
  String get rightRead => 'Wyświetlanie i pobieranie';

  @override
  String get rightCreate => 'Dodawanie plików';

  @override
  String get rightEdit => 'Edycja';

  @override
  String get rightMove => 'Przenoszenie i zmiana nazwy';

  @override
  String get rightDelete => 'Usuwanie';

  @override
  String get rightShare => 'Udostępnianie linkiem';

  @override
  String get presetViewer => 'Przeglądający';

  @override
  String get presetContributor => 'Współtwórca';

  @override
  String get presetEditor => 'Edytor';

  @override
  String get presetManager => 'Zarządca';

  @override
  String get presetCustom => 'Niestandardowy';

  @override
  String get traverseOnlyTitle => 'Brak dostępu do tego folderu';

  @override
  String get traverseOnlyHint =>
      'Możesz tylko przejść do podfolderów, do których masz dostęp.';

  @override
  String get noRightsHere => 'Nie możesz tego zrobić w tym miejscu.';

  @override
  String get shareFolderTitle => 'Udostępnij folder';

  @override
  String get shareWithUserTab => 'Użytkownik';

  @override
  String get shareWithGroupTab => 'Grupa';

  @override
  String get searchGroups => 'Szukaj grup';

  @override
  String get noGroups => 'Nie znaleziono grup';

  @override
  String viaGroup(String name) {
    return 'przez grupę $name';
  }

  @override
  String get shareRightsUpdated => 'Zaktualizowano uprawnienia';

  @override
  String groupLabel(String name) {
    return 'Grupa: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'od: $owner';
  }

  @override
  String get albums => 'Albumy';

  @override
  String get albumsMine => 'Moje';

  @override
  String get albumsShared => 'Udostępnione dla mnie';

  @override
  String get albumsEmpty => 'Nie ma jeszcze albumów';

  @override
  String get albumsEmptyHint =>
      'Utwórz album i dodaj do niego zdjęcia z dowolnego folderu.';

  @override
  String get newAlbum => 'Nowy album';

  @override
  String get albumName => 'Nazwa albumu';

  @override
  String get albumCreated => 'Utworzono album';

  @override
  String get albumEmpty => 'Ten album jest pusty';

  @override
  String get albumEmptyHint => 'Dodaj zdjęcia z osi czasu lub z folderów.';

  @override
  String get addToAlbum => 'Dodaj do albumu';

  @override
  String get chooseAlbum => 'Wybierz album';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dodano $count elementu do albumu',
      many: 'Dodano $count elementów do albumu',
      few: 'Dodano $count elementy do albumu',
      one: 'Dodano $count element do albumu',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Usuń z albumu';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count elementu z albumu',
      many: 'Usunięto $count elementów z albumu',
      few: 'Usunięto $count elementy z albumu',
      one: 'Usunięto $count element z albumu',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Usunąć z albumu? Pliki pozostaną nienaruszone.';

  @override
  String get renameAlbum => 'Zmień nazwę albumu';

  @override
  String get deleteAlbum => 'Usuń album';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Usunąć album „$name”? Pliki pozostaną nienaruszone.';
  }

  @override
  String get shareAlbum => 'Udostępnij album';

  @override
  String get albumPublicLink => 'Link publiczny do albumu';

  @override
  String albumOwnerLabel(String name) {
    return 'Właściciel: $name';
  }

  @override
  String get albumPermView => 'Tylko wyświetlanie';

  @override
  String get albumPermWrite => 'Może dodawać i usuwać';

  @override
  String get inAlbums => 'W albumach';

  @override
  String get albumDownload => 'Pobierz album jako ZIP';

  @override
  String get setAsCover => 'Ustaw jako okładkę';

  @override
  String get coverSet => 'Zaktualizowano okładkę';

  @override
  String get people => 'Osoby';

  @override
  String get peopleEmpty => 'Nie rozpoznano jeszcze żadnych osób';

  @override
  String get peopleEmptyHint =>
      'Twarze są grupowane automatycznie po przetworzeniu zdjęć.';

  @override
  String get personUnnamed => 'Bez nazwy';

  @override
  String get personSimilarTitle => 'Może ta sama osoba';

  @override
  String get personSimilarMerge => 'Scal';

  @override
  String get personSimilarNot => 'To nie on';

  @override
  String get peopleShowUnnamed => 'Pokaż bez nazwy';

  @override
  String get peopleNoNamed => 'Brak jeszcze nazwanych osób';

  @override
  String get peopleNoNamedHint =>
      'Nadaj osobom imiona, aby widzieć je tutaj. Pozostałe też zostały znalezione: pokaż je przyciskiem Pokaż bez nazwy.';

  @override
  String get personSortNewest => 'Najnowsze najpierw';

  @override
  String get personSortOldest => 'Najstarsze najpierw';

  @override
  String get personSortAlbum => 'Według albumu';

  @override
  String get personSortFolder => 'Według folderu';

  @override
  String get personNoAlbum => 'Poza albumami';

  @override
  String get personNoFolder => 'Tylko przez udostępnione albumy';

  @override
  String get personGroupOrder => 'Kolejność grup';

  @override
  String get personGroupName => 'Według nazwy';

  @override
  String get personGroupCount => 'Najwięcej zdjęć najpierw';

  @override
  String get renamePerson => 'Ustaw imię';

  @override
  String get personName => 'Imię';

  @override
  String get mergePerson => 'Scal z...';

  @override
  String get mergeChoose => 'Wybierz osobę do scalenia';

  @override
  String get peopleActionsHint =>
      'Dotknij osoby, aby zobaczyć jej zdjęcia. Przytrzymaj, aby nadać imię, scalić lub ukryć.';

  @override
  String get mergeDone => 'Scalono osoby';

  @override
  String mergeConfirm(String source, String target) {
    return 'Scalić „$source” z „$target”?';
  }

  @override
  String get hidePerson => 'Ukryj tę osobę';

  @override
  String get unhidePerson => 'Pokaż tę osobę';

  @override
  String get showHiddenPeople => 'Pokaż ukryte';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count twarzy',
      many: '$count twarzy',
      few: '$count twarze',
      one: '$count twarz',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Twarze na tym zdjęciu';

  @override
  String get assignFace => 'Zmień osobę';

  @override
  String get assignFaceNew => 'Nowa osoba...';

  @override
  String get unassignFace => 'Odłącz od osoby';

  @override
  String get faceUpdated => 'Zaktualizowano twarz';

  @override
  String get noFaces => 'Nie wykryto twarzy';

  @override
  String get choosePerson => 'Wybierz osobę';

  @override
  String get places => 'Miejsca';

  @override
  String get map => 'Mapa';

  @override
  String get mapEmpty => 'Brak zdjęć ze współrzędnymi GPS';

  @override
  String get placesEmpty => 'Nie ma jeszcze miejsc';

  @override
  String get placesEmptyHint =>
      'Miejsca są ustalane na podstawie współrzędnych GPS Twoich zdjęć.';

  @override
  String get geonamesAttribution => 'Nazwy miejsc: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© współtwórcy OpenStreetMap';

  @override
  String get openPlaces => 'Przeglądaj według miejsc';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zdjęcia',
      many: '$count zdjęć',
      few: '$count zdjęcia',
      one: '$count zdjęcie',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count miasta',
      many: '$count miast',
      few: '$count miasta',
      one: '$count miasto',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Miejsce';

  @override
  String get previous => 'Poprzedni';

  @override
  String get next => 'Następny';

  @override
  String get zoomIn => 'Powiększ';

  @override
  String get zoomOut => 'Pomniejsz';

  @override
  String get zoomFit => 'Dopasuj do ekranu';

  @override
  String get slideshowPlay => 'Rozpocznij pokaz slajdów';

  @override
  String get slideshowPause => 'Wstrzymaj pokaz slajdów';

  @override
  String get slideshowInterval => 'Interwał pokazu slajdów';

  @override
  String secondsN(int n) {
    return '$n s';
  }

  @override
  String get filmstrip => 'Pasek miniatur';

  @override
  String get rotated => 'Obrócono zdjęcie';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Zamknij';

  @override
  String get copiedTo => 'Skopiowano';

  @override
  String get downloadOriginal => 'Pobierz oryginał';

  @override
  String get renamedOk => 'Zmieniono nazwę';

  @override
  String get dateChanged => 'Zmieniono datę';

  @override
  String get viewerHelp =>
      'Strzałki: nawigacja. Spacja: pokaz slajdów lub pauza. Esc: zamknij.';

  @override
  String get zoomYears => 'Lata';

  @override
  String get zoomMonths => 'Miesiące';

  @override
  String get zoomDays => 'Dni';

  @override
  String get timelineZoom => 'Powiększenie osi czasu';

  @override
  String get updateAvailable => 'Dostępna jest nowa wersja';

  @override
  String updateBody(String version, String current) {
    return 'Wersja $version jest gotowa do instalacji (zainstalowana: $current).';
  }

  @override
  String get updateDownload => 'Pobierz i zainstaluj';

  @override
  String get updateLater => 'Później';

  @override
  String get checkUpdates => 'Sprawdź aktualizacje';

  @override
  String get upToDate => 'Masz najnowszą wersję';

  @override
  String get updateDownloading => 'Pobieranie aktualizacji...';

  @override
  String get updateVerifyFailed =>
      'Niezgodna suma kontrolna. Aktualizacja została odrzucona.';

  @override
  String updateInstallFailed(String reason) {
    return 'Nie udało się uruchomić instalatora: $reason';
  }

  @override
  String get updateIosLink => 'Otwórz link do iOS';

  @override
  String get updateUnavailable => 'Serwer nie ma opublikowanej aplikacji.';

  @override
  String get appVersionLabel => 'Wersja aplikacji';

  @override
  String get updatePermission =>
      'Zezwól na instalację z tego źródła i spróbuj ponownie.';

  @override
  String moreCount(int count) {
    return 'Jeszcze $count';
  }

  @override
  String get selectionNoRights =>
      'Niektóre elementy nie pozwalają na to działanie.';

  @override
  String get reorderKeyboardHint => 'Używaj klawiszy strzałek do nawigacji.';

  @override
  String get scopeLibrary => 'Cała biblioteka';

  @override
  String get allUsers => 'Wszyscy użytkownicy';

  @override
  String get allUsersHint => 'Przestrzenie osobiste wszystkich';

  @override
  String get privateSpaceBanner =>
      'Przeglądasz przestrzeń osobistą innego użytkownika. Ten dostęp jest zapisywany w dzienniku zdarzeń.';

  @override
  String get settingsPrivacy => 'Prywatność';

  @override
  String get fullAccessInactiveTitle => 'Pełny dostęp jest nieaktywny';

  @override
  String get fullAccessInactiveHint =>
      'Twoje konto ma pełny dostęp, ale działa on tylko przy włączonym uwierzytelnianiu dwuskładnikowym (2FA). Włącz 2FA, aby go aktywować.';

  @override
  String get fullAccessYouHave => 'Masz pełny dostęp';

  @override
  String get fullAccessYouHaveHint =>
      'Widzisz i możesz zmieniać przestrzenie osobiste wszystkich użytkowników. Wejście do nich jest zapisywane w dzienniku zdarzeń.';

  @override
  String get privacyWhoCanSee => 'Kto widzi każdą przestrzeń osobistą';

  @override
  String get privacyWhoCanSeeHint =>
      'Te konta mają pełny dostęp do biblioteki, łącznie z przestrzeniami osobistymi wszystkich użytkowników.';

  @override
  String get privacyNobody => 'Brak takich kont';

  @override
  String get privacyActive => 'aktywny';

  @override
  String get privacyDormant => 'nieaktywny (brak 2FA)';

  @override
  String get backupVaultBlocked =>
      'Kopia zapasowa jest wstrzymana: folder kopii zapasowej znajduje się w zablokowanym folderze (sejfie). Wybierz inny folder kopii zapasowej.';

  @override
  String get biometricDisabled =>
      'Wyłączono odblokowywanie odciskiem palca/twarzą';

  @override
  String get biometricEnableBody =>
      'Odblokowuj ten folder odciskiem palca lub twarzą na tym urządzeniu zamiast wpisywać hasło. Klucz jest przechowywany w bezpiecznym sprzęcie tego urządzenia i udostępniany tylko po uwierzytelnieniu biometrycznym.';

  @override
  String get biometricEnableFailed =>
      'Nie udało się włączyć odblokowywania biometrycznego';

  @override
  String get biometricEnableTitle =>
      'Włączyć odblokowywanie odciskiem palca/twarzą na tym urządzeniu?';

  @override
  String get biometricEnabled =>
      'Włączono odblokowywanie odciskiem palca/twarzą';

  @override
  String get biometricEnabledOnDevice => 'Włączone na tym urządzeniu';

  @override
  String get biometricFailed =>
      'Odblokowanie biometryczne nie powiodło się. Użyj hasła.';

  @override
  String get biometricInvalidated =>
      'Twoje dane biometryczne się zmieniły, więc zapisany klucz został unieważniony. Odblokuj hasłem; potem możesz ponownie włączyć odblokowywanie biometryczne.';

  @override
  String get biometricLockedOut => 'Zbyt wiele nieudanych prób. Użyj hasła.';

  @override
  String get biometricOffHint =>
      'Odblokowuj odciskiem palca lub twarzą na tym urządzeniu';

  @override
  String biometricPromptTitle(String name) {
    return 'Odblokuj $name';
  }

  @override
  String get biometricRevoked =>
      'To urządzenie zostało usunięte z folderu na serwerze. Odblokuj hasłem.';

  @override
  String get biometricUnlock => 'Odblokowywanie odciskiem palca / twarzą';

  @override
  String get compactLayout => 'Kompaktowy układ';

  @override
  String get compactLayoutHint =>
      'Mniejsze odstępy oraz gęstsze listy i paski aplikacji';

  @override
  String confirmDeleteSelection(String summary) {
    return 'Przenieść do kosza: $summary?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dnia temu',
      many: '$count dni temu',
      few: '$count dni temu',
      one: '$count dzień temu',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count godziny temu',
      many: '$count godzin temu',
      few: '$count godziny temu',
      one: '$count godzinę temu',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuty temu',
      many: '$count minut temu',
      few: '$count minuty temu',
      one: '$count minutę temu',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Przed chwilą';

  @override
  String get deletePermanently => 'Usuń trwale';

  @override
  String get dontAskAgain => 'Nie pytaj ponownie';

  @override
  String get enable => 'Włącz';

  @override
  String get notNow => 'Nie teraz';

  @override
  String get encryptNow => 'Zaszyfruj teraz';

  @override
  String get errUseVaultApi =>
      'To jest zablokowany folder; otwórz go z listy folderów.';

  @override
  String get errVaultBadSecret => 'Nieprawidłowe hasło lub klucz odzyskiwania.';

  @override
  String get errVaultBusy =>
      'Folder jest szyfrowany lub odszyfrowywany. Spróbuj ponownie po zakończeniu.';

  @override
  String get errVaultLocked => 'Folder jest zablokowany. Najpierw go odblokuj.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders i $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folderu',
      many: '$count folderów',
      few: '$count foldery',
      one: '$count folder',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementu',
      many: '$count elementów',
      few: '$count elementy',
      one: '$count element',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Importuj ($count)';
  }

  @override
  String get lastUsed => 'Ostatnio użyte';

  @override
  String get leavesVaultTitle => 'To opuszcza zablokowany folder';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count odszyfrowanego zdjęcia zostanie zapisane poza zablokowanym folderem i nie będzie już przez niego chronione.',
      many:
          '$count odszyfrowanych zdjęć zostanie zapisanych poza zablokowanym folderem i nie będzie już przez niego chronionych.',
      few:
          '$count odszyfrowane zdjęcia zostaną zapisane poza zablokowanym folderem i nie będą już przez niego chronione.',
      one: 'Odszyfrowane zdjęcie zostanie zapisane poza zablokowanym folderem i nie będzie już przez niego chronione.',
    );
    return '$_temp0';
  }

  @override
  String get lockBgImmediately => 'Natychmiast';

  @override
  String get lockBgOneMinute => 'Po 1 minucie';

  @override
  String get lockBgServer => 'Zgodnie z limitem czasu serwera';

  @override
  String get lockOnBackground => 'Blokuj, gdy aplikacja przejdzie w tło';

  @override
  String get lockThisFolder => 'Zablokuj ten folder';

  @override
  String lockFolderTitle(String name) {
    return 'Zablokuj „$name”';
  }

  @override
  String get lockFolderIntro =>
      'Folder stanie się sejfem: jego zawartość jest szyfrowana na serwerze i tylko Ty możesz go otworzyć.';

  @override
  String get lockConseq1 =>
      'Zdjęcia z niego znikną z osi czasu, wyszukiwania, mapy, miejsc, osób, wspomnień i ulubionych.';

  @override
  String get lockConseq2 =>
      'Nie można go udostępnić, utworzyć do niego linku ani dodać do albumów. Najpierw trzeba usunąć istniejące udostępnienia i linki.';

  @override
  String get lockConseq3 =>
      'Administratorzy i użytkownicy z pełnym dostępem nie mogą go otworzyć.';

  @override
  String get lockConseq4 =>
      'Jeśli stracisz zarówno hasło, jak i klucz odzyskiwania, zawartości nie da się odzyskać.';

  @override
  String get lockConseq5 =>
      'Istniejąca zawartość jest szyfrowana w tle; do zakończenia folder jest tylko do odczytu.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuty',
      many: '$count minut',
      few: '$count minuty',
      one: '$count minuta',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Hasła nie są zgodne';

  @override
  String get recoveryKey => 'Klucz odzyskiwania';

  @override
  String get recoveryKeyExplain =>
      'Ten klucz odzyskiwania odblokowuje folder, jeśli zapomnisz hasła. Jest wyświetlany tylko raz. Przechowuj go w bezpiecznym miejscu, poza tym telefonem.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'Klucz odzyskiwania PhotoRack dla „$name”';
  }

  @override
  String get recoveryKeySavedConfirm => 'Klucz odzyskiwania jest zapisany';

  @override
  String get recoveryKeyTitle => 'Klucz odzyskiwania';

  @override
  String get required => 'Wymagane';

  @override
  String get revokeAccess => 'Unieważnij';

  @override
  String get revokeOthersAction => 'Wyloguj wszystkie inne sesje';

  @override
  String get revokeOthersBody =>
      'Każde inne urządzenie i przeglądarka zalogowane na Twoje konto będą musiały zalogować się ponownie.';

  @override
  String get revokeOthersTitle => 'Wylogować wszystkie inne sesje?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wylogowano $count sesji',
      many: 'Wylogowano $count sesji',
      few: 'Wylogowano $count sesje',
      one: 'Wylogowano $count sesję',
      zero: 'Brak innych aktywnych sesji',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Uruchom w tle';

  @override
  String get saveFile => 'Zapisz plik';

  @override
  String get sessionApiClient => 'Klient API';

  @override
  String get sessionApp => 'Aplikacja PhotoRack';

  @override
  String sessionAppOn(String device) {
    return 'Aplikacja PhotoRack na $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser w systemie $os';
  }

  @override
  String get sessionWeb => 'Przeglądarka internetowa';

  @override
  String get strengthEmpty => 'Wpisz hasło';

  @override
  String get strengthWeak => 'Słabe';

  @override
  String get strengthFair => 'Przeciętne';

  @override
  String get strengthGood => 'Dobre';

  @override
  String get strengthStrong => 'Silne';

  @override
  String get unlock => 'Odblokuj';

  @override
  String unlockTitle(String name) {
    return 'Odblokuj „$name”';
  }

  @override
  String get unlockWithBiometrics => 'Użyj odcisku palca / twarzy';

  @override
  String get usePassword => 'Użyj hasła';

  @override
  String get useRecoveryKey => 'Użyj klucza odzyskiwania';

  @override
  String get vaultAutoLock => 'Automatyczna blokada';

  @override
  String get vaultAutoLockHint => 'Blokuje się po takim czasie bezczynności';

  @override
  String vaultAutoLockIn(String time) {
    return 'Automatyczna blokada za $time';
  }

  @override
  String get vaultChangePassword => 'Zmień hasło';

  @override
  String get vaultCreating => 'Blokowanie folderu...';

  @override
  String get vaultCurrentPassword => 'Obecne hasło';

  @override
  String get vaultDecryptAction => 'Odszyfruj';

  @override
  String get vaultDecryptBody =>
      'Cała zawartość zostanie odszyfrowana, a folder znów stanie się zwykłym folderem. Będzie ponownie widoczny dla osób, którym jest udostępniony, i dla indeksowania.';

  @override
  String get vaultDecryptHint => 'Zamień go z powrotem w zwykły folder';

  @override
  String get vaultDecryptTitle => 'Odszyfruj i trwale odblokuj folder';

  @override
  String get vaultDecrypted => 'Folder jest znów zwykłym folderem';

  @override
  String get vaultDecrypting => 'Odszyfrowywanie...';

  @override
  String get vaultDeleteConfirmBody =>
      'Elementy usunięte z zablokowanego folderu NIE trafiają do kosza. Tej operacji nie można cofnąć.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'Trwale usunąć: $summary?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '„$name” i CAŁA jego zawartość zostaną zniszczone. Nie ma kosza ani odwrotu.';
  }

  @override
  String get vaultDeleteFinalTitle => 'Usunąć zablokowany folder na zawsze?';

  @override
  String get vaultDeleteHint => 'Niszczy folder i całą jego zawartość';

  @override
  String get vaultDeleteNameMismatch => 'Nazwa się nie zgadza';

  @override
  String get vaultDeleteTitle => 'Usuń trwale';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Wpisz „$name”, aby potwierdzić';
  }

  @override
  String vaultDeleted(String summary) {
    return 'Usunięto trwale: $summary';
  }

  @override
  String get vaultDeletedForever => 'Usunięto zablokowany folder';

  @override
  String get vaultDevices => 'Urządzenia z odblokowywaniem biometrycznym';

  @override
  String get vaultEmpty => 'Ten zablokowany folder jest pusty';

  @override
  String get vaultEmptyHint =>
      'Prześlij zdjęcia lub zaimportuj je z biblioteki.';

  @override
  String get vaultEncrypting => 'Szyfrowanie...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary – zostanie odszyfrowane do $dest. Nie będzie już chronione.';
  }

  @override
  String get vaultExportCopy => 'Kopiuj na zewnątrz';

  @override
  String get vaultExportHere => 'Eksportuj tutaj';

  @override
  String get vaultExportMove => 'Przenieś na zewnątrz';

  @override
  String get vaultExportOut => 'Eksportuj do biblioteki...';

  @override
  String get vaultExportTo => 'Eksportuj do folderu';

  @override
  String get vaultExportToDevice => 'Zapisz w galerii urządzenia';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wyeksportowano $count elementu',
      many: 'Wyeksportowano $count elementów',
      few: 'Wyeksportowano $count elementy',
      one: 'Wyeksportowano $count element',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Eksportowanie...';

  @override
  String get vaultImportCopy => 'Kopiuj (zachowaj oryginał)';

  @override
  String get vaultImportCopyHint =>
      'Niezaszyfrowany oryginał pozostaje w bibliotece';

  @override
  String get vaultImportFromLibrary => 'Importuj z biblioteki';

  @override
  String get vaultImportMove => 'Przenieś (zalecane)';

  @override
  String get vaultImportMoveHint => 'Oryginał zostanie usunięty z biblioteki';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importuj $count elementu',
      many: 'Importuj $count elementów',
      few: 'Importuj $count elementy',
      one: 'Importuj $count element',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zaimportowano $count elementu',
      many: 'Zaimportowano $count elementów',
      few: 'Zaimportowano $count elementy',
      one: 'Zaimportowano $count element',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Importowanie...';

  @override
  String get vaultJobFailed => 'Operacja nie powiodła się';

  @override
  String get vaultLockFolderAction => 'Zablokuj folder';

  @override
  String get vaultLockNow => 'Zablokuj teraz';

  @override
  String get vaultLocked => 'Zablokowany';

  @override
  String get vaultUnlocked => 'Odblokowany';

  @override
  String get vaultNewPassword => 'Nowe hasło';

  @override
  String get vaultNoDevices => 'Brak zarejestrowanych urządzeń';

  @override
  String get vaultOwnerOnly =>
      'Tylko właściciel może otworzyć ten zablokowany folder';

  @override
  String get vaultPassword => 'Hasło';

  @override
  String get vaultPasswordChanged => 'Zmieniono hasło';

  @override
  String get vaultPasswordConfirm => 'Potwierdź hasło';

  @override
  String vaultPasswordHint(int min) {
    return 'Wybierz silne hasło o długości co najmniej $min znaków. Będzie potrzebne do otwarcia folderu.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'W tym folderze znaleziono $count niezaszyfrowanego pliku',
      many: 'W tym folderze znaleziono $count niezaszyfrowanych plików',
      few: 'W tym folderze znaleziono $count niezaszyfrowane pliki',
      one: 'W tym folderze znaleziono $count niezaszyfrowany plik',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'Do zakończenia folder jest tylko do odczytu.';

  @override
  String get vaultRevokeDeviceBody =>
      'To urządzenie nie będzie już mogło odblokować folderu biometrią.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'Unieważnić „$name”?';
  }

  @override
  String get vaultRootName => 'Zablokowany folder';

  @override
  String get vaultRotateKey => 'Wymień klucz odzyskiwania';

  @override
  String get vaultRotateKeyAction => 'Utwórz nowy klucz';

  @override
  String get vaultRotateKeyHint =>
      'Stary klucz odzyskiwania przestanie działać';

  @override
  String get vaultSetPassword => 'Ustaw hasło';

  @override
  String get vaultSettings => 'Ustawienia zablokowanego folderu';

  @override
  String get errInsufficientStorage =>
      'Na serwerze zabrakło miejsca. Zwolnij miejsce na serwerze i spróbuj ponownie.';

  @override
  String get errVaultCorrupt =>
      'Ten folder jest uszkodzony i nie można go odczytać. Skontaktuj się z administratorem.';

  @override
  String get vaultPasswordNeededTitle => 'Wpisz hasło folderu, aby kontynuować';

  @override
  String get mapTruncated => 'Wyświetlane jest tylko 50 000 najnowszych miejsc';

  @override
  String get addToFavorites => 'Dodaj do ulubionych';

  @override
  String get removeFromFavorites => 'Usuń z ulubionych';

  @override
  String get favoritesFolders => 'Foldery';

  @override
  String get favoritesCardHint =>
      'Oznaczone przez Ciebie zdjęcia, filmy i foldery';

  @override
  String get linkedFolders => 'Połączone foldery';

  @override
  String get folderMissing => 'Brak';

  @override
  String get folderMissingHint => 'Ten folder już nie istnieje.';

  @override
  String get removeLink => 'Usuń połączenie';

  @override
  String get removeLinkConfirm =>
      'Folder pozostaje na swoim miejscu; usuwane jest tylko jego połączenie z tym albumem. Zdjęcia dodane pojedynczo pozostaną w albumie.';

  @override
  String get linkRemoved => 'Usunięto połączenie';

  @override
  String get albumFolderModeTitle => 'Jak dodać foldery';

  @override
  String get albumFolderLink =>
      'Połącz folder (nowe zdjęcia pojawią się automatycznie)';

  @override
  String get albumFolderSnapshot => 'Tylko obecne zdjęcia';

  @override
  String get albumIncludeSubfolders => 'Uwzględnij podfoldery';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Połączono $count folderu z albumem',
      many: 'Połączono $count folderów z albumem',
      few: 'Połączono $count foldery z albumem',
      one: 'Połączono $count folder z albumem',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Dodano do ulubionych';

  @override
  String get favoritesRemovedFolders => 'Usunięto z ulubionych';

  @override
  String get favoritesFoldersEmptyHint =>
      'Dotknij serduszka przy zdjęciu lub folderze, aby dodać je tutaj.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'Ten serwer działa na PhotoRack $version, starszym niż wymagany przez tę aplikację $min. Niektóre funkcje mogą nie działać. Poproś administratora o aktualizację serwera.';
  }

  @override
  String get serverApiNewerWarning =>
      'Ten serwer używa nowszego API, niż rozumie ta aplikacja. Zaktualizuj aplikację.';

  @override
  String get storageUnavailableWarning =>
      'Serwer nie ma teraz dostępu do biblioteki zdjęć. Przeglądanie może nie działać i nic nie można zmienić, dopóki administrator tego nie naprawi.';

  @override
  String get serverBuildLabel => 'Kompilacja serwera';

  @override
  String get folderCoverMenu => 'Ustaw jako okładkę folderu';

  @override
  String get folderCoverTitle => 'Ustaw jako okładkę folderu';

  @override
  String get folderCoverHint =>
      'Wybierz folder, który ma reprezentować to zdjęcie. Może go użyć każdy folder na tej gałęzi, aż do szczytu przestrzeni.';

  @override
  String get folderCoverCurrent => 'obecna';

  @override
  String get folderCoverNone =>
      'Nie możesz zmienić okładki żadnego folderu na tej gałęzi.';

  @override
  String folderCoverSet(String name) {
    return 'To zdjęcie jest teraz okładką folderu „$name”';
  }

  @override
  String get folderCoverReset => 'Użyj automatycznej okładki';

  @override
  String folderCoverResetDone(String name) {
    return 'Folder „$name” znów używa automatycznej okładki';
  }

  @override
  String get findAlbum => 'Znajdź album';

  @override
  String get backupCameraHint => 'Zdjęcia i filmy zrobione aparatem (zalecane)';

  @override
  String get backupAllPhotosHint =>
      'Wszystko na telefonie: także zrzuty ekranu, obrazy z Vibera, WhatsAppa i innych aplikacji oraz pobrane pliki';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Przesłane: $uploaded · Już na serwerze: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return 'Przesłać pliki ($count)?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return 'Zdjęcia i filmy z tego telefonu, których nie ma na serwerze, zostaną przesłane: $send. Kolejne $placed już są na serwerze; zostaną tylko umieszczone w folderze kopii, bez przesyłania.\n\nJeśli te zdjęcia są już skopiowane na serwer w inny sposób, anuluj i sprawdź, czy kopia jest w bibliotece.';
  }

  @override
  String get backupLargeGo => 'Prześlij';

  @override
  String get backupTargetPick => 'Folder kopii';

  @override
  String get backupTargetHere => 'Kopiuj tutaj';

  @override
  String get backupTargetPersonalOnly =>
      'Wybierz folder w swojej przestrzeni osobistej';

  @override
  String get backupLayout => 'Podfoldery';

  @override
  String get backupLayoutYearMonth => 'Rok i miesiąc (2024/05)';

  @override
  String get backupLayoutYear => 'Rok (2024)';

  @override
  String get backupLayoutNone => 'Brak, wszystko w jednym folderze';

  @override
  String get backupLayoutHint =>
      'Dotyczy nowych przesłań; pliki już skopiowane zostają tam, gdzie są.';

  @override
  String get viewerShowTools => 'Pokaż narzędzia';

  @override
  String get viewerOpenRaw => 'Otwórz plik RAW';

  @override
  String get viewerBackFromRaw => 'Wróć do zdjęcia';

  @override
  String get viewerHideTools => 'Ukryj narzędzia';

  @override
  String get accountsTitle => 'Serwery i konta';

  @override
  String get accountAdd => 'Dodaj serwer lub konto';

  @override
  String get accountSignedOut => 'Wylogowano: dotknij, aby się zalogować';

  @override
  String get accountBackupHere => 'Kopia zapasowa telefonu trafia tutaj';

  @override
  String get accountRemove => 'Usuń z tego telefonu';

  @override
  String accountRemoveConfirm(String name, String url) {
    return 'Usunąć $name ($url) z tego telefonu? Zostaniesz wylogowany, a zapis tego, co ten telefon tam skopiował, zostanie zapomniany. Na serwerze nic nie jest usuwane.';
  }

  @override
  String get accountSignInThere => 'Zaloguj się tam';

  @override
  String get changeAddress => 'Zmień adres';

  @override
  String get changeAddressHint =>
      'Nowy adres tego serwera, na przykład po zmianie domeny. Logowanie, kopia zapasowa i ustawienia pozostają.';

  @override
  String get addressChanged => 'Adres zmieniony';

  @override
  String get addressUnreachable =>
      'Pod tym adresem nie odpowiada serwer PhotoRack.';

  @override
  String get addressOtherServer =>
      'Ten adres prowadzi do innego serwera PhotoRack. Możesz dodać go jako osobne konto.';

  @override
  String get addressCannotVerify =>
      'Nie można sprawdzić, czy to ten sam serwer (wymaga PhotoRack 1.6.0 lub nowszego, a stary adres musi nadal odpowiadać). Zamiast tego możesz zalogować się pod nowym adresem.';

  @override
  String get backupServer => 'Kopia zapasowa do';

  @override
  String get backupServerPick =>
      'Który serwer ma otrzymywać kopię zapasową telefonu?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Ustawiane w $name: przełącz się na to konto, aby to zmienić';
  }

  @override
  String get personUsePhoto => 'Ustaw jako zdjęcie osoby';

  @override
  String get personPhotoSet => 'Zdjęcie ustawione';

  @override
  String get peopleMergeChoose =>
      'Wybierz osobę do zachowania. Pozostałe zostaną z nią scalone.';

  @override
  String get peopleMergeInto => 'Scal z inną osobą';

  @override
  String get peopleMergeSelected => 'Scal zaznaczone';

  @override
  String get peopleSelect => 'Zaznacz';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by nazywa tę osobę $name';
  }

  @override
  String get personNameUse => 'Użyj imienia';

  @override
  String get inboxTitle => 'Powiadomienia';

  @override
  String get inboxEmpty => 'Brak powiadomień.';

  @override
  String get inboxMarkAll => 'Oznacz wszystkie jako przeczytane';

  @override
  String get inboxClear => 'Wyczyść';

  @override
  String inboxShare(String by, String name) {
    return '$by udostępnił(a) Ci folder $name';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by udostępnił(a) Ci album $name';
  }

  @override
  String get inboxNewPeople => 'W Twoich zdjęciach znaleziono nowe osoby';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by dodał(a) zdjęcia do $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Twój link $name został otwarty';
  }

  @override
  String get twoStepChoose => 'Jak chcesz otrzymywać kody?';

  @override
  String get twoStepApp => 'Aplikacja uwierzytelniająca';

  @override
  String get twoStepAppHint =>
      'Kod z aplikacji takiej jak Aegis lub Google Authenticator. Najbezpieczniejsze; wymagane do pełnego dostępu.';

  @override
  String get twoStepEmail => 'E-mail';

  @override
  String get twoStepEmailHint =>
      'Przy każdym logowaniu wysyłamy Ci kod e-mailem.';

  @override
  String get twoStepEmailIntro =>
      'Przy każdym logowaniu na ten adres zostanie wysłany 6-cyfrowy kod.';

  @override
  String get twoStepAddress => 'Adres e-mail';

  @override
  String get twoStepSendCode => 'Wyślij kod';

  @override
  String twoStepSent(String addr) {
    return 'Wysłaliśmy kod na $addr.';
  }

  @override
  String get twoStepSendAgain => 'Wyślij ponownie';

  @override
  String twoStepLoginHint(String addr) {
    return 'Wysłaliśmy 6-cyfrowy kod na $addr. Wpisz go tutaj lub kod odzyskiwania.';
  }

  @override
  String get twoStepMailWait =>
      'Kod został wysłany przed chwilą: sprawdź pocztę (i folder spam).';

  @override
  String get twoStepMailFailed =>
      'Nie udało się wysłać kodu e-mailem. Spróbuj ponownie za chwilę lub użyj kodu odzyskiwania.';

  @override
  String twoStepOnEmail(String addr) {
    return 'Weryfikacja dwuetapowa jest włączona: kody są wysyłane na $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'Pełny dostęp wymaga aplikacji uwierzytelniającej: kody e-mailem nie wystarczą. Wyłącz weryfikację dwuetapową i włącz ją ponownie z aplikacją.';

  @override
  String get vaultLockOnLeave => 'Przy każdym wyjściu (pyta za każdym razem)';

  @override
  String get vaultLocksOnLeave => 'Blokuje się po wyjściu';

  @override
  String get vaultPinTitle => 'PIN lub wzór';

  @override
  String get vaultPinOffHint =>
      'Otwieraj ten zablokowany folder na tym urządzeniu własnym PIN-em lub wzorem';

  @override
  String get vaultPinOnPin => 'Włączone: PIN na tym urządzeniu';

  @override
  String get vaultPinOnPattern => 'Włączone: wzór na tym urządzeniu';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'Wzór';

  @override
  String get vaultPinEnter => 'Wpisz PIN (co najmniej 4 cyfry)';

  @override
  String get vaultPinRepeat => 'Wpisz PIN ponownie';

  @override
  String get vaultPatternDraw => 'Narysuj wzór (co najmniej 4 punkty)';

  @override
  String get vaultPatternRepeat => 'Narysuj wzór ponownie';

  @override
  String get vaultPinMismatch => 'Nie pasują. Spróbuj ponownie.';

  @override
  String get vaultPatternTooShort => 'Połącz co najmniej 4 punkty.';

  @override
  String get vaultPinSetupHint =>
      'Tylko dla tego zablokowanego folderu na tym urządzeniu. Po 5 błędnych próbach zostanie usunięty i potrzebne będzie hasło.';

  @override
  String get vaultPinEnabled => 'Odblokowywanie PIN-em włączone';

  @override
  String get vaultPinDisabled => 'Odblokowywanie PIN-em wyłączone';

  @override
  String vaultPinWrong(int n) {
    return 'Błędnie. Pozostałe próby: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Za dużo błędnych prób: odblokuj hasłem i ustaw PIN ponownie.';

  @override
  String get vaultUsePin => 'Użyj PIN-u';

  @override
  String get vaultUsePattern => 'Użyj wzoru';

  @override
  String get vaultPinUnlockHint => 'Wpisz PIN';

  @override
  String get vaultPatternUnlockHint => 'Narysuj wzór';

  @override
  String get castToTv => 'Przesyłaj na telewizor';

  @override
  String get castChooseTv => 'Wybierz telewizor';

  @override
  String get castSearching => 'Szukanie telewizorów…';

  @override
  String get castNoneFound =>
      'Nie znaleziono jeszcze telewizora. Sprawdź, czy jest włączony, w tej samej sieci Wi-Fi co telefon i czy VPN jest wyłączony.';

  @override
  String get castUnavailable =>
      'Nie udało się uruchomić przesyłania. Sprawdź, czy Usługi Google Play są zainstalowane i aktualne.';

  @override
  String castShowingOn(String name) {
    return 'Wyświetlane na $name';
  }

  @override
  String get castStop => 'Zatrzymaj przesyłanie';

  @override
  String get castPreparing => 'Przygotowywanie filmu dla telewizora…';

  @override
  String get castUnsupported => 'Tego pliku nie można pokazać na telewizorze';

  @override
  String get castFailed => 'Nie udało się wysłać na telewizor';

  @override
  String get castConnectFailed => 'Nie udało się połączyć z telewizorem';

  @override
  String get castPlay => 'Odtwórz';

  @override
  String get castPause => 'Wstrzymaj';

  @override
  String get castBack10 => '10 sekund wstecz';

  @override
  String get castForward10 => '10 sekund do przodu';

  @override
  String inboxBackupFailed(String name) {
    return 'Kopia zapasowa $name nie powiodła się';
  }

  @override
  String get themeColors => 'Kolory';

  @override
  String get themeHint =>
      'Kolory należą do Twojego konta: są takie same w każdej przeglądarce i w aplikacji. Reszta dopasowuje się do nich, żeby wszystko było czytelne. Podgląd zdjęcia pozostaje ciemny.';

  @override
  String get loginPicMenu => 'Użyj na stronie logowania';

  @override
  String get loginPicConfirm =>
      'Każdy, kto otworzy stronę logowania, zobaczy to zdjęcie, także bez konta.';

  @override
  String get loginPicSet => 'Obraz jest na stronie logowania';

  @override
  String get themeOwnAccent => 'Własny kolor główny';

  @override
  String get themeOwnBgLight => 'Tło w trybie jasnym';

  @override
  String get themeOwnBgDark => 'Tło w trybie ciemnym';

  @override
  String get themeNameGreen => 'Zielony';

  @override
  String get themeNameOcean => 'Ocean';

  @override
  String get themeNameViolet => 'Fioletowy';

  @override
  String get themeNameRose => 'Różany';

  @override
  String get themeNameTerracotta => 'Terakota';

  @override
  String get themeNameGold => 'Złoty';

  @override
  String get themeNameGraphite => 'Grafit';

  @override
  String get colorHue => 'Odcień';

  @override
  String get colorSaturation => 'Nasycenie';

  @override
  String get colorLightness => 'Jasność';

  @override
  String get shareSaveIn => 'Nowe zdjęcia są zapisywane w';

  @override
  String get shareSaveHere => 'Zapisz tutaj';

  @override
  String get shareSaveHint =>
      'To, co już jest na serwerze, nie jest wysyłane ponownie.';

  @override
  String get shareNoAlbum => 'Tylko zapisz, bez albumu';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementów jest na serwerze',
      few: '$count elementy są na serwerze',
      one: '1 element jest na serwerze',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementów było już w albumie',
      few: '$count elementy były już w albumie',
      one: '1 element był już w albumie',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie dodano $count elementów',
      one: 'Nie dodano 1 elementu',
    );
    return '$_temp0: są już w albumie albo jego właściciel nie widzi folderu, w którym je zapisano.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Właściciel tego albumu: $name. Album pokazuje tylko zdjęcia, które widzi właściciel, więc zapisz je w folderze, do którego oboje macie dostęp.';
  }

  @override
  String get sharePickFolder => 'Wybierz folder';

  @override
  String get shareOpenAlbum => 'Otwórz album';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Przywracanie lokalizacji zdjęć $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Zdjęcia na serwerze z przywróconą lokalizacją: $count';
  }
}
