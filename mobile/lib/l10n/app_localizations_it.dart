// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get languageName => 'Italiano';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Annulla';

  @override
  String get back => 'Indietro';

  @override
  String get retry => 'Riprova';

  @override
  String get save => 'Salva';

  @override
  String get delete => 'Elimina';

  @override
  String get create => 'Crea';

  @override
  String get copy => 'Copia';

  @override
  String get copied => 'Copiato';

  @override
  String get share => 'Condividi';

  @override
  String get rename => 'Rinomina';

  @override
  String get edit => 'Modifica';

  @override
  String get more => 'Altro';

  @override
  String get info => 'Info';

  @override
  String get done => 'Fatto';

  @override
  String get never => 'Mai';

  @override
  String get select => 'Seleziona';

  @override
  String get selectAll => 'Seleziona tutto';

  @override
  String get reset => 'Reimposta';

  @override
  String get discard => 'Scarta';

  @override
  String get continueLabel => 'Continua';

  @override
  String get verify => 'Verifica';

  @override
  String get date => 'Data';

  @override
  String get folder => 'Cartella';

  @override
  String get location => 'Posizione';

  @override
  String get dimensions => 'Dettagli';

  @override
  String get version => 'Versione';

  @override
  String get admin => 'amministratore';

  @override
  String selectedCount(int count) {
    return '$count selezionati';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi',
      many: '$count di elementi',
      one: '1 elemento',
      zero: 'Vuoto',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartelle',
      many: '$count di cartelle',
      one: '$count cartella',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni',
      many: '$count di giorni',
      one: '1 giorno',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Cronologia';

  @override
  String get navFolders => 'Cartelle';

  @override
  String get navBackup => 'Backup';

  @override
  String get navMore => 'Altro';

  @override
  String get errNetwork =>
      'Impossibile raggiungere il server. Controlla la connessione e l\'indirizzo del server.';

  @override
  String get errGeneric => 'Qualcosa è andato storto.';

  @override
  String get errForbidden => 'Non hai il permesso di farlo.';

  @override
  String get errNotFound => 'Non trovato.';

  @override
  String get errQuota => 'Quota di spazio superata.';

  @override
  String get errUnsupported => 'Questo tipo di file non è supportato.';

  @override
  String errTooMany(int seconds) {
    return 'Troppi tentativi. Riprova tra $seconds s.';
  }

  @override
  String get errIpBlocked =>
      'Questo indirizzo è bloccato dall\'amministratore del server.';

  @override
  String get errIpNotAllowed =>
      'Questo account non può essere usato da questo indirizzo. Gli indirizzi consentiti si impostano nell\'app web.';

  @override
  String get errCaptcha => 'Il controllo di accesso non è riuscito. Riprova.';

  @override
  String get errInvalidName =>
      'Nome non valido. Non usare \"/\" né un punto iniziale.';

  @override
  String get errInvalidUrl => 'Inserisci un indirizzo del server valido.';

  @override
  String get errNoToken => 'Il server non ha restituito un token di sessione.';

  @override
  String get errGalleryPermission =>
      'L\'accesso alla libreria foto è stato negato. Consentilo nelle impostazioni di sistema.';

  @override
  String get galleryLimitedTitle => 'L\'app non vede tutte le foto';

  @override
  String get galleryLimitedText =>
      'Android le dà solo le foto selezionate, o nessuna. Per scegliere gli album e salvare tutto, consenti tutte le foto: Autorizzazioni > Foto e video > Consenti tutto.';

  @override
  String get connectToServer => 'Connettiti al tuo server';

  @override
  String get connectHint => 'Inserisci l\'indirizzo del tuo server PhotoRack.';

  @override
  String get serverUrl => 'Indirizzo del server';

  @override
  String get httpWarning =>
      'Questa connessione non è cifrata (http). La tua password e le tue foto possono essere intercettate. Usala solo su una rete locale affidabile.';

  @override
  String get signIn => 'Accedi';

  @override
  String get username => 'Nome utente';

  @override
  String get password => 'Password';

  @override
  String get showPassword => 'Mostra password';

  @override
  String get hidePassword => 'Nascondi password';

  @override
  String get server2faNote =>
      'Questo server richiede l\'autenticazione a due fattori.';

  @override
  String get twoFaTitle => 'Autenticazione a due fattori';

  @override
  String get twoFaLoginHint =>
      'Inserisci il codice a 6 cifre della tua app di autenticazione o un codice di recupero.';

  @override
  String get twoFaCodeOrRecovery => 'Codice o codice di recupero';

  @override
  String get twoFaCode => 'Codice a 6 cifre';

  @override
  String get twoFaRequiredTitle => 'Configura l\'autenticazione a due fattori';

  @override
  String get twoFaRequiredBody =>
      'Il server richiede l\'autenticazione a due fattori. Configurala ora per continuare a usare PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'Conferma la tua password per generare un segreto per la tua app di autenticazione.';

  @override
  String get twoFaScanInstructions =>
      'Scansiona il codice QR con un\'app di autenticazione o inserisci il segreto manualmente. Poi digita il codice a 6 cifre.';

  @override
  String get twoFaSecretLabel => 'Chiave segreta';

  @override
  String get verifyAndEnable => 'Verifica e attiva';

  @override
  String get currentPassword => 'Password attuale';

  @override
  String get recoveryCodesTitle => 'Codici di recupero';

  @override
  String get recoveryCodesHint =>
      'Conserva questi codici in un posto sicuro. Ciascuno può essere usato una volta se perdi l\'accesso alla tua app di autenticazione. Non verranno più mostrati.';

  @override
  String get recoverySaved => 'Ho salvato i codici';

  @override
  String get logout => 'Esci';

  @override
  String get logoutConfirm => 'Uscire da questo dispositivo?';

  @override
  String get scope => 'Spazio';

  @override
  String get scopeAll => 'Tutte le foto';

  @override
  String get scopePersonal => 'Personale';

  @override
  String get scopeShared => 'Condiviso';

  @override
  String get search => 'Cerca';

  @override
  String get timelineEmpty => 'Ancora nessuna foto';

  @override
  String get timelineEmptyHint =>
      'Carica foto o attiva il backup per vederle qui.';

  @override
  String get fastScroller => 'Scorrimento rapido';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years anni fa',
      many: '$years di anni fa',
      one: '1 anno fa',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Tutte le cartelle';

  @override
  String get newFolder => 'Nuova cartella';

  @override
  String get folderName => 'Nome della cartella';

  @override
  String get noSubfolders => 'Nessuna sottocartella';

  @override
  String get folderEmpty => 'Questa cartella è vuota';

  @override
  String get folderEmptyHint => 'Carica foto con il pulsante qui sotto.';

  @override
  String get sort => 'Ordina';

  @override
  String get sortDate => 'Data';

  @override
  String get sortName => 'Nome';

  @override
  String get sortSize => 'Dimensione';

  @override
  String get ascending => 'crescente';

  @override
  String get descending => 'decrescente';

  @override
  String get upload => 'Carica';

  @override
  String get uploadHere => 'Carica qui';

  @override
  String get moveTo => 'Sposta in...';

  @override
  String get copyTo => 'Copia in...';

  @override
  String get moveHere => 'Sposta qui';

  @override
  String get copyHere => 'Copia qui';

  @override
  String get shareWithUser => 'Condividi con un utente';

  @override
  String get searchUsers => 'Cerca utenti';

  @override
  String get alreadySharedWith => 'Condiviso con';

  @override
  String get stopSharing => 'Interrompi condivisione';

  @override
  String get permRead => 'Sola lettura';

  @override
  String get permWrite => 'Può modificare';

  @override
  String sharedWith(String name) {
    return 'Condiviso con $name';
  }

  @override
  String get createLink => 'Crea link pubblico';

  @override
  String get manageLinks => 'Link pubblici';

  @override
  String get linkCreated => 'Link creato';

  @override
  String get allowDownload => 'Consenti il download';

  @override
  String get linkExpires => 'Scadenza';

  @override
  String get linkPasswordOptional => 'Password (facoltativa)';

  @override
  String get passwordProtected => 'Protetto da password';

  @override
  String get noLinks => 'Non ci sono link pubblici per questa cartella.';

  @override
  String get downloadZip => 'Scarica come ZIP';

  @override
  String get preparingZip => 'Preparazione dell\'archivio ZIP...';

  @override
  String get downloading => 'Download in corso...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminare $count elementi?',
      many: 'Eliminare $count di elementi?',
      one: 'Eliminare 1 elemento?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return 'Eliminare \"$name\"?';
  }

  @override
  String get deleteGoesToTrash =>
      'Gli elementi vengono spostati nel cestino e possono essere ripristinati.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi spostati nel cestino',
      many: '$count di elementi spostati nel cestino',
      one: '1 elemento spostato nel cestino',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi spostati',
      many: '$count di elementi spostati',
      one: '1 elemento spostato',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi copiati',
      many: '$count di elementi copiati',
      one: '1 elemento copiato',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return 'Non riusciti: $count';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi salvati nella galleria',
      many: '$count di elementi salvati nella galleria',
      one: '1 elemento salvato nella galleria',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Salva sul dispositivo';

  @override
  String get favorite => 'Preferito';

  @override
  String get showInFolder => 'Mostra nella cartella';

  @override
  String get editDate => 'Modifica data';

  @override
  String get videoFailed =>
      'Impossibile preparare il video per la riproduzione.';

  @override
  String get videoWatch1080 => 'Guarda in 1080p';

  @override
  String videoProcessing(int percent) {
    return 'Preparazione del video... $percent%';
  }

  @override
  String get saveChanges => 'Salva modifiche';

  @override
  String get saveOverwrite => 'Sostituisci l\'originale';

  @override
  String get saveOverwriteHint => 'L\'originale va nel cestino.';

  @override
  String get saveCopy => 'Salva come copia';

  @override
  String get saveCopyHint => 'Crea un nuovo file accanto all\'originale.';

  @override
  String get saving => 'Salvataggio...';

  @override
  String get discardChanges => 'Scartare le modifiche?';

  @override
  String get rotateLeft => 'Ruota a sinistra';

  @override
  String get rotateRight => 'Ruota a destra';

  @override
  String get flipHorizontal => 'Capovolgi in orizzontale';

  @override
  String get flipVertical => 'Capovolgi in verticale';

  @override
  String get toolRotate => 'Ruota';

  @override
  String get toolCrop => 'Ritaglia';

  @override
  String get toolAdjust => 'Regola';

  @override
  String get cropFree => 'Libero';

  @override
  String get brightness => 'Luminosità';

  @override
  String get contrast => 'Contrasto';

  @override
  String get saturation => 'Saturazione';

  @override
  String get mute => 'Senza audio';

  @override
  String trimLength(String duration) {
    return 'Durata $duration';
  }

  @override
  String get pickMedia => 'Scegli foto e video';

  @override
  String get allPhotos => 'Tutte le foto';

  @override
  String get noDeviceMedia => 'Nessuna foto o video su questo dispositivo';

  @override
  String uploadCount(int count) {
    return 'Carica ($count)';
  }

  @override
  String get uploading => 'Caricamento';

  @override
  String get uploadFinished => 'Caricamento completato';

  @override
  String uploadingFile(int index, int total) {
    return 'File $index di $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errori',
      many: '$count di errori',
      one: '1 errore',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Fai il backup di questo dispositivo';

  @override
  String get backupNoAlbums => 'Scegli gli album di cui fare il backup';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count album selezionati',
      many: '$count di album selezionati',
      one: '1 album selezionato',
      zero: 'Nessun album selezionato',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Album di cui fare il backup';

  @override
  String get chooseAlbumsHint =>
      'Le foto e i video degli album selezionati vengono caricati sul tuo server.';

  @override
  String get backupTotal => 'Sul dispositivo';

  @override
  String get backupDone => 'Nel backup';

  @override
  String get backupRemaining => 'Rimanenti';

  @override
  String get backupNow => 'Fai il backup ora';

  @override
  String get backupIdle => 'Pronto';

  @override
  String get backupCancelled => 'Backup annullato';

  @override
  String get backupFinished => 'Il backup è completo';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errori',
      many: '$count di errori',
      one: '1 errore',
    );
    return 'Completato con $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Backup interrotto: $reason';
  }

  @override
  String get backupAlreadyRunning => 'Un backup è già in corso.';

  @override
  String get backupPhaseScanning => 'Scansione del dispositivo...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Preparazione dei file $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Confronto con il server...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Caricamento $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file non riusciti',
      many: '$count di file non riusciti',
      one: '1 file non riuscito',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Impostazioni del backup';

  @override
  String get backupWifiOnly => 'Solo Wi-Fi';

  @override
  String get backupChargingOnly => 'Solo durante la ricarica';

  @override
  String get backupIncludeVideos => 'Includi i video';

  @override
  String get backupBackground => 'Backup in background';

  @override
  String get backupBackgroundHint =>
      'Viene eseguito periodicamente anche quando l\'app è chiusa. Il sistema decide i tempi esatti.';

  @override
  String get backupBatteryTitle => 'Android può interrompere il backup';

  @override
  String get backupBatteryText =>
      'Consenti a PhotoRack di usare la batteria senza limitazioni, così il backup continua a schermo spento e in background.';

  @override
  String get backupBatterySamsung =>
      'Samsung: apri anche Impostazioni → Batteria → Limiti utilizzo in background e verifica che PhotoRack non sia tra le App in sospensione o le App in sospensione profonda.';

  @override
  String get backupBatteryAllow => 'Consenti';

  @override
  String get backupBatterySettings => 'Impostazioni app';

  @override
  String get deviceName => 'Nome del dispositivo';

  @override
  String get backupTarget => 'Cartella sul server';

  @override
  String get backupFolderName => 'Nome della cartella di backup';

  @override
  String get constraintsNotMet =>
      'Le condizioni per il backup non sono soddisfatte';

  @override
  String get notOnWifi => 'Non sei connesso al Wi-Fi.';

  @override
  String get notCharging => 'Il dispositivo non è in carica.';

  @override
  String get runAnyway => 'Esegui comunque';

  @override
  String get backupNotifTitle => 'Backup PhotoRack';

  @override
  String get backupNotifChannel => 'Avanzamento del backup';

  @override
  String backupNotifUploading(int done, int total) {
    return 'Caricati $done di $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Backup di $count file completato',
      many: 'Backup di $count di file completato',
      one: 'Backup di 1 file completato',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count nel backup, $errors non riusciti';
  }

  @override
  String get backupNotifFailed => 'Backup interrotto. Riproverà più tardi.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Backup interrotto: $reason. Verrà ritentato più tardi.';
  }

  @override
  String get favorites => 'Preferiti';

  @override
  String get favoritesEmpty => 'Ancora nessun preferito';

  @override
  String get favoritesEmptyHint =>
      'Tocca il cuore su una foto o una cartella per aggiungerla qui.';

  @override
  String get searchFieldHint => 'Nome file, cartella o fotocamera';

  @override
  String get searchHint => 'Cerca per nome o scegli un filtro';

  @override
  String get searchNoResults => 'Nessun risultato';

  @override
  String get typeImages => 'Foto';

  @override
  String get typeVideos => 'Video';

  @override
  String get typeAll => 'Tutti';

  @override
  String get mediaTypeFilter => 'Tipo';

  @override
  String get includeSubfolders => 'Includi sottocartelle';

  @override
  String get dateRange => 'Intervallo di date';

  @override
  String get memories => 'Ricordi';

  @override
  String get memoriesEmpty => 'Nessun ricordo oggi';

  @override
  String get memoriesEmptyHint =>
      'Qui appaiono le foto scattate in questo giorno negli anni passati.';

  @override
  String get sharedWithMe => 'Condivisi con me';

  @override
  String get sharedByMe => 'Condivisi da me';

  @override
  String get sharedEmpty => 'Ancora nessuna condivisione';

  @override
  String get sharedEmptyHint =>
      'Qui appaiono le cartelle che altre persone condividono con te.';

  @override
  String get trash => 'Cestino';

  @override
  String get trashEmpty => 'Il cestino è vuoto';

  @override
  String get trashEmptyHint =>
      'Gli elementi eliminati restano qui finché non vengono eliminati definitivamente.';

  @override
  String get restore => 'Ripristina';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi ripristinati',
      many: '$count di elementi ripristinati',
      one: '1 elemento ripristinato',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Elimina definitivamente';

  @override
  String get emptyTrash => 'Svuota cestino';

  @override
  String get emptyTrashConfirm =>
      'Eliminare definitivamente tutto il contenuto del cestino?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminare definitivamente $count elementi?',
      many: 'Eliminare definitivamente $count di elementi?',
      one: 'Eliminare definitivamente 1 elemento?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'L\'operazione non può essere annullata.';

  @override
  String get settings => 'Impostazioni';

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsLibrary => 'Libreria';

  @override
  String get settingsAppearance => 'Aspetto';

  @override
  String get settingsStorage => 'Archiviazione';

  @override
  String get changePassword => 'Cambia password';

  @override
  String get newPassword => 'Nuova password';

  @override
  String get repeatPassword => 'Ripeti la nuova password';

  @override
  String get passwordMin => 'Almeno 10 caratteri';

  @override
  String get passwordsDiffer => 'Le password non coincidono';

  @override
  String get passwordChanged =>
      'Password cambiata. Le altre sessioni sono state disconnesse.';

  @override
  String get twoFaOn => 'Attiva';

  @override
  String get twoFaOff => 'Disattivata';

  @override
  String get twoFaEnable => 'Attiva l\'autenticazione a due fattori';

  @override
  String get twoFaDisable => 'Disattiva l\'autenticazione a due fattori';

  @override
  String get twoFaDisabled => 'Autenticazione a due fattori disattivata';

  @override
  String get regenerateRecovery => 'Genera nuovi codici di recupero';

  @override
  String get sessions => 'Sessioni attive';

  @override
  String get thisDevice => 'Questo dispositivo';

  @override
  String get lastSeen => 'Ultima attività';

  @override
  String get revoke => 'Disconnetti questa sessione';

  @override
  String get visibilityFilter => 'Tipi di file visibili';

  @override
  String get visibilityHint =>
      'I file nascosti restano sul server e non vengono mai eliminati. Semplicemente non vengono elencati.';

  @override
  String visibilityCustom(int count) {
    return 'Estensioni visibili: $count';
  }

  @override
  String get presetAll => 'Tutti';

  @override
  String get presetOnlyJpeg => 'Solo JPEG';

  @override
  String get presetNoRaw => 'Senza RAW';

  @override
  String get catImages => 'Immagini';

  @override
  String get catRaw => 'Foto RAW';

  @override
  String get catVideos => 'Video';

  @override
  String extCount(int visible, int total) {
    return '$visible di $total';
  }

  @override
  String get rawPairs => 'Foto con file RAW';

  @override
  String get rawPairsHint =>
      'Quando un file RAW e un JPEG, HEIC, PNG o altra immagine hanno lo stesso nome nella stessa cartella, mostra:';

  @override
  String get rawPairsJpeg =>
      'L\'immagine (JPEG, HEIC, ...), con il RAW da scaricare';

  @override
  String get rawPairsRaw => 'Il file RAW';

  @override
  String get rawPairsBoth => 'Entrambi i file';

  @override
  String get defaultView => 'Schermata iniziale';

  @override
  String get language => 'Lingua';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Chiaro';

  @override
  String get themeDark => 'Scuro';

  @override
  String get clearCache => 'Svuota la cache delle immagini';

  @override
  String get cacheCleared => 'Cache svuotata';

  @override
  String get resetBackupState => 'Reimposta lo stato del backup';

  @override
  String get resetBackupStateHint =>
      'Dimentica quali file sono stati inclusi nel backup. I file già presenti sul server vengono rilevati di nuovo, nulla viene caricato due volte.';

  @override
  String get errBadRequest => 'Richiesta non valida.';

  @override
  String get errUnauthorized =>
      'La sessione è scaduta o le credenziali sono errate.';

  @override
  String get errMfaRequired =>
      'È richiesto un codice di autenticazione a due fattori.';

  @override
  String get errMfaEnrollment =>
      'Prima configura l\'autenticazione a due fattori.';

  @override
  String get errConflict =>
      'Conflitto: esiste già un elemento con lo stesso nome o stato.';

  @override
  String get errTooLarge => 'Il file è troppo grande.';

  @override
  String get errInternal => 'Errore del server. Riprova più tardi.';

  @override
  String get errFacesDisabled =>
      'Il riconoscimento dei volti non è attivo sul server.';

  @override
  String get rightsTitle => 'Permessi';

  @override
  String get rightRead => 'Visualizza e scarica';

  @override
  String get rightCreate => 'Aggiungi file';

  @override
  String get rightEdit => 'Modifica';

  @override
  String get rightMove => 'Sposta e rinomina';

  @override
  String get rightDelete => 'Elimina';

  @override
  String get rightShare => 'Condividi con link';

  @override
  String get presetViewer => 'Visualizzatore';

  @override
  String get presetContributor => 'Collaboratore';

  @override
  String get presetEditor => 'Editor';

  @override
  String get presetManager => 'Gestore';

  @override
  String get presetCustom => 'Personalizzato';

  @override
  String get traverseOnlyTitle => 'Nessun accesso a questa cartella';

  @override
  String get traverseOnlyHint =>
      'Puoi solo proseguire nelle sottocartelle a cui hai accesso.';

  @override
  String get noRightsHere => 'Qui non hai il permesso di farlo.';

  @override
  String get shareFolderTitle => 'Condividi cartella';

  @override
  String get shareWithUserTab => 'Utente';

  @override
  String get shareWithGroupTab => 'Gruppo';

  @override
  String get searchGroups => 'Cerca gruppi';

  @override
  String get noGroups => 'Nessun gruppo trovato';

  @override
  String viaGroup(String name) {
    return 'tramite il gruppo $name';
  }

  @override
  String get shareRightsUpdated => 'Permessi aggiornati';

  @override
  String groupLabel(String name) {
    return 'Gruppo: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'da $owner';
  }

  @override
  String get albums => 'Album';

  @override
  String get albumsMine => 'Miei';

  @override
  String get albumsShared => 'Condivisi con me';

  @override
  String get albumsEmpty => 'Ancora nessun album';

  @override
  String get albumsEmptyHint =>
      'Crea un album e aggiungi foto da qualsiasi cartella.';

  @override
  String get newAlbum => 'Nuovo album';

  @override
  String get albumName => 'Nome dell\'album';

  @override
  String get albumCreated => 'Album creato';

  @override
  String get albumEmpty => 'Questo album è vuoto';

  @override
  String get albumEmptyHint =>
      'Aggiungi foto dalla cronologia o dalle cartelle.';

  @override
  String get addToAlbum => 'Aggiungi all\'album';

  @override
  String get chooseAlbum => 'Scegli un album';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi aggiunti all\'album',
      many: '$count di elementi aggiunti all\'album',
      one: '1 elemento aggiunto all\'album',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Rimuovi dall\'album';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi rimossi dall\'album',
      many: '$count di elementi rimossi dall\'album',
      one: '1 elemento rimosso dall\'album',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Rimuovere dall\'album? I file non vengono toccati.';

  @override
  String get renameAlbum => 'Rinomina album';

  @override
  String get deleteAlbum => 'Elimina album';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Eliminare l\'album \"$name\"? I file non vengono toccati.';
  }

  @override
  String get shareAlbum => 'Condividi album';

  @override
  String get albumPublicLink => 'Link pubblico dell\'album';

  @override
  String albumOwnerLabel(String name) {
    return 'Proprietario: $name';
  }

  @override
  String get albumPermView => 'Solo visualizzazione';

  @override
  String get albumPermWrite => 'Può aggiungere e rimuovere';

  @override
  String get inAlbums => 'Negli album';

  @override
  String get albumDownload => 'Scarica l\'album come ZIP';

  @override
  String get setAsCover => 'Imposta come copertina';

  @override
  String get coverSet => 'Copertina aggiornata';

  @override
  String get people => 'Persone';

  @override
  String get peopleEmpty => 'Ancora nessuna persona riconosciuta';

  @override
  String get peopleEmptyHint =>
      'I volti vengono raggruppati automaticamente dopo l\'elaborazione delle foto.';

  @override
  String get personUnnamed => 'Senza nome';

  @override
  String get personSimilarTitle => 'Forse la stessa persona';

  @override
  String get personSimilarMerge => 'Unisci';

  @override
  String get personSimilarNot => 'Non è';

  @override
  String get peopleShowUnnamed => 'Mostra senza nome';

  @override
  String get peopleNoNamed => 'Ancora nessuna persona con nome';

  @override
  String get peopleNoNamedHint =>
      'Dai un nome alle persone per vederle qui. Anche le altre sono state trovate: mostrale con Mostra senza nome.';

  @override
  String get personSortNewest => 'Prima le più recenti';

  @override
  String get personSortOldest => 'Prima le più vecchie';

  @override
  String get personSortAlbum => 'Per album';

  @override
  String get personSortFolder => 'Per cartella';

  @override
  String get personNoAlbum => 'In nessun album';

  @override
  String get personNoFolder => 'Solo tramite album condivisi';

  @override
  String get personGroupOrder => 'Ordine dei gruppi';

  @override
  String get personGroupName => 'Per nome';

  @override
  String get personGroupCount => 'Prima quelli con più foto';

  @override
  String get renamePerson => 'Imposta nome';

  @override
  String get personName => 'Nome';

  @override
  String get mergePerson => 'Unisci con...';

  @override
  String get mergeChoose => 'Scegli una persona da unire';

  @override
  String get peopleActionsHint =>
      'Tocca una persona per vederne le foto. Tieni premuto per darle un nome, unirla o nasconderla.';

  @override
  String get mergeDone => 'Persone unite';

  @override
  String mergeConfirm(String source, String target) {
    return 'Unire \"$source\" a \"$target\"?';
  }

  @override
  String get hidePerson => 'Nascondi questa persona';

  @override
  String get unhidePerson => 'Mostra questa persona';

  @override
  String get showHiddenPeople => 'Mostra nascosti';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count volti',
      many: '$count di volti',
      one: '1 volto',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Volti in questa foto';

  @override
  String get assignFace => 'Cambia persona';

  @override
  String get assignFaceNew => 'Nuova persona...';

  @override
  String get unassignFace => 'Rimuovi dalla persona';

  @override
  String get faceUpdated => 'Volto aggiornato';

  @override
  String get noFaces => 'Nessun volto rilevato';

  @override
  String get choosePerson => 'Scegli una persona';

  @override
  String get places => 'Luoghi';

  @override
  String get map => 'Mappa';

  @override
  String get mapEmpty => 'Nessuna foto con coordinate GPS';

  @override
  String get placesEmpty => 'Ancora nessun luogo';

  @override
  String get placesEmptyHint =>
      'I luoghi vengono ricavati dalle coordinate GPS delle tue foto.';

  @override
  String get geonamesAttribution => 'Nomi dei luoghi: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© Collaboratori di OpenStreetMap';

  @override
  String get openPlaces => 'Sfoglia per luogo';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto',
      many: '$count di foto',
      one: '1 foto',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count città',
      many: '$count di città',
      one: '1 città',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Luogo';

  @override
  String get previous => 'Precedente';

  @override
  String get next => 'Successivo';

  @override
  String get zoomIn => 'Ingrandisci';

  @override
  String get zoomOut => 'Riduci';

  @override
  String get zoomFit => 'Adatta allo schermo';

  @override
  String get slideshowPlay => 'Avvia presentazione';

  @override
  String get slideshowPause => 'Metti in pausa la presentazione';

  @override
  String get slideshowInterval => 'Intervallo presentazione';

  @override
  String secondsN(int n) {
    return '$n s';
  }

  @override
  String get filmstrip => 'Striscia di miniature';

  @override
  String get rotated => 'Foto ruotata';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Chiudi';

  @override
  String get copiedTo => 'Copiato';

  @override
  String get downloadOriginal => 'Scarica originale';

  @override
  String get renamedOk => 'Rinominato';

  @override
  String get dateChanged => 'Data cambiata';

  @override
  String get viewerHelp =>
      'Frecce: naviga. Spazio: presentazione o pausa. Esc: chiudi.';

  @override
  String get zoomYears => 'Anni';

  @override
  String get zoomMonths => 'Mesi';

  @override
  String get zoomDays => 'Giorni';

  @override
  String get timelineZoom => 'Zoom della cronologia';

  @override
  String get updateAvailable => 'È disponibile una nuova versione';

  @override
  String updateBody(String version, String current) {
    return 'La versione $version è pronta da installare (installata: $current).';
  }

  @override
  String get updateDownload => 'Scarica e installa';

  @override
  String get updateLater => 'Più tardi';

  @override
  String get checkUpdates => 'Controlla aggiornamenti';

  @override
  String get upToDate => 'Hai l\'ultima versione';

  @override
  String get updateDownloading => 'Download dell\'aggiornamento...';

  @override
  String get updateVerifyFailed =>
      'Checksum non corrispondente. L\'aggiornamento è stato rifiutato.';

  @override
  String updateInstallFailed(String reason) {
    return 'Impossibile avviare il programma di installazione: $reason';
  }

  @override
  String get updateIosLink => 'Apri il link iOS';

  @override
  String get updateUnavailable => 'Il server non ha un\'app pubblicata.';

  @override
  String get appVersionLabel => 'Versione dell\'app';

  @override
  String get updatePermission =>
      'Consenti le installazioni da questa fonte e riprova.';

  @override
  String moreCount(int count) {
    return 'Altri $count';
  }

  @override
  String get selectionNoRights =>
      'Alcuni elementi non consentono questa azione.';

  @override
  String get reorderKeyboardHint => 'Usa i tasti freccia per spostarti.';

  @override
  String get scopeLibrary => 'Intera libreria';

  @override
  String get allUsers => 'Tutti gli utenti';

  @override
  String get allUsersHint => 'Gli spazi personali di tutti';

  @override
  String get privateSpaceBanner =>
      'Stai visualizzando lo spazio personale di un altro utente. Questo accesso viene registrato nel registro attività.';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get fullAccessInactiveTitle => 'L\'accesso completo non è attivo';

  @override
  String get fullAccessInactiveHint =>
      'Il tuo account ha l\'accesso completo, ma funziona solo finché l\'autenticazione a due fattori (2FA) è attiva. Attiva la 2FA per renderlo effettivo.';

  @override
  String get fullAccessYouHave => 'Hai l\'accesso completo';

  @override
  String get fullAccessYouHaveHint =>
      'Puoi vedere e modificare gli spazi personali di tutti gli utenti. Ogni ingresso viene registrato nel registro attività.';

  @override
  String get privacyWhoCanSee => 'Chi può vedere ogni spazio personale';

  @override
  String get privacyWhoCanSeeHint =>
      'Questi account hanno l\'accesso completo alla libreria, compresi gli spazi personali di tutti gli utenti.';

  @override
  String get privacyNobody => 'Nessun account di questo tipo';

  @override
  String get privacyActive => 'attivo';

  @override
  String get privacyDormant => 'inattivo (niente 2FA)';

  @override
  String get backupVaultBlocked =>
      'Il backup è in pausa: la cartella di backup si trova in una cartella bloccata (cassaforte). Scegli un\'altra cartella di backup.';

  @override
  String get biometricDisabled => 'Sblocco con impronta/volto disattivato';

  @override
  String get biometricEnableBody =>
      'Sblocca questa cartella con l\'impronta o il volto su questo dispositivo invece di digitare la password. La chiave è conservata nell\'hardware sicuro di questo dispositivo e viene rilasciata solo dopo l\'autenticazione biometrica.';

  @override
  String get biometricEnableFailed =>
      'Impossibile attivare lo sblocco biometrico';

  @override
  String get biometricEnableTitle =>
      'Attivare lo sblocco con impronta/volto su questo dispositivo?';

  @override
  String get biometricEnabled => 'Sblocco con impronta/volto attivato';

  @override
  String get biometricEnabledOnDevice => 'Attivo su questo dispositivo';

  @override
  String get biometricFailed =>
      'Sblocco biometrico non riuscito. Usa la password.';

  @override
  String get biometricInvalidated =>
      'I tuoi dati biometrici sono cambiati, quindi la chiave salvata è stata invalidata. Sblocca con la password; poi potrai riattivare lo sblocco biometrico.';

  @override
  String get biometricLockedOut =>
      'Troppi tentativi non riusciti. Usa la password.';

  @override
  String get biometricOffHint =>
      'Sblocca con impronta o volto su questo dispositivo';

  @override
  String biometricPromptTitle(String name) {
    return 'Sblocca $name';
  }

  @override
  String get biometricRevoked =>
      'Questo dispositivo è stato rimosso dalla cartella sul server. Sblocca con la password.';

  @override
  String get biometricUnlock => 'Sblocco con impronta / volto';

  @override
  String get compactLayout => 'Layout compatto';

  @override
  String get compactLayoutHint =>
      'Spazi più piccoli ed elenchi e barre dell\'app più fitti';

  @override
  String confirmDeleteSelection(String summary) {
    return 'Spostare nel cestino $summary?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni fa',
      many: '$count di giorni fa',
      one: '1 giorno fa',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ore fa',
      many: '$count di ore fa',
      one: '1 ora fa',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuti fa',
      many: '$count di minuti fa',
      one: '1 minuto fa',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Proprio ora';

  @override
  String get deletePermanently => 'Elimina definitivamente';

  @override
  String get dontAskAgain => 'Non chiedere più';

  @override
  String get enable => 'Attiva';

  @override
  String get notNow => 'Non ora';

  @override
  String get encryptNow => 'Cifra ora';

  @override
  String get errUseVaultApi =>
      'Questa cartella è una cartella bloccata; aprila dall\'elenco delle cartelle.';

  @override
  String get errVaultBadSecret => 'Password o chiave di recupero errata.';

  @override
  String get errVaultBusy =>
      'La cartella è in fase di cifratura o decifratura. Riprova quando ha finito.';

  @override
  String get errVaultLocked => 'La cartella è bloccata. Prima sbloccala.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders e $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartelle',
      many: '$count di cartelle',
      one: '1 cartella',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi',
      many: '$count di elementi',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Importa ($count)';
  }

  @override
  String get lastUsed => 'Ultimo uso';

  @override
  String get leavesVaultTitle => 'Questo esce dalla cartella bloccata';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto decifrate verranno scritte',
      many: '$count di foto decifrate verranno scritte',
      one: 'La foto decifrata verrà scritta',
    );
    return '$_temp0 fuori dalla cartella bloccata e non saranno più protette da essa.';
  }

  @override
  String get lockBgImmediately => 'Subito';

  @override
  String get lockBgOneMinute => 'Dopo 1 minuto';

  @override
  String get lockBgServer => 'Segui il timeout del server';

  @override
  String get lockOnBackground => 'Blocca quando l\'app va in background';

  @override
  String get lockThisFolder => 'Blocca questa cartella';

  @override
  String lockFolderTitle(String name) {
    return 'Blocca \"$name\"';
  }

  @override
  String get lockFolderIntro =>
      'La cartella diventa una cassaforte: il suo contenuto viene cifrato sul server e solo tu puoi aprirla.';

  @override
  String get lockConseq1 =>
      'Le foto al suo interno spariscono da cronologia, ricerca, mappa, luoghi, persone, ricordi e preferiti.';

  @override
  String get lockConseq2 =>
      'Non può essere condivisa, collegata o aggiunta agli album. Prima devi rimuovere le condivisioni e i link esistenti.';

  @override
  String get lockConseq3 =>
      'Gli amministratori e gli utenti con accesso completo non possono aprirla.';

  @override
  String get lockConseq4 =>
      'Se perdi sia la password sia la chiave di recupero, il contenuto non può essere recuperato.';

  @override
  String get lockConseq5 =>
      'Il contenuto esistente viene cifrato in background; la cartella è in sola lettura finché l\'operazione non termina.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuti',
      many: '$count di minuti',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Le password non coincidono';

  @override
  String get recoveryKey => 'Chiave di recupero';

  @override
  String get recoveryKeyExplain =>
      'Questa chiave di recupero sblocca la cartella se dimentichi la password. Viene mostrata una sola volta. Conservala in un posto sicuro, fuori da questo telefono.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'Chiave di recupero PhotoRack per \"$name\"';
  }

  @override
  String get recoveryKeySavedConfirm => 'Ho salvato la chiave di recupero';

  @override
  String get recoveryKeyTitle => 'Chiave di recupero';

  @override
  String get required => 'Obbligatorio';

  @override
  String get revokeAccess => 'Revoca';

  @override
  String get revokeOthersAction => 'Disconnetti tutte le altre sessioni';

  @override
  String get revokeOthersBody =>
      'Ogni altro dispositivo e browser connesso al tuo account dovrà accedere di nuovo.';

  @override
  String get revokeOthersTitle => 'Disconnettere tutte le altre sessioni?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessioni disconnesse',
      many: '$count di sessioni disconnesse',
      one: '1 sessione disconnessa',
      zero: 'Nessun\'altra sessione era attiva',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Esegui in background';

  @override
  String get saveFile => 'Salva file';

  @override
  String get sessionApiClient => 'Client API';

  @override
  String get sessionApp => 'App PhotoRack';

  @override
  String sessionAppOn(String device) {
    return 'App PhotoRack su $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser su $os';
  }

  @override
  String get sessionWeb => 'Browser web';

  @override
  String get strengthEmpty => 'Inserisci una password';

  @override
  String get strengthWeak => 'Debole';

  @override
  String get strengthFair => 'Discreta';

  @override
  String get strengthGood => 'Buona';

  @override
  String get strengthStrong => 'Forte';

  @override
  String get unlock => 'Sblocca';

  @override
  String unlockTitle(String name) {
    return 'Sblocca \"$name\"';
  }

  @override
  String get unlockWithBiometrics => 'Usa impronta / volto';

  @override
  String get usePassword => 'Usa la password';

  @override
  String get useRecoveryKey => 'Usa la chiave di recupero';

  @override
  String get vaultAutoLock => 'Blocco automatico';

  @override
  String get vaultAutoLockHint => 'Si blocca dopo questo periodo di inattività';

  @override
  String vaultAutoLockIn(String time) {
    return 'Blocco automatico tra $time';
  }

  @override
  String get vaultChangePassword => 'Cambia password';

  @override
  String get vaultCreating => 'Blocco della cartella...';

  @override
  String get vaultCurrentPassword => 'Password attuale';

  @override
  String get vaultDecryptAction => 'Decifra';

  @override
  String get vaultDecryptBody =>
      'Tutto il contenuto viene decifrato e la cartella torna a essere una cartella normale. Sarà di nuovo visibile alle persone con cui è condivisa e all\'indicizzazione.';

  @override
  String get vaultDecryptHint => 'Trasformala di nuovo in una cartella normale';

  @override
  String get vaultDecryptTitle =>
      'Decifra e sblocca la cartella definitivamente';

  @override
  String get vaultDecrypted => 'La cartella è di nuovo una cartella normale';

  @override
  String get vaultDecrypting => 'Decifratura...';

  @override
  String get vaultDeleteConfirmBody =>
      'Gli elementi eliminati da una cartella bloccata NON vengono spostati nel cestino. L\'operazione non può essere annullata.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'Eliminare definitivamente $summary?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '\"$name\" e TUTTO il suo contenuto verranno distrutti. Non c\'è cestino e non si torna indietro.';
  }

  @override
  String get vaultDeleteFinalTitle =>
      'Eliminare per sempre la cartella bloccata?';

  @override
  String get vaultDeleteHint =>
      'Distrugge la cartella e tutto il suo contenuto';

  @override
  String get vaultDeleteNameMismatch => 'Il nome non corrisponde';

  @override
  String get vaultDeleteTitle => 'Elimina definitivamente';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Digita \"$name\" per confermare';
  }

  @override
  String vaultDeleted(String summary) {
    return 'Eliminati definitivamente: $summary';
  }

  @override
  String get vaultDeletedForever => 'La cartella bloccata è stata eliminata';

  @override
  String get vaultDevices => 'Dispositivi con sblocco biometrico';

  @override
  String get vaultEmpty => 'Questa cartella bloccata è vuota';

  @override
  String get vaultEmptyHint => 'Carica foto o importale dalla tua libreria.';

  @override
  String get vaultEncrypting => 'Cifratura...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary: verranno decifrati in $dest e non saranno più protetti.';
  }

  @override
  String get vaultExportCopy => 'Copia fuori';

  @override
  String get vaultExportHere => 'Esporta qui';

  @override
  String get vaultExportMove => 'Sposta fuori';

  @override
  String get vaultExportOut => 'Esporta nella libreria...';

  @override
  String get vaultExportTo => 'Esporta in una cartella';

  @override
  String get vaultExportToDevice => 'Salva nella galleria del dispositivo';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi esportati',
      many: '$count di elementi esportati',
      one: '1 elemento esportato',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Esportazione...';

  @override
  String get vaultImportCopy => 'Copia (mantieni l\'originale)';

  @override
  String get vaultImportCopyHint =>
      'L\'originale non cifrato resta nella libreria';

  @override
  String get vaultImportFromLibrary => 'Importa dalla libreria';

  @override
  String get vaultImportMove => 'Sposta (consigliato)';

  @override
  String get vaultImportMoveHint => 'L\'originale viene rimosso dalla libreria';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importa $count elementi',
      many: 'Importa $count di elementi',
      one: 'Importa 1 elemento',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi importati',
      many: '$count di elementi importati',
      one: '1 elemento importato',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Importazione...';

  @override
  String get vaultJobFailed => 'L\'operazione non è riuscita';

  @override
  String get vaultLockFolderAction => 'Blocca cartella';

  @override
  String get vaultLockNow => 'Blocca ora';

  @override
  String get vaultLocked => 'Bloccata';

  @override
  String get vaultUnlocked => 'Sbloccata';

  @override
  String get vaultNewPassword => 'Nuova password';

  @override
  String get vaultNoDevices => 'Nessun dispositivo registrato';

  @override
  String get vaultOwnerOnly =>
      'Solo il proprietario può aprire questa cartella bloccata';

  @override
  String get vaultPassword => 'Password';

  @override
  String get vaultPasswordChanged => 'Password cambiata';

  @override
  String get vaultPasswordConfirm => 'Conferma la password';

  @override
  String vaultPasswordHint(int min) {
    return 'Scegli una password robusta di almeno $min caratteri. Ti servirà per aprire la cartella.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In questa cartella sono stati trovati $count file non cifrati',
      many: 'In questa cartella sono stati trovati $count di file non cifrati',
      one: 'In questa cartella è stato trovato 1 file non cifrato',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'La cartella è in sola lettura finché l\'operazione non termina.';

  @override
  String get vaultRevokeDeviceBody =>
      'Questo dispositivo non potrà più sbloccare la cartella con la biometria.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'Revocare \"$name\"?';
  }

  @override
  String get vaultRootName => 'Cartella bloccata';

  @override
  String get vaultRotateKey => 'Rinnova la chiave di recupero';

  @override
  String get vaultRotateKeyAction => 'Crea nuova chiave';

  @override
  String get vaultRotateKeyHint =>
      'La vecchia chiave di recupero smette di funzionare';

  @override
  String get vaultSetPassword => 'Imposta una password';

  @override
  String get vaultSettings => 'Impostazioni della cartella bloccata';

  @override
  String get errInsufficientStorage =>
      'Il server ha esaurito lo spazio di archiviazione. Libera spazio sul server e riprova.';

  @override
  String get errVaultCorrupt =>
      'Questa cartella è danneggiata e non può essere letta. Contatta l\'amministratore.';

  @override
  String get vaultPasswordNeededTitle =>
      'Inserisci la password della cartella per continuare';

  @override
  String get mapTruncated =>
      'Vengono mostrati solo i 50.000 luoghi più recenti';

  @override
  String get addToFavorites => 'Aggiungi ai preferiti';

  @override
  String get removeFromFavorites => 'Rimuovi dai preferiti';

  @override
  String get favoritesFolders => 'Cartelle';

  @override
  String get favoritesCardHint =>
      'Foto, video e cartelle che hai contrassegnato';

  @override
  String get linkedFolders => 'Cartelle collegate';

  @override
  String get folderMissing => 'Mancante';

  @override
  String get folderMissingHint => 'Questa cartella non esiste più.';

  @override
  String get removeLink => 'Rimuovi collegamento';

  @override
  String get removeLinkConfirm =>
      'La cartella resta dov\'è; viene rimosso solo il collegamento a questo album. Le foto aggiunte singolarmente restano nell\'album.';

  @override
  String get linkRemoved => 'Collegamento rimosso';

  @override
  String get albumFolderModeTitle => 'Come aggiungere le cartelle';

  @override
  String get albumFolderLink =>
      'Collega la cartella (le nuove foto appaiono automaticamente)';

  @override
  String get albumFolderSnapshot => 'Solo le foto attuali';

  @override
  String get albumIncludeSubfolders => 'Includi sottocartelle';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartelle collegate all\'album',
      many: '$count di cartelle collegate all\'album',
      one: '1 cartella collegata all\'album',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Aggiunti ai preferiti';

  @override
  String get favoritesRemovedFolders => 'Rimossi dai preferiti';

  @override
  String get favoritesFoldersEmptyHint =>
      'Tocca il cuore su una foto o una cartella per aggiungerla qui.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'Questo server esegue PhotoRack $version, più vecchio della versione $min richiesta da questa app. Alcune funzioni potrebbero non funzionare. Chiedi all\'amministratore di aggiornare il server.';
  }

  @override
  String get serverApiNewerWarning =>
      'Questo server usa un\'API più recente di quella che questa app comprende. Aggiorna l\'app.';

  @override
  String get storageUnavailableWarning =>
      'Al momento il server non può accedere alla libreria foto. La navigazione potrebbe non riuscire e nulla può essere modificato finché un amministratore non risolve il problema.';

  @override
  String get serverBuildLabel => 'Build del server';

  @override
  String get folderCoverMenu => 'Usa come copertina della cartella';

  @override
  String get folderCoverTitle => 'Usa come copertina della cartella';

  @override
  String get folderCoverHint =>
      'Scegli la cartella che questa foto deve rappresentare. Può usarla ogni cartella del suo ramo, fino alla cima dello spazio.';

  @override
  String get folderCoverCurrent => 'attuale';

  @override
  String get folderCoverNone =>
      'Non puoi cambiare la copertina di nessuna cartella di questo ramo.';

  @override
  String folderCoverSet(String name) {
    return 'Questa foto è ora la copertina di \"$name\"';
  }

  @override
  String get folderCoverReset => 'Usa la copertina automatica';

  @override
  String folderCoverResetDone(String name) {
    return '\"$name\" usa di nuovo la copertina automatica';
  }

  @override
  String get findAlbum => 'Trova un album';

  @override
  String get backupCameraHint =>
      'Foto e video scattati con la fotocamera (consigliato)';

  @override
  String get backupAllPhotosHint =>
      'Tutto ciò che c\'è sul telefono: anche screenshot, immagini da Viber, WhatsApp e altre app, e download';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Caricate: $uploaded · Già sul server: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return 'Caricare $count file?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '$send foto e video di questo telefono non sono sul server e verranno caricati. Altri $placed sono già sul server; verranno solo messi nella cartella di backup, senza caricarli.\n\nSe hai già copiato queste foto sul server in altro modo, annulla e verifica che la copia sia nella libreria.';
  }

  @override
  String get backupLargeGo => 'Carica';

  @override
  String get backupTargetPick => 'Cartella di backup';

  @override
  String get backupTargetHere => 'Salva qui';

  @override
  String get backupTargetPersonalOnly =>
      'Scegli una cartella del tuo spazio personale';

  @override
  String get backupLayout => 'Sottocartelle';

  @override
  String get backupLayoutYearMonth => 'Anno e mese (2024/05)';

  @override
  String get backupLayoutYear => 'Anno (2024)';

  @override
  String get backupLayoutNone => 'Nessuna, tutto in una cartella';

  @override
  String get backupLayoutHint =>
      'Vale per i nuovi caricamenti; i file già salvati restano dove sono.';

  @override
  String get viewerShowTools => 'Mostra strumenti';

  @override
  String get viewerOpenRaw => 'Apri il file RAW';

  @override
  String get viewerBackFromRaw => 'Torna alla foto';

  @override
  String get viewerHideTools => 'Nascondi strumenti';

  @override
  String get accountsTitle => 'Server e account';

  @override
  String get accountAdd => 'Aggiungi un server o un account';

  @override
  String get accountSignedOut => 'Disconnesso: tocca per accedere';

  @override
  String get accountBackupHere => 'Il backup del telefono va qui';

  @override
  String get accountRemove => 'Rimuovi da questo telefono';

  @override
  String accountRemoveConfirm(String name, String url) {
    return 'Rimuovere $name ($url) da questo telefono? Verrai disconnesso e la traccia di ciò che questo telefono vi ha salvato verrà dimenticata. Sul server non viene eliminato nulla.';
  }

  @override
  String get accountSignInThere => 'Accedi lì';

  @override
  String get changeAddress => 'Cambia indirizzo';

  @override
  String get changeAddressHint =>
      'Il nuovo indirizzo di questo server, ad esempio dopo un cambio di dominio. Accesso, backup e impostazioni restano.';

  @override
  String get addressChanged => 'Indirizzo cambiato';

  @override
  String get addressUnreachable =>
      'Nessun server PhotoRack risponde a questo indirizzo.';

  @override
  String get addressOtherServer =>
      'Questo indirizzo porta a un altro server PhotoRack. Puoi aggiungerlo come altro account.';

  @override
  String get addressCannotVerify =>
      'Non è possibile verificare che sia lo stesso server (serve PhotoRack 1.6.0 o successivo e il vecchio indirizzo deve ancora rispondere). Puoi invece accedere al nuovo indirizzo.';

  @override
  String get backupServer => 'Backup su';

  @override
  String get backupServerPick => 'Quale server riceve il backup del telefono?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Impostato in $name: passa a quell\'account per modificarlo';
  }

  @override
  String get personUsePhoto => 'Usa come sua foto';

  @override
  String get personPhotoSet => 'Foto impostata';

  @override
  String get peopleMergeChoose =>
      'Scegli la persona da mantenere. Le altre verranno unite a essa.';

  @override
  String get peopleMergeInto => 'Unisci a un\'altra persona';

  @override
  String get peopleMergeSelected => 'Unisci selezionati';

  @override
  String get peopleSelect => 'Seleziona';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by chiama questa persona $name';
  }

  @override
  String get personNameUse => 'Usa il nome';

  @override
  String get inboxTitle => 'Notifiche';

  @override
  String get inboxEmpty => 'Nessuna notifica.';

  @override
  String get inboxMarkAll => 'Segna tutte come lette';

  @override
  String get inboxClear => 'Cancella';

  @override
  String inboxShare(String by, String name) {
    return '$by ha condiviso con te la cartella $name';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by ha condiviso con te l\'album $name';
  }

  @override
  String get inboxNewPeople =>
      'Sono state trovate nuove persone nelle tue foto';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by ha aggiunto foto a $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Il tuo link $name è stato aperto';
  }

  @override
  String get twoStepChoose => 'Come vuoi ricevere i codici?';

  @override
  String get twoStepApp => 'App di autenticazione';

  @override
  String get twoStepAppHint =>
      'Un codice da un\'app come Aegis o Google Authenticator. La più sicura; necessaria per l\'accesso completo.';

  @override
  String get twoStepEmail => 'E-mail';

  @override
  String get twoStepEmailHint =>
      'A ogni accesso ti viene inviato un codice per e-mail.';

  @override
  String get twoStepEmailIntro =>
      'A ogni accesso verrà inviato un codice di 6 cifre a questo indirizzo.';

  @override
  String get twoStepAddress => 'Indirizzo e-mail';

  @override
  String get twoStepSendCode => 'Invia un codice';

  @override
  String twoStepSent(String addr) {
    return 'Abbiamo inviato un codice a $addr.';
  }

  @override
  String get twoStepSendAgain => 'Invia di nuovo';

  @override
  String twoStepLoginHint(String addr) {
    return 'Abbiamo inviato un codice di 6 cifre a $addr. Inseriscilo qui, oppure un codice di recupero.';
  }

  @override
  String get twoStepMailWait =>
      'Un codice è stato inviato poco fa: controlla la posta (e la cartella spam).';

  @override
  String get twoStepMailFailed =>
      'Non è stato possibile inviare il codice per e-mail. Riprova tra poco o usa un codice di recupero.';

  @override
  String twoStepOnEmail(String addr) {
    return 'La verifica in due passaggi è attiva: i codici vengono inviati a $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'L\'accesso completo richiede l\'app di autenticazione: i codici per e-mail non bastano. Disattiva la verifica in due passaggi e riattivala con l\'app.';

  @override
  String get vaultLockOnLeave => 'Quando esco (chiede ogni volta)';

  @override
  String get vaultLocksOnLeave => 'Si blocca quando esci';

  @override
  String get vaultPinTitle => 'PIN o sequenza';

  @override
  String get vaultPinOffHint =>
      'Apri questa cartella bloccata con un PIN o una sequenza propri su questo dispositivo';

  @override
  String get vaultPinOnPin => 'Attivo: PIN su questo dispositivo';

  @override
  String get vaultPinOnPattern => 'Attivo: sequenza su questo dispositivo';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'Sequenza';

  @override
  String get vaultPinEnter => 'Inserisci un PIN (almeno 4 cifre)';

  @override
  String get vaultPinRepeat => 'Inserisci di nuovo il PIN';

  @override
  String get vaultPatternDraw => 'Disegna una sequenza (almeno 4 punti)';

  @override
  String get vaultPatternRepeat => 'Disegna di nuovo la sequenza';

  @override
  String get vaultPinMismatch => 'Non corrispondono. Riprova.';

  @override
  String get vaultPatternTooShort => 'Collega almeno 4 punti.';

  @override
  String get vaultPinSetupHint =>
      'Solo per questa cartella bloccata su questo dispositivo. Dopo 5 tentativi errati viene rimosso e serve la password.';

  @override
  String get vaultPinEnabled => 'Sblocco con PIN attivo';

  @override
  String get vaultPinDisabled => 'Sblocco con PIN disattivato';

  @override
  String vaultPinWrong(int n) {
    return 'Errato. Tentativi rimasti: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Troppi tentativi errati: sblocca con la password e imposta di nuovo il PIN.';

  @override
  String get vaultUsePin => 'Usa PIN';

  @override
  String get vaultUsePattern => 'Usa sequenza';

  @override
  String get vaultPinUnlockHint => 'Inserisci il PIN';

  @override
  String get vaultPatternUnlockHint => 'Disegna la sequenza';

  @override
  String get castToTv => 'Trasmetti alla TV';

  @override
  String get castChooseTv => 'Scegli una TV';

  @override
  String get castSearching => 'Ricerca dei televisori…';

  @override
  String get castNoneFound =>
      'Nessuna TV trovata per ora. Controlla che sia accesa, sulla stessa rete Wi-Fi del telefono e che non ci sia una VPN attiva.';

  @override
  String get castUnavailable =>
      'Impossibile avviare la trasmissione. Controlla che Google Play Services sia installato e aggiornato.';

  @override
  String castShowingOn(String name) {
    return 'In riproduzione su $name';
  }

  @override
  String get castStop => 'Interrompi trasmissione';

  @override
  String get castPreparing => 'Preparazione del video per la TV…';

  @override
  String get castUnsupported => 'Questo file non può essere mostrato sulla TV';

  @override
  String get castFailed => 'Impossibile inviarlo alla TV';

  @override
  String get castConnectFailed => 'Impossibile connettersi alla TV';

  @override
  String get castPlay => 'Riproduci';

  @override
  String get castPause => 'Pausa';

  @override
  String get castBack10 => 'Indietro di 10 secondi';

  @override
  String get castForward10 => 'Avanti di 10 secondi';

  @override
  String inboxBackupFailed(String name) {
    return 'Il backup $name non è riuscito';
  }

  @override
  String get themeColors => 'Colori';

  @override
  String get themeHint =>
      'I colori appartengono al tuo account: sono gli stessi in ogni browser e nell\'app. Il resto si adatta perché tutto resti leggibile. La vista di una foto resta scura.';

  @override
  String get loginPicMenu => 'Usa nella pagina di accesso';

  @override
  String get loginPicConfirm =>
      'Chiunque apra la pagina di accesso vedrà questa foto, anche senza account.';

  @override
  String get loginPicSet => 'L\'immagine è nella pagina di accesso';

  @override
  String get themeOwnAccent => 'Colore principale personale';

  @override
  String get themeOwnBgLight => 'Sfondo in modalità chiara';

  @override
  String get themeOwnBgDark => 'Sfondo in modalità scura';

  @override
  String get themeNameGreen => 'Verde';

  @override
  String get themeNameOcean => 'Oceano';

  @override
  String get themeNameViolet => 'Viola';

  @override
  String get themeNameRose => 'Rosa';

  @override
  String get themeNameTerracotta => 'Terracotta';

  @override
  String get themeNameGold => 'Oro';

  @override
  String get themeNameGraphite => 'Grafite';

  @override
  String get colorHue => 'Tonalità';

  @override
  String get colorSaturation => 'Saturazione';

  @override
  String get colorLightness => 'Luminosità';

  @override
  String get shareSaveIn => 'Le nuove foto vengono salvate in';

  @override
  String get shareSaveHere => 'Salva qui';

  @override
  String get shareSaveHint =>
      'Ciò che è già sul server non viene caricato di nuovo.';

  @override
  String get shareNoAlbum => 'Solo salvare, senza album';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi sono sul server',
      one: '1 elemento è sul server',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi erano già nell’album',
      one: '1 elemento era già nell’album',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi non sono stati aggiunti',
      one: '1 elemento non è stato aggiunto',
    );
    return '$_temp0: già nell’album, oppure il proprietario non vede la cartella in cui sono salvati.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Questo album appartiene a $name. Mostra solo le foto che $name può vedere: salvale in una cartella a cui avete accesso entrambi.';
  }

  @override
  String get sharePickFolder => 'Scegli cartella';

  @override
  String get shareOpenAlbum => 'Apri album';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Ripristino della posizione delle foto $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Foto sul server con la posizione ripristinata: $count';
  }
}
