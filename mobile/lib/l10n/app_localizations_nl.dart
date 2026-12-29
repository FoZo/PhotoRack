// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get languageName => 'Nederlands';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Annuleren';

  @override
  String get back => 'Terug';

  @override
  String get retry => 'Opnieuw proberen';

  @override
  String get save => 'Opslaan';

  @override
  String get delete => 'Verwijderen';

  @override
  String get create => 'Aanmaken';

  @override
  String get copy => 'Kopiëren';

  @override
  String get copied => 'Gekopieerd';

  @override
  String get share => 'Delen';

  @override
  String get rename => 'Naam wijzigen';

  @override
  String get edit => 'Bewerken';

  @override
  String get more => 'Meer';

  @override
  String get info => 'Info';

  @override
  String get done => 'Klaar';

  @override
  String get never => 'Nooit';

  @override
  String get select => 'Selecteren';

  @override
  String get selectAll => 'Alles selecteren';

  @override
  String get reset => 'Resetten';

  @override
  String get discard => 'Negeren';

  @override
  String get continueLabel => 'Doorgaan';

  @override
  String get verify => 'Verifiëren';

  @override
  String get date => 'Datum';

  @override
  String get folder => 'Map';

  @override
  String get location => 'Locatie';

  @override
  String get dimensions => 'Details';

  @override
  String get version => 'Versie';

  @override
  String get admin => 'beheerder';

  @override
  String selectedCount(int count) {
    return '$count geselecteerd';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'Leeg',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mappen',
      one: '$count map',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dagen',
      one: '1 dag',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Tijdlijn';

  @override
  String get navFolders => 'Mappen';

  @override
  String get navBackup => 'Back-up';

  @override
  String get navMore => 'Meer';

  @override
  String get errNetwork =>
      'Kan de server niet bereiken. Controleer je verbinding en het serveradres.';

  @override
  String get errGeneric => 'Er ging iets mis.';

  @override
  String get errForbidden => 'Je hebt geen toestemming om dat te doen.';

  @override
  String get errNotFound => 'Niet gevonden.';

  @override
  String get errQuota => 'Opslagquotum overschreden.';

  @override
  String get errUnsupported => 'Dit bestandstype wordt niet ondersteund.';

  @override
  String errTooMany(int seconds) {
    return 'Te veel pogingen. Probeer het over $seconds s opnieuw.';
  }

  @override
  String get errIpBlocked =>
      'Dit adres is geblokkeerd door de beheerder van de server.';

  @override
  String get errIpNotAllowed =>
      'Dit account kan niet vanaf dit adres worden gebruikt. De toegestane adressen stel je in via de webapp.';

  @override
  String get errCaptcha =>
      'De controle bij het inloggen is mislukt. Probeer het opnieuw.';

  @override
  String get errInvalidName =>
      'Ongeldige naam. Gebruik geen \"/\" en begin niet met een punt.';

  @override
  String get errInvalidUrl => 'Voer een geldig serveradres in.';

  @override
  String get errNoToken => 'De server heeft geen sessietoken teruggegeven.';

  @override
  String get errGalleryPermission =>
      'Toegang tot de fotobibliotheek is geweigerd. Sta dit toe in de systeeminstellingen.';

  @override
  String get galleryLimitedTitle => 'De app ziet niet alle foto\'s';

  @override
  String get galleryLimitedText =>
      'Android geeft alleen de foto\'s die je hebt geselecteerd, of geen. Sta alle foto\'s toe om albums te kiezen en alles te back-uppen: Rechten > Foto\'s en video\'s > Alles toestaan.';

  @override
  String get connectToServer => 'Verbinden met je server';

  @override
  String get connectHint => 'Voer het adres van je PhotoRack-server in.';

  @override
  String get serverUrl => 'Serveradres';

  @override
  String get httpWarning =>
      'Deze verbinding is niet versleuteld (http). Je wachtwoord en foto\'s kunnen worden onderschept. Gebruik dit alleen op een vertrouwd lokaal netwerk.';

  @override
  String get signIn => 'Inloggen';

  @override
  String get username => 'Gebruikersnaam';

  @override
  String get password => 'Wachtwoord';

  @override
  String get showPassword => 'Wachtwoord tonen';

  @override
  String get hidePassword => 'Wachtwoord verbergen';

  @override
  String get server2faNote => 'Deze server vereist tweefactorauthenticatie.';

  @override
  String get twoFaTitle => 'Tweefactorauthenticatie';

  @override
  String get twoFaLoginHint =>
      'Voer de 6-cijferige code uit je authenticator-app in, of een herstelcode.';

  @override
  String get twoFaCodeOrRecovery => 'Code of herstelcode';

  @override
  String get twoFaCode => '6-cijferige code';

  @override
  String get twoFaRequiredTitle => 'Tweefactorauthenticatie instellen';

  @override
  String get twoFaRequiredBody =>
      'De server vereist tweefactorauthenticatie. Stel het nu in om PhotoRack te blijven gebruiken.';

  @override
  String get twoFaSetupIntro =>
      'Bevestig je wachtwoord om een geheime sleutel voor je authenticator-app te maken.';

  @override
  String get twoFaScanInstructions =>
      'Scan de QR-code met een authenticator-app of voer de geheime sleutel handmatig in. Typ daarna de 6-cijferige code.';

  @override
  String get twoFaSecretLabel => 'Geheime sleutel';

  @override
  String get verifyAndEnable => 'Verifiëren en inschakelen';

  @override
  String get currentPassword => 'Huidig wachtwoord';

  @override
  String get recoveryCodesTitle => 'Herstelcodes';

  @override
  String get recoveryCodesHint =>
      'Bewaar deze codes op een veilige plek. Elke code kan één keer worden gebruikt als je geen toegang meer hebt tot je authenticator-app. Ze worden niet opnieuw getoond.';

  @override
  String get recoverySaved => 'Ik heb de codes bewaard';

  @override
  String get logout => 'Uitloggen';

  @override
  String get logoutConfirm => 'Uitloggen op dit apparaat?';

  @override
  String get scope => 'Bereik';

  @override
  String get scopeAll => 'Alle foto\'s';

  @override
  String get scopePersonal => 'Persoonlijk';

  @override
  String get scopeShared => 'Gedeeld';

  @override
  String get search => 'Zoeken';

  @override
  String get timelineEmpty => 'Nog geen foto\'s';

  @override
  String get timelineEmptyHint =>
      'Upload foto\'s of zet de back-up aan om ze hier te zien.';

  @override
  String get fastScroller => 'Snel scrollen';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years jaar geleden',
      one: '1 jaar geleden',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Alle mappen';

  @override
  String get newFolder => 'Nieuwe map';

  @override
  String get folderName => 'Mapnaam';

  @override
  String get noSubfolders => 'Geen submappen hier';

  @override
  String get folderEmpty => 'Deze map is leeg';

  @override
  String get folderEmptyHint => 'Upload foto\'s met de knop hieronder.';

  @override
  String get sort => 'Sorteren';

  @override
  String get sortDate => 'Datum';

  @override
  String get sortName => 'Naam';

  @override
  String get sortSize => 'Grootte';

  @override
  String get ascending => 'oplopend';

  @override
  String get descending => 'aflopend';

  @override
  String get upload => 'Uploaden';

  @override
  String get uploadHere => 'Hier uploaden';

  @override
  String get moveTo => 'Verplaatsen naar...';

  @override
  String get copyTo => 'Kopiëren naar...';

  @override
  String get moveHere => 'Hierheen verplaatsen';

  @override
  String get copyHere => 'Hierheen kopiëren';

  @override
  String get shareWithUser => 'Delen met een gebruiker';

  @override
  String get searchUsers => 'Gebruikers zoeken';

  @override
  String get alreadySharedWith => 'Gedeeld met';

  @override
  String get stopSharing => 'Stoppen met delen';

  @override
  String get permRead => 'Alleen lezen';

  @override
  String get permWrite => 'Kan bewerken';

  @override
  String sharedWith(String name) {
    return 'Gedeeld met $name';
  }

  @override
  String get createLink => 'Openbare link aanmaken';

  @override
  String get manageLinks => 'Openbare links';

  @override
  String get linkCreated => 'Link aangemaakt';

  @override
  String get allowDownload => 'Downloaden toestaan';

  @override
  String get linkExpires => 'Verloopt';

  @override
  String get linkPasswordOptional => 'Wachtwoord (optioneel)';

  @override
  String get passwordProtected => 'Beveiligd met wachtwoord';

  @override
  String get noLinks => 'Er zijn geen openbare links voor deze map.';

  @override
  String get downloadZip => 'Downloaden als ZIP';

  @override
  String get preparingZip => 'ZIP-archief voorbereiden...';

  @override
  String get downloading => 'Downloaden...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items verwijderen?',
      one: '1 item verwijderen?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return '\"$name\" verwijderen?';
  }

  @override
  String get deleteGoesToTrash =>
      'Items worden naar de prullenbak verplaatst en kunnen worden hersteld.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items naar prullenbak verplaatst',
      one: '1 item naar prullenbak verplaatst',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items verplaatst',
      one: '1 item verplaatst',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items gekopieerd',
      one: '1 item gekopieerd',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return '$count mislukt';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items opgeslagen in je galerij',
      one: '1 item opgeslagen in je galerij',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Opslaan op apparaat';

  @override
  String get favorite => 'Favoriet';

  @override
  String get showInFolder => 'Tonen in map';

  @override
  String get editDate => 'Datum bewerken';

  @override
  String get videoFailed =>
      'De video kon niet worden voorbereid om af te spelen.';

  @override
  String get videoWatch1080 => 'In 1080p bekijken';

  @override
  String videoProcessing(int percent) {
    return 'Video voorbereiden... $percent%';
  }

  @override
  String get saveChanges => 'Wijzigingen opslaan';

  @override
  String get saveOverwrite => 'Origineel vervangen';

  @override
  String get saveOverwriteHint => 'Het origineel gaat naar de prullenbak.';

  @override
  String get saveCopy => 'Opslaan als kopie';

  @override
  String get saveCopyHint => 'Maakt een nieuw bestand naast het origineel.';

  @override
  String get saving => 'Opslaan...';

  @override
  String get discardChanges => 'Wijzigingen negeren?';

  @override
  String get rotateLeft => 'Linksom draaien';

  @override
  String get rotateRight => 'Rechtsom draaien';

  @override
  String get flipHorizontal => 'Horizontaal spiegelen';

  @override
  String get flipVertical => 'Verticaal spiegelen';

  @override
  String get toolRotate => 'Draaien';

  @override
  String get toolCrop => 'Bijsnijden';

  @override
  String get toolAdjust => 'Aanpassen';

  @override
  String get cropFree => 'Vrij';

  @override
  String get brightness => 'Helderheid';

  @override
  String get contrast => 'Contrast';

  @override
  String get saturation => 'Verzadiging';

  @override
  String get mute => 'Dempen';

  @override
  String trimLength(String duration) {
    return 'Lengte $duration';
  }

  @override
  String get pickMedia => 'Foto\'s en video\'s kiezen';

  @override
  String get allPhotos => 'Alle foto\'s';

  @override
  String get noDeviceMedia => 'Geen foto\'s of video\'s op dit apparaat';

  @override
  String uploadCount(int count) {
    return 'Uploaden ($count)';
  }

  @override
  String get uploading => 'Uploaden';

  @override
  String get uploadFinished => 'Uploaden voltooid';

  @override
  String uploadingFile(int index, int total) {
    return 'Bestand $index van $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fouten',
      one: '1 fout',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Back-up van dit apparaat maken';

  @override
  String get backupNoAlbums => 'Kies albums voor de back-up';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count albums geselecteerd',
      one: '1 album geselecteerd',
      zero: 'Geen albums geselecteerd',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Albums voor de back-up';

  @override
  String get chooseAlbumsHint =>
      'Foto\'s en video\'s in de geselecteerde albums worden naar je server geüpload.';

  @override
  String get backupTotal => 'Op apparaat';

  @override
  String get backupDone => 'Geback-upt';

  @override
  String get backupRemaining => 'Resterend';

  @override
  String get backupNow => 'Nu back-up maken';

  @override
  String get backupIdle => 'Klaar voor gebruik';

  @override
  String get backupCancelled => 'Back-up geannuleerd';

  @override
  String get backupFinished => 'Van alles is een back-up gemaakt';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fouten',
      one: '1 fout',
    );
    return 'Klaar met $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Back-up gestopt: $reason';
  }

  @override
  String get backupAlreadyRunning => 'Er loopt al een back-up.';

  @override
  String get backupPhaseScanning => 'Apparaat scannen...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Bestanden voorbereiden $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Vergelijken met de server...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Uploaden $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bestanden mislukt',
      one: '1 bestand mislukt',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Back-upinstellingen';

  @override
  String get backupWifiOnly => 'Alleen via wifi';

  @override
  String get backupChargingOnly => 'Alleen tijdens opladen';

  @override
  String get backupIncludeVideos => 'Video\'s meenemen';

  @override
  String get backupBackground => 'Back-up op de achtergrond';

  @override
  String get backupBackgroundHint =>
      'Draait regelmatig, ook als de app gesloten is. Het systeem bepaalt het precieze moment.';

  @override
  String get backupBatteryTitle => 'Android kan de back-up stoppen';

  @override
  String get backupBatteryText =>
      'Sta PhotoRack toe de batterij zonder beperkingen te gebruiken, zodat de back-up doorgaat met het scherm uit en op de achtergrond.';

  @override
  String get backupBatterySamsung =>
      'Samsung: open ook Instellingen → Batterij → Limieten achtergrondgebruik en controleer dat PhotoRack niet bij Apps in slaapstand of Apps in diepe slaapstand staat.';

  @override
  String get backupBatteryAllow => 'Toestaan';

  @override
  String get backupBatterySettings => 'App-instellingen';

  @override
  String get deviceName => 'Apparaatnaam';

  @override
  String get backupTarget => 'Map op de server';

  @override
  String get backupFolderName => 'Naam van back-upmap';

  @override
  String get constraintsNotMet => 'Niet aan de back-upvoorwaarden voldaan';

  @override
  String get notOnWifi => 'Je bent niet verbonden met wifi.';

  @override
  String get notCharging => 'Het apparaat wordt niet opgeladen.';

  @override
  String get runAnyway => 'Toch uitvoeren';

  @override
  String get backupNotifTitle => 'PhotoRack-back-up';

  @override
  String get backupNotifChannel => 'Voortgang back-up';

  @override
  String backupNotifUploading(int done, int total) {
    return '$done van $total geüpload';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Back-up van $count bestanden gemaakt',
      one: 'Back-up van 1 bestand gemaakt',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count geback-upt, $errors mislukt';
  }

  @override
  String get backupNotifFailed =>
      'Back-up gestopt. Er wordt later opnieuw geprobeerd.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Back-up gestopt: $reason. Er wordt later opnieuw geprobeerd.';
  }

  @override
  String get favorites => 'Favorieten';

  @override
  String get favoritesEmpty => 'Nog geen favorieten';

  @override
  String get favoritesEmptyHint =>
      'Tik op het hartje bij een foto of map om die hier toe te voegen.';

  @override
  String get searchFieldHint => 'Bestandsnaam, map of camera';

  @override
  String get searchHint => 'Zoek op naam of kies een filter';

  @override
  String get searchNoResults => 'Niets gevonden';

  @override
  String get typeImages => 'Foto\'s';

  @override
  String get typeVideos => 'Video\'s';

  @override
  String get typeAll => 'Alles';

  @override
  String get mediaTypeFilter => 'Type';

  @override
  String get includeSubfolders => 'Submappen meenemen';

  @override
  String get dateRange => 'Periode';

  @override
  String get memories => 'Herinneringen';

  @override
  String get memoriesEmpty => 'Vandaag geen herinneringen';

  @override
  String get memoriesEmptyHint =>
      'Foto\'s die op deze dag in eerdere jaren zijn gemaakt, verschijnen hier.';

  @override
  String get sharedWithMe => 'Gedeeld met mij';

  @override
  String get sharedByMe => 'Gedeeld door mij';

  @override
  String get sharedEmpty => 'Nog niets gedeeld';

  @override
  String get sharedEmptyHint =>
      'Mappen die anderen met je delen, verschijnen hier.';

  @override
  String get trash => 'Prullenbak';

  @override
  String get trashEmpty => 'De prullenbak is leeg';

  @override
  String get trashEmptyHint =>
      'Verwijderde items blijven hier tot ze definitief worden verwijderd.';

  @override
  String get restore => 'Herstellen';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items hersteld',
      one: '1 item hersteld',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Definitief verwijderen';

  @override
  String get emptyTrash => 'Prullenbak legen';

  @override
  String get emptyTrashConfirm =>
      'Alles in de prullenbak definitief verwijderen?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items definitief verwijderen?',
      one: '1 item definitief verwijderen?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'Dit kan niet ongedaan worden gemaakt.';

  @override
  String get settings => 'Instellingen';

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsLibrary => 'Bibliotheek';

  @override
  String get settingsAppearance => 'Uiterlijk';

  @override
  String get settingsStorage => 'Opslag';

  @override
  String get changePassword => 'Wachtwoord wijzigen';

  @override
  String get newPassword => 'Nieuw wachtwoord';

  @override
  String get repeatPassword => 'Herhaal nieuw wachtwoord';

  @override
  String get passwordMin => 'Minstens 10 tekens';

  @override
  String get passwordsDiffer => 'Wachtwoorden komen niet overeen';

  @override
  String get passwordChanged =>
      'Wachtwoord gewijzigd. Andere sessies zijn uitgelogd.';

  @override
  String get twoFaOn => 'Ingeschakeld';

  @override
  String get twoFaOff => 'Uitgeschakeld';

  @override
  String get twoFaEnable => 'Tweefactorauthenticatie inschakelen';

  @override
  String get twoFaDisable => 'Tweefactorauthenticatie uitschakelen';

  @override
  String get twoFaDisabled => 'Tweefactorauthenticatie uitgeschakeld';

  @override
  String get regenerateRecovery => 'Nieuwe herstelcodes maken';

  @override
  String get sessions => 'Actieve sessies';

  @override
  String get thisDevice => 'Dit apparaat';

  @override
  String get lastSeen => 'Laatst actief';

  @override
  String get revoke => 'Deze sessie uitloggen';

  @override
  String get visibilityFilter => 'Zichtbare bestandstypen';

  @override
  String get visibilityHint =>
      'Verborgen bestanden blijven op de server en worden nooit verwijderd. Ze worden alleen niet getoond.';

  @override
  String visibilityCustom(int count) {
    return '$count extensies zichtbaar';
  }

  @override
  String get presetAll => 'Alle';

  @override
  String get presetOnlyJpeg => 'Alleen JPEG';

  @override
  String get presetNoRaw => 'Geen RAW';

  @override
  String get catImages => 'Afbeeldingen';

  @override
  String get catRaw => 'RAW-foto\'s';

  @override
  String get catVideos => 'Video\'s';

  @override
  String extCount(int visible, int total) {
    return '$visible van $total';
  }

  @override
  String get rawPairs => 'Foto\'s met een RAW-bestand';

  @override
  String get rawPairsHint =>
      'Als een RAW-bestand en een JPEG, HEIC, PNG of andere afbeelding dezelfde naam hebben in dezelfde map, toon:';

  @override
  String get rawPairsJpeg =>
      'De afbeelding (JPEG, HEIC, ...), met de RAW als download';

  @override
  String get rawPairsRaw => 'Het RAW-bestand';

  @override
  String get rawPairsBoth => 'Beide bestanden';

  @override
  String get defaultView => 'Startscherm';

  @override
  String get language => 'Taal';

  @override
  String get theme => 'Thema';

  @override
  String get themeSystem => 'Systeem';

  @override
  String get themeLight => 'Licht';

  @override
  String get themeDark => 'Donker';

  @override
  String get clearCache => 'Afbeeldingscache wissen';

  @override
  String get cacheCleared => 'Cache gewist';

  @override
  String get resetBackupState => 'Back-upstatus resetten';

  @override
  String get resetBackupStateHint =>
      'Vergeet van welke bestanden een back-up is gemaakt. Bestanden die al op de server staan, worden opnieuw herkend; er wordt niets dubbel geüpload.';

  @override
  String get errBadRequest => 'Ongeldig verzoek.';

  @override
  String get errUnauthorized =>
      'Je sessie is verlopen of de inloggegevens zijn onjuist.';

  @override
  String get errMfaRequired => 'Er is een tweefactorcode nodig.';

  @override
  String get errMfaEnrollment => 'Stel eerst tweefactorauthenticatie in.';

  @override
  String get errConflict =>
      'Conflict: er bestaat al een item met dezelfde naam of status.';

  @override
  String get errTooLarge => 'Het bestand is te groot.';

  @override
  String get errInternal => 'Serverfout. Probeer het later opnieuw.';

  @override
  String get errFacesDisabled =>
      'Gezichtsherkenning is niet ingeschakeld op de server.';

  @override
  String get rightsTitle => 'Rechten';

  @override
  String get rightRead => 'Bekijken en downloaden';

  @override
  String get rightCreate => 'Bestanden toevoegen';

  @override
  String get rightEdit => 'Bewerken';

  @override
  String get rightMove => 'Verplaatsen en naam wijzigen';

  @override
  String get rightDelete => 'Verwijderen';

  @override
  String get rightShare => 'Delen via link';

  @override
  String get presetViewer => 'Kijker';

  @override
  String get presetContributor => 'Bijdrager';

  @override
  String get presetEditor => 'Bewerker';

  @override
  String get presetManager => 'Beheerder';

  @override
  String get presetCustom => 'Aangepast';

  @override
  String get traverseOnlyTitle => 'Geen toegang tot deze map';

  @override
  String get traverseOnlyHint =>
      'Je kunt alleen verder naar de submappen waartoe je toegang hebt.';

  @override
  String get noRightsHere => 'Je mag dit hier niet doen.';

  @override
  String get shareFolderTitle => 'Map delen';

  @override
  String get shareWithUserTab => 'Gebruiker';

  @override
  String get shareWithGroupTab => 'Groep';

  @override
  String get searchGroups => 'Groepen zoeken';

  @override
  String get noGroups => 'Geen groepen gevonden';

  @override
  String viaGroup(String name) {
    return 'via groep $name';
  }

  @override
  String get shareRightsUpdated => 'Rechten bijgewerkt';

  @override
  String groupLabel(String name) {
    return 'Groep: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'van $owner';
  }

  @override
  String get albums => 'Albums';

  @override
  String get albumsMine => 'Van mij';

  @override
  String get albumsShared => 'Gedeeld met mij';

  @override
  String get albumsEmpty => 'Nog geen albums';

  @override
  String get albumsEmptyHint =>
      'Maak een album aan en voeg foto\'s uit elke map toe.';

  @override
  String get newAlbum => 'Nieuw album';

  @override
  String get albumName => 'Albumnaam';

  @override
  String get albumCreated => 'Album aangemaakt';

  @override
  String get albumEmpty => 'Dit album is leeg';

  @override
  String get albumEmptyHint => 'Voeg foto\'s toe vanuit de tijdlijn of mappen.';

  @override
  String get addToAlbum => 'Toevoegen aan album';

  @override
  String get chooseAlbum => 'Kies een album';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items toegevoegd aan het album',
      one: '1 item toegevoegd aan het album',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Verwijderen uit album';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items verwijderd uit het album',
      one: '1 item verwijderd uit het album',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Verwijderen uit het album? De bestanden blijven onaangeroerd.';

  @override
  String get renameAlbum => 'Naam van album wijzigen';

  @override
  String get deleteAlbum => 'Album verwijderen';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Album \"$name\" verwijderen? De bestanden blijven onaangeroerd.';
  }

  @override
  String get shareAlbum => 'Album delen';

  @override
  String get albumPublicLink => 'Openbare albumlink';

  @override
  String albumOwnerLabel(String name) {
    return 'Eigenaar: $name';
  }

  @override
  String get albumPermView => 'Alleen bekijken';

  @override
  String get albumPermWrite => 'Kan toevoegen en verwijderen';

  @override
  String get inAlbums => 'In albums';

  @override
  String get albumDownload => 'Album downloaden als ZIP';

  @override
  String get setAsCover => 'Instellen als omslag';

  @override
  String get coverSet => 'Omslag bijgewerkt';

  @override
  String get people => 'Personen';

  @override
  String get peopleEmpty => 'Nog geen personen herkend';

  @override
  String get peopleEmptyHint =>
      'Gezichten worden automatisch gegroepeerd zodra foto\'s zijn verwerkt.';

  @override
  String get personUnnamed => 'Naamloos';

  @override
  String get personSimilarTitle => 'Misschien dezelfde persoon';

  @override
  String get personSimilarMerge => 'Samenvoegen';

  @override
  String get personSimilarNot => 'Is het niet';

  @override
  String get peopleShowUnnamed => 'Naamlozen tonen';

  @override
  String get peopleNoNamed => 'Nog geen personen met een naam';

  @override
  String get peopleNoNamedHint =>
      'Geef personen een naam om ze hier te zien. De anderen zijn ook gevonden: toon ze met Naamlozen tonen.';

  @override
  String get personSortNewest => 'Nieuwste eerst';

  @override
  String get personSortOldest => 'Oudste eerst';

  @override
  String get personSortAlbum => 'Per album';

  @override
  String get personSortFolder => 'Per map';

  @override
  String get personNoAlbum => 'Niet in een album';

  @override
  String get personNoFolder => 'Alleen via gedeelde albums';

  @override
  String get personGroupOrder => 'Volgorde van de groepen';

  @override
  String get personGroupName => 'Op naam';

  @override
  String get personGroupCount => 'Meeste foto\'s eerst';

  @override
  String get renamePerson => 'Naam instellen';

  @override
  String get personName => 'Naam';

  @override
  String get mergePerson => 'Samenvoegen met...';

  @override
  String get mergeChoose => 'Kies een persoon om samen te voegen';

  @override
  String get peopleActionsHint =>
      'Tik op een persoon om de foto\'s te zien. Houd ingedrukt om een naam te geven, samen te voegen of te verbergen.';

  @override
  String get mergeDone => 'Personen samengevoegd';

  @override
  String mergeConfirm(String source, String target) {
    return '\"$source\" samenvoegen met \"$target\"?';
  }

  @override
  String get hidePerson => 'Deze persoon verbergen';

  @override
  String get unhidePerson => 'Deze persoon tonen';

  @override
  String get showHiddenPeople => 'Verborgen tonen';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gezichten',
      one: '1 gezicht',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Gezichten op deze foto';

  @override
  String get assignFace => 'Persoon wijzigen';

  @override
  String get assignFaceNew => 'Nieuwe persoon...';

  @override
  String get unassignFace => 'Loskoppelen van persoon';

  @override
  String get faceUpdated => 'Gezicht bijgewerkt';

  @override
  String get noFaces => 'Geen gezichten gevonden';

  @override
  String get choosePerson => 'Kies een persoon';

  @override
  String get places => 'Plaatsen';

  @override
  String get map => 'Kaart';

  @override
  String get mapEmpty => 'Geen foto\'s met GPS-coördinaten';

  @override
  String get placesEmpty => 'Nog geen plaatsen';

  @override
  String get placesEmptyHint =>
      'Plaatsen worden afgeleid van de GPS-coördinaten van je foto\'s.';

  @override
  String get geonamesAttribution => 'Plaatsnamen: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© OpenStreetMap-bijdragers';

  @override
  String get openPlaces => 'Bladeren op plaats';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto\'s',
      one: '1 foto',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steden',
      one: '1 stad',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Plaats';

  @override
  String get previous => 'Vorige';

  @override
  String get next => 'Volgende';

  @override
  String get zoomIn => 'Inzoomen';

  @override
  String get zoomOut => 'Uitzoomen';

  @override
  String get zoomFit => 'Passend maken';

  @override
  String get slideshowPlay => 'Diavoorstelling starten';

  @override
  String get slideshowPause => 'Diavoorstelling pauzeren';

  @override
  String get slideshowInterval => 'Interval diavoorstelling';

  @override
  String secondsN(int n) {
    return '$n s';
  }

  @override
  String get filmstrip => 'Filmstrip';

  @override
  String get rotated => 'Foto gedraaid';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Sluiten';

  @override
  String get copiedTo => 'Gekopieerd';

  @override
  String get downloadOriginal => 'Origineel downloaden';

  @override
  String get renamedOk => 'Naam gewijzigd';

  @override
  String get dateChanged => 'Datum gewijzigd';

  @override
  String get viewerHelp =>
      'Pijltjes: navigeren. Spatie: diavoorstelling of pauze. Esc: sluiten.';

  @override
  String get zoomYears => 'Jaren';

  @override
  String get zoomMonths => 'Maanden';

  @override
  String get zoomDays => 'Dagen';

  @override
  String get timelineZoom => 'Zoom tijdlijn';

  @override
  String get updateAvailable => 'Er is een nieuwe versie beschikbaar';

  @override
  String updateBody(String version, String current) {
    return 'Versie $version kan worden geïnstalleerd (geïnstalleerd: $current).';
  }

  @override
  String get updateDownload => 'Downloaden en installeren';

  @override
  String get updateLater => 'Later';

  @override
  String get checkUpdates => 'Controleren op updates';

  @override
  String get upToDate => 'Je hebt de nieuwste versie';

  @override
  String get updateDownloading => 'Update downloaden...';

  @override
  String get updateVerifyFailed =>
      'Controlesom komt niet overeen. De update is geweigerd.';

  @override
  String updateInstallFailed(String reason) {
    return 'Het installatieprogramma kon niet worden gestart: $reason';
  }

  @override
  String get updateIosLink => 'De iOS-link openen';

  @override
  String get updateUnavailable => 'De server heeft geen gepubliceerde app.';

  @override
  String get appVersionLabel => 'App-versie';

  @override
  String get updatePermission =>
      'Sta installeren vanaf deze bron toe en probeer het opnieuw.';

  @override
  String moreCount(int count) {
    return 'nog $count';
  }

  @override
  String get selectionNoRights => 'Sommige items staan deze actie niet toe.';

  @override
  String get reorderKeyboardHint =>
      'Gebruik de pijltjestoetsen om te navigeren.';

  @override
  String get scopeLibrary => 'Hele bibliotheek';

  @override
  String get allUsers => 'Alle gebruikers';

  @override
  String get allUsersHint => 'Persoonlijke ruimtes van iedereen';

  @override
  String get privateSpaceBanner =>
      'Je bekijkt de persoonlijke ruimte van een andere gebruiker. Deze toegang wordt vastgelegd in het auditlog.';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get fullAccessInactiveTitle => 'Volledige toegang is inactief';

  @override
  String get fullAccessInactiveHint =>
      'Je account heeft volledige toegang, maar die werkt alleen als tweefactorauthenticatie (2FA) is ingeschakeld. Zet 2FA aan om hem te activeren.';

  @override
  String get fullAccessYouHave => 'Je hebt volledige toegang';

  @override
  String get fullAccessYouHaveHint =>
      'Je kunt de persoonlijke ruimtes van alle gebruikers zien en wijzigen. Als je ze opent, wordt dat vastgelegd in het auditlog.';

  @override
  String get privacyWhoCanSee => 'Wie kan elke persoonlijke ruimte zien';

  @override
  String get privacyWhoCanSeeHint =>
      'Deze accounts hebben volledige toegang tot de bibliotheek, inclusief de persoonlijke ruimtes van alle gebruikers.';

  @override
  String get privacyNobody => 'Geen accounts';

  @override
  String get privacyActive => 'actief';

  @override
  String get privacyDormant => 'inactief (geen 2FA)';

  @override
  String get backupVaultBlocked =>
      'Back-up gepauzeerd: de back-upmap staat in een vergrendelde map (kluis). Kies een andere back-upmap.';

  @override
  String get biometricDisabled =>
      'Ontgrendelen met vingerafdruk/gezicht uitgeschakeld';

  @override
  String get biometricEnableBody =>
      'Ontgrendel deze map op dit apparaat met je vingerafdruk of gezicht in plaats van het wachtwoord te typen. De sleutel wordt bewaard in de beveiligde hardware van dit apparaat en wordt pas vrijgegeven na biometrische verificatie.';

  @override
  String get biometricEnableFailed =>
      'Biometrisch ontgrendelen kon niet worden ingeschakeld';

  @override
  String get biometricEnableTitle =>
      'Ontgrendelen met vingerafdruk/gezicht op dit apparaat inschakelen?';

  @override
  String get biometricEnabled =>
      'Ontgrendelen met vingerafdruk/gezicht ingeschakeld';

  @override
  String get biometricEnabledOnDevice => 'Ingeschakeld op dit apparaat';

  @override
  String get biometricFailed =>
      'Biometrisch ontgrendelen mislukt. Gebruik het wachtwoord.';

  @override
  String get biometricInvalidated =>
      'Je biometrische gegevens zijn gewijzigd, daarom is de opgeslagen sleutel ongeldig gemaakt. Ontgrendel met het wachtwoord; daarna kun je biometrisch ontgrendelen opnieuw inschakelen.';

  @override
  String get biometricLockedOut =>
      'Te veel mislukte pogingen. Gebruik het wachtwoord.';

  @override
  String get biometricOffHint =>
      'Ontgrendelen met vingerafdruk of gezicht op dit apparaat';

  @override
  String biometricPromptTitle(String name) {
    return '$name ontgrendelen';
  }

  @override
  String get biometricRevoked =>
      'Dit apparaat is op de server van de map verwijderd. Ontgrendel met het wachtwoord.';

  @override
  String get biometricUnlock => 'Ontgrendelen met vingerafdruk / gezicht';

  @override
  String get compactLayout => 'Compacte indeling';

  @override
  String get compactLayoutHint =>
      'Kleinere tussenruimtes en compactere lijsten en app-balken';

  @override
  String confirmDeleteSelection(String summary) {
    return '$summary naar de prullenbak verplaatsen?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dagen geleden',
      one: '1 dag geleden',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uur geleden',
      one: '1 uur geleden',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuten geleden',
      one: '1 minuut geleden',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Zojuist';

  @override
  String get deletePermanently => 'Definitief verwijderen';

  @override
  String get dontAskAgain => 'Niet meer vragen';

  @override
  String get enable => 'Inschakelen';

  @override
  String get notNow => 'Niet nu';

  @override
  String get encryptNow => 'Nu versleutelen';

  @override
  String get errUseVaultApi =>
      'Deze map is een vergrendelde map; open hem vanuit de mappenlijst.';

  @override
  String get errVaultBadSecret =>
      'Onjuist wachtwoord of onjuiste herstelsleutel.';

  @override
  String get errVaultBusy =>
      'De map wordt versleuteld of ontsleuteld. Probeer het opnieuw als dat klaar is.';

  @override
  String get errVaultLocked => 'De map is vergrendeld. Ontgrendel hem eerst.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders en $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mappen',
      one: '1 map',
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
    return 'Importeren ($count)';
  }

  @override
  String get lastUsed => 'Laatst gebruikt';

  @override
  String get leavesVaultTitle => 'Dit verlaat de vergrendelde map';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ontsleutelde foto\'s worden',
      one: 'De ontsleutelde foto wordt',
    );
    return '$_temp0 buiten de vergrendelde map geschreven en zijn daar niet meer door beschermd.';
  }

  @override
  String get lockBgImmediately => 'Direct';

  @override
  String get lockBgOneMinute => 'Na 1 minuut';

  @override
  String get lockBgServer => 'Time-out van de server volgen';

  @override
  String get lockOnBackground =>
      'Vergrendelen als de app naar de achtergrond gaat';

  @override
  String get lockThisFolder => 'Deze map vergrendelen';

  @override
  String lockFolderTitle(String name) {
    return '\"$name\" vergrendelen';
  }

  @override
  String get lockFolderIntro =>
      'De map wordt een kluis: de inhoud wordt op de server versleuteld en alleen jij kunt hem openen.';

  @override
  String get lockConseq1 =>
      'Foto\'s erin verdwijnen uit de tijdlijn, zoeken, kaart, plaatsen, personen, herinneringen en favorieten.';

  @override
  String get lockConseq2 =>
      'Hij kan niet worden gedeeld, gekoppeld of aan albums worden toegevoegd. Bestaande gedeelde items en links moeten eerst worden verwijderd.';

  @override
  String get lockConseq3 =>
      'Beheerders en gebruikers met volledige toegang kunnen hem niet openen.';

  @override
  String get lockConseq4 =>
      'Als je zowel het wachtwoord als de herstelsleutel kwijtraakt, kan de inhoud niet worden hersteld.';

  @override
  String get lockConseq5 =>
      'Bestaande inhoud wordt op de achtergrond versleuteld; de map is alleen-lezen totdat dat klaar is.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuten',
      one: '1 minuut',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Wachtwoorden komen niet overeen';

  @override
  String get recoveryKey => 'Herstelsleutel';

  @override
  String get recoveryKeyExplain =>
      'Met deze herstelsleutel ontgrendel je de map als je het wachtwoord vergeet. Hij wordt maar één keer getoond. Bewaar hem op een veilige plek, buiten deze telefoon.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'PhotoRack-herstelsleutel voor \"$name\"';
  }

  @override
  String get recoveryKeySavedConfirm => 'Ik heb de herstelsleutel bewaard';

  @override
  String get recoveryKeyTitle => 'Herstelsleutel';

  @override
  String get required => 'Verplicht';

  @override
  String get revokeAccess => 'Intrekken';

  @override
  String get revokeOthersAction => 'Alle andere sessies uitloggen';

  @override
  String get revokeOthersBody =>
      'Elk ander apparaat en elke andere browser die bij je account is ingelogd, moet opnieuw inloggen.';

  @override
  String get revokeOthersTitle => 'Alle andere sessies uitloggen?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessies uitgelogd',
      one: '1 sessie uitgelogd',
      zero: 'Er waren geen andere sessies actief',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Op de achtergrond uitvoeren';

  @override
  String get saveFile => 'Bestand opslaan';

  @override
  String get sessionApiClient => 'API-client';

  @override
  String get sessionApp => 'PhotoRack-app';

  @override
  String sessionAppOn(String device) {
    return 'PhotoRack-app op $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser op $os';
  }

  @override
  String get sessionWeb => 'Webbrowser';

  @override
  String get strengthEmpty => 'Voer een wachtwoord in';

  @override
  String get strengthWeak => 'Zwak';

  @override
  String get strengthFair => 'Redelijk';

  @override
  String get strengthGood => 'Goed';

  @override
  String get strengthStrong => 'Sterk';

  @override
  String get unlock => 'Ontgrendelen';

  @override
  String unlockTitle(String name) {
    return '\"$name\" ontgrendelen';
  }

  @override
  String get unlockWithBiometrics => 'Vingerafdruk / gezicht gebruiken';

  @override
  String get usePassword => 'Wachtwoord gebruiken';

  @override
  String get useRecoveryKey => 'Herstelsleutel gebruiken';

  @override
  String get vaultAutoLock => 'Automatisch vergrendelen';

  @override
  String get vaultAutoLockHint => 'Vergrendelt na zo lang zonder activiteit';

  @override
  String vaultAutoLockIn(String time) {
    return 'Automatisch vergrendelen over $time';
  }

  @override
  String get vaultChangePassword => 'Wachtwoord wijzigen';

  @override
  String get vaultCreating => 'Map vergrendelen...';

  @override
  String get vaultCurrentPassword => 'Huidig wachtwoord';

  @override
  String get vaultDecryptAction => 'Ontsleutelen';

  @override
  String get vaultDecryptBody =>
      'Alle inhoud wordt ontsleuteld en de map wordt weer een gewone map. Hij wordt weer zichtbaar voor de personen met wie hij gedeeld is en voor de indexering.';

  @override
  String get vaultDecryptHint => 'Weer een gewone map van maken';

  @override
  String get vaultDecryptTitle => 'Map ontsleutelen en definitief ontgrendelen';

  @override
  String get vaultDecrypted => 'De map is weer een gewone map';

  @override
  String get vaultDecrypting => 'Ontsleutelen...';

  @override
  String get vaultDeleteConfirmBody =>
      'Items die uit een vergrendelde map worden verwijderd, gaan NIET naar de prullenbak. Dit kan niet ongedaan worden gemaakt.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return '$summary definitief verwijderen?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '\"$name\" en ALLE inhoud worden vernietigd. Er is geen prullenbak en geen weg terug.';
  }

  @override
  String get vaultDeleteFinalTitle =>
      'De vergrendelde map voorgoed verwijderen?';

  @override
  String get vaultDeleteHint => 'Vernietigt de map en alles erin';

  @override
  String get vaultDeleteNameMismatch => 'De naam komt niet overeen';

  @override
  String get vaultDeleteTitle => 'Definitief verwijderen';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Typ \"$name\" om te bevestigen';
  }

  @override
  String vaultDeleted(String summary) {
    return '$summary definitief verwijderd';
  }

  @override
  String get vaultDeletedForever => 'De vergrendelde map is verwijderd';

  @override
  String get vaultDevices => 'Apparaten met biometrisch ontgrendelen';

  @override
  String get vaultEmpty => 'Deze vergrendelde map is leeg';

  @override
  String get vaultEmptyHint =>
      'Upload foto\'s of importeer ze uit je bibliotheek.';

  @override
  String get vaultEncrypting => 'Versleutelen...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary wordt ontsleuteld naar $dest. Daar is het niet meer beschermd.';
  }

  @override
  String get vaultExportCopy => 'Kopiëren naar buiten';

  @override
  String get vaultExportHere => 'Hierheen exporteren';

  @override
  String get vaultExportMove => 'Verplaatsen naar buiten';

  @override
  String get vaultExportOut => 'Exporteren naar bibliotheek...';

  @override
  String get vaultExportTo => 'Exporteren naar map';

  @override
  String get vaultExportToDevice => 'Opslaan in galerij van apparaat';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items geëxporteerd',
      one: '1 item geëxporteerd',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Exporteren...';

  @override
  String get vaultImportCopy => 'Kopiëren (origineel behouden)';

  @override
  String get vaultImportCopyHint =>
      'Het onversleutelde origineel blijft in de bibliotheek';

  @override
  String get vaultImportFromLibrary => 'Importeren uit bibliotheek';

  @override
  String get vaultImportMove => 'Verplaatsen (aanbevolen)';

  @override
  String get vaultImportMoveHint =>
      'Het origineel wordt uit de bibliotheek verwijderd';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items importeren',
      one: '1 item importeren',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items geïmporteerd',
      one: '1 item geïmporteerd',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Importeren...';

  @override
  String get vaultJobFailed => 'De bewerking is mislukt';

  @override
  String get vaultLockFolderAction => 'Map vergrendelen';

  @override
  String get vaultLockNow => 'Nu vergrendelen';

  @override
  String get vaultLocked => 'Vergrendeld';

  @override
  String get vaultUnlocked => 'Ontgrendeld';

  @override
  String get vaultNewPassword => 'Nieuw wachtwoord';

  @override
  String get vaultNoDevices => 'Geen apparaten gekoppeld';

  @override
  String get vaultOwnerOnly =>
      'Alleen de eigenaar kan deze vergrendelde map openen';

  @override
  String get vaultPassword => 'Wachtwoord';

  @override
  String get vaultPasswordChanged => 'Wachtwoord gewijzigd';

  @override
  String get vaultPasswordConfirm => 'Wachtwoord bevestigen';

  @override
  String vaultPasswordHint(int min) {
    return 'Kies een sterk wachtwoord van minstens $min tekens. Je hebt het nodig om de map te openen.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Er zijn $count onversleutelde bestanden gevonden in deze map',
      one: 'Er is 1 onversleuteld bestand gevonden in deze map',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'De map is alleen-lezen totdat dit klaar is.';

  @override
  String get vaultRevokeDeviceBody =>
      'Dit apparaat kan de map niet meer biometrisch ontgrendelen.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return '\"$name\" intrekken?';
  }

  @override
  String get vaultRootName => 'Vergrendelde map';

  @override
  String get vaultRotateKey => 'Herstelsleutel vernieuwen';

  @override
  String get vaultRotateKeyAction => 'Nieuwe sleutel aanmaken';

  @override
  String get vaultRotateKeyHint => 'De oude herstelsleutel werkt dan niet meer';

  @override
  String get vaultSetPassword => 'Stel een wachtwoord in';

  @override
  String get vaultSettings => 'Instellingen vergrendelde map';

  @override
  String get errInsufficientStorage =>
      'De server heeft geen opslagruimte meer. Maak ruimte vrij op de server en probeer het opnieuw.';

  @override
  String get errVaultCorrupt =>
      'Deze map is beschadigd en kan niet worden gelezen. Neem contact op met de beheerder.';

  @override
  String get vaultPasswordNeededTitle =>
      'Voer het wachtwoord van de map in om door te gaan';

  @override
  String get mapTruncated =>
      'Alleen de nieuwste 50.000 plaatsen worden getoond';

  @override
  String get addToFavorites => 'Toevoegen aan favorieten';

  @override
  String get removeFromFavorites => 'Verwijderen uit favorieten';

  @override
  String get favoritesFolders => 'Mappen';

  @override
  String get favoritesCardHint =>
      'Foto\'s, video\'s en mappen die je hebt gemarkeerd';

  @override
  String get linkedFolders => 'Gekoppelde mappen';

  @override
  String get folderMissing => 'Ontbreekt';

  @override
  String get folderMissingHint => 'Deze map bestaat niet meer.';

  @override
  String get removeLink => 'Koppeling verwijderen';

  @override
  String get removeLinkConfirm =>
      'De map blijft waar hij is; alleen de koppeling met dit album wordt verwijderd. Los toegevoegde foto\'s blijven in het album.';

  @override
  String get linkRemoved => 'Koppeling verwijderd';

  @override
  String get albumFolderModeTitle => 'Hoe wil je de mappen toevoegen';

  @override
  String get albumFolderLink =>
      'Map koppelen (nieuwe foto\'s verschijnen automatisch)';

  @override
  String get albumFolderSnapshot => 'Alleen huidige foto\'s';

  @override
  String get albumIncludeSubfolders => 'Submappen meenemen';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mappen gekoppeld aan het album',
      one: '1 map gekoppeld aan het album',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Toegevoegd aan favorieten';

  @override
  String get favoritesRemovedFolders => 'Verwijderd uit favorieten';

  @override
  String get favoritesFoldersEmptyHint =>
      'Tik op het hartje bij een foto of map om die hier toe te voegen.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'Deze server draait PhotoRack $version, ouder dan de $min die deze app nodig heeft. Sommige functies werken mogelijk niet. Vraag de beheerder de server bij te werken.';
  }

  @override
  String get serverApiNewerWarning =>
      'Deze server gebruikt een nieuwere API dan deze app begrijpt. Werk de app bij.';

  @override
  String get storageUnavailableWarning =>
      'De server heeft op dit moment geen toegang tot de fotobibliotheek. Bladeren kan mislukken en er kan niets worden gewijzigd totdat een beheerder het oplost.';

  @override
  String get serverBuildLabel => 'Serverbuild';

  @override
  String get folderCoverMenu => 'Gebruiken als mapomslag';

  @override
  String get folderCoverTitle => 'Gebruiken als mapomslag';

  @override
  String get folderCoverHint =>
      'Kies de map die deze foto moet vertegenwoordigen. Elke map op deze tak kan hem gebruiken, tot aan de top van de ruimte.';

  @override
  String get folderCoverCurrent => 'huidig';

  @override
  String get folderCoverNone =>
      'Je kunt de omslag van geen enkele map op deze tak wijzigen.';

  @override
  String folderCoverSet(String name) {
    return 'Deze foto is nu de omslag van \"$name\"';
  }

  @override
  String get folderCoverReset => 'Automatische omslag gebruiken';

  @override
  String folderCoverResetDone(String name) {
    return '\"$name\" gebruikt weer de automatische omslag';
  }

  @override
  String get findAlbum => 'Album zoeken';

  @override
  String get backupCameraHint =>
      'Foto\'s en video\'s gemaakt met de camera (aanbevolen)';

  @override
  String get backupAllPhotosHint =>
      'Alles op de telefoon: ook screenshots, afbeeldingen uit Viber, WhatsApp en andere apps, en downloads';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Geüpload: $uploaded · Al op de server: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return '$count bestanden uploaden?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '$send foto\'s en video\'s van deze telefoon staan niet op de server en worden geüpload. Nog $placed staan al op de server; die worden alleen in de back-upmap gezet, zonder upload.\n\nAls je deze foto\'s al op een andere manier naar de server hebt gekopieerd, annuleer dan en controleer of de kopie in de bibliotheek staat.';
  }

  @override
  String get backupLargeGo => 'Uploaden';

  @override
  String get backupTargetPick => 'Back-upmap';

  @override
  String get backupTargetHere => 'Hier back-uppen';

  @override
  String get backupTargetPersonalOnly =>
      'Kies een map in je persoonlijke ruimte';

  @override
  String get backupLayout => 'Submappen';

  @override
  String get backupLayoutYearMonth => 'Jaar en maand (2024/05)';

  @override
  String get backupLayoutYear => 'Jaar (2024)';

  @override
  String get backupLayoutNone => 'Geen, alles in één map';

  @override
  String get backupLayoutHint =>
      'Geldt voor nieuwe uploads; al geback-upte bestanden blijven waar ze zijn.';

  @override
  String get viewerShowTools => 'Hulpmiddelen tonen';

  @override
  String get viewerOpenRaw => 'RAW-bestand openen';

  @override
  String get viewerBackFromRaw => 'Terug naar de foto';

  @override
  String get viewerHideTools => 'Hulpmiddelen verbergen';

  @override
  String get accountsTitle => 'Servers en accounts';

  @override
  String get accountAdd => 'Server of account toevoegen';

  @override
  String get accountSignedOut => 'Afgemeld: tik om aan te melden';

  @override
  String get accountBackupHere => 'De telefoonback-up gaat hierheen';

  @override
  String get accountRemove => 'Verwijderen van deze telefoon';

  @override
  String accountRemoveConfirm(String name, String url) {
    return '$name ($url) van deze telefoon verwijderen? Je wordt afgemeld en de registratie van wat deze telefoon daar heeft geback-upt wordt vergeten. Op de server wordt niets verwijderd.';
  }

  @override
  String get accountSignInThere => 'Daar aanmelden';

  @override
  String get changeAddress => 'Adres wijzigen';

  @override
  String get changeAddressHint =>
      'Het nieuwe adres van deze server, bijvoorbeeld na een domeinwijziging. Aanmelding, back-up en instellingen blijven behouden.';

  @override
  String get addressChanged => 'Adres gewijzigd';

  @override
  String get addressUnreachable =>
      'Op dit adres antwoordt geen PhotoRack-server.';

  @override
  String get addressOtherServer =>
      'Dit adres leidt naar een andere PhotoRack-server. Je kunt hem als ander account toevoegen.';

  @override
  String get addressCannotVerify =>
      'Er kan niet worden gecontroleerd of dit dezelfde server is (PhotoRack 1.6.0 of nieuwer is nodig en het oude adres moet nog antwoorden). Je kunt in plaats daarvan aanmelden op het nieuwe adres.';

  @override
  String get backupServer => 'Back-up naar';

  @override
  String get backupServerPick => 'Welke server ontvangt de telefoonback-up?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Ingesteld in $name: schakel naar dat account om het te wijzigen';
  }

  @override
  String get personUsePhoto => 'Als foto van de persoon gebruiken';

  @override
  String get personPhotoSet => 'Foto ingesteld';

  @override
  String get peopleMergeChoose =>
      'Kies de persoon die je wilt behouden. De anderen worden daarmee samengevoegd.';

  @override
  String get peopleMergeInto => 'Samenvoegen met een andere persoon';

  @override
  String get peopleMergeSelected => 'Selectie samenvoegen';

  @override
  String get peopleSelect => 'Selecteren';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by noemt deze persoon $name';
  }

  @override
  String get personNameUse => 'Naam gebruiken';

  @override
  String get inboxTitle => 'Meldingen';

  @override
  String get inboxEmpty => 'Geen meldingen.';

  @override
  String get inboxMarkAll => 'Alles als gelezen markeren';

  @override
  String get inboxClear => 'Wissen';

  @override
  String inboxShare(String by, String name) {
    return '$by heeft de map $name met je gedeeld';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by heeft het album $name met je gedeeld';
  }

  @override
  String get inboxNewPeople => 'Er zijn nieuwe personen in je foto\'s gevonden';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by heeft foto\'s aan $name toegevoegd';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Je link $name is geopend';
  }

  @override
  String get twoStepChoose => 'Hoe wilt u de codes ontvangen?';

  @override
  String get twoStepApp => 'Authenticator-app';

  @override
  String get twoStepAppHint =>
      'Een code uit een app zoals Aegis of Google Authenticator. Het veiligst; nodig voor volledige toegang.';

  @override
  String get twoStepEmail => 'E-mail';

  @override
  String get twoStepEmailHint =>
      'Bij elke aanmelding krijgt u een code per e-mail.';

  @override
  String get twoStepEmailIntro =>
      'Bij elke aanmelding wordt een code van 6 cijfers naar dit adres gestuurd.';

  @override
  String get twoStepAddress => 'E-mailadres';

  @override
  String get twoStepSendCode => 'Code sturen';

  @override
  String twoStepSent(String addr) {
    return 'We hebben een code naar $addr gestuurd.';
  }

  @override
  String get twoStepSendAgain => 'Opnieuw sturen';

  @override
  String twoStepLoginHint(String addr) {
    return 'We hebben een code van 6 cijfers naar $addr gestuurd. Vul die hier in, of een herstelcode.';
  }

  @override
  String get twoStepMailWait =>
      'Er is net een code gestuurd: kijk in uw e-mail (en de spammap).';

  @override
  String get twoStepMailFailed =>
      'De code kon niet per e-mail worden verstuurd. Probeer het zo opnieuw of gebruik een herstelcode.';

  @override
  String twoStepOnEmail(String addr) {
    return 'Verificatie in twee stappen staat aan: de codes gaan naar $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'Volledige toegang vereist de authenticator-app: codes per e-mail zijn niet genoeg. Zet verificatie in twee stappen uit en stel die opnieuw in met de app.';

  @override
  String get vaultLockOnLeave => 'Bij verlaten (vraagt elke keer)';

  @override
  String get vaultLocksOnLeave => 'Vergrendelt bij verlaten';

  @override
  String get vaultPinTitle => 'Pincode of patroon';

  @override
  String get vaultPinOffHint =>
      'Deze vergrendelde map op dit apparaat openen met een eigen pincode of patroon';

  @override
  String get vaultPinOnPin => 'Aan: pincode op dit apparaat';

  @override
  String get vaultPinOnPattern => 'Aan: patroon op dit apparaat';

  @override
  String get vaultPinKindPin => 'Pincode';

  @override
  String get vaultPinKindPattern => 'Patroon';

  @override
  String get vaultPinEnter => 'Voer een pincode in (minstens 4 cijfers)';

  @override
  String get vaultPinRepeat => 'Voer de pincode opnieuw in';

  @override
  String get vaultPatternDraw => 'Teken een patroon (minstens 4 punten)';

  @override
  String get vaultPatternRepeat => 'Teken het patroon opnieuw';

  @override
  String get vaultPinMismatch => 'Ze komen niet overeen. Probeer het opnieuw.';

  @override
  String get vaultPatternTooShort => 'Verbind minstens 4 punten.';

  @override
  String get vaultPinSetupHint =>
      'Alleen voor deze vergrendelde map op dit apparaat. Na 5 foute pogingen wordt hij verwijderd en is het wachtwoord nodig.';

  @override
  String get vaultPinEnabled => 'Ontgrendelen met pincode staat aan';

  @override
  String get vaultPinDisabled => 'Ontgrendelen met pincode staat uit';

  @override
  String vaultPinWrong(int n) {
    return 'Fout. Resterende pogingen: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Te veel foute pogingen: ontgrendel met het wachtwoord en stel de pincode opnieuw in.';

  @override
  String get vaultUsePin => 'Pincode gebruiken';

  @override
  String get vaultUsePattern => 'Patroon gebruiken';

  @override
  String get vaultPinUnlockHint => 'Voer de pincode in';

  @override
  String get vaultPatternUnlockHint => 'Teken het patroon';

  @override
  String get castToTv => 'Casten naar tv';

  @override
  String get castChooseTv => 'Kies een tv';

  @override
  String get castSearching => 'Zoeken naar tv\'s…';

  @override
  String get castNoneFound =>
      'Nog geen tv gevonden. Controleer of de tv aanstaat, op hetzelfde wifi-netwerk zit als de telefoon en of er geen VPN actief is.';

  @override
  String get castUnavailable =>
      'Casten kon niet worden gestart. Controleer of Google Play-services geïnstalleerd en up-to-date is.';

  @override
  String castShowingOn(String name) {
    return 'Wordt getoond op $name';
  }

  @override
  String get castStop => 'Casten stoppen';

  @override
  String get castPreparing => 'Video wordt voorbereid voor de tv…';

  @override
  String get castUnsupported => 'Dit bestand kan niet op de tv worden getoond';

  @override
  String get castFailed => 'Kon niet naar de tv worden verzonden';

  @override
  String get castConnectFailed => 'Kon geen verbinding maken met de tv';

  @override
  String get castPlay => 'Afspelen';

  @override
  String get castPause => 'Pauzeren';

  @override
  String get castBack10 => '10 seconden terug';

  @override
  String get castForward10 => '10 seconden vooruit';

  @override
  String inboxBackupFailed(String name) {
    return 'De back-up $name is mislukt';
  }

  @override
  String get themeColors => 'Kleuren';

  @override
  String get themeHint =>
      'De kleuren horen bij je account: ze zijn hetzelfde in elke browser en in de app. De rest past zich aan zodat alles leesbaar blijft. Een foto bekijken blijft donker.';

  @override
  String get loginPicMenu => 'Op de aanmeldpagina gebruiken';

  @override
  String get loginPicConfirm =>
      'Iedereen die de aanmeldpagina opent ziet deze foto, ook zonder account.';

  @override
  String get loginPicSet => 'De afbeelding staat op de aanmeldpagina';

  @override
  String get themeOwnAccent => 'Eigen hoofdkleur';

  @override
  String get themeOwnBgLight => 'Achtergrond in lichte modus';

  @override
  String get themeOwnBgDark => 'Achtergrond in donkere modus';

  @override
  String get themeNameGreen => 'Groen';

  @override
  String get themeNameOcean => 'Oceaan';

  @override
  String get themeNameViolet => 'Violet';

  @override
  String get themeNameRose => 'Roze';

  @override
  String get themeNameTerracotta => 'Terracotta';

  @override
  String get themeNameGold => 'Goud';

  @override
  String get themeNameGraphite => 'Grafiet';

  @override
  String get colorHue => 'Tint';

  @override
  String get colorSaturation => 'Verzadiging';

  @override
  String get colorLightness => 'Lichtheid';

  @override
  String get shareSaveIn => 'Nieuwe foto\'s worden opgeslagen in';

  @override
  String get shareSaveHere => 'Hier opslaan';

  @override
  String get shareSaveHint =>
      'Wat al op de server staat, wordt niet opnieuw geüpload.';

  @override
  String get shareNoAlbum => 'Alleen opslaan, zonder album';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items staan op de server',
      one: '1 item staat op de server',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items stonden al in het album',
      one: '1 item stond al in het album',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items zijn niet toegevoegd',
      one: '1 item is niet toegevoegd',
    );
    return '$_temp0: al in het album, of de eigenaar kan de map waarin ze staan niet zien.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Dit album is van $name. Het toont alleen foto\'s die $name kan zien. Sla ze daarom op in een map waar jullie allebei toegang toe hebben.';
  }

  @override
  String get sharePickFolder => 'Map kiezen';

  @override
  String get shareOpenAlbum => 'Album openen';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Locatie van foto\'s herstellen $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Foto\'s op de server met herstelde locatie: $count';
  }
}
