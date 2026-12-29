// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get languageName => 'Deutsch';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get back => 'Zurück';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get save => 'Speichern';

  @override
  String get delete => 'Löschen';

  @override
  String get create => 'Erstellen';

  @override
  String get copy => 'Kopieren';

  @override
  String get copied => 'Kopiert';

  @override
  String get share => 'Teilen';

  @override
  String get rename => 'Umbenennen';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get more => 'Mehr';

  @override
  String get info => 'Info';

  @override
  String get done => 'Fertig';

  @override
  String get never => 'Nie';

  @override
  String get select => 'Auswählen';

  @override
  String get selectAll => 'Alle auswählen';

  @override
  String get reset => 'Zurücksetzen';

  @override
  String get discard => 'Verwerfen';

  @override
  String get continueLabel => 'Weiter';

  @override
  String get verify => 'Bestätigen';

  @override
  String get date => 'Datum';

  @override
  String get folder => 'Ordner';

  @override
  String get location => 'Ort';

  @override
  String get dimensions => 'Details';

  @override
  String get version => 'Version';

  @override
  String get admin => 'Administrator';

  @override
  String selectedCount(int count) {
    return '$count ausgewählt';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente',
      one: '1 Element',
      zero: 'Leer',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ordner',
      one: '$count Ordner',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Zeitleiste';

  @override
  String get navFolders => 'Ordner';

  @override
  String get navBackup => 'Backup';

  @override
  String get navMore => 'Mehr';

  @override
  String get errNetwork =>
      'Server nicht erreichbar. Prüfe deine Verbindung und die Serveradresse.';

  @override
  String get errGeneric => 'Etwas ist schiefgelaufen.';

  @override
  String get errForbidden => 'Dazu hast du keine Berechtigung.';

  @override
  String get errNotFound => 'Nicht gefunden.';

  @override
  String get errQuota => 'Speicherkontingent überschritten.';

  @override
  String get errUnsupported => 'Dieser Dateityp wird nicht unterstützt.';

  @override
  String errTooMany(int seconds) {
    return 'Zu viele Versuche. Versuche es in $seconds s erneut.';
  }

  @override
  String get errIpBlocked =>
      'Diese Adresse wurde vom Administrator des Servers gesperrt.';

  @override
  String get errIpNotAllowed =>
      'Dieses Konto kann von dieser Adresse aus nicht genutzt werden. Die erlaubten Adressen werden in der Web-App festgelegt.';

  @override
  String get errCaptcha =>
      'Die Anmeldeprüfung ist fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get errInvalidName =>
      'Ungültiger Name. Verwende kein „/“ und keinen Punkt am Anfang.';

  @override
  String get errInvalidUrl => 'Gib eine gültige Serveradresse ein.';

  @override
  String get errNoToken => 'Der Server hat kein Sitzungstoken zurückgegeben.';

  @override
  String get errGalleryPermission =>
      'Der Zugriff auf die Fotomediathek wurde verweigert. Erlaube ihn in den Systemeinstellungen.';

  @override
  String get galleryLimitedTitle => 'Die App sieht nicht alle Fotos';

  @override
  String get galleryLimitedText =>
      'Android gibt ihr nur die ausgewählten Fotos oder gar keine. Um Alben auszuwählen und alles zu sichern, erlauben Sie alle Fotos: Berechtigungen > Fotos und Videos > Alle zulassen.';

  @override
  String get connectToServer => 'Mit deinem Server verbinden';

  @override
  String get connectHint => 'Gib die Adresse deines PhotoRack-Servers ein.';

  @override
  String get serverUrl => 'Serveradresse';

  @override
  String get httpWarning =>
      'Diese Verbindung ist nicht verschlüsselt (http). Dein Passwort und deine Fotos können abgefangen werden. Nutze sie nur in einem vertrauenswürdigen lokalen Netzwerk.';

  @override
  String get signIn => 'Anmelden';

  @override
  String get username => 'Benutzername';

  @override
  String get password => 'Passwort';

  @override
  String get showPassword => 'Passwort anzeigen';

  @override
  String get hidePassword => 'Passwort verbergen';

  @override
  String get server2faNote =>
      'Dieser Server verlangt eine Zwei-Faktor-Authentifizierung.';

  @override
  String get twoFaTitle => 'Zwei-Faktor-Authentifizierung';

  @override
  String get twoFaLoginHint =>
      'Gib den 6-stelligen Code aus deiner Authenticator-App oder einen Wiederherstellungscode ein.';

  @override
  String get twoFaCodeOrRecovery => 'Code oder Wiederherstellungscode';

  @override
  String get twoFaCode => '6-stelliger Code';

  @override
  String get twoFaRequiredTitle => 'Zwei-Faktor-Authentifizierung einrichten';

  @override
  String get twoFaRequiredBody =>
      'Der Server verlangt eine Zwei-Faktor-Authentifizierung. Richte sie jetzt ein, um PhotoRack weiter zu nutzen.';

  @override
  String get twoFaSetupIntro =>
      'Bestätige dein Passwort, um einen geheimen Schlüssel für deine Authenticator-App zu erzeugen.';

  @override
  String get twoFaScanInstructions =>
      'Scanne den QR-Code mit einer Authenticator-App oder gib den geheimen Schlüssel manuell ein. Gib dann den 6-stelligen Code ein.';

  @override
  String get twoFaSecretLabel => 'Geheimer Schlüssel';

  @override
  String get verifyAndEnable => 'Bestätigen und aktivieren';

  @override
  String get currentPassword => 'Aktuelles Passwort';

  @override
  String get recoveryCodesTitle => 'Wiederherstellungscodes';

  @override
  String get recoveryCodesHint =>
      'Bewahre diese Codes sicher auf. Jeder kann einmal verwendet werden, falls du keinen Zugriff mehr auf deine Authenticator-App hast. Sie werden nicht erneut angezeigt.';

  @override
  String get recoverySaved => 'Ich habe die Codes gespeichert';

  @override
  String get logout => 'Abmelden';

  @override
  String get logoutConfirm => 'Auf diesem Gerät abmelden?';

  @override
  String get scope => 'Bereich';

  @override
  String get scopeAll => 'Alle Fotos';

  @override
  String get scopePersonal => 'Persönlich';

  @override
  String get scopeShared => 'Geteilt';

  @override
  String get search => 'Suchen';

  @override
  String get timelineEmpty => 'Noch keine Fotos';

  @override
  String get timelineEmptyHint =>
      'Lade Fotos hoch oder schalte das Backup ein, um sie hier zu sehen.';

  @override
  String get fastScroller => 'Schnell scrollen';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'vor $years Jahren',
      one: 'vor 1 Jahr',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Alle Ordner';

  @override
  String get newFolder => 'Neuer Ordner';

  @override
  String get folderName => 'Ordnername';

  @override
  String get noSubfolders => 'Hier gibt es keine Unterordner';

  @override
  String get folderEmpty => 'Dieser Ordner ist leer';

  @override
  String get folderEmptyHint => 'Lade Fotos mit der Schaltfläche unten hoch.';

  @override
  String get sort => 'Sortieren';

  @override
  String get sortDate => 'Datum';

  @override
  String get sortName => 'Name';

  @override
  String get sortSize => 'Größe';

  @override
  String get ascending => 'aufsteigend';

  @override
  String get descending => 'absteigend';

  @override
  String get upload => 'Hochladen';

  @override
  String get uploadHere => 'Hierher hochladen';

  @override
  String get moveTo => 'Verschieben nach...';

  @override
  String get copyTo => 'Kopieren nach...';

  @override
  String get moveHere => 'Hierher verschieben';

  @override
  String get copyHere => 'Hierher kopieren';

  @override
  String get shareWithUser => 'Mit einem Benutzer teilen';

  @override
  String get searchUsers => 'Benutzer suchen';

  @override
  String get alreadySharedWith => 'Geteilt mit';

  @override
  String get stopSharing => 'Teilen beenden';

  @override
  String get permRead => 'Nur lesen';

  @override
  String get permWrite => 'Darf bearbeiten';

  @override
  String sharedWith(String name) {
    return 'Geteilt mit $name';
  }

  @override
  String get createLink => 'Öffentlichen Link erstellen';

  @override
  String get manageLinks => 'Öffentliche Links';

  @override
  String get linkCreated => 'Link erstellt';

  @override
  String get allowDownload => 'Herunterladen erlauben';

  @override
  String get linkExpires => 'Läuft ab';

  @override
  String get linkPasswordOptional => 'Passwort (optional)';

  @override
  String get passwordProtected => 'Passwortgeschützt';

  @override
  String get noLinks => 'Für diesen Ordner gibt es keine öffentlichen Links.';

  @override
  String get downloadZip => 'Als ZIP herunterladen';

  @override
  String get preparingZip => 'ZIP-Archiv wird vorbereitet...';

  @override
  String get downloading => 'Wird heruntergeladen...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente löschen?',
      one: '1 Element löschen?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get deleteGoesToTrash =>
      'Elemente werden in den Papierkorb verschoben und können wiederhergestellt werden.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente in den Papierkorb verschoben',
      one: '1 Element in den Papierkorb verschoben',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente verschoben',
      one: '1 Element verschoben',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente kopiert',
      one: '1 Element kopiert',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return '$count fehlgeschlagen';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente in deiner Galerie gespeichert',
      one: '1 Element in deiner Galerie gespeichert',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Auf Gerät speichern';

  @override
  String get favorite => 'Favorit';

  @override
  String get showInFolder => 'Im Ordner anzeigen';

  @override
  String get editDate => 'Datum ändern';

  @override
  String get videoFailed =>
      'Das Video konnte nicht für die Wiedergabe vorbereitet werden.';

  @override
  String get videoWatch1080 => 'In 1080p ansehen';

  @override
  String videoProcessing(int percent) {
    return 'Video wird vorbereitet... $percent %';
  }

  @override
  String get saveChanges => 'Änderungen speichern';

  @override
  String get saveOverwrite => 'Original ersetzen';

  @override
  String get saveOverwriteHint => 'Das Original kommt in den Papierkorb.';

  @override
  String get saveCopy => 'Als Kopie speichern';

  @override
  String get saveCopyHint => 'Erstellt eine neue Datei neben dem Original.';

  @override
  String get saving => 'Wird gespeichert...';

  @override
  String get discardChanges => 'Änderungen verwerfen?';

  @override
  String get rotateLeft => 'Nach links drehen';

  @override
  String get rotateRight => 'Nach rechts drehen';

  @override
  String get flipHorizontal => 'Horizontal spiegeln';

  @override
  String get flipVertical => 'Vertikal spiegeln';

  @override
  String get toolRotate => 'Drehen';

  @override
  String get toolCrop => 'Zuschneiden';

  @override
  String get toolAdjust => 'Anpassen';

  @override
  String get cropFree => 'Frei';

  @override
  String get brightness => 'Helligkeit';

  @override
  String get contrast => 'Kontrast';

  @override
  String get saturation => 'Sättigung';

  @override
  String get mute => 'Stumm';

  @override
  String trimLength(String duration) {
    return 'Länge $duration';
  }

  @override
  String get pickMedia => 'Fotos und Videos auswählen';

  @override
  String get allPhotos => 'Alle Fotos';

  @override
  String get noDeviceMedia => 'Keine Fotos oder Videos auf diesem Gerät';

  @override
  String uploadCount(int count) {
    return 'Hochladen ($count)';
  }

  @override
  String get uploading => 'Wird hochgeladen';

  @override
  String get uploadFinished => 'Hochladen abgeschlossen';

  @override
  String uploadingFile(int index, int total) {
    return 'Datei $index von $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fehler',
      one: '1 Fehler',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Backup dieses Geräts';

  @override
  String get backupNoAlbums => 'Alben für das Backup auswählen';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Alben ausgewählt',
      one: '1 Album ausgewählt',
      zero: 'Keine Alben ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Alben für das Backup';

  @override
  String get chooseAlbumsHint =>
      'Fotos und Videos in den ausgewählten Alben werden auf deinen Server hochgeladen.';

  @override
  String get backupTotal => 'Auf dem Gerät';

  @override
  String get backupDone => 'Gesichert';

  @override
  String get backupRemaining => 'Verbleibend';

  @override
  String get backupNow => 'Jetzt sichern';

  @override
  String get backupIdle => 'Bereit';

  @override
  String get backupCancelled => 'Backup abgebrochen';

  @override
  String get backupFinished => 'Alles ist gesichert';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fehlern',
      one: '1 Fehler',
    );
    return 'Abgeschlossen mit $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Backup gestoppt: $reason';
  }

  @override
  String get backupAlreadyRunning => 'Es läuft bereits ein Backup.';

  @override
  String get backupPhaseScanning => 'Gerät wird durchsucht...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Dateien werden vorbereitet $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Abgleich mit dem Server...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Wird hochgeladen $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien fehlgeschlagen',
      one: '1 Datei fehlgeschlagen',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Backup-Einstellungen';

  @override
  String get backupWifiOnly => 'Nur über WLAN';

  @override
  String get backupChargingOnly => 'Nur beim Laden';

  @override
  String get backupIncludeVideos => 'Videos einbeziehen';

  @override
  String get backupBackground => 'Backup im Hintergrund';

  @override
  String get backupBackgroundHint =>
      'Läuft regelmäßig, auch wenn die App geschlossen ist. Den genauen Zeitpunkt bestimmt das System.';

  @override
  String get backupBatteryTitle => 'Android kann die Sicherung anhalten';

  @override
  String get backupBatteryText =>
      'Erlauben Sie PhotoRack, den Akku ohne Einschränkungen zu nutzen, damit die Sicherung bei ausgeschaltetem Bildschirm und im Hintergrund weiterläuft.';

  @override
  String get backupBatterySamsung =>
      'Samsung: Öffnen Sie außerdem Einstellungen → Akku → Hintergrundnutzungslimits und prüfen Sie, dass PhotoRack nicht unter Inaktive Apps oder Tief inaktive Apps steht.';

  @override
  String get backupBatteryAllow => 'Erlauben';

  @override
  String get backupBatterySettings => 'App-Einstellungen';

  @override
  String get deviceName => 'Gerätename';

  @override
  String get backupTarget => 'Ordner auf dem Server';

  @override
  String get backupFolderName => 'Name des Backup-Ordners';

  @override
  String get constraintsNotMet =>
      'Die Bedingungen für das Backup sind nicht erfüllt';

  @override
  String get notOnWifi => 'Du bist nicht mit einem WLAN verbunden.';

  @override
  String get notCharging => 'Das Gerät wird nicht geladen.';

  @override
  String get runAnyway => 'Trotzdem starten';

  @override
  String get backupNotifTitle => 'PhotoRack-Backup';

  @override
  String get backupNotifChannel => 'Backup-Fortschritt';

  @override
  String backupNotifUploading(int done, int total) {
    return '$done von $total hochgeladen';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien gesichert',
      one: '1 Datei gesichert',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count gesichert, $errors fehlgeschlagen';
  }

  @override
  String get backupNotifFailed =>
      'Backup gestoppt. Es wird später erneut versucht.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Backup gestoppt: $reason. Es wird später erneut versucht.';
  }

  @override
  String get favorites => 'Favoriten';

  @override
  String get favoritesEmpty => 'Noch keine Favoriten';

  @override
  String get favoritesEmptyHint =>
      'Tippe bei einem Foto oder Ordner auf das Herz, um es hier hinzuzufügen.';

  @override
  String get searchFieldHint => 'Dateiname, Ordner oder Kamera';

  @override
  String get searchHint => 'Suche nach Namen oder wähle einen Filter';

  @override
  String get searchNoResults => 'Nichts gefunden';

  @override
  String get typeImages => 'Fotos';

  @override
  String get typeVideos => 'Videos';

  @override
  String get typeAll => 'Alle';

  @override
  String get mediaTypeFilter => 'Typ';

  @override
  String get includeSubfolders => 'Unterordner einbeziehen';

  @override
  String get dateRange => 'Zeitraum';

  @override
  String get memories => 'Erinnerungen';

  @override
  String get memoriesEmpty => 'Heute keine Erinnerungen';

  @override
  String get memoriesEmptyHint =>
      'Fotos, die an diesem Tag in früheren Jahren aufgenommen wurden, erscheinen hier.';

  @override
  String get sharedWithMe => 'Mit mir geteilt';

  @override
  String get sharedByMe => 'Von mir geteilt';

  @override
  String get sharedEmpty => 'Noch nichts geteilt';

  @override
  String get sharedEmptyHint =>
      'Ordner, die andere mit dir teilen, erscheinen hier.';

  @override
  String get trash => 'Papierkorb';

  @override
  String get trashEmpty => 'Der Papierkorb ist leer';

  @override
  String get trashEmptyHint =>
      'Gelöschte Elemente bleiben hier, bis sie endgültig gelöscht werden.';

  @override
  String get restore => 'Wiederherstellen';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente wiederhergestellt',
      one: '1 Element wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Endgültig löschen';

  @override
  String get emptyTrash => 'Papierkorb leeren';

  @override
  String get emptyTrashConfirm => 'Alles im Papierkorb endgültig löschen?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente endgültig löschen?',
      one: '1 Element endgültig löschen?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'Das kann nicht rückgängig gemacht werden.';

  @override
  String get settings => 'Einstellungen';

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get settingsLibrary => 'Mediathek';

  @override
  String get settingsAppearance => 'Darstellung';

  @override
  String get settingsStorage => 'Speicher';

  @override
  String get changePassword => 'Passwort ändern';

  @override
  String get newPassword => 'Neues Passwort';

  @override
  String get repeatPassword => 'Neues Passwort wiederholen';

  @override
  String get passwordMin => 'Mindestens 10 Zeichen';

  @override
  String get passwordsDiffer => 'Die Passwörter stimmen nicht überein';

  @override
  String get passwordChanged =>
      'Passwort geändert. Andere Sitzungen wurden abgemeldet.';

  @override
  String get twoFaOn => 'Aktiviert';

  @override
  String get twoFaOff => 'Deaktiviert';

  @override
  String get twoFaEnable => 'Zwei-Faktor-Authentifizierung aktivieren';

  @override
  String get twoFaDisable => 'Zwei-Faktor-Authentifizierung deaktivieren';

  @override
  String get twoFaDisabled => 'Zwei-Faktor-Authentifizierung deaktiviert';

  @override
  String get regenerateRecovery => 'Neue Wiederherstellungscodes erzeugen';

  @override
  String get sessions => 'Aktive Sitzungen';

  @override
  String get thisDevice => 'Dieses Gerät';

  @override
  String get lastSeen => 'Zuletzt aktiv';

  @override
  String get revoke => 'Diese Sitzung abmelden';

  @override
  String get visibilityFilter => 'Sichtbare Dateitypen';

  @override
  String get visibilityHint =>
      'Ausgeblendete Dateien bleiben auf dem Server und werden nie gelöscht. Sie werden nur nicht aufgelistet.';

  @override
  String visibilityCustom(int count) {
    return '$count Endungen sichtbar';
  }

  @override
  String get presetAll => 'Alle';

  @override
  String get presetOnlyJpeg => 'Nur JPEG';

  @override
  String get presetNoRaw => 'Ohne RAW';

  @override
  String get catImages => 'Bilder';

  @override
  String get catRaw => 'RAW-Fotos';

  @override
  String get catVideos => 'Videos';

  @override
  String extCount(int visible, int total) {
    return '$visible von $total';
  }

  @override
  String get rawPairs => 'Fotos mit RAW-Datei';

  @override
  String get rawPairsHint =>
      'Wenn eine RAW-Datei und ein JPEG, HEIC, PNG oder anderes Bild im selben Ordner gleich heißen, zeige:';

  @override
  String get rawPairsJpeg =>
      'Das Bild (JPEG, HEIC, ...), die RAW-Datei zum Herunterladen';

  @override
  String get rawPairsRaw => 'Die RAW-Datei';

  @override
  String get rawPairsBoth => 'Beide Dateien';

  @override
  String get defaultView => 'Startbildschirm';

  @override
  String get language => 'Sprache';

  @override
  String get theme => 'Design';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get clearCache => 'Bildcache leeren';

  @override
  String get cacheCleared => 'Cache geleert';

  @override
  String get resetBackupState => 'Backup-Status zurücksetzen';

  @override
  String get resetBackupStateHint =>
      'Vergisst, welche Dateien gesichert wurden. Dateien, die schon auf dem Server sind, werden erneut erkannt; nichts wird doppelt hochgeladen.';

  @override
  String get errBadRequest => 'Ungültige Anfrage.';

  @override
  String get errUnauthorized =>
      'Deine Sitzung ist abgelaufen oder die Anmeldedaten sind falsch.';

  @override
  String get errMfaRequired => 'Ein Zwei-Faktor-Code ist erforderlich.';

  @override
  String get errMfaEnrollment =>
      'Richte zuerst die Zwei-Faktor-Authentifizierung ein.';

  @override
  String get errConflict =>
      'Konflikt: Ein Element mit gleichem Namen oder Zustand existiert bereits.';

  @override
  String get errTooLarge => 'Die Datei ist zu groß.';

  @override
  String get errInternal => 'Serverfehler. Versuche es später erneut.';

  @override
  String get errFacesDisabled =>
      'Die Gesichtserkennung ist auf dem Server nicht aktiviert.';

  @override
  String get rightsTitle => 'Berechtigungen';

  @override
  String get rightRead => 'Ansehen und herunterladen';

  @override
  String get rightCreate => 'Dateien hinzufügen';

  @override
  String get rightEdit => 'Bearbeiten';

  @override
  String get rightMove => 'Verschieben und umbenennen';

  @override
  String get rightDelete => 'Löschen';

  @override
  String get rightShare => 'Per Link teilen';

  @override
  String get presetViewer => 'Betrachter';

  @override
  String get presetContributor => 'Mitwirkender';

  @override
  String get presetEditor => 'Bearbeiter';

  @override
  String get presetManager => 'Verwalter';

  @override
  String get presetCustom => 'Benutzerdefiniert';

  @override
  String get traverseOnlyTitle => 'Kein Zugriff auf diesen Ordner';

  @override
  String get traverseOnlyHint =>
      'Du kannst nur in die Unterordner weitergehen, auf die du Zugriff hast.';

  @override
  String get noRightsHere => 'Das darfst du hier nicht.';

  @override
  String get shareFolderTitle => 'Ordner teilen';

  @override
  String get shareWithUserTab => 'Benutzer';

  @override
  String get shareWithGroupTab => 'Gruppe';

  @override
  String get searchGroups => 'Gruppen suchen';

  @override
  String get noGroups => 'Keine Gruppen gefunden';

  @override
  String viaGroup(String name) {
    return 'über Gruppe $name';
  }

  @override
  String get shareRightsUpdated => 'Berechtigungen aktualisiert';

  @override
  String groupLabel(String name) {
    return 'Gruppe: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'von $owner';
  }

  @override
  String get albums => 'Alben';

  @override
  String get albumsMine => 'Meine';

  @override
  String get albumsShared => 'Mit mir geteilt';

  @override
  String get albumsEmpty => 'Noch keine Alben';

  @override
  String get albumsEmptyHint =>
      'Erstelle ein Album und füge Fotos aus beliebigen Ordnern hinzu.';

  @override
  String get newAlbum => 'Neues Album';

  @override
  String get albumName => 'Albumname';

  @override
  String get albumCreated => 'Album erstellt';

  @override
  String get albumEmpty => 'Dieses Album ist leer';

  @override
  String get albumEmptyHint =>
      'Füge Fotos aus der Zeitleiste oder aus Ordnern hinzu.';

  @override
  String get addToAlbum => 'Zum Album hinzufügen';

  @override
  String get chooseAlbum => 'Album wählen';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente zum Album hinzugefügt',
      one: '1 Element zum Album hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Aus Album entfernen';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente aus dem Album entfernt',
      one: '1 Element aus dem Album entfernt',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Aus dem Album entfernen? Die Dateien bleiben unberührt.';

  @override
  String get renameAlbum => 'Album umbenennen';

  @override
  String get deleteAlbum => 'Album löschen';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Album „$name“ löschen? Die Dateien bleiben unberührt.';
  }

  @override
  String get shareAlbum => 'Album teilen';

  @override
  String get albumPublicLink => 'Öffentlicher Albumlink';

  @override
  String albumOwnerLabel(String name) {
    return 'Besitzer: $name';
  }

  @override
  String get albumPermView => 'Nur ansehen';

  @override
  String get albumPermWrite => 'Darf hinzufügen und entfernen';

  @override
  String get inAlbums => 'In Alben';

  @override
  String get albumDownload => 'Album als ZIP herunterladen';

  @override
  String get setAsCover => 'Als Cover festlegen';

  @override
  String get coverSet => 'Cover aktualisiert';

  @override
  String get people => 'Personen';

  @override
  String get peopleEmpty => 'Noch keine Personen erkannt';

  @override
  String get peopleEmptyHint =>
      'Gesichter werden automatisch gruppiert, sobald die Fotos verarbeitet sind.';

  @override
  String get personUnnamed => 'Ohne Namen';

  @override
  String get personSimilarTitle => 'Vielleicht dieselbe Person';

  @override
  String get personSimilarMerge => 'Zusammenführen';

  @override
  String get personSimilarNot => 'Ist es nicht';

  @override
  String get peopleShowUnnamed => 'Unbenannte anzeigen';

  @override
  String get peopleNoNamed => 'Noch keine benannten Personen';

  @override
  String get peopleNoNamedHint =>
      'Gib Personen Namen, um sie hier zu sehen. Die anderen wurden auch gefunden: zeige sie mit Unbenannte anzeigen.';

  @override
  String get personSortNewest => 'Neueste zuerst';

  @override
  String get personSortOldest => 'Älteste zuerst';

  @override
  String get personSortAlbum => 'Nach Album';

  @override
  String get personSortFolder => 'Nach Ordner';

  @override
  String get personNoAlbum => 'In keinem Album';

  @override
  String get personNoFolder => 'Nur über geteilte Alben';

  @override
  String get personGroupOrder => 'Reihenfolge der Gruppen';

  @override
  String get personGroupName => 'Nach Name';

  @override
  String get personGroupCount => 'Meiste Fotos zuerst';

  @override
  String get renamePerson => 'Namen festlegen';

  @override
  String get personName => 'Name';

  @override
  String get mergePerson => 'Zusammenführen mit...';

  @override
  String get mergeChoose => 'Person zum Zusammenführen wählen';

  @override
  String get peopleActionsHint =>
      'Tippe auf eine Person, um ihre Fotos zu sehen. Gedrückt halten zum Benennen, Zusammenführen oder Ausblenden.';

  @override
  String get mergeDone => 'Personen zusammengeführt';

  @override
  String mergeConfirm(String source, String target) {
    return '„$source“ mit „$target“ zusammenführen?';
  }

  @override
  String get hidePerson => 'Diese Person ausblenden';

  @override
  String get unhidePerson => 'Diese Person anzeigen';

  @override
  String get showHiddenPeople => 'Ausgeblendete anzeigen';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Gesichter',
      one: '1 Gesicht',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Gesichter auf diesem Foto';

  @override
  String get assignFace => 'Person ändern';

  @override
  String get assignFaceNew => 'Neue Person...';

  @override
  String get unassignFace => 'Von Person entfernen';

  @override
  String get faceUpdated => 'Gesicht aktualisiert';

  @override
  String get noFaces => 'Keine Gesichter erkannt';

  @override
  String get choosePerson => 'Person wählen';

  @override
  String get places => 'Orte';

  @override
  String get map => 'Karte';

  @override
  String get mapEmpty => 'Keine Fotos mit GPS-Koordinaten';

  @override
  String get placesEmpty => 'Noch keine Orte';

  @override
  String get placesEmptyHint =>
      'Orte werden aus den GPS-Koordinaten deiner Fotos ermittelt.';

  @override
  String get geonamesAttribution => 'Ortsnamen: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© OpenStreetMap-Mitwirkende';

  @override
  String get openPlaces => 'Nach Ort durchsuchen';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: '1 Foto',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Städte',
      one: '1 Stadt',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Ort';

  @override
  String get previous => 'Zurück';

  @override
  String get next => 'Weiter';

  @override
  String get zoomIn => 'Vergrößern';

  @override
  String get zoomOut => 'Verkleinern';

  @override
  String get zoomFit => 'An Bildschirm anpassen';

  @override
  String get slideshowPlay => 'Diashow starten';

  @override
  String get slideshowPause => 'Diashow pausieren';

  @override
  String get slideshowInterval => 'Diashow-Intervall';

  @override
  String secondsN(int n) {
    return '$n s';
  }

  @override
  String get filmstrip => 'Filmstreifen';

  @override
  String get rotated => 'Foto gedreht';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Schließen';

  @override
  String get copiedTo => 'Kopiert';

  @override
  String get downloadOriginal => 'Original herunterladen';

  @override
  String get renamedOk => 'Umbenannt';

  @override
  String get dateChanged => 'Datum geändert';

  @override
  String get viewerHelp =>
      'Pfeiltasten: blättern. Leertaste: Diashow oder Pause. Esc: schließen.';

  @override
  String get zoomYears => 'Jahre';

  @override
  String get zoomMonths => 'Monate';

  @override
  String get zoomDays => 'Tage';

  @override
  String get timelineZoom => 'Zoom der Zeitleiste';

  @override
  String get updateAvailable => 'Eine neue Version ist verfügbar';

  @override
  String updateBody(String version, String current) {
    return 'Version $version ist bereit zur Installation (installiert: $current).';
  }

  @override
  String get updateDownload => 'Herunterladen und installieren';

  @override
  String get updateLater => 'Später';

  @override
  String get checkUpdates => 'Nach Updates suchen';

  @override
  String get upToDate => 'Du hast die neueste Version';

  @override
  String get updateDownloading => 'Update wird heruntergeladen...';

  @override
  String get updateVerifyFailed =>
      'Prüfsumme stimmt nicht. Das Update wurde abgelehnt.';

  @override
  String updateInstallFailed(String reason) {
    return 'Das Installationsprogramm konnte nicht gestartet werden: $reason';
  }

  @override
  String get updateIosLink => 'iOS-Link öffnen';

  @override
  String get updateUnavailable => 'Der Server hat keine App veröffentlicht.';

  @override
  String get appVersionLabel => 'App-Version';

  @override
  String get updatePermission =>
      'Erlaube Installationen aus dieser Quelle und versuche es erneut.';

  @override
  String moreCount(int count) {
    return '$count weitere';
  }

  @override
  String get selectionNoRights =>
      'Einige Elemente erlauben diese Aktion nicht.';

  @override
  String get reorderKeyboardHint => 'Verwende die Pfeiltasten zum Navigieren.';

  @override
  String get scopeLibrary => 'Gesamte Mediathek';

  @override
  String get allUsers => 'Alle Benutzer';

  @override
  String get allUsersHint => 'Persönliche Bereiche aller Benutzer';

  @override
  String get privateSpaceBanner =>
      'Du siehst den persönlichen Bereich eines anderen Benutzers. Dieser Zugriff wird im Protokoll festgehalten.';

  @override
  String get settingsPrivacy => 'Datenschutz';

  @override
  String get fullAccessInactiveTitle => 'Vollzugriff ist inaktiv';

  @override
  String get fullAccessInactiveHint =>
      'Dein Konto hat Vollzugriff, er funktioniert aber nur, solange die Zwei-Faktor-Authentifizierung (2FA) aktiviert ist. Schalte 2FA ein, um ihn zu aktivieren.';

  @override
  String get fullAccessYouHave => 'Du hast Vollzugriff';

  @override
  String get fullAccessYouHaveHint =>
      'Du kannst die persönlichen Bereiche aller Benutzer sehen und ändern. Das Betreten wird im Protokoll festgehalten.';

  @override
  String get privacyWhoCanSee => 'Wer alle persönlichen Bereiche sehen kann';

  @override
  String get privacyWhoCanSeeHint =>
      'Diese Konten haben Vollzugriff auf die Mediathek, einschließlich der persönlichen Bereiche aller Benutzer.';

  @override
  String get privacyNobody => 'Keine solchen Konten';

  @override
  String get privacyActive => 'aktiv';

  @override
  String get privacyDormant => 'inaktiv (keine 2FA)';

  @override
  String get backupVaultBlocked =>
      'Backup pausiert: Der Backup-Ordner liegt in einem gesperrten Ordner (Tresor). Wähle einen anderen Backup-Ordner.';

  @override
  String get biometricDisabled =>
      'Entsperren per Fingerabdruck/Gesicht ausgeschaltet';

  @override
  String get biometricEnableBody =>
      'Entsperre diesen Ordner auf diesem Gerät per Fingerabdruck oder Gesicht, statt das Passwort einzugeben. Der Schlüssel liegt in der Sicherheitshardware dieses Geräts und wird nur nach biometrischer Authentifizierung freigegeben.';

  @override
  String get biometricEnableFailed =>
      'Biometrisches Entsperren konnte nicht aktiviert werden';

  @override
  String get biometricEnableTitle =>
      'Entsperren per Fingerabdruck/Gesicht auf diesem Gerät aktivieren?';

  @override
  String get biometricEnabled =>
      'Entsperren per Fingerabdruck/Gesicht aktiviert';

  @override
  String get biometricEnabledOnDevice => 'Auf diesem Gerät aktiviert';

  @override
  String get biometricFailed =>
      'Biometrisches Entsperren fehlgeschlagen. Verwende das Passwort.';

  @override
  String get biometricInvalidated =>
      'Deine biometrischen Daten haben sich geändert, daher wurde der gespeicherte Schlüssel ungültig. Entsperre mit dem Passwort; danach kannst du das biometrische Entsperren wieder aktivieren.';

  @override
  String get biometricLockedOut =>
      'Zu viele Fehlversuche. Verwende das Passwort.';

  @override
  String get biometricOffHint =>
      'Auf diesem Gerät per Fingerabdruck oder Gesicht entsperren';

  @override
  String biometricPromptTitle(String name) {
    return '$name entsperren';
  }

  @override
  String get biometricRevoked =>
      'Dieses Gerät wurde auf dem Server aus dem Ordner entfernt. Entsperre mit dem Passwort.';

  @override
  String get biometricUnlock => 'Entsperren per Fingerabdruck / Gesicht';

  @override
  String get compactLayout => 'Kompaktes Layout';

  @override
  String get compactLayoutHint =>
      'Kleinere Abstände und dichtere Listen und App-Leisten';

  @override
  String confirmDeleteSelection(String summary) {
    return '$summary in den Papierkorb verschieben?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Tagen',
      one: 'vor 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Stunden',
      one: 'vor 1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Minuten',
      one: 'vor 1 Minute',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Gerade eben';

  @override
  String get deletePermanently => 'Endgültig löschen';

  @override
  String get dontAskAgain => 'Nicht mehr fragen';

  @override
  String get enable => 'Aktivieren';

  @override
  String get notNow => 'Nicht jetzt';

  @override
  String get encryptNow => 'Jetzt verschlüsseln';

  @override
  String get errUseVaultApi =>
      'Dieser Ordner ist ein gesperrter Ordner; öffne ihn aus der Ordnerliste.';

  @override
  String get errVaultBadSecret =>
      'Falsches Passwort oder falscher Wiederherstellungsschlüssel.';

  @override
  String get errVaultBusy =>
      'Der Ordner wird gerade ver- oder entschlüsselt. Versuche es erneut, wenn das fertig ist.';

  @override
  String get errVaultLocked => 'Der Ordner ist gesperrt. Entsperre ihn zuerst.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders und $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ordner',
      one: '1 Ordner',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente',
      one: '1 Element',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Importieren ($count)';
  }

  @override
  String get lastUsed => 'Zuletzt verwendet';

  @override
  String get leavesVaultTitle => 'Das verlässt den gesperrten Ordner';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entschlüsselte Fotos werden',
      one: 'Das entschlüsselte Foto wird',
    );
    return '$_temp0 außerhalb des gesperrten Ordners gespeichert und sind dann nicht mehr geschützt.';
  }

  @override
  String get lockBgImmediately => 'Sofort';

  @override
  String get lockBgOneMinute => 'Nach 1 Minute';

  @override
  String get lockBgServer => 'Zeitlimit des Servers verwenden';

  @override
  String get lockOnBackground =>
      'Sperren, wenn die App in den Hintergrund geht';

  @override
  String get lockThisFolder => 'Diesen Ordner sperren';

  @override
  String lockFolderTitle(String name) {
    return '„$name“ sperren';
  }

  @override
  String get lockFolderIntro =>
      'Der Ordner wird zum Tresor: Sein Inhalt wird auf dem Server verschlüsselt und nur du kannst ihn öffnen.';

  @override
  String get lockConseq1 =>
      'Fotos darin verschwinden aus Zeitleiste, Suche, Karte, Orten, Personen, Erinnerungen und Favoriten.';

  @override
  String get lockConseq2 =>
      'Er kann nicht geteilt, verlinkt oder zu Alben hinzugefügt werden. Bestehende Freigaben und Links müssen zuerst entfernt werden.';

  @override
  String get lockConseq3 =>
      'Administratoren und Benutzer mit Vollzugriff können ihn nicht öffnen.';

  @override
  String get lockConseq4 =>
      'Wenn du Passwort und Wiederherstellungsschlüssel verlierst, kann der Inhalt nicht wiederhergestellt werden.';

  @override
  String get lockConseq5 =>
      'Vorhandene Inhalte werden im Hintergrund verschlüsselt; bis dahin ist der Ordner schreibgeschützt.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Die Passwörter stimmen nicht überein';

  @override
  String get recoveryKey => 'Wiederherstellungsschlüssel';

  @override
  String get recoveryKeyExplain =>
      'Dieser Wiederherstellungsschlüssel entsperrt den Ordner, falls du das Passwort vergisst. Er wird nur einmal angezeigt. Bewahre ihn sicher auf, außerhalb dieses Handys.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'PhotoRack-Wiederherstellungsschlüssel für „$name“';
  }

  @override
  String get recoveryKeySavedConfirm =>
      'Ich habe den Wiederherstellungsschlüssel gespeichert';

  @override
  String get recoveryKeyTitle => 'Wiederherstellungsschlüssel';

  @override
  String get required => 'Erforderlich';

  @override
  String get revokeAccess => 'Widerrufen';

  @override
  String get revokeOthersAction => 'Alle anderen Sitzungen abmelden';

  @override
  String get revokeOthersBody =>
      'Alle anderen Geräte und Browser, die bei deinem Konto angemeldet sind, müssen sich erneut anmelden.';

  @override
  String get revokeOthersTitle => 'Alle anderen Sitzungen abmelden?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sitzungen abgemeldet',
      one: '1 Sitzung abgemeldet',
      zero: 'Keine anderen Sitzungen waren aktiv',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Im Hintergrund ausführen';

  @override
  String get saveFile => 'Datei speichern';

  @override
  String get sessionApiClient => 'API-Client';

  @override
  String get sessionApp => 'PhotoRack-App';

  @override
  String sessionAppOn(String device) {
    return 'PhotoRack-App auf $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser auf $os';
  }

  @override
  String get sessionWeb => 'Webbrowser';

  @override
  String get strengthEmpty => 'Gib ein Passwort ein';

  @override
  String get strengthWeak => 'Schwach';

  @override
  String get strengthFair => 'Mittel';

  @override
  String get strengthGood => 'Gut';

  @override
  String get strengthStrong => 'Stark';

  @override
  String get unlock => 'Entsperren';

  @override
  String unlockTitle(String name) {
    return '„$name“ entsperren';
  }

  @override
  String get unlockWithBiometrics => 'Fingerabdruck / Gesicht verwenden';

  @override
  String get usePassword => 'Passwort verwenden';

  @override
  String get useRecoveryKey => 'Wiederherstellungsschlüssel verwenden';

  @override
  String get vaultAutoLock => 'Automatisch sperren';

  @override
  String get vaultAutoLockHint => 'Sperrt nach so langer Inaktivität';

  @override
  String vaultAutoLockIn(String time) {
    return 'Automatische Sperre in $time';
  }

  @override
  String get vaultChangePassword => 'Passwort ändern';

  @override
  String get vaultCreating => 'Ordner wird gesperrt...';

  @override
  String get vaultCurrentPassword => 'Aktuelles Passwort';

  @override
  String get vaultDecryptAction => 'Entschlüsseln';

  @override
  String get vaultDecryptBody =>
      'Alle Inhalte werden entschlüsselt und der Ordner wird wieder ein normaler Ordner. Er ist dann wieder für die Personen sichtbar, mit denen er geteilt ist, und wird wieder indiziert.';

  @override
  String get vaultDecryptHint => 'Wieder in einen normalen Ordner umwandeln';

  @override
  String get vaultDecryptTitle =>
      'Ordner entschlüsseln und dauerhaft entsperren';

  @override
  String get vaultDecrypted => 'Der Ordner ist wieder ein normaler Ordner';

  @override
  String get vaultDecrypting => 'Wird entschlüsselt...';

  @override
  String get vaultDeleteConfirmBody =>
      'Aus einem gesperrten Ordner gelöschte Elemente kommen NICHT in den Papierkorb. Das kann nicht rückgängig gemacht werden.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return '$summary endgültig löschen?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '„$name“ und ALLE Inhalte werden vernichtet. Es gibt keinen Papierkorb und keinen Weg zurück.';
  }

  @override
  String get vaultDeleteFinalTitle => 'Gesperrten Ordner für immer löschen?';

  @override
  String get vaultDeleteHint => 'Vernichtet den Ordner und alles darin';

  @override
  String get vaultDeleteNameMismatch => 'Der Name stimmt nicht überein';

  @override
  String get vaultDeleteTitle => 'Endgültig löschen';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Gib zum Bestätigen „$name“ ein';
  }

  @override
  String vaultDeleted(String summary) {
    return '$summary endgültig gelöscht';
  }

  @override
  String get vaultDeletedForever => 'Der gesperrte Ordner wurde gelöscht';

  @override
  String get vaultDevices => 'Geräte mit biometrischem Entsperren';

  @override
  String get vaultEmpty => 'Dieser gesperrte Ordner ist leer';

  @override
  String get vaultEmptyHint =>
      'Lade Fotos hoch oder importiere sie aus deiner Mediathek.';

  @override
  String get vaultEncrypting => 'Wird verschlüsselt...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary wird nach $dest entschlüsselt und ist dann nicht mehr geschützt.';
  }

  @override
  String get vaultExportCopy => 'Herauskopieren';

  @override
  String get vaultExportHere => 'Hierher exportieren';

  @override
  String get vaultExportMove => 'Herausverschieben';

  @override
  String get vaultExportOut => 'In die Mediathek exportieren...';

  @override
  String get vaultExportTo => 'In Ordner exportieren';

  @override
  String get vaultExportToDevice => 'In der Galerie des Geräts speichern';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente exportiert',
      one: '1 Element exportiert',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Wird exportiert...';

  @override
  String get vaultImportCopy => 'Kopieren (Original behalten)';

  @override
  String get vaultImportCopyHint =>
      'Das unverschlüsselte Original bleibt in der Mediathek';

  @override
  String get vaultImportFromLibrary => 'Aus Mediathek importieren';

  @override
  String get vaultImportMove => 'Verschieben (empfohlen)';

  @override
  String get vaultImportMoveHint =>
      'Das Original wird aus der Mediathek entfernt';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente importieren',
      one: '1 Element importieren',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente importiert',
      one: '1 Element importiert',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Wird importiert...';

  @override
  String get vaultJobFailed => 'Der Vorgang ist fehlgeschlagen';

  @override
  String get vaultLockFolderAction => 'Ordner sperren';

  @override
  String get vaultLockNow => 'Jetzt sperren';

  @override
  String get vaultLocked => 'Gesperrt';

  @override
  String get vaultUnlocked => 'Entsperrt';

  @override
  String get vaultNewPassword => 'Neues Passwort';

  @override
  String get vaultNoDevices => 'Keine Geräte registriert';

  @override
  String get vaultOwnerOnly =>
      'Nur der Besitzer kann diesen gesperrten Ordner öffnen';

  @override
  String get vaultPassword => 'Passwort';

  @override
  String get vaultPasswordChanged => 'Passwort geändert';

  @override
  String get vaultPasswordConfirm => 'Passwort bestätigen';

  @override
  String vaultPasswordHint(int min) {
    return 'Wähle ein starkes Passwort mit mindestens $min Zeichen. Du brauchst es, um den Ordner zu öffnen.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In diesem Ordner wurden $count unverschlüsselte Dateien gefunden',
      one: 'In diesem Ordner wurde 1 unverschlüsselte Datei gefunden',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'Der Ordner ist schreibgeschützt, bis das abgeschlossen ist.';

  @override
  String get vaultRevokeDeviceBody =>
      'Dieses Gerät kann den Ordner dann nicht mehr per Biometrie entsperren.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return '„$name“ widerrufen?';
  }

  @override
  String get vaultRootName => 'Gesperrter Ordner';

  @override
  String get vaultRotateKey => 'Wiederherstellungsschlüssel erneuern';

  @override
  String get vaultRotateKeyAction => 'Neuen Schlüssel erstellen';

  @override
  String get vaultRotateKeyHint =>
      'Der alte Wiederherstellungsschlüssel funktioniert dann nicht mehr';

  @override
  String get vaultSetPassword => 'Passwort festlegen';

  @override
  String get vaultSettings => 'Einstellungen des gesperrten Ordners';

  @override
  String get errInsufficientStorage =>
      'Auf dem Server ist kein Speicherplatz mehr frei. Schaffe Platz auf dem Server und versuche es erneut.';

  @override
  String get errVaultCorrupt =>
      'Dieser Ordner ist beschädigt und kann nicht gelesen werden. Wende dich an den Administrator.';

  @override
  String get vaultPasswordNeededTitle =>
      'Gib das Passwort des Ordners ein, um fortzufahren';

  @override
  String get mapTruncated => 'Nur die neuesten 50.000 Orte werden angezeigt';

  @override
  String get addToFavorites => 'Zu Favoriten hinzufügen';

  @override
  String get removeFromFavorites => 'Aus Favoriten entfernen';

  @override
  String get favoritesFolders => 'Ordner';

  @override
  String get favoritesCardHint =>
      'Fotos, Videos und Ordner, die du markiert hast';

  @override
  String get linkedFolders => 'Verknüpfte Ordner';

  @override
  String get folderMissing => 'Fehlt';

  @override
  String get folderMissingHint => 'Dieser Ordner existiert nicht mehr.';

  @override
  String get removeLink => 'Verknüpfung entfernen';

  @override
  String get removeLinkConfirm =>
      'Der Ordner bleibt, wo er ist; nur seine Verknüpfung mit diesem Album wird entfernt. Einzeln hinzugefügte Fotos bleiben im Album.';

  @override
  String get linkRemoved => 'Verknüpfung entfernt';

  @override
  String get albumFolderModeTitle => 'Wie die Ordner hinzugefügt werden';

  @override
  String get albumFolderLink =>
      'Ordner verknüpfen (neue Fotos erscheinen automatisch)';

  @override
  String get albumFolderSnapshot => 'Nur aktuelle Fotos';

  @override
  String get albumIncludeSubfolders => 'Unterordner einbeziehen';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ordner mit dem Album verknüpft',
      one: '1 Ordner mit dem Album verknüpft',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Zu Favoriten hinzugefügt';

  @override
  String get favoritesRemovedFolders => 'Aus Favoriten entfernt';

  @override
  String get favoritesFoldersEmptyHint =>
      'Tippe bei einem Foto oder Ordner auf das Herz, um es hier hinzuzufügen.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'Auf diesem Server läuft PhotoRack $version, älter als die Version $min, die diese App braucht. Manche Funktionen gehen eventuell nicht. Bitte den Administrator, den Server zu aktualisieren.';
  }

  @override
  String get serverApiNewerWarning =>
      'Dieser Server nutzt eine neuere API, als diese App versteht. Bitte aktualisiere die App.';

  @override
  String get storageUnavailableWarning =>
      'Der Server kann gerade nicht auf die Fotomediathek zugreifen. Das Durchsuchen kann fehlschlagen und nichts kann geändert werden, bis ein Administrator das behebt.';

  @override
  String get serverBuildLabel => 'Server-Build';

  @override
  String get folderCoverMenu => 'Als Ordnercover verwenden';

  @override
  String get folderCoverTitle => 'Als Ordnercover verwenden';

  @override
  String get folderCoverHint =>
      'Wähle den Ordner, für den dieses Foto stehen soll. Jeder Ordner auf seinem Zweig kann es verwenden, bis hinauf zur obersten Ebene des Bereichs.';

  @override
  String get folderCoverCurrent => 'aktuell';

  @override
  String get folderCoverNone =>
      'Du kannst bei keinem Ordner auf diesem Zweig das Cover ändern.';

  @override
  String folderCoverSet(String name) {
    return 'Dieses Foto ist jetzt das Cover von „$name“';
  }

  @override
  String get folderCoverReset => 'Automatisches Cover verwenden';

  @override
  String folderCoverResetDone(String name) {
    return '„$name“ verwendet wieder das automatische Cover';
  }

  @override
  String get findAlbum => 'Album suchen';

  @override
  String get backupCameraHint =>
      'Mit der Kamera aufgenommene Fotos und Videos (empfohlen)';

  @override
  String get backupAllPhotosHint =>
      'Alles auf dem Handy: auch Screenshots, Bilder aus Viber, WhatsApp und anderen Apps sowie Downloads';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Hochgeladen: $uploaded · Schon auf dem Server: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return '$count Dateien hochladen?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '$send Fotos und Videos von diesem Handy sind nicht auf dem Server und werden hochgeladen. Weitere $placed sind schon auf dem Server; sie werden nur in den Sicherungsordner gelegt, ohne Upload.\n\nWenn Sie diese Fotos schon auf anderem Weg auf den Server kopiert haben, brechen Sie ab und prüfen Sie, ob die Kopie in der Bibliothek ist.';
  }

  @override
  String get backupLargeGo => 'Hochladen';

  @override
  String get backupTargetPick => 'Sicherungsordner';

  @override
  String get backupTargetHere => 'Hierhin sichern';

  @override
  String get backupTargetPersonalOnly =>
      'Wählen Sie einen Ordner in Ihrem persönlichen Bereich';

  @override
  String get backupLayout => 'Unterordner';

  @override
  String get backupLayoutYearMonth => 'Jahr und Monat (2024/05)';

  @override
  String get backupLayoutYear => 'Jahr (2024)';

  @override
  String get backupLayoutNone => 'Keine, alles in einem Ordner';

  @override
  String get backupLayoutHint =>
      'Gilt für neue Uploads; schon gesicherte Dateien bleiben, wo sie sind.';

  @override
  String get viewerShowTools => 'Werkzeuge zeigen';

  @override
  String get viewerOpenRaw => 'RAW-Datei öffnen';

  @override
  String get viewerBackFromRaw => 'Zurück zum Foto';

  @override
  String get viewerHideTools => 'Werkzeuge ausblenden';

  @override
  String get accountsTitle => 'Server und Konten';

  @override
  String get accountAdd => 'Server oder Konto hinzufügen';

  @override
  String get accountSignedOut => 'Abgemeldet: tippen zum Anmelden';

  @override
  String get accountBackupHere => 'Die Handy-Sicherung geht hierhin';

  @override
  String get accountRemove => 'Von diesem Handy entfernen';

  @override
  String accountRemoveConfirm(String name, String url) {
    return '$name ($url) von diesem Handy entfernen? Du wirst abgemeldet und die Aufzeichnung, was dieses Handy dort gesichert hat, wird vergessen. Auf dem Server wird nichts gelöscht.';
  }

  @override
  String get accountSignInThere => 'Dort anmelden';

  @override
  String get changeAddress => 'Adresse ändern';

  @override
  String get changeAddressHint =>
      'Die neue Adresse dieses Servers, zum Beispiel nach einem Domainwechsel. Anmeldung, Sicherung und Einstellungen bleiben erhalten.';

  @override
  String get addressChanged => 'Adresse geändert';

  @override
  String get addressUnreachable =>
      'Unter dieser Adresse antwortet kein PhotoRack-Server.';

  @override
  String get addressOtherServer =>
      'Diese Adresse führt zu einem anderen PhotoRack-Server. Du kannst ihn als weiteres Konto hinzufügen.';

  @override
  String get addressCannotVerify =>
      'Es lässt sich nicht prüfen, ob es derselbe Server ist (dafür ist PhotoRack 1.6.0 oder neuer nötig und die alte Adresse muss noch antworten). Du kannst dich stattdessen unter der neuen Adresse anmelden.';

  @override
  String get backupServer => 'Sicherung zu';

  @override
  String get backupServerPick => 'Welcher Server erhält die Handy-Sicherung?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Wird in $name eingestellt: wechsle zu diesem Konto, um es zu ändern';
  }

  @override
  String get personUsePhoto => 'Als Personenfoto verwenden';

  @override
  String get personPhotoSet => 'Foto festgelegt';

  @override
  String get peopleMergeChoose =>
      'Wähle die Person, die bleiben soll. Die anderen werden mit ihr zusammengeführt.';

  @override
  String get peopleMergeInto => 'Mit anderer Person zusammenführen';

  @override
  String get peopleMergeSelected => 'Auswahl zusammenführen';

  @override
  String get peopleSelect => 'Auswählen';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by nennt diese Person $name';
  }

  @override
  String get personNameUse => 'Namen übernehmen';

  @override
  String get inboxTitle => 'Benachrichtigungen';

  @override
  String get inboxEmpty => 'Keine Benachrichtigungen.';

  @override
  String get inboxMarkAll => 'Alle als gelesen markieren';

  @override
  String get inboxClear => 'Leeren';

  @override
  String inboxShare(String by, String name) {
    return '$by hat den Ordner $name mit Ihnen geteilt';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by hat das Album $name mit Ihnen geteilt';
  }

  @override
  String get inboxNewPeople => 'In Ihren Fotos wurden neue Personen gefunden';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by hat Fotos zu $name hinzugefügt';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Ihr Link $name wurde geöffnet';
  }

  @override
  String get twoStepChoose => 'Wie möchten Sie die Codes erhalten?';

  @override
  String get twoStepApp => 'Authenticator-App';

  @override
  String get twoStepAppHint =>
      'Ein Code aus einer App wie Aegis oder Google Authenticator. Am sichersten; nötig für den Vollzugriff.';

  @override
  String get twoStepEmail => 'E-Mail';

  @override
  String get twoStepEmailHint =>
      'Bei jeder Anmeldung wird Ihnen ein Code per E-Mail geschickt.';

  @override
  String get twoStepEmailIntro =>
      'Bei jeder Anmeldung wird ein 6-stelliger Code an diese Adresse geschickt.';

  @override
  String get twoStepAddress => 'E-Mail-Adresse';

  @override
  String get twoStepSendCode => 'Code senden';

  @override
  String twoStepSent(String addr) {
    return 'Wir haben einen Code an $addr geschickt.';
  }

  @override
  String get twoStepSendAgain => 'Erneut senden';

  @override
  String twoStepLoginHint(String addr) {
    return 'Wir haben einen 6-stelligen Code an $addr geschickt. Geben Sie ihn hier ein, oder einen Wiederherstellungscode.';
  }

  @override
  String get twoStepMailWait =>
      'Gerade wurde ein Code gesendet: Prüfen Sie Ihre E-Mails (auch den Spam-Ordner).';

  @override
  String get twoStepMailFailed =>
      'Der Code konnte nicht per E-Mail gesendet werden. Versuchen Sie es gleich noch einmal oder verwenden Sie einen Wiederherstellungscode.';

  @override
  String twoStepOnEmail(String addr) {
    return 'Die Zwei-Schritt-Bestätigung ist aktiv: Die Codes gehen an $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'Der Vollzugriff braucht die Authenticator-App: Codes per E-Mail reichen nicht. Schalten Sie die Zwei-Schritt-Bestätigung aus und richten Sie sie mit der App neu ein.';

  @override
  String get vaultLockOnLeave => 'Beim Verlassen (fragt jedes Mal)';

  @override
  String get vaultLocksOnLeave => 'Sperrt beim Verlassen';

  @override
  String get vaultPinTitle => 'PIN oder Muster';

  @override
  String get vaultPinOffHint =>
      'Diesen gesperrten Ordner auf diesem Gerät mit eigener PIN oder eigenem Muster öffnen';

  @override
  String get vaultPinOnPin => 'An: PIN auf diesem Gerät';

  @override
  String get vaultPinOnPattern => 'An: Muster auf diesem Gerät';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'Muster';

  @override
  String get vaultPinEnter => 'PIN eingeben (mindestens 4 Ziffern)';

  @override
  String get vaultPinRepeat => 'PIN erneut eingeben';

  @override
  String get vaultPatternDraw => 'Muster zeichnen (mindestens 4 Punkte)';

  @override
  String get vaultPatternRepeat => 'Muster erneut zeichnen';

  @override
  String get vaultPinMismatch =>
      'Stimmt nicht überein. Bitte erneut versuchen.';

  @override
  String get vaultPatternTooShort => 'Verbinde mindestens 4 Punkte.';

  @override
  String get vaultPinSetupHint =>
      'Nur für diesen gesperrten Ordner auf diesem Gerät. Nach 5 Fehlversuchen wird sie entfernt und das Passwort ist nötig.';

  @override
  String get vaultPinEnabled => 'Entsperren mit PIN ist an';

  @override
  String get vaultPinDisabled => 'Entsperren mit PIN ist aus';

  @override
  String vaultPinWrong(int n) {
    return 'Falsch. Verbleibende Versuche: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Zu viele Fehlversuche: Mit dem Passwort entsperren und die PIN neu festlegen.';

  @override
  String get vaultUsePin => 'PIN verwenden';

  @override
  String get vaultUsePattern => 'Muster verwenden';

  @override
  String get vaultPinUnlockHint => 'PIN eingeben';

  @override
  String get vaultPatternUnlockHint => 'Muster zeichnen';

  @override
  String get castToTv => 'Auf den Fernseher streamen';

  @override
  String get castChooseTv => 'Fernseher auswählen';

  @override
  String get castSearching => 'Suche nach Fernsehern…';

  @override
  String get castNoneFound =>
      'Noch kein Fernseher gefunden. Prüfen Sie, ob er eingeschaltet und im selben WLAN wie das Telefon ist und ob kein VPN aktiv ist.';

  @override
  String get castUnavailable =>
      'Das Streamen konnte nicht gestartet werden. Prüfen Sie, ob die Google Play-Dienste installiert und aktuell sind.';

  @override
  String castShowingOn(String name) {
    return 'Wird auf $name gezeigt';
  }

  @override
  String get castStop => 'Streamen beenden';

  @override
  String get castPreparing => 'Video wird für den Fernseher vorbereitet…';

  @override
  String get castUnsupported =>
      'Diese Datei kann auf dem Fernseher nicht gezeigt werden';

  @override
  String get castFailed => 'Senden an den Fernseher fehlgeschlagen';

  @override
  String get castConnectFailed => 'Verbindung zum Fernseher fehlgeschlagen';

  @override
  String get castPlay => 'Abspielen';

  @override
  String get castPause => 'Pause';

  @override
  String get castBack10 => '10 Sekunden zurück';

  @override
  String get castForward10 => '10 Sekunden vor';

  @override
  String inboxBackupFailed(String name) {
    return 'Die Sicherung $name ist fehlgeschlagen';
  }

  @override
  String get themeColors => 'Farben';

  @override
  String get themeHint =>
      'Die Farben gehören zu deinem Konto und sind in jedem Browser und in der App gleich. Alles andere wird daran angepasst, damit es lesbar bleibt. Die Fotoansicht bleibt dunkel.';

  @override
  String get loginPicMenu => 'Auf der Anmeldeseite verwenden';

  @override
  String get loginPicConfirm =>
      'Jeder, der die Anmeldeseite öffnet, sieht dieses Foto, auch ohne Konto.';

  @override
  String get loginPicSet => 'Das Bild ist auf der Anmeldeseite';

  @override
  String get themeOwnAccent => 'Eigene Hauptfarbe';

  @override
  String get themeOwnBgLight => 'Hintergrund im hellen Modus';

  @override
  String get themeOwnBgDark => 'Hintergrund im dunklen Modus';

  @override
  String get themeNameGreen => 'Grün';

  @override
  String get themeNameOcean => 'Ozean';

  @override
  String get themeNameViolet => 'Violett';

  @override
  String get themeNameRose => 'Rosé';

  @override
  String get themeNameTerracotta => 'Terrakotta';

  @override
  String get themeNameGold => 'Gold';

  @override
  String get themeNameGraphite => 'Graphit';

  @override
  String get colorHue => 'Farbton';

  @override
  String get colorSaturation => 'Sättigung';

  @override
  String get colorLightness => 'Helligkeit';

  @override
  String get shareSaveIn => 'Neue Fotos werden gespeichert in';

  @override
  String get shareSaveHere => 'Hier speichern';

  @override
  String get shareSaveHint =>
      'Was schon auf dem Server ist, wird nicht noch einmal hochgeladen.';

  @override
  String get shareNoAlbum => 'Nur speichern, ohne Album';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente sind auf dem Server',
      one: '1 Element ist auf dem Server',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente waren schon im Album',
      one: '1 Element war schon im Album',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente wurden nicht hinzugefügt',
      one: '1 Element wurde nicht hinzugefügt',
    );
    return '$_temp0: schon im Album, oder der Besitzer sieht den Ordner nicht, in dem sie gespeichert sind.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Dieses Album gehört $name. Es zeigt nur Fotos, die $name sehen kann. Speichere sie deshalb in einem Ordner, auf den ihr beide Zugriff habt.';
  }

  @override
  String get sharePickFolder => 'Ordner wählen';

  @override
  String get shareOpenAlbum => 'Album öffnen';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Aufnahmeorte werden wiederhergestellt $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Fotos auf dem Server mit wiederhergestelltem Aufnahmeort: $count';
  }
}
