// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get languageName => 'Français';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Annuler';

  @override
  String get back => 'Retour';

  @override
  String get retry => 'Réessayer';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

  @override
  String get create => 'Créer';

  @override
  String get copy => 'Copier';

  @override
  String get copied => 'Copié';

  @override
  String get share => 'Partager';

  @override
  String get rename => 'Renommer';

  @override
  String get edit => 'Modifier';

  @override
  String get more => 'Plus';

  @override
  String get info => 'Infos';

  @override
  String get done => 'Terminé';

  @override
  String get never => 'Jamais';

  @override
  String get select => 'Sélectionner';

  @override
  String get selectAll => 'Tout sélectionner';

  @override
  String get reset => 'Réinitialiser';

  @override
  String get discard => 'Abandonner';

  @override
  String get continueLabel => 'Continuer';

  @override
  String get verify => 'Vérifier';

  @override
  String get date => 'Date';

  @override
  String get folder => 'Dossier';

  @override
  String get location => 'Lieu';

  @override
  String get dimensions => 'Détails';

  @override
  String get version => 'Version';

  @override
  String get admin => 'administrateur';

  @override
  String selectedCount(int count) {
    return '$count sélectionné(s)';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments',
      many: '$count d\'éléments',
      one: '1 élément',
      zero: 'Vide',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dossiers',
      many: '$count de dossiers',
      one: '$count dossier',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      many: '$count de jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Chronologie';

  @override
  String get navFolders => 'Dossiers';

  @override
  String get navBackup => 'Sauvegarde';

  @override
  String get navMore => 'Plus';

  @override
  String get errNetwork =>
      'Impossible de joindre le serveur. Vérifiez votre connexion et l\'adresse du serveur.';

  @override
  String get errGeneric => 'Une erreur s\'est produite.';

  @override
  String get errForbidden => 'Vous n\'avez pas l\'autorisation de faire cela.';

  @override
  String get errNotFound => 'Introuvable.';

  @override
  String get errQuota => 'Quota de stockage dépassé.';

  @override
  String get errUnsupported => 'Ce type de fichier n\'est pas pris en charge.';

  @override
  String errTooMany(int seconds) {
    return 'Trop de tentatives. Réessayez dans $seconds s.';
  }

  @override
  String get errIpBlocked =>
      'Cette adresse est bloquée par l\'administrateur du serveur.';

  @override
  String get errIpNotAllowed =>
      'Ce compte ne peut pas être utilisé depuis cette adresse. Les adresses autorisées se définissent dans l\'application web.';

  @override
  String get errCaptcha =>
      'La vérification de connexion a échoué. Veuillez réessayer.';

  @override
  String get errInvalidName =>
      'Nom non valide. N\'utilisez pas « / » ni de point au début.';

  @override
  String get errInvalidUrl => 'Saisissez une adresse de serveur valide.';

  @override
  String get errNoToken => 'Le serveur n\'a pas renvoyé de jeton de session.';

  @override
  String get errGalleryPermission =>
      'L\'accès à la photothèque a été refusé. Autorisez-le dans les paramètres du système.';

  @override
  String get galleryLimitedTitle =>
      'L\'application ne voit pas toutes les photos';

  @override
  String get galleryLimitedText =>
      'Android ne lui donne que les photos sélectionnées, ou aucune. Pour choisir des albums et tout sauvegarder, autorisez toutes les photos : Autorisations > Photos et vidéos > Tout autoriser.';

  @override
  String get connectToServer => 'Connectez-vous à votre serveur';

  @override
  String get connectHint => 'Saisissez l\'adresse de votre serveur PhotoRack.';

  @override
  String get serverUrl => 'Adresse du serveur';

  @override
  String get httpWarning =>
      'Cette connexion n\'est pas chiffrée (http). Votre mot de passe et vos photos peuvent être interceptés. Utilisez-la uniquement sur un réseau local de confiance.';

  @override
  String get signIn => 'Se connecter';

  @override
  String get username => 'Nom d\'utilisateur';

  @override
  String get password => 'Mot de passe';

  @override
  String get showPassword => 'Afficher le mot de passe';

  @override
  String get hidePassword => 'Masquer le mot de passe';

  @override
  String get server2faNote => 'Ce serveur exige la validation en deux étapes.';

  @override
  String get twoFaTitle => 'Validation en deux étapes';

  @override
  String get twoFaLoginHint =>
      'Saisissez le code à 6 chiffres de votre application d\'authentification ou un code de récupération.';

  @override
  String get twoFaCodeOrRecovery => 'Code ou code de récupération';

  @override
  String get twoFaCode => 'Code à 6 chiffres';

  @override
  String get twoFaRequiredTitle => 'Configurer la validation en deux étapes';

  @override
  String get twoFaRequiredBody =>
      'Le serveur exige la validation en deux étapes. Configurez-la maintenant pour continuer à utiliser PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'Confirmez votre mot de passe pour générer une clé secrète pour votre application d\'authentification.';

  @override
  String get twoFaScanInstructions =>
      'Scannez le code QR avec une application d\'authentification ou saisissez la clé secrète manuellement. Saisissez ensuite le code à 6 chiffres.';

  @override
  String get twoFaSecretLabel => 'Clé secrète';

  @override
  String get verifyAndEnable => 'Vérifier et activer';

  @override
  String get currentPassword => 'Mot de passe actuel';

  @override
  String get recoveryCodesTitle => 'Codes de récupération';

  @override
  String get recoveryCodesHint =>
      'Conservez ces codes en lieu sûr. Chacun peut être utilisé une fois si vous perdez l\'accès à votre application d\'authentification. Ils ne seront plus affichés.';

  @override
  String get recoverySaved => 'J\'ai enregistré les codes';

  @override
  String get logout => 'Se déconnecter';

  @override
  String get logoutConfirm => 'Se déconnecter de cet appareil ?';

  @override
  String get scope => 'Espace';

  @override
  String get scopeAll => 'Toutes les photos';

  @override
  String get scopePersonal => 'Personnel';

  @override
  String get scopeShared => 'Partagé';

  @override
  String get search => 'Rechercher';

  @override
  String get timelineEmpty => 'Aucune photo pour l\'instant';

  @override
  String get timelineEmptyHint =>
      'Envoyez des photos ou activez la sauvegarde pour les voir ici.';

  @override
  String get fastScroller => 'Défilement rapide';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'il y a $years ans',
      many: 'il y a $years d\'années',
      one: 'il y a 1 an',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Tous les dossiers';

  @override
  String get newFolder => 'Nouveau dossier';

  @override
  String get folderName => 'Nom du dossier';

  @override
  String get noSubfolders => 'Aucun sous-dossier ici';

  @override
  String get folderEmpty => 'Ce dossier est vide';

  @override
  String get folderEmptyHint => 'Envoyez des photos avec le bouton ci-dessous.';

  @override
  String get sort => 'Trier';

  @override
  String get sortDate => 'Date';

  @override
  String get sortName => 'Nom';

  @override
  String get sortSize => 'Taille';

  @override
  String get ascending => 'croissant';

  @override
  String get descending => 'décroissant';

  @override
  String get upload => 'Envoyer';

  @override
  String get uploadHere => 'Envoyer ici';

  @override
  String get moveTo => 'Déplacer vers…';

  @override
  String get copyTo => 'Copier vers…';

  @override
  String get moveHere => 'Déplacer ici';

  @override
  String get copyHere => 'Copier ici';

  @override
  String get shareWithUser => 'Partager avec un utilisateur';

  @override
  String get searchUsers => 'Rechercher des utilisateurs';

  @override
  String get alreadySharedWith => 'Partagé avec';

  @override
  String get stopSharing => 'Arrêter le partage';

  @override
  String get permRead => 'Lecture seule';

  @override
  String get permWrite => 'Peut modifier';

  @override
  String sharedWith(String name) {
    return 'Partagé avec $name';
  }

  @override
  String get createLink => 'Créer un lien public';

  @override
  String get manageLinks => 'Liens publics';

  @override
  String get linkCreated => 'Lien créé';

  @override
  String get allowDownload => 'Autoriser le téléchargement';

  @override
  String get linkExpires => 'Expire le';

  @override
  String get linkPasswordOptional => 'Mot de passe (facultatif)';

  @override
  String get passwordProtected => 'Protégé par mot de passe';

  @override
  String get noLinks => 'Il n\'y a aucun lien public pour ce dossier.';

  @override
  String get downloadZip => 'Télécharger en ZIP';

  @override
  String get preparingZip => 'Préparation de l\'archive ZIP…';

  @override
  String get downloading => 'Téléchargement…';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count éléments ?',
      many: 'Supprimer $count d\'éléments ?',
      one: 'Supprimer 1 élément ?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get deleteGoesToTrash =>
      'Les éléments sont placés dans la corbeille et peuvent être restaurés.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments placés dans la corbeille',
      many: '$count d\'éléments placés dans la corbeille',
      one: '1 élément placé dans la corbeille',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments déplacés',
      many: '$count d\'éléments déplacés',
      one: '1 élément déplacé',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments copiés',
      many: '$count d\'éléments copiés',
      one: '1 élément copié',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return '$count en échec';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments enregistrés dans votre galerie',
      many: '$count d\'éléments enregistrés dans votre galerie',
      one: '1 élément enregistré dans votre galerie',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Enregistrer sur l\'appareil';

  @override
  String get favorite => 'Favori';

  @override
  String get showInFolder => 'Afficher dans le dossier';

  @override
  String get editDate => 'Modifier la date';

  @override
  String get videoFailed =>
      'La vidéo n\'a pas pu être préparée pour la lecture.';

  @override
  String get videoWatch1080 => 'Regarder en 1080p';

  @override
  String videoProcessing(int percent) {
    return 'Préparation de la vidéo… $percent %';
  }

  @override
  String get saveChanges => 'Enregistrer les modifications';

  @override
  String get saveOverwrite => 'Remplacer l\'original';

  @override
  String get saveOverwriteHint => 'L\'original va dans la corbeille.';

  @override
  String get saveCopy => 'Enregistrer une copie';

  @override
  String get saveCopyHint => 'Crée un nouveau fichier à côté de l\'original.';

  @override
  String get saving => 'Enregistrement…';

  @override
  String get discardChanges => 'Abandonner les modifications ?';

  @override
  String get rotateLeft => 'Faire pivoter à gauche';

  @override
  String get rotateRight => 'Faire pivoter à droite';

  @override
  String get flipHorizontal => 'Retourner horizontalement';

  @override
  String get flipVertical => 'Retourner verticalement';

  @override
  String get toolRotate => 'Pivoter';

  @override
  String get toolCrop => 'Recadrer';

  @override
  String get toolAdjust => 'Réglages';

  @override
  String get cropFree => 'Libre';

  @override
  String get brightness => 'Luminosité';

  @override
  String get contrast => 'Contraste';

  @override
  String get saturation => 'Saturation';

  @override
  String get mute => 'Couper le son';

  @override
  String trimLength(String duration) {
    return 'Durée $duration';
  }

  @override
  String get pickMedia => 'Choisir des photos et des vidéos';

  @override
  String get allPhotos => 'Toutes les photos';

  @override
  String get noDeviceMedia => 'Aucune photo ni vidéo sur cet appareil';

  @override
  String uploadCount(int count) {
    return 'Envoyer ($count)';
  }

  @override
  String get uploading => 'Envoi en cours';

  @override
  String get uploadFinished => 'Envoi terminé';

  @override
  String uploadingFile(int index, int total) {
    return 'Fichier $index sur $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erreurs',
      many: '$count d\'erreurs',
      one: '1 erreur',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Sauvegarder cet appareil';

  @override
  String get backupNoAlbums => 'Choisir les albums à sauvegarder';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count albums sélectionnés',
      many: '$count d\'albums sélectionnés',
      one: '1 album sélectionné',
      zero: 'Aucun album sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Albums à sauvegarder';

  @override
  String get chooseAlbumsHint =>
      'Les photos et vidéos des albums sélectionnés sont envoyées sur votre serveur.';

  @override
  String get backupTotal => 'Sur l\'appareil';

  @override
  String get backupDone => 'Sauvegardés';

  @override
  String get backupRemaining => 'Restants';

  @override
  String get backupNow => 'Sauvegarder maintenant';

  @override
  String get backupIdle => 'Prêt';

  @override
  String get backupCancelled => 'Sauvegarde annulée';

  @override
  String get backupFinished => 'Tout est sauvegardé';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erreurs',
      many: '$count d\'erreurs',
      one: '1 erreur',
    );
    return 'Terminé avec $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Sauvegarde interrompue : $reason';
  }

  @override
  String get backupAlreadyRunning => 'Une sauvegarde est déjà en cours.';

  @override
  String get backupPhaseScanning => 'Analyse de l\'appareil…';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Préparation des fichiers $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Comparaison avec le serveur…';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Envoi $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers en échec',
      many: '$count de fichiers en échec',
      one: '1 fichier en échec',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Paramètres de sauvegarde';

  @override
  String get backupWifiOnly => 'Wi-Fi uniquement';

  @override
  String get backupChargingOnly => 'Uniquement pendant la charge';

  @override
  String get backupIncludeVideos => 'Inclure les vidéos';

  @override
  String get backupBackground => 'Sauvegarde en arrière-plan';

  @override
  String get backupBackgroundHint =>
      'S\'exécute régulièrement même lorsque l\'application est fermée. Le système décide du moment exact.';

  @override
  String get backupBatteryTitle => 'Android peut arrêter la sauvegarde';

  @override
  String get backupBatteryText =>
      'Autorisez PhotoRack à utiliser la batterie sans restriction pour que la sauvegarde continue écran éteint et en arrière-plan.';

  @override
  String get backupBatterySamsung =>
      'Samsung : ouvrez aussi Paramètres → Batterie → Limites d\'utilisation en arrière-plan et vérifiez que PhotoRack n\'est ni dans Applications en veille ni dans Applications en veille prolongée.';

  @override
  String get backupBatteryAllow => 'Autoriser';

  @override
  String get backupBatterySettings => 'Paramètres de l\'application';

  @override
  String get deviceName => 'Nom de l\'appareil';

  @override
  String get backupTarget => 'Dossier sur le serveur';

  @override
  String get backupFolderName => 'Nom du dossier de sauvegarde';

  @override
  String get constraintsNotMet =>
      'Les conditions de sauvegarde ne sont pas remplies';

  @override
  String get notOnWifi => 'Vous n\'êtes pas connecté au Wi-Fi.';

  @override
  String get notCharging => 'L\'appareil n\'est pas en charge.';

  @override
  String get runAnyway => 'Lancer quand même';

  @override
  String get backupNotifTitle => 'Sauvegarde PhotoRack';

  @override
  String get backupNotifChannel => 'Progression de la sauvegarde';

  @override
  String backupNotifUploading(int done, int total) {
    return '$done sur $total envoyés';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers sauvegardés',
      many: '$count de fichiers sauvegardés',
      one: '1 fichier sauvegardé',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count sauvegardé(s), $errors en échec';
  }

  @override
  String get backupNotifFailed =>
      'Sauvegarde interrompue. Elle sera relancée plus tard.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Sauvegarde arrêtée : $reason. Nouvel essai plus tard.';
  }

  @override
  String get favorites => 'Favoris';

  @override
  String get favoritesEmpty => 'Aucun favori pour l\'instant';

  @override
  String get favoritesEmptyHint =>
      'Appuyez sur le cœur d\'une photo ou d\'un dossier pour l\'ajouter ici.';

  @override
  String get searchFieldHint => 'Nom de fichier, dossier ou appareil photo';

  @override
  String get searchHint => 'Recherchez par nom ou choisissez un filtre';

  @override
  String get searchNoResults => 'Aucun résultat';

  @override
  String get typeImages => 'Photos';

  @override
  String get typeVideos => 'Vidéos';

  @override
  String get typeAll => 'Tout';

  @override
  String get mediaTypeFilter => 'Type';

  @override
  String get includeSubfolders => 'Inclure les sous-dossiers';

  @override
  String get dateRange => 'Période';

  @override
  String get memories => 'Souvenirs';

  @override
  String get memoriesEmpty => 'Aucun souvenir aujourd\'hui';

  @override
  String get memoriesEmptyHint =>
      'Les photos prises à cette date les années précédentes apparaissent ici.';

  @override
  String get sharedWithMe => 'Partagé avec moi';

  @override
  String get sharedByMe => 'Partagé par moi';

  @override
  String get sharedEmpty => 'Rien n\'est encore partagé';

  @override
  String get sharedEmptyHint =>
      'Les dossiers que d\'autres personnes partagent avec vous apparaissent ici.';

  @override
  String get trash => 'Corbeille';

  @override
  String get trashEmpty => 'La corbeille est vide';

  @override
  String get trashEmptyHint =>
      'Les éléments supprimés restent ici jusqu\'à leur suppression définitive.';

  @override
  String get restore => 'Restaurer';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments restaurés',
      many: '$count d\'éléments restaurés',
      one: '1 élément restauré',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Supprimer définitivement';

  @override
  String get emptyTrash => 'Vider la corbeille';

  @override
  String get emptyTrashConfirm =>
      'Supprimer définitivement tout le contenu de la corbeille ?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer définitivement $count éléments ?',
      many: 'Supprimer définitivement $count d\'éléments ?',
      one: 'Supprimer définitivement 1 élément ?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'Cette action est irréversible.';

  @override
  String get settings => 'Paramètres';

  @override
  String get settingsServer => 'Serveur';

  @override
  String get settingsAccount => 'Compte';

  @override
  String get settingsLibrary => 'Bibliothèque';

  @override
  String get settingsAppearance => 'Apparence';

  @override
  String get settingsStorage => 'Stockage';

  @override
  String get changePassword => 'Changer le mot de passe';

  @override
  String get newPassword => 'Nouveau mot de passe';

  @override
  String get repeatPassword => 'Répétez le nouveau mot de passe';

  @override
  String get passwordMin => 'Au moins 10 caractères';

  @override
  String get passwordsDiffer => 'Les mots de passe ne correspondent pas';

  @override
  String get passwordChanged =>
      'Mot de passe modifié. Les autres sessions ont été déconnectées.';

  @override
  String get twoFaOn => 'Activée';

  @override
  String get twoFaOff => 'Désactivée';

  @override
  String get twoFaEnable => 'Activer la validation en deux étapes';

  @override
  String get twoFaDisable => 'Désactiver la validation en deux étapes';

  @override
  String get twoFaDisabled => 'Validation en deux étapes désactivée';

  @override
  String get regenerateRecovery => 'Générer de nouveaux codes de récupération';

  @override
  String get sessions => 'Sessions actives';

  @override
  String get thisDevice => 'Cet appareil';

  @override
  String get lastSeen => 'Dernière activité';

  @override
  String get revoke => 'Déconnecter cette session';

  @override
  String get visibilityFilter => 'Types de fichiers visibles';

  @override
  String get visibilityHint =>
      'Les fichiers masqués restent sur le serveur et ne sont jamais supprimés. Ils ne sont simplement pas affichés.';

  @override
  String visibilityCustom(int count) {
    return '$count extensions visibles';
  }

  @override
  String get presetAll => 'Tout';

  @override
  String get presetOnlyJpeg => 'JPEG uniquement';

  @override
  String get presetNoRaw => 'Sans RAW';

  @override
  String get catImages => 'Images';

  @override
  String get catRaw => 'Photos RAW';

  @override
  String get catVideos => 'Vidéos';

  @override
  String extCount(int visible, int total) {
    return '$visible sur $total';
  }

  @override
  String get rawPairs => 'Photos avec fichier RAW';

  @override
  String get rawPairsHint =>
      'Quand un fichier RAW et un JPEG, HEIC, PNG ou une autre image portent le même nom dans le même dossier, afficher :';

  @override
  String get rawPairsJpeg =>
      'L\'image (JPEG, HEIC, ...), le RAW en téléchargement';

  @override
  String get rawPairsRaw => 'Le fichier RAW';

  @override
  String get rawPairsBoth => 'Les deux fichiers';

  @override
  String get defaultView => 'Écran d\'accueil';

  @override
  String get language => 'Langue';

  @override
  String get theme => 'Thème';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get clearCache => 'Vider le cache des images';

  @override
  String get cacheCleared => 'Cache vidé';

  @override
  String get resetBackupState => 'Réinitialiser l\'état de la sauvegarde';

  @override
  String get resetBackupStateHint =>
      'Oublie quels fichiers ont été sauvegardés. Les fichiers déjà présents sur le serveur sont de nouveau détectés : rien n\'est envoyé deux fois.';

  @override
  String get errBadRequest => 'Requête non valide.';

  @override
  String get errUnauthorized =>
      'Votre session a expiré ou les identifiants sont incorrects.';

  @override
  String get errMfaRequired =>
      'Un code de validation en deux étapes est requis.';

  @override
  String get errMfaEnrollment =>
      'Configurez d\'abord la validation en deux étapes.';

  @override
  String get errConflict =>
      'Conflit : un élément portant le même nom ou dans le même état existe déjà.';

  @override
  String get errTooLarge => 'Le fichier est trop volumineux.';

  @override
  String get errInternal => 'Erreur du serveur. Réessayez plus tard.';

  @override
  String get errFacesDisabled =>
      'La reconnaissance faciale n\'est pas activée sur le serveur.';

  @override
  String get rightsTitle => 'Autorisations';

  @override
  String get rightRead => 'Afficher et télécharger';

  @override
  String get rightCreate => 'Ajouter des fichiers';

  @override
  String get rightEdit => 'Modifier';

  @override
  String get rightMove => 'Déplacer et renommer';

  @override
  String get rightDelete => 'Supprimer';

  @override
  String get rightShare => 'Partager par lien';

  @override
  String get presetViewer => 'Lecteur';

  @override
  String get presetContributor => 'Contributeur';

  @override
  String get presetEditor => 'Éditeur';

  @override
  String get presetManager => 'Gestionnaire';

  @override
  String get presetCustom => 'Personnalisé';

  @override
  String get traverseOnlyTitle => 'Aucun accès à ce dossier';

  @override
  String get traverseOnlyHint =>
      'Vous pouvez seulement accéder aux sous-dossiers auxquels vous avez accès.';

  @override
  String get noRightsHere => 'Vous n\'êtes pas autorisé à faire cela ici.';

  @override
  String get shareFolderTitle => 'Partager le dossier';

  @override
  String get shareWithUserTab => 'Utilisateur';

  @override
  String get shareWithGroupTab => 'Groupe';

  @override
  String get searchGroups => 'Rechercher des groupes';

  @override
  String get noGroups => 'Aucun groupe trouvé';

  @override
  String viaGroup(String name) {
    return 'via le groupe $name';
  }

  @override
  String get shareRightsUpdated => 'Autorisations mises à jour';

  @override
  String groupLabel(String name) {
    return 'Groupe : $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'de $owner';
  }

  @override
  String get albums => 'Albums';

  @override
  String get albumsMine => 'Mes albums';

  @override
  String get albumsShared => 'Partagés avec moi';

  @override
  String get albumsEmpty => 'Aucun album pour l\'instant';

  @override
  String get albumsEmptyHint =>
      'Créez un album et ajoutez-y des photos de n\'importe quel dossier.';

  @override
  String get newAlbum => 'Nouvel album';

  @override
  String get albumName => 'Nom de l\'album';

  @override
  String get albumCreated => 'Album créé';

  @override
  String get albumEmpty => 'Cet album est vide';

  @override
  String get albumEmptyHint =>
      'Ajoutez des photos depuis la chronologie ou les dossiers.';

  @override
  String get addToAlbum => 'Ajouter à un album';

  @override
  String get chooseAlbum => 'Choisir un album';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments ajoutés à l\'album',
      many: '$count d\'éléments ajoutés à l\'album',
      one: '1 élément ajouté à l\'album',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Retirer de l\'album';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments retirés de l\'album',
      many: '$count d\'éléments retirés de l\'album',
      one: '1 élément retiré de l\'album',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Retirer de l\'album ? Les fichiers ne sont pas touchés.';

  @override
  String get renameAlbum => 'Renommer l\'album';

  @override
  String get deleteAlbum => 'Supprimer l\'album';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Supprimer l\'album « $name » ? Les fichiers ne sont pas touchés.';
  }

  @override
  String get shareAlbum => 'Partager l\'album';

  @override
  String get albumPublicLink => 'Lien public de l\'album';

  @override
  String albumOwnerLabel(String name) {
    return 'Propriétaire : $name';
  }

  @override
  String get albumPermView => 'Lecture seule';

  @override
  String get albumPermWrite => 'Peut ajouter et retirer';

  @override
  String get inAlbums => 'Dans les albums';

  @override
  String get albumDownload => 'Télécharger l\'album en ZIP';

  @override
  String get setAsCover => 'Définir comme couverture';

  @override
  String get coverSet => 'Couverture mise à jour';

  @override
  String get people => 'Personnes';

  @override
  String get peopleEmpty => 'Aucune personne reconnue pour l\'instant';

  @override
  String get peopleEmptyHint =>
      'Les visages sont regroupés automatiquement une fois les photos traitées.';

  @override
  String get personUnnamed => 'Sans nom';

  @override
  String get personSimilarTitle => 'Peut-être la même personne';

  @override
  String get personSimilarMerge => 'Fusionner';

  @override
  String get personSimilarNot => 'Ce n\'est pas';

  @override
  String get peopleShowUnnamed => 'Afficher les sans nom';

  @override
  String get peopleNoNamed => 'Aucune personne nommée pour l\'instant';

  @override
  String get peopleNoNamedHint =>
      'Nommez des personnes pour les voir ici. Les autres ont aussi été trouvées : affichez-les avec Afficher les sans nom.';

  @override
  String get personSortNewest => 'Plus récentes d\'abord';

  @override
  String get personSortOldest => 'Plus anciennes d\'abord';

  @override
  String get personSortAlbum => 'Par album';

  @override
  String get personSortFolder => 'Par dossier';

  @override
  String get personNoAlbum => 'Dans aucun album';

  @override
  String get personNoFolder => 'Uniquement via des albums partagés';

  @override
  String get personGroupOrder => 'Ordre des groupes';

  @override
  String get personGroupName => 'Par nom';

  @override
  String get personGroupCount => 'Plus de photos d\'abord';

  @override
  String get renamePerson => 'Définir le nom';

  @override
  String get personName => 'Nom';

  @override
  String get mergePerson => 'Fusionner avec…';

  @override
  String get mergeChoose => 'Choisissez une personne à fusionner';

  @override
  String get peopleActionsHint =>
      'Touchez une personne pour voir ses photos. Appuyez longuement pour la nommer, la fusionner ou la masquer.';

  @override
  String get mergeDone => 'Personnes fusionnées';

  @override
  String mergeConfirm(String source, String target) {
    return 'Fusionner « $source » avec « $target » ?';
  }

  @override
  String get hidePerson => 'Masquer cette personne';

  @override
  String get unhidePerson => 'Afficher cette personne';

  @override
  String get showHiddenPeople => 'Afficher les personnes masquées';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visages',
      many: '$count de visages',
      one: '1 visage',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Visages sur cette photo';

  @override
  String get assignFace => 'Changer de personne';

  @override
  String get assignFaceNew => 'Nouvelle personne…';

  @override
  String get unassignFace => 'Dissocier de la personne';

  @override
  String get faceUpdated => 'Visage mis à jour';

  @override
  String get noFaces => 'Aucun visage détecté';

  @override
  String get choosePerson => 'Choisir une personne';

  @override
  String get places => 'Lieux';

  @override
  String get map => 'Carte';

  @override
  String get mapEmpty => 'Aucune photo avec des coordonnées GPS';

  @override
  String get placesEmpty => 'Aucun lieu pour l\'instant';

  @override
  String get placesEmptyHint =>
      'Les lieux sont déduits des coordonnées GPS de vos photos.';

  @override
  String get geonamesAttribution => 'Noms de lieux : GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© contributeurs d\'OpenStreetMap';

  @override
  String get openPlaces => 'Parcourir par lieu';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      many: '$count de photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count villes',
      many: '$count de villes',
      one: '1 ville',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Lieu';

  @override
  String get previous => 'Précédent';

  @override
  String get next => 'Suivant';

  @override
  String get zoomIn => 'Zoom avant';

  @override
  String get zoomOut => 'Zoom arrière';

  @override
  String get zoomFit => 'Ajuster à l\'écran';

  @override
  String get slideshowPlay => 'Lancer le diaporama';

  @override
  String get slideshowPause => 'Mettre le diaporama en pause';

  @override
  String get slideshowInterval => 'Intervalle du diaporama';

  @override
  String secondsN(int n) {
    return '$n s';
  }

  @override
  String get filmstrip => 'Pellicule';

  @override
  String get rotated => 'Photo pivotée';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Fermer';

  @override
  String get copiedTo => 'Copié';

  @override
  String get downloadOriginal => 'Télécharger l\'original';

  @override
  String get renamedOk => 'Renommé';

  @override
  String get dateChanged => 'Date modifiée';

  @override
  String get viewerHelp =>
      'Flèches : naviguer. Espace : diaporama ou pause. Échap : fermer.';

  @override
  String get zoomYears => 'Années';

  @override
  String get zoomMonths => 'Mois';

  @override
  String get zoomDays => 'Jours';

  @override
  String get timelineZoom => 'Zoom de la chronologie';

  @override
  String get updateAvailable => 'Une nouvelle version est disponible';

  @override
  String updateBody(String version, String current) {
    return 'La version $version est prête à être installée (installée : $current).';
  }

  @override
  String get updateDownload => 'Télécharger et installer';

  @override
  String get updateLater => 'Plus tard';

  @override
  String get checkUpdates => 'Rechercher les mises à jour';

  @override
  String get upToDate => 'Vous utilisez la dernière version';

  @override
  String get updateDownloading => 'Téléchargement de la mise à jour…';

  @override
  String get updateVerifyFailed =>
      'La somme de contrôle ne correspond pas. La mise à jour a été rejetée.';

  @override
  String updateInstallFailed(String reason) {
    return 'Impossible de lancer le programme d\'installation : $reason';
  }

  @override
  String get updateIosLink => 'Ouvrir le lien iOS';

  @override
  String get updateUnavailable => 'Le serveur n\'a publié aucune application.';

  @override
  String get appVersionLabel => 'Version de l\'application';

  @override
  String get updatePermission =>
      'Autorisez les installations depuis cette source, puis réessayez.';

  @override
  String moreCount(int count) {
    return '$count de plus';
  }

  @override
  String get selectionNoRights =>
      'Certains éléments ne permettent pas cette action.';

  @override
  String get reorderKeyboardHint => 'Utilisez les flèches pour naviguer.';

  @override
  String get scopeLibrary => 'Toute la bibliothèque';

  @override
  String get allUsers => 'Tous les utilisateurs';

  @override
  String get allUsersHint => 'Les espaces personnels de tout le monde';

  @override
  String get privateSpaceBanner =>
      'Vous consultez l\'espace personnel d\'un autre utilisateur. Cet accès est enregistré dans le journal d\'audit.';

  @override
  String get settingsPrivacy => 'Confidentialité';

  @override
  String get fullAccessInactiveTitle => 'L\'accès complet est inactif';

  @override
  String get fullAccessInactiveHint =>
      'Votre compte dispose de l\'accès complet, mais celui-ci ne fonctionne que si la validation en deux étapes (2FA) est activée. Activez la 2FA pour l\'activer.';

  @override
  String get fullAccessYouHave => 'Vous disposez de l\'accès complet';

  @override
  String get fullAccessYouHaveHint =>
      'Vous pouvez voir et modifier les espaces personnels de tous les utilisateurs. Chaque accès y est enregistré dans le journal d\'audit.';

  @override
  String get privacyWhoCanSee => 'Qui peut voir tous les espaces personnels';

  @override
  String get privacyWhoCanSeeHint =>
      'Ces comptes disposent de l\'accès complet à la bibliothèque, y compris aux espaces personnels de tous les utilisateurs.';

  @override
  String get privacyNobody => 'Aucun compte de ce type';

  @override
  String get privacyActive => 'actif';

  @override
  String get privacyDormant => 'inactif (pas de 2FA)';

  @override
  String get backupVaultBlocked =>
      'La sauvegarde est en pause : le dossier de sauvegarde se trouve dans un dossier verrouillé (coffre-fort). Choisissez un autre dossier de sauvegarde.';

  @override
  String get biometricDisabled =>
      'Déverrouillage par empreinte/visage désactivé';

  @override
  String get biometricEnableBody =>
      'Déverrouillez ce dossier avec votre empreinte digitale ou votre visage sur cet appareil au lieu de saisir le mot de passe. La clé est conservée dans le matériel sécurisé de cet appareil et n\'est libérée qu\'après une authentification biométrique.';

  @override
  String get biometricEnableFailed =>
      'Impossible d\'activer le déverrouillage biométrique';

  @override
  String get biometricEnableTitle =>
      'Activer le déverrouillage par empreinte/visage sur cet appareil ?';

  @override
  String get biometricEnabled => 'Déverrouillage par empreinte/visage activé';

  @override
  String get biometricEnabledOnDevice => 'Activé sur cet appareil';

  @override
  String get biometricFailed =>
      'Échec du déverrouillage biométrique. Utilisez le mot de passe.';

  @override
  String get biometricInvalidated =>
      'Vos données biométriques ont changé : la clé enregistrée a donc été invalidée. Déverrouillez avec le mot de passe ; vous pourrez ensuite réactiver le déverrouillage biométrique.';

  @override
  String get biometricLockedOut =>
      'Trop de tentatives infructueuses. Utilisez le mot de passe.';

  @override
  String get biometricOffHint =>
      'Déverrouiller avec l\'empreinte ou le visage sur cet appareil';

  @override
  String biometricPromptTitle(String name) {
    return 'Déverrouiller $name';
  }

  @override
  String get biometricRevoked =>
      'Cet appareil a été retiré du dossier sur le serveur. Déverrouillez avec le mot de passe.';

  @override
  String get biometricUnlock => 'Déverrouillage par empreinte / visage';

  @override
  String get compactLayout => 'Disposition compacte';

  @override
  String get compactLayoutHint =>
      'Espacements réduits, listes et barres d\'application plus denses';

  @override
  String confirmDeleteSelection(String summary) {
    return 'Placer $summary dans la corbeille ?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count jours',
      many: 'il y a $count de jours',
      one: 'il y a 1 jour',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count heures',
      many: 'il y a $count d\'heures',
      one: 'il y a 1 heure',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count minutes',
      many: 'il y a $count de minutes',
      one: 'il y a 1 minute',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'À l\'instant';

  @override
  String get deletePermanently => 'Supprimer définitivement';

  @override
  String get dontAskAgain => 'Ne plus demander';

  @override
  String get enable => 'Activer';

  @override
  String get notNow => 'Pas maintenant';

  @override
  String get encryptNow => 'Chiffrer maintenant';

  @override
  String get errUseVaultApi =>
      'Ce dossier est un dossier verrouillé ; ouvrez-le depuis la liste des dossiers.';

  @override
  String get errVaultBadSecret =>
      'Mot de passe ou clé de récupération incorrect.';

  @override
  String get errVaultBusy =>
      'Le dossier est en cours de chiffrement ou de déchiffrement. Réessayez une fois l\'opération terminée.';

  @override
  String get errVaultLocked =>
      'Le dossier est verrouillé. Déverrouillez-le d\'abord.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders et $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dossiers',
      many: '$count de dossiers',
      one: '1 dossier',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments',
      many: '$count d\'éléments',
      one: '1 élément',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Importer ($count)';
  }

  @override
  String get lastUsed => 'Dernière utilisation';

  @override
  String get leavesVaultTitle => 'Ceci sort du dossier verrouillé';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count photos déchiffrées seront écrites hors du dossier verrouillé et ne seront plus protégées par celui-ci.',
      many:
          '$count de photos déchiffrées seront écrites hors du dossier verrouillé et ne seront plus protégées par celui-ci.',
      one: 'La photo déchiffrée sera écrite hors du dossier verrouillé et ne sera plus protégée par celui-ci.',
    );
    return '$_temp0';
  }

  @override
  String get lockBgImmediately => 'Immédiatement';

  @override
  String get lockBgOneMinute => 'Après 1 minute';

  @override
  String get lockBgServer => 'Suivre le délai du serveur';

  @override
  String get lockOnBackground =>
      'Verrouiller quand l\'application passe en arrière-plan';

  @override
  String get lockThisFolder => 'Verrouiller ce dossier';

  @override
  String lockFolderTitle(String name) {
    return 'Verrouiller « $name »';
  }

  @override
  String get lockFolderIntro =>
      'Le dossier devient un coffre-fort : son contenu est chiffré sur le serveur et vous seul pouvez l\'ouvrir.';

  @override
  String get lockConseq1 =>
      'Ses photos disparaissent de la chronologie, de la recherche, de la carte, des lieux, des personnes, des souvenirs et des favoris.';

  @override
  String get lockConseq2 =>
      'Il ne peut être ni partagé, ni lié, ni ajouté à des albums. Les partages et liens existants doivent d\'abord être supprimés.';

  @override
  String get lockConseq3 =>
      'Les administrateurs et les utilisateurs disposant de l\'accès complet ne peuvent pas l\'ouvrir.';

  @override
  String get lockConseq4 =>
      'Si vous perdez à la fois le mot de passe et la clé de récupération, le contenu ne pourra pas être récupéré.';

  @override
  String get lockConseq5 =>
      'Le contenu existant est chiffré en arrière-plan ; le dossier est en lecture seule jusqu\'à la fin de l\'opération.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      many: '$count de minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Les mots de passe ne correspondent pas';

  @override
  String get recoveryKey => 'Clé de récupération';

  @override
  String get recoveryKeyExplain =>
      'Cette clé de récupération déverrouille le dossier si vous oubliez le mot de passe. Elle n\'est affichée qu\'une seule fois. Conservez-la en lieu sûr, ailleurs que sur ce téléphone.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'Clé de récupération PhotoRack pour « $name »';
  }

  @override
  String get recoveryKeySavedConfirm =>
      'J\'ai enregistré la clé de récupération';

  @override
  String get recoveryKeyTitle => 'Clé de récupération';

  @override
  String get required => 'Obligatoire';

  @override
  String get revokeAccess => 'Révoquer';

  @override
  String get revokeOthersAction => 'Déconnecter toutes les autres sessions';

  @override
  String get revokeOthersBody =>
      'Tous les autres appareils et navigateurs connectés à votre compte devront se reconnecter.';

  @override
  String get revokeOthersTitle => 'Déconnecter toutes les autres sessions ?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions déconnectées',
      many: '$count de sessions déconnectées',
      one: '1 session déconnectée',
      zero: 'Aucune autre session n\'était active',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Exécuter en arrière-plan';

  @override
  String get saveFile => 'Enregistrer le fichier';

  @override
  String get sessionApiClient => 'Client API';

  @override
  String get sessionApp => 'Application PhotoRack';

  @override
  String sessionAppOn(String device) {
    return 'Application PhotoRack sur $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser sur $os';
  }

  @override
  String get sessionWeb => 'Navigateur web';

  @override
  String get strengthEmpty => 'Saisissez un mot de passe';

  @override
  String get strengthWeak => 'Faible';

  @override
  String get strengthFair => 'Moyen';

  @override
  String get strengthGood => 'Bon';

  @override
  String get strengthStrong => 'Fort';

  @override
  String get unlock => 'Déverrouiller';

  @override
  String unlockTitle(String name) {
    return 'Déverrouiller « $name »';
  }

  @override
  String get unlockWithBiometrics => 'Utiliser l\'empreinte / le visage';

  @override
  String get usePassword => 'Utiliser le mot de passe';

  @override
  String get useRecoveryKey => 'Utiliser la clé de récupération';

  @override
  String get vaultAutoLock => 'Verrouillage automatique';

  @override
  String get vaultAutoLockHint =>
      'Se verrouille après cette durée d\'inactivité';

  @override
  String vaultAutoLockIn(String time) {
    return 'Verrouillage automatique dans $time';
  }

  @override
  String get vaultChangePassword => 'Changer le mot de passe';

  @override
  String get vaultCreating => 'Verrouillage du dossier…';

  @override
  String get vaultCurrentPassword => 'Mot de passe actuel';

  @override
  String get vaultDecryptAction => 'Déchiffrer';

  @override
  String get vaultDecryptBody =>
      'Tout le contenu est déchiffré et le dossier redevient un dossier normal. Il sera de nouveau visible par les personnes avec qui il est partagé ainsi que par l\'indexation.';

  @override
  String get vaultDecryptHint => 'Le retransformer en dossier normal';

  @override
  String get vaultDecryptTitle =>
      'Déchiffrer et déverrouiller définitivement le dossier';

  @override
  String get vaultDecrypted => 'Le dossier est de nouveau un dossier normal';

  @override
  String get vaultDecrypting => 'Déchiffrement…';

  @override
  String get vaultDeleteConfirmBody =>
      'Les éléments supprimés d\'un dossier verrouillé ne sont PAS placés dans la corbeille. Cette action est irréversible.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'Supprimer définitivement $summary ?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '« $name » et TOUT son contenu seront détruits. Il n\'y a pas de corbeille ni de retour en arrière possible.';
  }

  @override
  String get vaultDeleteFinalTitle =>
      'Supprimer définitivement le dossier verrouillé ?';

  @override
  String get vaultDeleteHint => 'Détruit le dossier et tout son contenu';

  @override
  String get vaultDeleteNameMismatch => 'Le nom ne correspond pas';

  @override
  String get vaultDeleteTitle => 'Supprimer définitivement';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Saisissez « $name » pour confirmer';
  }

  @override
  String vaultDeleted(String summary) {
    return 'Supprimé définitivement : $summary';
  }

  @override
  String get vaultDeletedForever => 'Le dossier verrouillé a été supprimé';

  @override
  String get vaultDevices => 'Appareils avec déverrouillage biométrique';

  @override
  String get vaultEmpty => 'Ce dossier verrouillé est vide';

  @override
  String get vaultEmptyHint =>
      'Envoyez des photos ou importez-les depuis votre bibliothèque.';

  @override
  String get vaultEncrypting => 'Chiffrement…';

  @override
  String vaultExportBody(String summary, String dest) {
    return 'Les éléments ($summary) seront déchiffrés dans $dest et ne seront plus protégés.';
  }

  @override
  String get vaultExportCopy => 'Copier hors du coffre-fort';

  @override
  String get vaultExportHere => 'Exporter ici';

  @override
  String get vaultExportMove => 'Déplacer hors du coffre-fort';

  @override
  String get vaultExportOut => 'Exporter vers la bibliothèque…';

  @override
  String get vaultExportTo => 'Exporter vers un dossier';

  @override
  String get vaultExportToDevice =>
      'Enregistrer dans la galerie de l\'appareil';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments exportés',
      many: '$count d\'éléments exportés',
      one: '1 élément exporté',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Exportation…';

  @override
  String get vaultImportCopy => 'Copier (conserver l\'original)';

  @override
  String get vaultImportCopyHint =>
      'L\'original non chiffré reste dans la bibliothèque';

  @override
  String get vaultImportFromLibrary => 'Importer depuis la bibliothèque';

  @override
  String get vaultImportMove => 'Déplacer (recommandé)';

  @override
  String get vaultImportMoveHint => 'L\'original est retiré de la bibliothèque';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importer $count éléments',
      many: 'Importer $count d\'éléments',
      one: 'Importer 1 élément',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments importés',
      many: '$count d\'éléments importés',
      one: '1 élément importé',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Importation…';

  @override
  String get vaultJobFailed => 'L\'opération a échoué';

  @override
  String get vaultLockFolderAction => 'Verrouiller le dossier';

  @override
  String get vaultLockNow => 'Verrouiller maintenant';

  @override
  String get vaultLocked => 'Verrouillé';

  @override
  String get vaultUnlocked => 'Déverrouillé';

  @override
  String get vaultNewPassword => 'Nouveau mot de passe';

  @override
  String get vaultNoDevices => 'Aucun appareil enregistré';

  @override
  String get vaultOwnerOnly =>
      'Seul le propriétaire peut ouvrir ce dossier verrouillé';

  @override
  String get vaultPassword => 'Mot de passe';

  @override
  String get vaultPasswordChanged => 'Mot de passe modifié';

  @override
  String get vaultPasswordConfirm => 'Confirmer le mot de passe';

  @override
  String vaultPasswordHint(int min) {
    return 'Choisissez un mot de passe robuste d\'au moins $min caractères. Vous en aurez besoin pour ouvrir le dossier.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers non chiffrés ont été trouvés dans ce dossier',
      many: '$count de fichiers non chiffrés ont été trouvés dans ce dossier',
      one: '1 fichier non chiffré a été trouvé dans ce dossier',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'Le dossier est en lecture seule jusqu\'à la fin de l\'opération.';

  @override
  String get vaultRevokeDeviceBody =>
      'Cet appareil ne pourra plus déverrouiller le dossier par biométrie.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'Révoquer « $name » ?';
  }

  @override
  String get vaultRootName => 'Dossier verrouillé';

  @override
  String get vaultRotateKey => 'Renouveler la clé de récupération';

  @override
  String get vaultRotateKeyAction => 'Créer une nouvelle clé';

  @override
  String get vaultRotateKeyHint =>
      'L\'ancienne clé de récupération cesse de fonctionner';

  @override
  String get vaultSetPassword => 'Définir un mot de passe';

  @override
  String get vaultSettings => 'Paramètres du dossier verrouillé';

  @override
  String get errInsufficientStorage =>
      'Le serveur manque d\'espace de stockage. Libérez de l\'espace sur le serveur et réessayez.';

  @override
  String get errVaultCorrupt =>
      'Ce dossier est endommagé et ne peut pas être lu. Contactez l\'administrateur.';

  @override
  String get vaultPasswordNeededTitle =>
      'Saisissez le mot de passe du dossier pour continuer';

  @override
  String get mapTruncated =>
      'Seuls les 50 000 lieux les plus récents sont affichés';

  @override
  String get addToFavorites => 'Ajouter aux favoris';

  @override
  String get removeFromFavorites => 'Retirer des favoris';

  @override
  String get favoritesFolders => 'Dossiers';

  @override
  String get favoritesCardHint =>
      'Les photos, vidéos et dossiers que vous avez marqués';

  @override
  String get linkedFolders => 'Dossiers liés';

  @override
  String get folderMissing => 'Introuvable';

  @override
  String get folderMissingHint => 'Ce dossier n\'existe plus.';

  @override
  String get removeLink => 'Supprimer le lien';

  @override
  String get removeLinkConfirm =>
      'Le dossier reste à sa place ; seul son lien avec cet album est supprimé. Les photos ajoutées individuellement restent dans l\'album.';

  @override
  String get linkRemoved => 'Lien supprimé';

  @override
  String get albumFolderModeTitle => 'Comment ajouter les dossiers';

  @override
  String get albumFolderLink =>
      'Lier le dossier (les nouvelles photos apparaissent automatiquement)';

  @override
  String get albumFolderSnapshot => 'Seulement les photos actuelles';

  @override
  String get albumIncludeSubfolders => 'Inclure les sous-dossiers';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dossiers liés à l\'album',
      many: '$count de dossiers liés à l\'album',
      one: '1 dossier lié à l\'album',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Ajouté aux favoris';

  @override
  String get favoritesRemovedFolders => 'Retiré des favoris';

  @override
  String get favoritesFoldersEmptyHint =>
      'Appuyez sur le cœur d\'une photo ou d\'un dossier pour l\'ajouter ici.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'Ce serveur exécute PhotoRack $version, une version antérieure à la $min requise par cette application. Certaines fonctionnalités peuvent ne pas fonctionner. Demandez à l\'administrateur de mettre à jour le serveur.';
  }

  @override
  String get serverApiNewerWarning =>
      'Ce serveur utilise une API plus récente que celle que comprend cette application. Veuillez mettre à jour l\'application.';

  @override
  String get storageUnavailableWarning =>
      'Le serveur ne peut pas accéder à la bibliothèque de photos pour le moment. La navigation peut échouer et aucune modification n\'est possible tant qu\'un administrateur n\'a pas résolu le problème.';

  @override
  String get serverBuildLabel => 'Version du serveur';

  @override
  String get folderCoverMenu => 'Utiliser comme couverture du dossier';

  @override
  String get folderCoverTitle => 'Utiliser comme couverture du dossier';

  @override
  String get folderCoverHint =>
      'Choisissez le dossier que cette photo doit représenter. Chaque dossier de sa branche peut l\'utiliser, jusqu\'au sommet de l\'espace.';

  @override
  String get folderCoverCurrent => 'actuelle';

  @override
  String get folderCoverNone =>
      'Vous ne pouvez modifier la couverture d\'aucun dossier de cette branche.';

  @override
  String folderCoverSet(String name) {
    return 'Cette photo est désormais la couverture de « $name »';
  }

  @override
  String get folderCoverReset => 'Utiliser la couverture automatique';

  @override
  String folderCoverResetDone(String name) {
    return '« $name » utilise de nouveau sa couverture automatique';
  }

  @override
  String get findAlbum => 'Rechercher un album';

  @override
  String get backupCameraHint =>
      'Photos et vidéos prises avec l\'appareil photo (recommandé)';

  @override
  String get backupAllPhotosHint =>
      'Tout le contenu du téléphone : y compris les captures d\'écran, les images de Viber, WhatsApp et d\'autres applications, et les téléchargements';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Envoyées : $uploaded · Déjà sur le serveur : $already';
  }

  @override
  String backupLargeTitle(int count) {
    return 'Envoyer $count fichiers ?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '$send photos et vidéos de ce téléphone ne sont pas sur le serveur et seront envoyées. $placed autres sont déjà sur le serveur ; elles seront seulement placées dans le dossier de sauvegarde, sans envoi.\n\nSi vous avez déjà copié ces photos sur le serveur autrement, annulez et vérifiez que la copie est dans la bibliothèque.';
  }

  @override
  String get backupLargeGo => 'Envoyer';

  @override
  String get backupTargetPick => 'Dossier de sauvegarde';

  @override
  String get backupTargetHere => 'Sauvegarder ici';

  @override
  String get backupTargetPersonalOnly =>
      'Choisissez un dossier de votre espace personnel';

  @override
  String get backupLayout => 'Sous-dossiers';

  @override
  String get backupLayoutYearMonth => 'Année et mois (2024/05)';

  @override
  String get backupLayoutYear => 'Année (2024)';

  @override
  String get backupLayoutNone => 'Aucun, tout dans un dossier';

  @override
  String get backupLayoutHint =>
      'S\'applique aux nouveaux envois ; les fichiers déjà sauvegardés restent où ils sont.';

  @override
  String get viewerShowTools => 'Afficher les outils';

  @override
  String get viewerOpenRaw => 'Ouvrir le fichier RAW';

  @override
  String get viewerBackFromRaw => 'Revenir à la photo';

  @override
  String get viewerHideTools => 'Masquer les outils';

  @override
  String get accountsTitle => 'Serveurs et comptes';

  @override
  String get accountAdd => 'Ajouter un serveur ou un compte';

  @override
  String get accountSignedOut => 'Déconnecté : touchez pour vous connecter';

  @override
  String get accountBackupHere => 'La sauvegarde du téléphone va ici';

  @override
  String get accountRemove => 'Retirer de ce téléphone';

  @override
  String accountRemoveConfirm(String name, String url) {
    return 'Retirer $name ($url) de ce téléphone ? Vous en serez déconnecté et la trace de ce que ce téléphone y a sauvegardé sera oubliée. Rien n\'est supprimé sur le serveur.';
  }

  @override
  String get accountSignInThere => 'S\'y connecter';

  @override
  String get changeAddress => 'Changer d\'adresse';

  @override
  String get changeAddressHint =>
      'La nouvelle adresse de ce serveur, par exemple après un changement de domaine. La connexion, la sauvegarde et les réglages sont conservés.';

  @override
  String get addressChanged => 'Adresse changée';

  @override
  String get addressUnreachable =>
      'Aucun serveur PhotoRack ne répond à cette adresse.';

  @override
  String get addressOtherServer =>
      'Cette adresse mène à un autre serveur PhotoRack. Vous pouvez l\'ajouter comme autre compte.';

  @override
  String get addressCannotVerify =>
      'Impossible de vérifier qu\'il s\'agit du même serveur (PhotoRack 1.6.0 ou plus récent est requis et l\'ancienne adresse doit encore répondre). Vous pouvez plutôt vous connecter à la nouvelle adresse.';

  @override
  String get backupServer => 'Sauvegarde vers';

  @override
  String get backupServerPick =>
      'Quel serveur reçoit la sauvegarde du téléphone ?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Réglé dans $name : passez à ce compte pour le modifier';
  }

  @override
  String get personUsePhoto => 'Utiliser comme sa photo';

  @override
  String get personPhotoSet => 'Photo définie';

  @override
  String get peopleMergeChoose =>
      'Choisissez la personne à conserver. Les autres y seront fusionnées.';

  @override
  String get peopleMergeInto => 'Fusionner avec une autre personne';

  @override
  String get peopleMergeSelected => 'Fusionner la sélection';

  @override
  String get peopleSelect => 'Sélectionner';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by appelle cette personne $name';
  }

  @override
  String get personNameUse => 'Utiliser le nom';

  @override
  String get inboxTitle => 'Notifications';

  @override
  String get inboxEmpty => 'Aucune notification.';

  @override
  String get inboxMarkAll => 'Tout marquer comme lu';

  @override
  String get inboxClear => 'Effacer';

  @override
  String inboxShare(String by, String name) {
    return '$by a partagé le dossier $name avec vous';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by a partagé l\'album $name avec vous';
  }

  @override
  String get inboxNewPeople =>
      'De nouvelles personnes ont été trouvées dans vos photos';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by a ajouté des photos à $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Votre lien $name a été ouvert';
  }

  @override
  String get twoStepChoose => 'Comment voulez-vous recevoir les codes ?';

  @override
  String get twoStepApp => 'Application d\'authentification';

  @override
  String get twoStepAppHint =>
      'Un code d\'une application comme Aegis ou Google Authenticator. Le plus sûr ; nécessaire pour l\'accès complet.';

  @override
  String get twoStepEmail => 'E-mail';

  @override
  String get twoStepEmailHint =>
      'Un code vous est envoyé par e-mail à chaque connexion.';

  @override
  String get twoStepEmailIntro =>
      'À chaque connexion, un code à 6 chiffres sera envoyé à cette adresse.';

  @override
  String get twoStepAddress => 'Adresse e-mail';

  @override
  String get twoStepSendCode => 'Envoyer un code';

  @override
  String twoStepSent(String addr) {
    return 'Nous avons envoyé un code à $addr.';
  }

  @override
  String get twoStepSendAgain => 'Renvoyer';

  @override
  String twoStepLoginHint(String addr) {
    return 'Nous avons envoyé un code à 6 chiffres à $addr. Saisissez-le ici, ou un code de récupération.';
  }

  @override
  String get twoStepMailWait =>
      'Un code a été envoyé il y a un instant : consultez vos e-mails (et le dossier spam).';

  @override
  String get twoStepMailFailed =>
      'Le code n\'a pas pu être envoyé par e-mail. Réessayez dans un moment ou utilisez un code de récupération.';

  @override
  String twoStepOnEmail(String addr) {
    return 'La validation en deux étapes est activée : les codes sont envoyés à $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'L\'accès complet nécessite l\'application d\'authentification : les codes par e-mail ne suffisent pas. Désactivez la validation en deux étapes et réactivez-la avec l\'application.';

  @override
  String get vaultLockOnLeave => 'Quand je la quitte (demande à chaque fois)';

  @override
  String get vaultLocksOnLeave => 'Se verrouille quand vous la quittez';

  @override
  String get vaultPinTitle => 'Code PIN ou schéma';

  @override
  String get vaultPinOffHint =>
      'Ouvrir ce dossier verrouillé avec son propre code PIN ou schéma sur cet appareil';

  @override
  String get vaultPinOnPin => 'Activé : code PIN sur cet appareil';

  @override
  String get vaultPinOnPattern => 'Activé : schéma sur cet appareil';

  @override
  String get vaultPinKindPin => 'Code PIN';

  @override
  String get vaultPinKindPattern => 'Schéma';

  @override
  String get vaultPinEnter => 'Saisissez un code PIN (au moins 4 chiffres)';

  @override
  String get vaultPinRepeat => 'Saisissez à nouveau le code PIN';

  @override
  String get vaultPatternDraw => 'Dessinez un schéma (au moins 4 points)';

  @override
  String get vaultPatternRepeat => 'Dessinez à nouveau le schéma';

  @override
  String get vaultPinMismatch => 'Ils ne correspondent pas. Réessayez.';

  @override
  String get vaultPatternTooShort => 'Reliez au moins 4 points.';

  @override
  String get vaultPinSetupHint =>
      'Uniquement pour ce dossier verrouillé sur cet appareil. Après 5 essais erronés, il est supprimé et le mot de passe est nécessaire.';

  @override
  String get vaultPinEnabled => 'Déverrouillage par code PIN activé';

  @override
  String get vaultPinDisabled => 'Déverrouillage par code PIN désactivé';

  @override
  String vaultPinWrong(int n) {
    return 'Incorrect. Essais restants : $n';
  }

  @override
  String get vaultPinRemoved =>
      'Trop d’essais erronés : déverrouillez avec le mot de passe et définissez à nouveau le code PIN.';

  @override
  String get vaultUsePin => 'Utiliser le code PIN';

  @override
  String get vaultUsePattern => 'Utiliser le schéma';

  @override
  String get vaultPinUnlockHint => 'Saisissez le code PIN';

  @override
  String get vaultPatternUnlockHint => 'Dessinez le schéma';

  @override
  String get castToTv => 'Caster sur la TV';

  @override
  String get castChooseTv => 'Choisir une TV';

  @override
  String get castSearching => 'Recherche de téléviseurs…';

  @override
  String get castNoneFound =>
      'Aucune TV trouvée pour l’instant. Vérifiez qu’elle est allumée, sur le même réseau Wi-Fi que le téléphone et qu’aucun VPN n’est actif.';

  @override
  String get castUnavailable =>
      'La diffusion n’a pas pu démarrer. Vérifiez que les services Google Play sont installés et à jour.';

  @override
  String castShowingOn(String name) {
    return 'Affiché sur $name';
  }

  @override
  String get castStop => 'Arrêter la diffusion';

  @override
  String get castPreparing => 'Préparation de la vidéo pour la TV…';

  @override
  String get castUnsupported => 'Ce fichier ne peut pas être affiché sur la TV';

  @override
  String get castFailed => 'Impossible de l\'envoyer à la TV';

  @override
  String get castConnectFailed => 'Impossible de se connecter à la TV';

  @override
  String get castPlay => 'Lire';

  @override
  String get castPause => 'Pause';

  @override
  String get castBack10 => 'Reculer de 10 secondes';

  @override
  String get castForward10 => 'Avancer de 10 secondes';

  @override
  String inboxBackupFailed(String name) {
    return 'La sauvegarde $name a échoué';
  }

  @override
  String get themeColors => 'Couleurs';

  @override
  String get themeHint =>
      'Les couleurs sont liées à votre compte : elles sont les mêmes dans chaque navigateur et dans l\'application. Le reste s\'y adapte pour que tout reste lisible. L\'affichage d\'une photo reste sombre.';

  @override
  String get loginPicMenu => 'Utiliser sur la page de connexion';

  @override
  String get loginPicConfirm =>
      'Toute personne qui ouvre la page de connexion verra cette photo, même sans compte.';

  @override
  String get loginPicSet => 'L\'image est sur la page de connexion';

  @override
  String get themeOwnAccent => 'Couleur principale personnelle';

  @override
  String get themeOwnBgLight => 'Fond en mode clair';

  @override
  String get themeOwnBgDark => 'Fond en mode sombre';

  @override
  String get themeNameGreen => 'Vert';

  @override
  String get themeNameOcean => 'Océan';

  @override
  String get themeNameViolet => 'Violet';

  @override
  String get themeNameRose => 'Rose';

  @override
  String get themeNameTerracotta => 'Terre cuite';

  @override
  String get themeNameGold => 'Or';

  @override
  String get themeNameGraphite => 'Graphite';

  @override
  String get colorHue => 'Teinte';

  @override
  String get colorSaturation => 'Saturation';

  @override
  String get colorLightness => 'Luminosité';

  @override
  String get shareSaveIn => 'Les nouvelles photos sont enregistrées dans';

  @override
  String get shareSaveHere => 'Enregistrer ici';

  @override
  String get shareSaveHint =>
      'Ce qui est déjà sur le serveur n’est pas envoyé à nouveau.';

  @override
  String get shareNoAlbum => 'Enregistrer seulement, sans album';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments sont sur le serveur',
      one: '1 élément est sur le serveur',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments étaient déjà dans l’album',
      one: '1 élément était déjà dans l’album',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments n’ont pas été ajoutés',
      one: '1 élément n’a pas été ajouté',
    );
    return '$_temp0 : déjà dans l’album, ou son propriétaire ne voit pas le dossier où ils sont enregistrés.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Cet album appartient à $name. Il ne montre que les photos que $name peut voir : enregistrez-les dans un dossier auquel vous avez tous deux accès.';
  }

  @override
  String get sharePickFolder => 'Choisir un dossier';

  @override
  String get shareOpenAlbum => 'Ouvrir l’album';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Restauration du lieu des photos $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Photos sur le serveur dont le lieu a été restauré : $count';
  }
}
