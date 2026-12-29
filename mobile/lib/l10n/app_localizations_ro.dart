// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Romanian Moldavian Moldovan (`ro`).
class AppLocalizationsRo extends AppLocalizations {
  AppLocalizationsRo([String locale = 'ro']) : super(locale);

  @override
  String get languageName => 'Română';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Anulează';

  @override
  String get back => 'Înapoi';

  @override
  String get retry => 'Reîncearcă';

  @override
  String get save => 'Salvează';

  @override
  String get delete => 'Șterge';

  @override
  String get create => 'Creează';

  @override
  String get copy => 'Copiază';

  @override
  String get copied => 'Copiat';

  @override
  String get share => 'Partajează';

  @override
  String get rename => 'Redenumește';

  @override
  String get edit => 'Editează';

  @override
  String get more => 'Mai multe';

  @override
  String get info => 'Informații';

  @override
  String get done => 'Gata';

  @override
  String get never => 'Niciodată';

  @override
  String get select => 'Selectează';

  @override
  String get selectAll => 'Selectează tot';

  @override
  String get reset => 'Resetează';

  @override
  String get discard => 'Renunță';

  @override
  String get continueLabel => 'Continuă';

  @override
  String get verify => 'Verifică';

  @override
  String get date => 'Dată';

  @override
  String get folder => 'Dosar';

  @override
  String get location => 'Locație';

  @override
  String get dimensions => 'Detalii';

  @override
  String get version => 'Versiune';

  @override
  String get admin => 'administrator';

  @override
  String selectedCount(int count) {
    return '$count selectate';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente',
      few: '$count elemente',
      one: '1 element',
      zero: 'Gol',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de dosare',
      few: '$count dosare',
      one: '$count dosar',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de zile',
      few: '$count zile',
      one: '1 zi',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Cronologie';

  @override
  String get navFolders => 'Dosare';

  @override
  String get navBackup => 'Backup';

  @override
  String get navMore => 'Mai multe';

  @override
  String get errNetwork =>
      'Serverul nu poate fi accesat. Verificați conexiunea și adresa serverului.';

  @override
  String get errGeneric => 'A apărut o eroare.';

  @override
  String get errForbidden => 'Nu aveți permisiunea să faceți acest lucru.';

  @override
  String get errNotFound => 'Negăsit.';

  @override
  String get errQuota => 'Cota de stocare a fost depășită.';

  @override
  String get errUnsupported => 'Acest tip de fișier nu este acceptat.';

  @override
  String errTooMany(int seconds) {
    return 'Prea multe încercări. Încercați din nou peste $seconds s.';
  }

  @override
  String get errIpBlocked =>
      'Această adresă este blocată de administratorul serverului.';

  @override
  String get errIpNotAllowed =>
      'Acest cont nu poate fi folosit de la această adresă. Adresele permise se setează în aplicația web.';

  @override
  String get errCaptcha =>
      'Verificarea la conectare a eșuat. Încercați din nou.';

  @override
  String get errInvalidName =>
      'Nume nevalid. Nu folosiți „/” sau un punct la început.';

  @override
  String get errInvalidUrl => 'Introduceți o adresă de server validă.';

  @override
  String get errNoToken => 'Serverul nu a returnat un token de sesiune.';

  @override
  String get errGalleryPermission =>
      'Accesul la biblioteca foto a fost refuzat. Permiteți-l în setările sistemului.';

  @override
  String get galleryLimitedTitle => 'Aplicația nu vede toate fotografiile';

  @override
  String get galleryLimitedText =>
      'Android îi dă doar fotografiile selectate sau niciuna. Pentru a alege albume și a copia totul, permiteți toate fotografiile: Permisiuni > Fotografii și videoclipuri > Permiteți tot.';

  @override
  String get connectToServer => 'Conectați-vă la serverul dvs.';

  @override
  String get connectHint => 'Introduceți adresa serverului dvs. PhotoRack.';

  @override
  String get serverUrl => 'Adresa serverului';

  @override
  String get httpWarning =>
      'Această conexiune nu este criptată (http). Parola și fotografiile dvs. pot fi interceptate. Folosiți-o doar într-o rețea locală de încredere.';

  @override
  String get signIn => 'Conectează-te';

  @override
  String get username => 'Nume de utilizator';

  @override
  String get password => 'Parolă';

  @override
  String get showPassword => 'Afișează parola';

  @override
  String get hidePassword => 'Ascunde parola';

  @override
  String get server2faNote => 'Acest server cere autentificare în doi pași.';

  @override
  String get twoFaTitle => 'Autentificare în doi pași';

  @override
  String get twoFaLoginHint =>
      'Introduceți codul de 6 cifre din aplicația de autentificare sau un cod de recuperare.';

  @override
  String get twoFaCodeOrRecovery => 'Cod sau cod de recuperare';

  @override
  String get twoFaCode => 'Cod de 6 cifre';

  @override
  String get twoFaRequiredTitle => 'Configurați autentificarea în doi pași';

  @override
  String get twoFaRequiredBody =>
      'Serverul cere autentificare în doi pași. Configurați-o acum pentru a continua să folosiți PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'Confirmați parola pentru a genera o cheie secretă pentru aplicația de autentificare.';

  @override
  String get twoFaScanInstructions =>
      'Scanați codul QR cu o aplicație de autentificare sau introduceți manual cheia secretă. Apoi introduceți codul de 6 cifre.';

  @override
  String get twoFaSecretLabel => 'Cheie secretă';

  @override
  String get verifyAndEnable => 'Verifică și activează';

  @override
  String get currentPassword => 'Parola actuală';

  @override
  String get recoveryCodesTitle => 'Coduri de recuperare';

  @override
  String get recoveryCodesHint =>
      'Păstrați aceste coduri în siguranță. Fiecare poate fi folosit o singură dată dacă pierdeți accesul la aplicația de autentificare. Nu vor mai fi afișate.';

  @override
  String get recoverySaved => 'Am salvat codurile';

  @override
  String get logout => 'Deconectează-te';

  @override
  String get logoutConfirm => 'Vă deconectați de pe acest dispozitiv?';

  @override
  String get scope => 'Spațiu';

  @override
  String get scopeAll => 'Toate fotografiile';

  @override
  String get scopePersonal => 'Personal';

  @override
  String get scopeShared => 'Partajat';

  @override
  String get search => 'Caută';

  @override
  String get timelineEmpty => 'Încă nu există fotografii';

  @override
  String get timelineEmptyHint =>
      'Încărcați fotografii sau activați backupul pentru a le vedea aici.';

  @override
  String get fastScroller => 'Derulare rapidă';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'acum $years de ani',
      few: 'acum $years ani',
      one: 'acum 1 an',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Toate dosarele';

  @override
  String get newFolder => 'Dosar nou';

  @override
  String get folderName => 'Numele dosarului';

  @override
  String get noSubfolders => 'Aici nu există subdosare';

  @override
  String get folderEmpty => 'Acest dosar este gol';

  @override
  String get folderEmptyHint => 'Încărcați fotografii cu butonul de mai jos.';

  @override
  String get sort => 'Sortează';

  @override
  String get sortDate => 'Dată';

  @override
  String get sortName => 'Nume';

  @override
  String get sortSize => 'Dimensiune';

  @override
  String get ascending => 'crescător';

  @override
  String get descending => 'descrescător';

  @override
  String get upload => 'Încarcă';

  @override
  String get uploadHere => 'Încarcă aici';

  @override
  String get moveTo => 'Mută în...';

  @override
  String get copyTo => 'Copiază în...';

  @override
  String get moveHere => 'Mută aici';

  @override
  String get copyHere => 'Copiază aici';

  @override
  String get shareWithUser => 'Partajează cu un utilizator';

  @override
  String get searchUsers => 'Caută utilizatori';

  @override
  String get alreadySharedWith => 'Partajat cu';

  @override
  String get stopSharing => 'Oprește partajarea';

  @override
  String get permRead => 'Doar citire';

  @override
  String get permWrite => 'Poate edita';

  @override
  String sharedWith(String name) {
    return 'Partajat cu $name';
  }

  @override
  String get createLink => 'Creează un link public';

  @override
  String get manageLinks => 'Linkuri publice';

  @override
  String get linkCreated => 'Linkul a fost creat';

  @override
  String get allowDownload => 'Permite descărcarea';

  @override
  String get linkExpires => 'Expiră';

  @override
  String get linkPasswordOptional => 'Parolă (opțional)';

  @override
  String get passwordProtected => 'Protejat cu parolă';

  @override
  String get noLinks => 'Nu există linkuri publice pentru acest dosar.';

  @override
  String get downloadZip => 'Descarcă ca ZIP';

  @override
  String get preparingZip => 'Se pregătește arhiva ZIP...';

  @override
  String get downloading => 'Se descarcă...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ștergeți $count de elemente?',
      few: 'Ștergeți $count elemente?',
      one: 'Ștergeți 1 element?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return 'Ștergeți „$name”?';
  }

  @override
  String get deleteGoesToTrash =>
      'Elementele sunt mutate în coșul de gunoi și pot fi restabilite.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente mutate în coșul de gunoi',
      few: '$count elemente mutate în coșul de gunoi',
      one: '1 element mutat în coșul de gunoi',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente mutate',
      few: '$count elemente mutate',
      one: '1 element mutat',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente copiate',
      few: '$count elemente copiate',
      one: '1 element copiat',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return 'Eșuate: $count';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente salvate în galerie',
      few: '$count elemente salvate în galerie',
      one: '1 element salvat în galerie',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Salvează pe dispozitiv';

  @override
  String get favorite => 'Favorit';

  @override
  String get showInFolder => 'Afișează în dosar';

  @override
  String get editDate => 'Editează data';

  @override
  String get videoFailed => 'Videoclipul nu a putut fi pregătit pentru redare.';

  @override
  String get videoWatch1080 => 'Vizionare în 1080p';

  @override
  String videoProcessing(int percent) {
    return 'Se pregătește videoclipul... $percent%';
  }

  @override
  String get saveChanges => 'Salvează modificările';

  @override
  String get saveOverwrite => 'Înlocuiește originalul';

  @override
  String get saveOverwriteHint => 'Originalul ajunge în coșul de gunoi.';

  @override
  String get saveCopy => 'Salvează ca copie';

  @override
  String get saveCopyHint => 'Creează un fișier nou lângă original.';

  @override
  String get saving => 'Se salvează...';

  @override
  String get discardChanges => 'Renunțați la modificări?';

  @override
  String get rotateLeft => 'Rotește la stânga';

  @override
  String get rotateRight => 'Rotește la dreapta';

  @override
  String get flipHorizontal => 'Oglindește orizontal';

  @override
  String get flipVertical => 'Oglindește vertical';

  @override
  String get toolRotate => 'Rotire';

  @override
  String get toolCrop => 'Decupare';

  @override
  String get toolAdjust => 'Ajustări';

  @override
  String get cropFree => 'Liber';

  @override
  String get brightness => 'Luminozitate';

  @override
  String get contrast => 'Contrast';

  @override
  String get saturation => 'Saturație';

  @override
  String get mute => 'Fără sunet';

  @override
  String trimLength(String duration) {
    return 'Durată $duration';
  }

  @override
  String get pickMedia => 'Alegeți fotografii și videoclipuri';

  @override
  String get allPhotos => 'Toate fotografiile';

  @override
  String get noDeviceMedia =>
      'Nu există fotografii sau videoclipuri pe acest dispozitiv';

  @override
  String uploadCount(int count) {
    return 'Încarcă ($count)';
  }

  @override
  String get uploading => 'Se încarcă';

  @override
  String get uploadFinished => 'Încărcare finalizată';

  @override
  String uploadingFile(int index, int total) {
    return 'Fișierul $index din $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de erori',
      few: '$count erori',
      one: '1 eroare',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Fă backup pentru acest dispozitiv';

  @override
  String get backupNoAlbums => 'Alegeți albumele pentru backup';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de albume selectate',
      few: '$count albume selectate',
      one: '1 album selectat',
      zero: 'Niciun album selectat',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Albume pentru backup';

  @override
  String get chooseAlbumsHint =>
      'Fotografiile și videoclipurile din albumele selectate sunt încărcate pe serverul dvs.';

  @override
  String get backupTotal => 'Pe dispozitiv';

  @override
  String get backupDone => 'Cu backup';

  @override
  String get backupRemaining => 'Rămase';

  @override
  String get backupNow => 'Fă backup acum';

  @override
  String get backupIdle => 'Pregătit';

  @override
  String get backupCancelled => 'Backup anulat';

  @override
  String get backupFinished => 'Backupul este complet';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de erori',
      few: '$count erori',
      one: '1 eroare',
    );
    return 'Finalizat cu $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Backupul s-a oprit: $reason';
  }

  @override
  String get backupAlreadyRunning => 'Un backup este deja în curs.';

  @override
  String get backupPhaseScanning => 'Se scanează dispozitivul...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Se pregătesc fișierele $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Se compară cu serverul...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Se încarcă $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de fișiere au eșuat',
      few: '$count fișiere au eșuat',
      one: '1 fișier a eșuat',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Setări backup';

  @override
  String get backupWifiOnly => 'Doar prin Wi-Fi';

  @override
  String get backupChargingOnly => 'Doar în timpul încărcării';

  @override
  String get backupIncludeVideos => 'Include videoclipurile';

  @override
  String get backupBackground => 'Backup în fundal';

  @override
  String get backupBackgroundHint =>
      'Rulează periodic chiar și când aplicația este închisă. Sistemul decide momentul exact.';

  @override
  String get backupBatteryTitle => 'Android poate opri backupul';

  @override
  String get backupBatteryText =>
      'Permiteți ca PhotoRack să folosească bateria fără restricții, ca backupul să continue cu ecranul oprit și în fundal.';

  @override
  String get backupBatterySamsung =>
      'Samsung: deschideți și Setări → Baterie → Limite de utilizare în fundal și verificați că PhotoRack nu este în Aplicații în repaus sau Aplicații în repaus profund.';

  @override
  String get backupBatteryAllow => 'Permite';

  @override
  String get backupBatterySettings => 'Setările aplicației';

  @override
  String get deviceName => 'Numele dispozitivului';

  @override
  String get backupTarget => 'Dosar pe server';

  @override
  String get backupFolderName => 'Numele dosarului de backup';

  @override
  String get constraintsNotMet =>
      'Condițiile pentru backup nu sunt îndeplinite';

  @override
  String get notOnWifi => 'Nu sunteți conectat la Wi-Fi.';

  @override
  String get notCharging => 'Dispozitivul nu se încarcă.';

  @override
  String get runAnyway => 'Rulează oricum';

  @override
  String get backupNotifTitle => 'Backup PhotoRack';

  @override
  String get backupNotifChannel => 'Progresul backupului';

  @override
  String backupNotifUploading(int done, int total) {
    return 'Încărcate $done din $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Backup pentru $count de fișiere',
      few: 'Backup pentru $count fișiere',
      one: 'Backup pentru 1 fișier',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count cu backup, $errors eșuate';
  }

  @override
  String get backupNotifFailed =>
      'Backupul s-a oprit. Se va reîncerca mai târziu.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Backupul s-a oprit: $reason. Se va încerca din nou mai târziu.';
  }

  @override
  String get favorites => 'Favorite';

  @override
  String get favoritesEmpty => 'Încă nu există favorite';

  @override
  String get favoritesEmptyHint =>
      'Atingeți inima de pe o fotografie sau un dosar pentru a-l adăuga aici.';

  @override
  String get searchFieldHint => 'Nume de fișier, dosar sau cameră';

  @override
  String get searchHint => 'Căutați după nume sau alegeți un filtru';

  @override
  String get searchNoResults => 'Nu s-a găsit nimic';

  @override
  String get typeImages => 'Fotografii';

  @override
  String get typeVideos => 'Videoclipuri';

  @override
  String get typeAll => 'Toate';

  @override
  String get mediaTypeFilter => 'Tip';

  @override
  String get includeSubfolders => 'Include subfolderele';

  @override
  String get dateRange => 'Interval de date';

  @override
  String get memories => 'Amintiri';

  @override
  String get memoriesEmpty => 'Nicio amintire azi';

  @override
  String get memoriesEmptyHint =>
      'Fotografiile făcute în această zi în anii anteriori apar aici.';

  @override
  String get sharedWithMe => 'Partajate cu mine';

  @override
  String get sharedByMe => 'Partajate de mine';

  @override
  String get sharedEmpty => 'Încă nu este nimic partajat';

  @override
  String get sharedEmptyHint =>
      'Dosarele pe care alte persoane le partajează cu dvs. apar aici.';

  @override
  String get trash => 'Coș de gunoi';

  @override
  String get trashEmpty => 'Coșul de gunoi este gol';

  @override
  String get trashEmptyHint =>
      'Elementele șterse rămân aici până când sunt eliminate definitiv.';

  @override
  String get restore => 'Restabilește';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente restabilite',
      few: '$count elemente restabilite',
      one: '1 element restabilit',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Șterge definitiv';

  @override
  String get emptyTrash => 'Golește coșul de gunoi';

  @override
  String get emptyTrashConfirm =>
      'Ștergeți definitiv tot conținutul coșului de gunoi?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ștergeți definitiv $count de elemente?',
      few: 'Ștergeți definitiv $count elemente?',
      one: 'Ștergeți definitiv 1 element?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'Acțiunea nu poate fi anulată.';

  @override
  String get settings => 'Setări';

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsAccount => 'Cont';

  @override
  String get settingsLibrary => 'Bibliotecă';

  @override
  String get settingsAppearance => 'Aspect';

  @override
  String get settingsStorage => 'Stocare';

  @override
  String get changePassword => 'Schimbă parola';

  @override
  String get newPassword => 'Parolă nouă';

  @override
  String get repeatPassword => 'Repetați parola nouă';

  @override
  String get passwordMin => 'Cel puțin 10 caractere';

  @override
  String get passwordsDiffer => 'Parolele nu se potrivesc';

  @override
  String get passwordChanged =>
      'Parola a fost schimbată. Celelalte sesiuni au fost deconectate.';

  @override
  String get twoFaOn => 'Activată';

  @override
  String get twoFaOff => 'Dezactivată';

  @override
  String get twoFaEnable => 'Activează autentificarea în doi pași';

  @override
  String get twoFaDisable => 'Dezactivează autentificarea în doi pași';

  @override
  String get twoFaDisabled => 'Autentificarea în doi pași a fost dezactivată';

  @override
  String get regenerateRecovery => 'Generează coduri de recuperare noi';

  @override
  String get sessions => 'Sesiuni active';

  @override
  String get thisDevice => 'Acest dispozitiv';

  @override
  String get lastSeen => 'Ultima activitate';

  @override
  String get revoke => 'Deconectează această sesiune';

  @override
  String get visibilityFilter => 'Tipuri de fișiere vizibile';

  @override
  String get visibilityHint =>
      'Fișierele ascunse rămân pe server și nu sunt șterse niciodată. Doar nu sunt afișate.';

  @override
  String visibilityCustom(int count) {
    return 'Extensii vizibile: $count';
  }

  @override
  String get presetAll => 'Toate';

  @override
  String get presetOnlyJpeg => 'Doar JPEG';

  @override
  String get presetNoRaw => 'Fără RAW';

  @override
  String get catImages => 'Imagini';

  @override
  String get catRaw => 'Fotografii RAW';

  @override
  String get catVideos => 'Videoclipuri';

  @override
  String extCount(int visible, int total) {
    return '$visible din $total';
  }

  @override
  String get rawPairs => 'Fotografii cu fișier RAW';

  @override
  String get rawPairsHint =>
      'Când un fișier RAW și un JPEG, HEIC, PNG sau altă imagine au același nume în același dosar, afișează:';

  @override
  String get rawPairsJpeg =>
      'Imaginea (JPEG, HEIC, ...), cu RAW-ul de descărcat';

  @override
  String get rawPairsRaw => 'Fișierul RAW';

  @override
  String get rawPairsBoth => 'Ambele fișiere';

  @override
  String get defaultView => 'Ecranul de start';

  @override
  String get language => 'Limbă';

  @override
  String get theme => 'Temă';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Luminoasă';

  @override
  String get themeDark => 'Întunecată';

  @override
  String get clearCache => 'Golește memoria cache a imaginilor';

  @override
  String get cacheCleared => 'Memoria cache a fost golită';

  @override
  String get resetBackupState => 'Resetează starea backupului';

  @override
  String get resetBackupStateHint =>
      'Uită ce fișiere au avut backup. Fișierele deja aflate pe server sunt detectate din nou, nimic nu se încarcă de două ori.';

  @override
  String get errBadRequest => 'Cerere nevalidă.';

  @override
  String get errUnauthorized =>
      'Sesiunea a expirat sau datele de conectare sunt greșite.';

  @override
  String get errMfaRequired =>
      'Este necesar un cod de autentificare în doi pași.';

  @override
  String get errMfaEnrollment =>
      'Configurați mai întâi autentificarea în doi pași.';

  @override
  String get errConflict =>
      'Conflict: există deja un element cu același nume sau aceeași stare.';

  @override
  String get errTooLarge => 'Fișierul este prea mare.';

  @override
  String get errInternal => 'Eroare de server. Încercați din nou mai târziu.';

  @override
  String get errFacesDisabled =>
      'Recunoașterea facială nu este activată pe server.';

  @override
  String get rightsTitle => 'Permisiuni';

  @override
  String get rightRead => 'Vizualizare și descărcare';

  @override
  String get rightCreate => 'Adăugare de fișiere';

  @override
  String get rightEdit => 'Editare';

  @override
  String get rightMove => 'Mutare și redenumire';

  @override
  String get rightDelete => 'Ștergere';

  @override
  String get rightShare => 'Partajare prin link';

  @override
  String get presetViewer => 'Vizualizator';

  @override
  String get presetContributor => 'Colaborator';

  @override
  String get presetEditor => 'Editor';

  @override
  String get presetManager => 'Manager';

  @override
  String get presetCustom => 'Personalizat';

  @override
  String get traverseOnlyTitle => 'Fără acces la acest dosar';

  @override
  String get traverseOnlyHint =>
      'Puteți continua doar în subdosarele la care aveți acces.';

  @override
  String get noRightsHere => 'Nu aveți voie să faceți acest lucru aici.';

  @override
  String get shareFolderTitle => 'Partajează dosarul';

  @override
  String get shareWithUserTab => 'Utilizator';

  @override
  String get shareWithGroupTab => 'Grup';

  @override
  String get searchGroups => 'Caută grupuri';

  @override
  String get noGroups => 'Nu s-au găsit grupuri';

  @override
  String viaGroup(String name) {
    return 'prin grupul $name';
  }

  @override
  String get shareRightsUpdated => 'Permisiunile au fost actualizate';

  @override
  String groupLabel(String name) {
    return 'Grup: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'de la $owner';
  }

  @override
  String get albums => 'Albume';

  @override
  String get albumsMine => 'Ale mele';

  @override
  String get albumsShared => 'Partajate cu mine';

  @override
  String get albumsEmpty => 'Încă nu există albume';

  @override
  String get albumsEmptyHint =>
      'Creați un album și adăugați fotografii din orice dosar.';

  @override
  String get newAlbum => 'Album nou';

  @override
  String get albumName => 'Numele albumului';

  @override
  String get albumCreated => 'Albumul a fost creat';

  @override
  String get albumEmpty => 'Acest album este gol';

  @override
  String get albumEmptyHint =>
      'Adăugați fotografii din cronologie sau din dosare.';

  @override
  String get addToAlbum => 'Adaugă la album';

  @override
  String get chooseAlbum => 'Alegeți un album';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente adăugate la album',
      few: '$count elemente adăugate la album',
      one: '1 element adăugat la album',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Elimină din album';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente eliminate din album',
      few: '$count elemente eliminate din album',
      one: '1 element eliminat din album',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Eliminați din album? Fișierele rămân neatinse.';

  @override
  String get renameAlbum => 'Redenumește albumul';

  @override
  String get deleteAlbum => 'Șterge albumul';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Ștergeți albumul „$name”? Fișierele rămân neatinse.';
  }

  @override
  String get shareAlbum => 'Partajează albumul';

  @override
  String get albumPublicLink => 'Link public al albumului';

  @override
  String albumOwnerLabel(String name) {
    return 'Proprietar: $name';
  }

  @override
  String get albumPermView => 'Doar vizualizare';

  @override
  String get albumPermWrite => 'Poate adăuga și elimina';

  @override
  String get inAlbums => 'În albume';

  @override
  String get albumDownload => 'Descarcă albumul ca ZIP';

  @override
  String get setAsCover => 'Setează ca copertă';

  @override
  String get coverSet => 'Coperta a fost actualizată';

  @override
  String get people => 'Persoane';

  @override
  String get peopleEmpty => 'Încă nu au fost recunoscute persoane';

  @override
  String get peopleEmptyHint =>
      'Fețele sunt grupate automat după procesarea fotografiilor.';

  @override
  String get personUnnamed => 'Fără nume';

  @override
  String get personSimilarTitle => 'Poate aceeași persoană';

  @override
  String get personSimilarMerge => 'Unește';

  @override
  String get personSimilarNot => 'Nu e';

  @override
  String get peopleShowUnnamed => 'Arată fără nume';

  @override
  String get peopleNoNamed => 'Încă nu există persoane cu nume';

  @override
  String get peopleNoNamedHint =>
      'Dă nume persoanelor ca să le vezi aici. Și celelalte au fost găsite: arată-le cu Arată fără nume.';

  @override
  String get personSortNewest => 'Cele mai noi întâi';

  @override
  String get personSortOldest => 'Cele mai vechi întâi';

  @override
  String get personSortAlbum => 'După album';

  @override
  String get personSortFolder => 'După dosar';

  @override
  String get personNoAlbum => 'În afara albumelor';

  @override
  String get personNoFolder => 'Doar prin albume partajate';

  @override
  String get personGroupOrder => 'Ordinea grupurilor';

  @override
  String get personGroupName => 'După nume';

  @override
  String get personGroupCount => 'Cele cu cele mai multe fotografii întâi';

  @override
  String get renamePerson => 'Setează numele';

  @override
  String get personName => 'Nume';

  @override
  String get mergePerson => 'Combină cu...';

  @override
  String get mergeChoose => 'Alegeți persoana de combinat';

  @override
  String get peopleActionsHint =>
      'Atinge o persoană pentru a-i vedea fotografiile. Ține apăsat pentru a-i da un nume, a o uni sau a o ascunde.';

  @override
  String get mergeDone => 'Persoanele au fost combinate';

  @override
  String mergeConfirm(String source, String target) {
    return 'Combinați „$source” cu „$target”?';
  }

  @override
  String get hidePerson => 'Ascunde această persoană';

  @override
  String get unhidePerson => 'Afișează această persoană';

  @override
  String get showHiddenPeople => 'Afișează ascunse';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de fețe',
      few: '$count fețe',
      one: '1 față',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Fețe din această fotografie';

  @override
  String get assignFace => 'Schimbă persoana';

  @override
  String get assignFaceNew => 'Persoană nouă...';

  @override
  String get unassignFace => 'Elimină de la persoană';

  @override
  String get faceUpdated => 'Fața a fost actualizată';

  @override
  String get noFaces => 'Nu s-au detectat fețe';

  @override
  String get choosePerson => 'Alegeți o persoană';

  @override
  String get places => 'Locuri';

  @override
  String get map => 'Hartă';

  @override
  String get mapEmpty => 'Nicio fotografie cu coordonate GPS';

  @override
  String get placesEmpty => 'Încă nu există locuri';

  @override
  String get placesEmptyHint =>
      'Locurile sunt determinate din coordonatele GPS ale fotografiilor dvs.';

  @override
  String get geonamesAttribution => 'Nume de locuri: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© Contributorii OpenStreetMap';

  @override
  String get openPlaces => 'Răsfoiește după loc';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de fotografii',
      few: '$count fotografii',
      one: '1 fotografie',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de orașe',
      few: '$count orașe',
      one: '1 oraș',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Loc';

  @override
  String get previous => 'Anteriorul';

  @override
  String get next => 'Următorul';

  @override
  String get zoomIn => 'Mărește';

  @override
  String get zoomOut => 'Micșorează';

  @override
  String get zoomFit => 'Potrivește în ecran';

  @override
  String get slideshowPlay => 'Pornește prezentarea';

  @override
  String get slideshowPause => 'Întrerupe prezentarea';

  @override
  String get slideshowInterval => 'Interval prezentare';

  @override
  String secondsN(int n) {
    return '$n s';
  }

  @override
  String get filmstrip => 'Bandă de miniaturi';

  @override
  String get rotated => 'Fotografia a fost rotită';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Închide';

  @override
  String get copiedTo => 'Copiat';

  @override
  String get downloadOriginal => 'Descarcă originalul';

  @override
  String get renamedOk => 'Redenumit';

  @override
  String get dateChanged => 'Data a fost schimbată';

  @override
  String get viewerHelp =>
      'Săgeți: navigare. Spațiu: prezentare sau pauză. Esc: închidere.';

  @override
  String get zoomYears => 'Ani';

  @override
  String get zoomMonths => 'Luni';

  @override
  String get zoomDays => 'Zile';

  @override
  String get timelineZoom => 'Zoom cronologie';

  @override
  String get updateAvailable => 'Este disponibilă o versiune nouă';

  @override
  String updateBody(String version, String current) {
    return 'Versiunea $version este gata de instalare (instalată: $current).';
  }

  @override
  String get updateDownload => 'Descarcă și instalează';

  @override
  String get updateLater => 'Mai târziu';

  @override
  String get checkUpdates => 'Caută actualizări';

  @override
  String get upToDate => 'Aveți cea mai recentă versiune';

  @override
  String get updateDownloading => 'Se descarcă actualizarea...';

  @override
  String get updateVerifyFailed =>
      'Suma de control nu se potrivește. Actualizarea a fost respinsă.';

  @override
  String updateInstallFailed(String reason) {
    return 'Programul de instalare nu a putut fi pornit: $reason';
  }

  @override
  String get updateIosLink => 'Deschide linkul iOS';

  @override
  String get updateUnavailable => 'Serverul nu are nicio aplicație publicată.';

  @override
  String get appVersionLabel => 'Versiunea aplicației';

  @override
  String get updatePermission =>
      'Permiteți instalările din această sursă și încercați din nou.';

  @override
  String moreCount(int count) {
    return 'Încă $count';
  }

  @override
  String get selectionNoRights => 'Unele elemente nu permit această acțiune.';

  @override
  String get reorderKeyboardHint => 'Folosiți tastele săgeată pentru navigare.';

  @override
  String get scopeLibrary => 'Toată biblioteca';

  @override
  String get allUsers => 'Toți utilizatorii';

  @override
  String get allUsersHint => 'Spațiile personale ale tuturor';

  @override
  String get privateSpaceBanner =>
      'Vizualizați spațiul personal al altui utilizator. Această accesare este înregistrată în jurnalul de audit.';

  @override
  String get settingsPrivacy => 'Confidențialitate';

  @override
  String get fullAccessInactiveTitle => 'Accesul complet este inactiv';

  @override
  String get fullAccessInactiveHint =>
      'Contul dvs. are acces complet, dar acesta funcționează doar cât timp autentificarea în doi pași (2FA) este activată. Activați 2FA pentru a-l folosi.';

  @override
  String get fullAccessYouHave => 'Aveți acces complet';

  @override
  String get fullAccessYouHaveHint =>
      'Puteți vedea și modifica spațiile personale ale tuturor utilizatorilor. Accesarea lor este înregistrată în jurnalul de audit.';

  @override
  String get privacyWhoCanSee => 'Cine poate vedea toate spațiile personale';

  @override
  String get privacyWhoCanSeeHint =>
      'Aceste conturi au acces complet la bibliotecă, inclusiv la spațiile personale ale tuturor utilizatorilor.';

  @override
  String get privacyNobody => 'Niciun astfel de cont';

  @override
  String get privacyActive => 'activ';

  @override
  String get privacyDormant => 'inactiv (fără 2FA)';

  @override
  String get backupVaultBlocked =>
      'Backupul este întrerupt: dosarul de backup se află într-un dosar blocat (seif). Alegeți alt dosar de backup.';

  @override
  String get biometricDisabled =>
      'Deblocarea cu amprenta/fața a fost dezactivată';

  @override
  String get biometricEnableBody =>
      'Deblocați acest dosar cu amprenta sau fața pe acest dispozitiv, în loc să introduceți parola. Cheia este păstrată în hardware-ul securizat al acestui dispozitiv și este eliberată doar după autentificarea biometrică.';

  @override
  String get biometricEnableFailed =>
      'Deblocarea biometrică nu a putut fi activată';

  @override
  String get biometricEnableTitle =>
      'Activați deblocarea cu amprenta/fața pe acest dispozitiv?';

  @override
  String get biometricEnabled => 'Deblocarea cu amprenta/fața a fost activată';

  @override
  String get biometricEnabledOnDevice => 'Activată pe acest dispozitiv';

  @override
  String get biometricFailed =>
      'Deblocarea biometrică a eșuat. Folosiți parola.';

  @override
  String get biometricInvalidated =>
      'Datele biometrice s-au schimbat, așa că cheia stocată a fost invalidată. Deblocați cu parola; apoi puteți activa din nou deblocarea biometrică.';

  @override
  String get biometricLockedOut =>
      'Prea multe încercări eșuate. Folosiți parola.';

  @override
  String get biometricOffHint =>
      'Deblocați cu amprenta sau fața pe acest dispozitiv';

  @override
  String biometricPromptTitle(String name) {
    return 'Deblochează $name';
  }

  @override
  String get biometricRevoked =>
      'Acest dispozitiv a fost eliminat din dosar pe server. Deblocați cu parola.';

  @override
  String get biometricUnlock => 'Deblocare cu amprenta / fața';

  @override
  String get compactLayout => 'Aspect compact';

  @override
  String get compactLayoutHint =>
      'Spații mai mici, liste și bare de aplicație mai dense';

  @override
  String confirmDeleteSelection(String summary) {
    return 'Mutați $summary în coșul de gunoi?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'acum $count de zile',
      few: 'acum $count zile',
      one: 'acum 1 zi',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'acum $count de ore',
      few: 'acum $count ore',
      one: 'acum 1 oră',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'acum $count de minute',
      few: 'acum $count minute',
      one: 'acum 1 minut',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Chiar acum';

  @override
  String get deletePermanently => 'Șterge definitiv';

  @override
  String get dontAskAgain => 'Nu mai întreba';

  @override
  String get enable => 'Activează';

  @override
  String get notNow => 'Nu acum';

  @override
  String get encryptNow => 'Criptează acum';

  @override
  String get errUseVaultApi =>
      'Acesta este un dosar blocat; deschideți-l din lista de dosare.';

  @override
  String get errVaultBadSecret => 'Parolă sau cheie de recuperare greșită.';

  @override
  String get errVaultBusy =>
      'Dosarul este în curs de criptare sau decriptare. Încercați din nou după ce se termină.';

  @override
  String get errVaultLocked => 'Dosarul este blocat. Deblocați-l mai întâi.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders și $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de dosare',
      few: '$count dosare',
      one: '1 dosar',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente',
      few: '$count elemente',
      one: '1 element',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Importă ($count)';
  }

  @override
  String get lastUsed => 'Ultima utilizare';

  @override
  String get leavesVaultTitle => 'Elementele vor ieși din dosarul blocat';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count de fotografii decriptate vor fi scrise în afara dosarului blocat și nu vor mai fi protejate de acesta.',
      few:
          '$count fotografii decriptate vor fi scrise în afara dosarului blocat și nu vor mai fi protejate de acesta.',
      one: 'Fotografia decriptată va fi scrisă în afara dosarului blocat și nu va mai fi protejată de acesta.',
    );
    return '$_temp0';
  }

  @override
  String get lockBgImmediately => 'Imediat';

  @override
  String get lockBgOneMinute => 'După 1 minut';

  @override
  String get lockBgServer => 'Urmează timpul limită al serverului';

  @override
  String get lockOnBackground => 'Blochează când aplicația trece în fundal';

  @override
  String get lockThisFolder => 'Blochează acest dosar';

  @override
  String lockFolderTitle(String name) {
    return 'Blochează „$name”';
  }

  @override
  String get lockFolderIntro =>
      'Dosarul devine un seif: conținutul său este criptat pe server și doar dvs. îl puteți deschide.';

  @override
  String get lockConseq1 =>
      'Fotografiile din el dispar din cronologie, căutare, hartă, locuri, persoane, amintiri și favorite.';

  @override
  String get lockConseq2 =>
      'Nu poate fi partajat, nu poate avea linkuri și nu poate fi adăugat la albume. Partajările și linkurile existente trebuie eliminate mai întâi.';

  @override
  String get lockConseq3 =>
      'Administratorii și utilizatorii cu acces complet nu îl pot deschide.';

  @override
  String get lockConseq4 =>
      'Dacă pierdeți atât parola, cât și cheia de recuperare, conținutul nu mai poate fi recuperat.';

  @override
  String get lockConseq5 =>
      'Conținutul existent este criptat în fundal; dosarul este doar pentru citire până la finalizare.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de minute',
      few: '$count minute',
      one: '1 minut',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Parolele nu se potrivesc';

  @override
  String get recoveryKey => 'Cheie de recuperare';

  @override
  String get recoveryKeyExplain =>
      'Această cheie de recuperare deblochează dosarul dacă uitați parola. Este afișată o singură dată. Păstrați-o într-un loc sigur, în afara acestui telefon.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'Cheie de recuperare PhotoRack pentru „$name”';
  }

  @override
  String get recoveryKeySavedConfirm => 'Am salvat cheia de recuperare';

  @override
  String get recoveryKeyTitle => 'Cheie de recuperare';

  @override
  String get required => 'Obligatoriu';

  @override
  String get revokeAccess => 'Revocă';

  @override
  String get revokeOthersAction => 'Deconectează toate celelalte sesiuni';

  @override
  String get revokeOthersBody =>
      'Toate celelalte dispozitive și browsere conectate la contul dvs. vor trebui să se conecteze din nou.';

  @override
  String get revokeOthersTitle => 'Deconectați toate celelalte sesiuni?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de sesiuni deconectate',
      few: '$count sesiuni deconectate',
      one: '1 sesiune deconectată',
      zero: 'Nu era activă nicio altă sesiune',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Rulează în fundal';

  @override
  String get saveFile => 'Salvează fișierul';

  @override
  String get sessionApiClient => 'Client API';

  @override
  String get sessionApp => 'Aplicația PhotoRack';

  @override
  String sessionAppOn(String device) {
    return 'Aplicația PhotoRack pe $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser pe $os';
  }

  @override
  String get sessionWeb => 'Browser web';

  @override
  String get strengthEmpty => 'Introduceți o parolă';

  @override
  String get strengthWeak => 'Slabă';

  @override
  String get strengthFair => 'Acceptabilă';

  @override
  String get strengthGood => 'Bună';

  @override
  String get strengthStrong => 'Puternică';

  @override
  String get unlock => 'Deblochează';

  @override
  String unlockTitle(String name) {
    return 'Deblochează „$name”';
  }

  @override
  String get unlockWithBiometrics => 'Folosește amprenta / fața';

  @override
  String get usePassword => 'Folosește parola';

  @override
  String get useRecoveryKey => 'Folosește cheia de recuperare';

  @override
  String get vaultAutoLock => 'Blocare automată';

  @override
  String get vaultAutoLockHint =>
      'Se blochează după această perioadă de inactivitate';

  @override
  String vaultAutoLockIn(String time) {
    return 'Blocare automată în $time';
  }

  @override
  String get vaultChangePassword => 'Schimbă parola';

  @override
  String get vaultCreating => 'Se blochează dosarul...';

  @override
  String get vaultCurrentPassword => 'Parola actuală';

  @override
  String get vaultDecryptAction => 'Decriptează';

  @override
  String get vaultDecryptBody =>
      'Tot conținutul este decriptat, iar dosarul devine din nou un dosar normal. Va fi din nou vizibil pentru persoanele cu care este partajat și pentru indexare.';

  @override
  String get vaultDecryptHint => 'Transformă-l înapoi într-un dosar normal';

  @override
  String get vaultDecryptTitle =>
      'Decriptează și deblochează definitiv dosarul';

  @override
  String get vaultDecrypted => 'Dosarul este din nou un dosar normal';

  @override
  String get vaultDecrypting => 'Se decriptează...';

  @override
  String get vaultDeleteConfirmBody =>
      'Elementele șterse dintr-un dosar blocat NU sunt mutate în coșul de gunoi. Acțiunea nu poate fi anulată.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'Ștergeți definitiv $summary?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '„$name” și TOT conținutul său vor fi distruse. Nu există coș de gunoi și nici cale de întoarcere.';
  }

  @override
  String get vaultDeleteFinalTitle =>
      'Ștergeți pentru totdeauna dosarul blocat?';

  @override
  String get vaultDeleteHint => 'Distruge dosarul și tot ce conține';

  @override
  String get vaultDeleteNameMismatch => 'Numele nu se potrivește';

  @override
  String get vaultDeleteTitle => 'Șterge definitiv';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Introduceți „$name” pentru a confirma';
  }

  @override
  String vaultDeleted(String summary) {
    return 'Șters definitiv: $summary';
  }

  @override
  String get vaultDeletedForever => 'Dosarul blocat a fost șters';

  @override
  String get vaultDevices => 'Dispozitive cu deblocare biometrică';

  @override
  String get vaultEmpty => 'Acest dosar blocat este gol';

  @override
  String get vaultEmptyHint =>
      'Încărcați fotografii sau importați-le din bibliotecă.';

  @override
  String get vaultEncrypting => 'Se criptează...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary vor fi decriptate în $dest. Nu vor mai fi protejate.';
  }

  @override
  String get vaultExportCopy => 'Copiază în afară';

  @override
  String get vaultExportHere => 'Exportă aici';

  @override
  String get vaultExportMove => 'Mută în afară';

  @override
  String get vaultExportOut => 'Exportă în bibliotecă...';

  @override
  String get vaultExportTo => 'Exportă în dosar';

  @override
  String get vaultExportToDevice => 'Salvează în galeria dispozitivului';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente exportate',
      few: '$count elemente exportate',
      one: '1 element exportat',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Se exportă...';

  @override
  String get vaultImportCopy => 'Copiază (păstrează originalul)';

  @override
  String get vaultImportCopyHint => 'Originalul necriptat rămâne în bibliotecă';

  @override
  String get vaultImportFromLibrary => 'Importă din bibliotecă';

  @override
  String get vaultImportMove => 'Mută (recomandat)';

  @override
  String get vaultImportMoveHint => 'Originalul este eliminat din bibliotecă';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importă $count de elemente',
      few: 'Importă $count elemente',
      one: 'Importă 1 element',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente importate',
      few: '$count elemente importate',
      one: '1 element importat',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Se importă...';

  @override
  String get vaultJobFailed => 'Operațiunea a eșuat';

  @override
  String get vaultLockFolderAction => 'Blochează dosarul';

  @override
  String get vaultLockNow => 'Blochează acum';

  @override
  String get vaultLocked => 'Blocat';

  @override
  String get vaultUnlocked => 'Deblocat';

  @override
  String get vaultNewPassword => 'Parolă nouă';

  @override
  String get vaultNoDevices => 'Niciun dispozitiv înregistrat';

  @override
  String get vaultOwnerOnly =>
      'Doar proprietarul poate deschide acest dosar blocat';

  @override
  String get vaultPassword => 'Parolă';

  @override
  String get vaultPasswordChanged => 'Parola a fost schimbată';

  @override
  String get vaultPasswordConfirm => 'Confirmați parola';

  @override
  String vaultPasswordHint(int min) {
    return 'Alegeți o parolă puternică de cel puțin $min caractere. Veți avea nevoie de ea pentru a deschide dosarul.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'În acest dosar au fost găsite $count de fișiere necriptate',
      few: 'În acest dosar au fost găsite $count fișiere necriptate',
      one: 'În acest dosar a fost găsit 1 fișier necriptat',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'Dosarul este doar pentru citire până la finalizare.';

  @override
  String get vaultRevokeDeviceBody =>
      'Acest dispozitiv nu va mai putea debloca dosarul biometric.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'Revocați „$name”?';
  }

  @override
  String get vaultRootName => 'Dosar blocat';

  @override
  String get vaultRotateKey => 'Înlocuiește cheia de recuperare';

  @override
  String get vaultRotateKeyAction => 'Creează o cheie nouă';

  @override
  String get vaultRotateKeyHint =>
      'Vechea cheie de recuperare nu va mai funcționa';

  @override
  String get vaultSetPassword => 'Setați o parolă';

  @override
  String get vaultSettings => 'Setările dosarului blocat';

  @override
  String get errInsufficientStorage =>
      'Serverul nu mai are spațiu de stocare. Eliberați spațiu pe server și încercați din nou.';

  @override
  String get errVaultCorrupt =>
      'Acest dosar este deteriorat și nu poate fi citit. Contactați administratorul.';

  @override
  String get vaultPasswordNeededTitle =>
      'Introduceți parola dosarului pentru a continua';

  @override
  String get mapTruncated => 'Sunt afișate doar cele mai noi 50.000 de locuri';

  @override
  String get addToFavorites => 'Adaugă la favorite';

  @override
  String get removeFromFavorites => 'Elimină din favorite';

  @override
  String get favoritesFolders => 'Dosare';

  @override
  String get favoritesCardHint =>
      'Fotografii, videoclipuri și dosare marcate de dvs.';

  @override
  String get linkedFolders => 'Dosare conectate';

  @override
  String get folderMissing => 'Lipsește';

  @override
  String get folderMissingHint => 'Acest dosar nu mai există.';

  @override
  String get removeLink => 'Elimină conexiunea';

  @override
  String get removeLinkConfirm =>
      'Dosarul rămâne unde este; se elimină doar conexiunea cu acest album. Fotografiile adăugate individual rămân în album.';

  @override
  String get linkRemoved => 'Conexiunea a fost eliminată';

  @override
  String get albumFolderModeTitle => 'Cum se adaugă dosarele';

  @override
  String get albumFolderLink =>
      'Conectează dosarul (fotografiile noi apar automat)';

  @override
  String get albumFolderSnapshot => 'Doar fotografiile actuale';

  @override
  String get albumIncludeSubfolders => 'Include subdosarele';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de dosare conectate la album',
      few: '$count dosare conectate la album',
      one: '1 dosar conectat la album',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Adăugat la favorite';

  @override
  String get favoritesRemovedFolders => 'Eliminat din favorite';

  @override
  String get favoritesFoldersEmptyHint =>
      'Atingeți inima de pe o fotografie sau un dosar pentru a-l adăuga aici.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'Acest server rulează PhotoRack $version, mai veche decât versiunea $min necesară acestei aplicații. Unele funcții pot să nu meargă. Cereți administratorului să actualizeze serverul.';
  }

  @override
  String get serverApiNewerWarning =>
      'Acest server folosește un API mai nou decât înțelege această aplicație. Actualizați aplicația.';

  @override
  String get storageUnavailableWarning =>
      'Serverul nu poate accesa momentan biblioteca foto. Răsfoirea poate eșua și nu se poate modifica nimic până când un administrator nu remediază problema.';

  @override
  String get serverBuildLabel => 'Versiunea serverului';

  @override
  String get folderCoverMenu => 'Folosește ca copertă a dosarului';

  @override
  String get folderCoverTitle => 'Folosește ca copertă a dosarului';

  @override
  String get folderCoverHint =>
      'Alegeți dosarul pe care trebuie să-l reprezinte această fotografie. Orice dosar de pe ramura sa o poate folosi, până la vârful spațiului.';

  @override
  String get folderCoverCurrent => 'actuală';

  @override
  String get folderCoverNone =>
      'Nu puteți schimba coperta niciunui dosar de pe această ramură.';

  @override
  String folderCoverSet(String name) {
    return 'Această fotografie este acum coperta pentru „$name”';
  }

  @override
  String get folderCoverReset => 'Folosește coperta automată';

  @override
  String folderCoverResetDone(String name) {
    return '„$name” folosește din nou coperta automată';
  }

  @override
  String get findAlbum => 'Găsește un album';

  @override
  String get backupCameraHint =>
      'Fotografii și videoclipuri făcute cu camera (recomandat)';

  @override
  String get backupAllPhotosHint =>
      'Tot de pe telefon: inclusiv capturi de ecran, imagini din Viber, WhatsApp și alte aplicații, precum și descărcările';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Încărcate: $uploaded · Deja pe server: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return 'Încărcați $count fișiere?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '$send fotografii și videoclipuri de pe acest telefon nu sunt pe server și vor fi încărcate. Alte $placed sunt deja pe server; vor fi doar puse în dosarul de backup, fără încărcare.\n\nDacă ați copiat deja aceste fotografii pe server în alt mod, anulați și verificați că copia este în bibliotecă.';
  }

  @override
  String get backupLargeGo => 'Încarcă';

  @override
  String get backupTargetPick => 'Dosar de backup';

  @override
  String get backupTargetHere => 'Salvează aici';

  @override
  String get backupTargetPersonalOnly =>
      'Alegeți un dosar din spațiul personal';

  @override
  String get backupLayout => 'Subdosare';

  @override
  String get backupLayoutYearMonth => 'An și lună (2024/05)';

  @override
  String get backupLayoutYear => 'An (2024)';

  @override
  String get backupLayoutNone => 'Fără, totul într-un dosar';

  @override
  String get backupLayoutHint =>
      'Se aplică încărcărilor noi; fișierele deja salvate rămân unde sunt.';

  @override
  String get viewerShowTools => 'Arată instrumentele';

  @override
  String get viewerOpenRaw => 'Deschide fișierul RAW';

  @override
  String get viewerBackFromRaw => 'Înapoi la fotografie';

  @override
  String get viewerHideTools => 'Ascunde instrumentele';

  @override
  String get accountsTitle => 'Servere și conturi';

  @override
  String get accountAdd => 'Adaugă un server sau un cont';

  @override
  String get accountSignedOut => 'Deconectat: atinge pentru a te conecta';

  @override
  String get accountBackupHere => 'Backupul telefonului merge aici';

  @override
  String get accountRemove => 'Elimină de pe acest telefon';

  @override
  String accountRemoveConfirm(String name, String url) {
    return 'Elimini $name ($url) de pe acest telefon? Vei fi deconectat, iar evidența a ce a salvat acest telefon acolo va fi uitată. Nimic nu se șterge pe server.';
  }

  @override
  String get accountSignInThere => 'Conectează-te acolo';

  @override
  String get changeAddress => 'Schimbă adresa';

  @override
  String get changeAddressHint =>
      'Noua adresă a acestui server, de exemplu după o schimbare de domeniu. Conectarea, backupul și setările rămân.';

  @override
  String get addressChanged => 'Adresa a fost schimbată';

  @override
  String get addressUnreachable =>
      'Niciun server PhotoRack nu răspunde la această adresă.';

  @override
  String get addressOtherServer =>
      'Această adresă duce la un alt server PhotoRack. Îl poți adăuga ca alt cont.';

  @override
  String get addressCannotVerify =>
      'Nu se poate verifica dacă este același server (este nevoie de PhotoRack 1.6.0 sau mai nou, iar adresa veche trebuie să mai răspundă). Te poți conecta în schimb la noua adresă.';

  @override
  String get backupServer => 'Backup către';

  @override
  String get backupServerPick => 'Ce server primește backupul telefonului?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Se setează în $name: comută la acel cont pentru a-l schimba';
  }

  @override
  String get personUsePhoto => 'Folosește ca fotografia persoanei';

  @override
  String get personPhotoSet => 'Fotografie setată';

  @override
  String get peopleMergeChoose =>
      'Alegeți persoana care rămâne. Celelalte sunt combinate în ea.';

  @override
  String get peopleMergeInto => 'Combină cu altă persoană';

  @override
  String get peopleMergeSelected => 'Combină selecția';

  @override
  String get peopleSelect => 'Selectează';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by numește această persoană $name';
  }

  @override
  String get personNameUse => 'Folosește numele';

  @override
  String get inboxTitle => 'Notificări';

  @override
  String get inboxEmpty => 'Nicio notificare.';

  @override
  String get inboxMarkAll => 'Marchează toate ca citite';

  @override
  String get inboxClear => 'Șterge';

  @override
  String inboxShare(String by, String name) {
    return '$by a partajat cu tine dosarul $name';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by a partajat cu tine albumul $name';
  }

  @override
  String get inboxNewPeople =>
      'Au fost găsite persoane noi în fotografiile tale';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by a adăugat fotografii în $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Linkul tău $name a fost deschis';
  }

  @override
  String get twoStepChoose => 'Cum vreți să primiți codurile?';

  @override
  String get twoStepApp => 'Aplicație de autentificare';

  @override
  String get twoStepAppHint =>
      'Un cod dintr-o aplicație ca Aegis sau Google Authenticator. Cea mai sigură; necesară pentru acces complet.';

  @override
  String get twoStepEmail => 'E-mail';

  @override
  String get twoStepEmailHint =>
      'La fiecare autentificare vi se trimite un cod pe e-mail.';

  @override
  String get twoStepEmailIntro =>
      'La fiecare autentificare se va trimite un cod de 6 cifre la această adresă.';

  @override
  String get twoStepAddress => 'Adresă de e-mail';

  @override
  String get twoStepSendCode => 'Trimite un cod';

  @override
  String twoStepSent(String addr) {
    return 'Am trimis un cod la $addr.';
  }

  @override
  String get twoStepSendAgain => 'Trimite din nou';

  @override
  String twoStepLoginHint(String addr) {
    return 'Am trimis un cod de 6 cifre la $addr. Introduceți-l aici sau un cod de recuperare.';
  }

  @override
  String get twoStepMailWait =>
      'Un cod a fost trimis adineauri: verificați e-mailul (și dosarul spam).';

  @override
  String get twoStepMailFailed =>
      'Codul nu a putut fi trimis pe e-mail. Încercați din nou peste puțin timp sau folosiți un cod de recuperare.';

  @override
  String twoStepOnEmail(String addr) {
    return 'Verificarea în doi pași este activă: codurile se trimit la $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'Accesul complet necesită aplicația de autentificare: codurile pe e-mail nu ajung. Dezactivați verificarea în doi pași și activați-o din nou cu aplicația.';

  @override
  String get vaultLockOnLeave => 'La fiecare ieșire (întreabă de fiecare dată)';

  @override
  String get vaultLocksOnLeave => 'Se blochează la ieșire';

  @override
  String get vaultPinTitle => 'PIN sau model';

  @override
  String get vaultPinOffHint =>
      'Deschide acest dosar blocat cu PIN sau model propriu pe acest dispozitiv';

  @override
  String get vaultPinOnPin => 'Activat: PIN pe acest dispozitiv';

  @override
  String get vaultPinOnPattern => 'Activat: model pe acest dispozitiv';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'Model';

  @override
  String get vaultPinEnter => 'Introdu un PIN (cel puțin 4 cifre)';

  @override
  String get vaultPinRepeat => 'Introdu din nou PIN-ul';

  @override
  String get vaultPatternDraw => 'Desenează un model (cel puțin 4 puncte)';

  @override
  String get vaultPatternRepeat => 'Desenează din nou modelul';

  @override
  String get vaultPinMismatch => 'Nu se potrivesc. Încearcă din nou.';

  @override
  String get vaultPatternTooShort => 'Unește cel puțin 4 puncte.';

  @override
  String get vaultPinSetupHint =>
      'Doar pentru acest dosar blocat pe acest dispozitiv. După 5 încercări greșite este eliminat și e nevoie de parolă.';

  @override
  String get vaultPinEnabled => 'Deblocarea cu PIN este activată';

  @override
  String get vaultPinDisabled => 'Deblocarea cu PIN este dezactivată';

  @override
  String vaultPinWrong(int n) {
    return 'Greșit. Încercări rămase: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Prea multe încercări greșite: deblochează cu parola și setează din nou PIN-ul.';

  @override
  String get vaultUsePin => 'Folosește PIN';

  @override
  String get vaultUsePattern => 'Folosește modelul';

  @override
  String get vaultPinUnlockHint => 'Introdu PIN-ul';

  @override
  String get vaultPatternUnlockHint => 'Desenează modelul';

  @override
  String get castToTv => 'Proiectează pe TV';

  @override
  String get castChooseTv => 'Alegeți un televizor';

  @override
  String get castSearching => 'Se caută televizoare…';

  @override
  String get castNoneFound =>
      'Niciun televizor găsit încă. Verificați că este pornit, în aceeași rețea Wi-Fi cu telefonul și că nu este activ niciun VPN.';

  @override
  String get castUnavailable =>
      'Transmiterea nu a putut porni. Verificați că Serviciile Google Play sunt instalate și actualizate.';

  @override
  String castShowingOn(String name) {
    return 'Se afișează pe $name';
  }

  @override
  String get castStop => 'Oprește proiectarea';

  @override
  String get castPreparing => 'Se pregătește videoclipul pentru TV…';

  @override
  String get castUnsupported => 'Acest fișier nu poate fi afișat pe TV';

  @override
  String get castFailed => 'Nu s-a putut trimite la TV';

  @override
  String get castConnectFailed => 'Nu s-a putut conecta la TV';

  @override
  String get castPlay => 'Redă';

  @override
  String get castPause => 'Pauză';

  @override
  String get castBack10 => 'Înapoi 10 secunde';

  @override
  String get castForward10 => 'Înainte 10 secunde';

  @override
  String inboxBackupFailed(String name) {
    return 'Copia de rezervă $name a eșuat';
  }

  @override
  String get themeColors => 'Culori';

  @override
  String get themeHint =>
      'Culorile țin de contul tău: sunt aceleași în orice browser și în aplicație. Restul se adaptează la ele, ca totul să rămână lizibil. Vizualizarea unei fotografii rămâne întunecată.';

  @override
  String get loginPicMenu => 'Folosește pe pagina de autentificare';

  @override
  String get loginPicConfirm =>
      'Oricine deschide pagina de autentificare va vedea această fotografie, chiar și fără cont.';

  @override
  String get loginPicSet => 'Imaginea este pe pagina de autentificare';

  @override
  String get themeOwnAccent => 'Culoare principală proprie';

  @override
  String get themeOwnBgLight => 'Fundal în modul luminos';

  @override
  String get themeOwnBgDark => 'Fundal în modul întunecat';

  @override
  String get themeNameGreen => 'Verde';

  @override
  String get themeNameOcean => 'Ocean';

  @override
  String get themeNameViolet => 'Violet';

  @override
  String get themeNameRose => 'Roz';

  @override
  String get themeNameTerracotta => 'Teracotă';

  @override
  String get themeNameGold => 'Auriu';

  @override
  String get themeNameGraphite => 'Grafit';

  @override
  String get colorHue => 'Nuanță';

  @override
  String get colorSaturation => 'Saturație';

  @override
  String get colorLightness => 'Luminozitate';

  @override
  String get shareSaveIn => 'Fotografiile noi se salvează în';

  @override
  String get shareSaveHere => 'Salvează aici';

  @override
  String get shareSaveHint => 'Ce există deja pe server nu se încarcă din nou.';

  @override
  String get shareNoAlbum => 'Doar salvează, fără album';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente sunt pe server',
      few: '$count elemente sunt pe server',
      one: '1 element este pe server',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente erau deja în album',
      few: '$count elemente erau deja în album',
      one: '1 element era deja în album',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente nu au fost adăugate',
      few: '$count elemente nu au fost adăugate',
      one: '1 element nu a fost adăugat',
    );
    return '$_temp0: sunt deja în album sau proprietarul lui nu vede dosarul în care sunt salvate.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Albumul îi aparține lui $name. Arată doar fotografiile pe care $name le poate vedea, așa că salvați-le într-un dosar la care aveți acces amândoi.';
  }

  @override
  String get sharePickFolder => 'Alege dosarul';

  @override
  String get shareOpenAlbum => 'Deschide albumul';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Se restaurează locația fotografiilor $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Fotografii de pe server cu locația restaurată: $count';
  }
}
