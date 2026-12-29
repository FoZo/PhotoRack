// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Modern Greek (`el`).
class AppLocalizationsEl extends AppLocalizations {
  AppLocalizationsEl([String locale = 'el']) : super(locale);

  @override
  String get languageName => 'Ελληνικά';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Ακύρωση';

  @override
  String get back => 'Πίσω';

  @override
  String get retry => 'Επανάληψη';

  @override
  String get save => 'Αποθήκευση';

  @override
  String get delete => 'Διαγραφή';

  @override
  String get create => 'Δημιουργία';

  @override
  String get copy => 'Αντιγραφή';

  @override
  String get copied => 'Αντιγράφηκε';

  @override
  String get share => 'Κοινοποίηση';

  @override
  String get rename => 'Μετονομασία';

  @override
  String get edit => 'Επεξεργασία';

  @override
  String get more => 'Περισσότερα';

  @override
  String get info => 'Πληροφορίες';

  @override
  String get done => 'Τέλος';

  @override
  String get never => 'Ποτέ';

  @override
  String get select => 'Επιλογή';

  @override
  String get selectAll => 'Επιλογή όλων';

  @override
  String get reset => 'Επαναφορά';

  @override
  String get discard => 'Απόρριψη';

  @override
  String get continueLabel => 'Συνέχεια';

  @override
  String get verify => 'Επαλήθευση';

  @override
  String get date => 'Ημερομηνία';

  @override
  String get folder => 'Φάκελος';

  @override
  String get location => 'Τοποθεσία';

  @override
  String get dimensions => 'Λεπτομέρειες';

  @override
  String get version => 'Έκδοση';

  @override
  String get admin => 'διαχειριστής';

  @override
  String selectedCount(int count) {
    return 'Επιλέχθηκαν: $count';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία',
      one: '1 στοιχείο',
      zero: 'Κενό',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count φάκελοι',
      one: '$count φάκελος',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ημέρες',
      one: '1 ημέρα',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Χρονολόγιο';

  @override
  String get navFolders => 'Φάκελοι';

  @override
  String get navBackup => 'Αντίγραφα ασφαλείας';

  @override
  String get navMore => 'Περισσότερα';

  @override
  String get errNetwork =>
      'Δεν είναι δυνατή η σύνδεση με τον διακομιστή. Ελέγξτε τη σύνδεσή σας και τη διεύθυνση του διακομιστή.';

  @override
  String get errGeneric => 'Κάτι πήγε στραβά.';

  @override
  String get errForbidden => 'Δεν έχετε δικαίωμα να το κάνετε αυτό.';

  @override
  String get errNotFound => 'Δεν βρέθηκε.';

  @override
  String get errQuota => 'Υπερβήκατε το όριο αποθηκευτικού χώρου.';

  @override
  String get errUnsupported => 'Αυτός ο τύπος αρχείου δεν υποστηρίζεται.';

  @override
  String errTooMany(int seconds) {
    return 'Πάρα πολλές απόπειρες. Δοκιμάστε ξανά σε $seconds δ.';
  }

  @override
  String get errIpBlocked =>
      'Αυτή η διεύθυνση έχει αποκλειστεί από τον διαχειριστή του διακομιστή.';

  @override
  String get errIpNotAllowed =>
      'Αυτός ο λογαριασμός δεν μπορεί να χρησιμοποιηθεί από αυτήν τη διεύθυνση. Οι επιτρεπόμενες διευθύνσεις ορίζονται στην εφαρμογή ιστού.';

  @override
  String get errCaptcha => 'Ο έλεγχος σύνδεσης απέτυχε. Δοκιμάστε ξανά.';

  @override
  String get errInvalidName =>
      'Μη έγκυρο όνομα. Μην χρησιμοποιείτε \"/\" ή τελεία στην αρχή.';

  @override
  String get errInvalidUrl => 'Εισαγάγετε μια έγκυρη διεύθυνση διακομιστή.';

  @override
  String get errNoToken => 'Ο διακομιστής δεν επέστρεψε διακριτικό συνεδρίας.';

  @override
  String get errGalleryPermission =>
      'Η πρόσβαση στη συλλογή φωτογραφιών απορρίφθηκε. Επιτρέψτε την στις ρυθμίσεις συστήματος.';

  @override
  String get galleryLimitedTitle =>
      'Η εφαρμογή δεν βλέπει όλες τις φωτογραφίες';

  @override
  String get galleryLimitedText =>
      'Το Android της δίνει μόνο όσες φωτογραφίες επιλέξατε ή καμία. Για να επιλέξετε άλμπουμ και να αντιγραφούν όλα, επιτρέψτε όλες τις φωτογραφίες: Άδειες > Φωτογραφίες και βίντεο > Να επιτρέπονται όλες.';

  @override
  String get connectToServer => 'Σύνδεση με τον διακομιστή σας';

  @override
  String get connectHint => 'Εισαγάγετε τη διεύθυνση του διακομιστή PhotoRack.';

  @override
  String get serverUrl => 'Διεύθυνση διακομιστή';

  @override
  String get httpWarning =>
      'Αυτή η σύνδεση δεν είναι κρυπτογραφημένη (http). Ο κωδικός πρόσβασης και οι φωτογραφίες σας μπορεί να υποκλαπούν. Χρησιμοποιήστε την μόνο σε αξιόπιστο τοπικό δίκτυο.';

  @override
  String get signIn => 'Σύνδεση';

  @override
  String get username => 'Όνομα χρήστη';

  @override
  String get password => 'Κωδικός πρόσβασης';

  @override
  String get showPassword => 'Εμφάνιση κωδικού πρόσβασης';

  @override
  String get hidePassword => 'Απόκρυψη κωδικού πρόσβασης';

  @override
  String get server2faNote =>
      'Αυτός ο διακομιστής απαιτεί έλεγχο ταυτότητας δύο παραγόντων.';

  @override
  String get twoFaTitle => 'Έλεγχος ταυτότητας δύο παραγόντων';

  @override
  String get twoFaLoginHint =>
      'Εισαγάγετε τον 6ψήφιο κωδικό από την εφαρμογή ελέγχου ταυτότητας ή έναν κωδικό ανάκτησης.';

  @override
  String get twoFaCodeOrRecovery => 'Κωδικός ή κωδικός ανάκτησης';

  @override
  String get twoFaCode => '6ψήφιος κωδικός';

  @override
  String get twoFaRequiredTitle => 'Ρύθμιση ελέγχου ταυτότητας δύο παραγόντων';

  @override
  String get twoFaRequiredBody =>
      'Ο διακομιστής απαιτεί έλεγχο ταυτότητας δύο παραγόντων. Ρυθμίστε τον τώρα για να συνεχίσετε να χρησιμοποιείτε το PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'Επιβεβαιώστε τον κωδικό πρόσβασής σας για να δημιουργηθεί ένα μυστικό κλειδί για την εφαρμογή ελέγχου ταυτότητας.';

  @override
  String get twoFaScanInstructions =>
      'Σαρώστε τον κωδικό QR με μια εφαρμογή ελέγχου ταυτότητας ή εισαγάγετε το μυστικό κλειδί χειροκίνητα. Στη συνέχεια πληκτρολογήστε τον 6ψήφιο κωδικό.';

  @override
  String get twoFaSecretLabel => 'Μυστικό κλειδί';

  @override
  String get verifyAndEnable => 'Επαλήθευση και ενεργοποίηση';

  @override
  String get currentPassword => 'Τρέχων κωδικός πρόσβασης';

  @override
  String get recoveryCodesTitle => 'Κωδικοί ανάκτησης';

  @override
  String get recoveryCodesHint =>
      'Φυλάξτε αυτούς τους κωδικούς με ασφάλεια. Ο καθένας χρησιμοποιείται μία φορά, αν χάσετε την πρόσβαση στην εφαρμογή ελέγχου ταυτότητας. Δεν θα εμφανιστούν ξανά.';

  @override
  String get recoverySaved => 'Αποθήκευσα τους κωδικούς';

  @override
  String get logout => 'Αποσύνδεση';

  @override
  String get logoutConfirm => 'Αποσύνδεση από αυτήν τη συσκευή;';

  @override
  String get scope => 'Εμβέλεια';

  @override
  String get scopeAll => 'Όλες οι φωτογραφίες';

  @override
  String get scopePersonal => 'Προσωπικά';

  @override
  String get scopeShared => 'Κοινόχρηστα';

  @override
  String get search => 'Αναζήτηση';

  @override
  String get timelineEmpty => 'Δεν υπάρχουν ακόμη φωτογραφίες';

  @override
  String get timelineEmptyHint =>
      'Μεταφορτώστε φωτογραφίες ή ενεργοποιήστε τα αντίγραφα ασφαλείας για να τις δείτε εδώ.';

  @override
  String get fastScroller => 'Γρήγορη κύλιση';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'πριν από $years έτη',
      one: 'πριν από 1 έτος',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Όλοι οι φάκελοι';

  @override
  String get newFolder => 'Νέος φάκελος';

  @override
  String get folderName => 'Όνομα φακέλου';

  @override
  String get noSubfolders => 'Δεν υπάρχουν υποφάκελοι εδώ';

  @override
  String get folderEmpty => 'Αυτός ο φάκελος είναι άδειος';

  @override
  String get folderEmptyHint =>
      'Μεταφορτώστε φωτογραφίες με το παρακάτω κουμπί.';

  @override
  String get sort => 'Ταξινόμηση';

  @override
  String get sortDate => 'Ημερομηνία';

  @override
  String get sortName => 'Όνομα';

  @override
  String get sortSize => 'Μέγεθος';

  @override
  String get ascending => 'αύξουσα';

  @override
  String get descending => 'φθίνουσα';

  @override
  String get upload => 'Μεταφόρτωση';

  @override
  String get uploadHere => 'Μεταφόρτωση εδώ';

  @override
  String get moveTo => 'Μετακίνηση σε...';

  @override
  String get copyTo => 'Αντιγραφή σε...';

  @override
  String get moveHere => 'Μετακίνηση εδώ';

  @override
  String get copyHere => 'Αντιγραφή εδώ';

  @override
  String get shareWithUser => 'Κοινοποίηση σε χρήστη';

  @override
  String get searchUsers => 'Αναζήτηση χρηστών';

  @override
  String get alreadySharedWith => 'Κοινόχρηστο με';

  @override
  String get stopSharing => 'Διακοπή κοινοποίησης';

  @override
  String get permRead => 'Μόνο ανάγνωση';

  @override
  String get permWrite => 'Με δικαίωμα επεξεργασίας';

  @override
  String sharedWith(String name) {
    return 'Κοινόχρηστο με $name';
  }

  @override
  String get createLink => 'Δημιουργία δημόσιου συνδέσμου';

  @override
  String get manageLinks => 'Δημόσιοι σύνδεσμοι';

  @override
  String get linkCreated => 'Ο σύνδεσμος δημιουργήθηκε';

  @override
  String get allowDownload => 'Να επιτρέπεται η λήψη';

  @override
  String get linkExpires => 'Λήγει';

  @override
  String get linkPasswordOptional => 'Κωδικός πρόσβασης (προαιρετικό)';

  @override
  String get passwordProtected => 'Με κωδικό πρόσβασης';

  @override
  String get noLinks => 'Δεν υπάρχουν δημόσιοι σύνδεσμοι για αυτόν τον φάκελο.';

  @override
  String get downloadZip => 'Λήψη ως ZIP';

  @override
  String get preparingZip => 'Προετοιμασία αρχείου ZIP...';

  @override
  String get downloading => 'Λήψη...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Διαγραφή $count στοιχείων;',
      one: 'Διαγραφή 1 στοιχείου;',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return 'Διαγραφή του \"$name\";';
  }

  @override
  String get deleteGoesToTrash =>
      'Τα στοιχεία μετακινούνται στον κάδο και μπορούν να επαναφερθούν.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία μετακινήθηκαν στον κάδο',
      one: '1 στοιχείο μετακινήθηκε στον κάδο',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία μετακινήθηκαν',
      one: '1 στοιχείο μετακινήθηκε',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία αντιγράφηκαν',
      one: '1 στοιχείο αντιγράφηκε',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return 'Αποτυχίες: $count';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία αποθηκεύτηκαν στη συλλογή σας',
      one: '1 στοιχείο αποθηκεύτηκε στη συλλογή σας',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Αποθήκευση στη συσκευή';

  @override
  String get favorite => 'Αγαπημένο';

  @override
  String get showInFolder => 'Εμφάνιση στον φάκελο';

  @override
  String get editDate => 'Επεξεργασία ημερομηνίας';

  @override
  String get videoFailed =>
      'Δεν ήταν δυνατή η προετοιμασία του βίντεο για αναπαραγωγή.';

  @override
  String get videoWatch1080 => 'Προβολή σε 1080p';

  @override
  String videoProcessing(int percent) {
    return 'Προετοιμασία βίντεο... $percent%';
  }

  @override
  String get saveChanges => 'Αποθήκευση αλλαγών';

  @override
  String get saveOverwrite => 'Αντικατάσταση πρωτοτύπου';

  @override
  String get saveOverwriteHint => 'Το πρωτότυπο μετακινείται στον κάδο.';

  @override
  String get saveCopy => 'Αποθήκευση ως αντίγραφο';

  @override
  String get saveCopyHint => 'Δημιουργεί νέο αρχείο δίπλα στο πρωτότυπο.';

  @override
  String get saving => 'Αποθήκευση...';

  @override
  String get discardChanges => 'Απόρριψη αλλαγών;';

  @override
  String get rotateLeft => 'Περιστροφή αριστερά';

  @override
  String get rotateRight => 'Περιστροφή δεξιά';

  @override
  String get flipHorizontal => 'Οριζόντια αναστροφή';

  @override
  String get flipVertical => 'Κατακόρυφη αναστροφή';

  @override
  String get toolRotate => 'Περιστροφή';

  @override
  String get toolCrop => 'Περικοπή';

  @override
  String get toolAdjust => 'Ρύθμιση';

  @override
  String get cropFree => 'Ελεύθερη';

  @override
  String get brightness => 'Φωτεινότητα';

  @override
  String get contrast => 'Αντίθεση';

  @override
  String get saturation => 'Κορεσμός';

  @override
  String get mute => 'Σίγαση';

  @override
  String trimLength(String duration) {
    return 'Διάρκεια $duration';
  }

  @override
  String get pickMedia => 'Επιλογή φωτογραφιών και βίντεο';

  @override
  String get allPhotos => 'Όλες οι φωτογραφίες';

  @override
  String get noDeviceMedia =>
      'Δεν υπάρχουν φωτογραφίες ή βίντεο σε αυτήν τη συσκευή';

  @override
  String uploadCount(int count) {
    return 'Μεταφόρτωση ($count)';
  }

  @override
  String get uploading => 'Μεταφόρτωση';

  @override
  String get uploadFinished => 'Η μεταφόρτωση ολοκληρώθηκε';

  @override
  String uploadingFile(int index, int total) {
    return 'Αρχείο $index από $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count σφάλματα',
      one: '1 σφάλμα',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Αντίγραφα ασφαλείας αυτής της συσκευής';

  @override
  String get backupNoAlbums => 'Επιλέξτε άλμπουμ για αντίγραφα ασφαλείας';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Επιλέχθηκαν $count άλμπουμ',
      one: 'Επιλέχθηκε 1 άλμπουμ',
      zero: 'Δεν επιλέχθηκαν άλμπουμ',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Άλμπουμ για αντίγραφα ασφαλείας';

  @override
  String get chooseAlbumsHint =>
      'Οι φωτογραφίες και τα βίντεο των επιλεγμένων άλμπουμ μεταφορτώνονται στον διακομιστή σας.';

  @override
  String get backupTotal => 'Στη συσκευή';

  @override
  String get backupDone => 'Με αντίγραφο ασφαλείας';

  @override
  String get backupRemaining => 'Απομένουν';

  @override
  String get backupNow => 'Δημιουργία αντιγράφων τώρα';

  @override
  String get backupIdle => 'Έτοιμο';

  @override
  String get backupCancelled => 'Η δημιουργία αντιγράφων ασφαλείας ακυρώθηκε';

  @override
  String get backupFinished => 'Υπάρχουν αντίγραφα ασφαλείας για όλα';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count σφάλματα',
      one: '1 σφάλμα',
    );
    return 'Ολοκληρώθηκε με $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Η δημιουργία αντιγράφων ασφαλείας σταμάτησε: $reason';
  }

  @override
  String get backupAlreadyRunning =>
      'Εκτελείται ήδη δημιουργία αντιγράφων ασφαλείας.';

  @override
  String get backupPhaseScanning => 'Σάρωση της συσκευής...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Προετοιμασία αρχείων $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Σύγκριση με τον διακομιστή...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Μεταφόρτωση $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count αρχεία απέτυχαν',
      one: '1 αρχείο απέτυχε',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Ρυθμίσεις αντιγράφων ασφαλείας';

  @override
  String get backupWifiOnly => 'Μόνο μέσω Wi-Fi';

  @override
  String get backupChargingOnly => 'Μόνο κατά τη φόρτιση';

  @override
  String get backupIncludeVideos => 'Συμπερίληψη βίντεο';

  @override
  String get backupBackground => 'Αντίγραφα ασφαλείας στο παρασκήνιο';

  @override
  String get backupBackgroundHint =>
      'Εκτελείται περιοδικά ακόμη και όταν η εφαρμογή είναι κλειστή. Τον ακριβή χρόνο τον αποφασίζει το σύστημα.';

  @override
  String get backupBatteryTitle =>
      'Το Android μπορεί να σταματά το αντίγραφο ασφαλείας';

  @override
  String get backupBatteryText =>
      'Επιτρέψτε στο PhotoRack να χρησιμοποιεί την μπαταρία χωρίς περιορισμούς, ώστε το αντίγραφο ασφαλείας να συνεχίζει με σβηστή οθόνη και στο παρασκήνιο.';

  @override
  String get backupBatterySamsung =>
      'Samsung: ανοίξτε επίσης Ρυθμίσεις → Μπαταρία → Όρια χρήσης στο παρασκήνιο και βεβαιωθείτε ότι το PhotoRack δεν είναι στις Εφαρμογές σε αδράνεια ή στις Εφαρμογές σε βαθιά αδράνεια.';

  @override
  String get backupBatteryAllow => 'Να επιτρέπεται';

  @override
  String get backupBatterySettings => 'Ρυθμίσεις εφαρμογής';

  @override
  String get deviceName => 'Όνομα συσκευής';

  @override
  String get backupTarget => 'Φάκελος στον διακομιστή';

  @override
  String get backupFolderName => 'Όνομα φακέλου αντιγράφων ασφαλείας';

  @override
  String get constraintsNotMet =>
      'Δεν πληρούνται οι προϋποθέσεις για αντίγραφα ασφαλείας';

  @override
  String get notOnWifi => 'Δεν είστε συνδεδεμένοι σε Wi-Fi.';

  @override
  String get notCharging => 'Η συσκευή δεν φορτίζει.';

  @override
  String get runAnyway => 'Εκτέλεση παρ\' όλα αυτά';

  @override
  String get backupNotifTitle => 'Αντίγραφα ασφαλείας PhotoRack';

  @override
  String get backupNotifChannel => 'Πρόοδος αντιγράφων ασφαλείας';

  @override
  String backupNotifUploading(int done, int total) {
    return 'Μεταφορτώθηκαν $done από $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Δημιουργήθηκαν αντίγραφα ασφαλείας για $count αρχεία',
      one: 'Δημιουργήθηκε αντίγραφο ασφαλείας για 1 αρχείο',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return 'Με αντίγραφο ασφαλείας: $count, αποτυχίες: $errors';
  }

  @override
  String get backupNotifFailed =>
      'Η δημιουργία αντιγράφων ασφαλείας σταμάτησε. Θα γίνει νέα προσπάθεια αργότερα.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Η δημιουργία αντιγράφων σταμάτησε: $reason. Θα γίνει νέα προσπάθεια αργότερα.';
  }

  @override
  String get favorites => 'Αγαπημένα';

  @override
  String get favoritesEmpty => 'Δεν υπάρχουν ακόμη αγαπημένα';

  @override
  String get favoritesEmptyHint =>
      'Πατήστε την καρδιά σε μια φωτογραφία ή έναν φάκελο για να τα προσθέσετε εδώ.';

  @override
  String get searchFieldHint => 'Όνομα αρχείου, φάκελος ή φωτογραφική μηχανή';

  @override
  String get searchHint => 'Αναζητήστε με όνομα ή επιλέξτε φίλτρο';

  @override
  String get searchNoResults => 'Δεν βρέθηκε τίποτα';

  @override
  String get typeImages => 'Φωτογραφίες';

  @override
  String get typeVideos => 'Βίντεο';

  @override
  String get typeAll => 'Όλα';

  @override
  String get mediaTypeFilter => 'Τύπος';

  @override
  String get includeSubfolders => 'Συμπερίληψη υποφακέλων';

  @override
  String get dateRange => 'Εύρος ημερομηνιών';

  @override
  String get memories => 'Αναμνήσεις';

  @override
  String get memoriesEmpty => 'Καμία ανάμνηση σήμερα';

  @override
  String get memoriesEmptyHint =>
      'Οι φωτογραφίες που τραβήχτηκαν αυτήν την ημέρα σε προηγούμενα έτη εμφανίζονται εδώ.';

  @override
  String get sharedWithMe => 'Κοινόχρηστα με εμένα';

  @override
  String get sharedByMe => 'Κοινοποιημένα από εμένα';

  @override
  String get sharedEmpty => 'Δεν υπάρχει ακόμη τίποτα κοινόχρηστο';

  @override
  String get sharedEmptyHint =>
      'Οι φάκελοι που μοιράζονται άλλοι μαζί σας εμφανίζονται εδώ.';

  @override
  String get trash => 'Κάδος';

  @override
  String get trashEmpty => 'Ο κάδος είναι άδειος';

  @override
  String get trashEmptyHint =>
      'Τα διαγραμμένα στοιχεία παραμένουν εδώ μέχρι να διαγραφούν οριστικά.';

  @override
  String get restore => 'Επαναφορά';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία επαναφέρθηκαν',
      one: '1 στοιχείο επαναφέρθηκε',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Οριστική διαγραφή';

  @override
  String get emptyTrash => 'Άδειασμα κάδου';

  @override
  String get emptyTrashConfirm =>
      'Οριστική διαγραφή όλων των περιεχομένων του κάδου;';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Οριστική διαγραφή $count στοιχείων;',
      one: 'Οριστική διαγραφή 1 στοιχείου;',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'Αυτή η ενέργεια δεν αναιρείται.';

  @override
  String get settings => 'Ρυθμίσεις';

  @override
  String get settingsServer => 'Διακομιστής';

  @override
  String get settingsAccount => 'Λογαριασμός';

  @override
  String get settingsLibrary => 'Βιβλιοθήκη';

  @override
  String get settingsAppearance => 'Εμφάνιση';

  @override
  String get settingsStorage => 'Αποθηκευτικός χώρος';

  @override
  String get changePassword => 'Αλλαγή κωδικού πρόσβασης';

  @override
  String get newPassword => 'Νέος κωδικός πρόσβασης';

  @override
  String get repeatPassword => 'Επανάληψη νέου κωδικού πρόσβασης';

  @override
  String get passwordMin => 'Τουλάχιστον 10 χαρακτήρες';

  @override
  String get passwordsDiffer => 'Οι κωδικοί πρόσβασης δεν ταιριάζουν';

  @override
  String get passwordChanged =>
      'Ο κωδικός πρόσβασης άλλαξε. Οι άλλες συνεδρίες αποσυνδέθηκαν.';

  @override
  String get twoFaOn => 'Ενεργός';

  @override
  String get twoFaOff => 'Ανενεργός';

  @override
  String get twoFaEnable => 'Ενεργοποίηση ελέγχου ταυτότητας δύο παραγόντων';

  @override
  String get twoFaDisable => 'Απενεργοποίηση ελέγχου ταυτότητας δύο παραγόντων';

  @override
  String get twoFaDisabled =>
      'Ο έλεγχος ταυτότητας δύο παραγόντων απενεργοποιήθηκε';

  @override
  String get regenerateRecovery => 'Δημιουργία νέων κωδικών ανάκτησης';

  @override
  String get sessions => 'Ενεργές συνεδρίες';

  @override
  String get thisDevice => 'Αυτή η συσκευή';

  @override
  String get lastSeen => 'Τελευταία δραστηριότητα';

  @override
  String get revoke => 'Αποσύνδεση αυτής της συνεδρίας';

  @override
  String get visibilityFilter => 'Ορατοί τύποι αρχείων';

  @override
  String get visibilityHint =>
      'Τα κρυφά αρχεία παραμένουν στον διακομιστή και δεν διαγράφονται ποτέ. Απλώς δεν εμφανίζονται.';

  @override
  String visibilityCustom(int count) {
    return 'Ορατές επεκτάσεις: $count';
  }

  @override
  String get presetAll => 'Όλα';

  @override
  String get presetOnlyJpeg => 'Μόνο JPEG';

  @override
  String get presetNoRaw => 'Χωρίς RAW';

  @override
  String get catImages => 'Εικόνες';

  @override
  String get catRaw => 'Φωτογραφίες RAW';

  @override
  String get catVideos => 'Βίντεο';

  @override
  String extCount(int visible, int total) {
    return '$visible από $total';
  }

  @override
  String get rawPairs => 'Φωτογραφίες με αρχείο RAW';

  @override
  String get rawPairsHint =>
      'Όταν ένα αρχείο RAW και ένα JPEG, HEIC, PNG ή άλλη εικόνα έχουν το ίδιο όνομα στον ίδιο φάκελο, εμφάνιση:';

  @override
  String get rawPairsJpeg =>
      'Της εικόνας (JPEG, HEIC, ...), με το RAW για λήψη';

  @override
  String get rawPairsRaw => 'Του αρχείου RAW';

  @override
  String get rawPairsBoth => 'Και των δύο αρχείων';

  @override
  String get defaultView => 'Αρχική οθόνη';

  @override
  String get language => 'Γλώσσα';

  @override
  String get theme => 'Θέμα';

  @override
  String get themeSystem => 'Συστήματος';

  @override
  String get themeLight => 'Ανοιχτό';

  @override
  String get themeDark => 'Σκούρο';

  @override
  String get clearCache => 'Εκκαθάριση προσωρινής μνήμης εικόνων';

  @override
  String get cacheCleared => 'Η προσωρινή μνήμη εκκαθαρίστηκε';

  @override
  String get resetBackupState => 'Επαναφορά κατάστασης αντιγράφων ασφαλείας';

  @override
  String get resetBackupStateHint =>
      'Ξεχνά ποια αρχεία έχουν αντίγραφο ασφαλείας. Τα αρχεία που υπάρχουν ήδη στον διακομιστή εντοπίζονται ξανά και τίποτα δεν μεταφορτώνεται δύο φορές.';

  @override
  String get errBadRequest => 'Μη έγκυρο αίτημα.';

  @override
  String get errUnauthorized =>
      'Η συνεδρία σας έληξε ή τα στοιχεία σύνδεσης είναι λάθος.';

  @override
  String get errMfaRequired => 'Απαιτείται κωδικός δύο παραγόντων.';

  @override
  String get errMfaEnrollment =>
      'Ρυθμίστε πρώτα τον έλεγχο ταυτότητας δύο παραγόντων.';

  @override
  String get errConflict =>
      'Διένεξη: υπάρχει ήδη στοιχείο με το ίδιο όνομα ή την ίδια κατάσταση.';

  @override
  String get errTooLarge => 'Το αρχείο είναι πολύ μεγάλο.';

  @override
  String get errInternal => 'Σφάλμα διακομιστή. Δοκιμάστε ξανά αργότερα.';

  @override
  String get errFacesDisabled =>
      'Η αναγνώριση προσώπων δεν είναι ενεργοποιημένη στον διακομιστή.';

  @override
  String get rightsTitle => 'Δικαιώματα';

  @override
  String get rightRead => 'Προβολή και λήψη';

  @override
  String get rightCreate => 'Προσθήκη αρχείων';

  @override
  String get rightEdit => 'Επεξεργασία';

  @override
  String get rightMove => 'Μετακίνηση και μετονομασία';

  @override
  String get rightDelete => 'Διαγραφή';

  @override
  String get rightShare => 'Κοινοποίηση με σύνδεσμο';

  @override
  String get presetViewer => 'Θεατής';

  @override
  String get presetContributor => 'Συνεισφέρων';

  @override
  String get presetEditor => 'Επεξεργαστής';

  @override
  String get presetManager => 'Υπεύθυνος';

  @override
  String get presetCustom => 'Προσαρμοσμένο';

  @override
  String get traverseOnlyTitle => 'Χωρίς πρόσβαση σε αυτόν τον φάκελο';

  @override
  String get traverseOnlyHint =>
      'Μπορείτε μόνο να συνεχίσετε στους υποφακέλους στους οποίους έχετε πρόσβαση.';

  @override
  String get noRightsHere => 'Δεν επιτρέπεται να το κάνετε αυτό εδώ.';

  @override
  String get shareFolderTitle => 'Κοινοποίηση φακέλου';

  @override
  String get shareWithUserTab => 'Χρήστης';

  @override
  String get shareWithGroupTab => 'Ομάδα';

  @override
  String get searchGroups => 'Αναζήτηση ομάδων';

  @override
  String get noGroups => 'Δεν βρέθηκαν ομάδες';

  @override
  String viaGroup(String name) {
    return 'μέσω της ομάδας $name';
  }

  @override
  String get shareRightsUpdated => 'Τα δικαιώματα ενημερώθηκαν';

  @override
  String groupLabel(String name) {
    return 'Ομάδα: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'από $owner';
  }

  @override
  String get albums => 'Άλμπουμ';

  @override
  String get albumsMine => 'Δικά μου';

  @override
  String get albumsShared => 'Κοινόχρηστα με εμένα';

  @override
  String get albumsEmpty => 'Δεν υπάρχουν ακόμη άλμπουμ';

  @override
  String get albumsEmptyHint =>
      'Δημιουργήστε ένα άλμπουμ και προσθέστε φωτογραφίες από οποιονδήποτε φάκελο.';

  @override
  String get newAlbum => 'Νέο άλμπουμ';

  @override
  String get albumName => 'Όνομα άλμπουμ';

  @override
  String get albumCreated => 'Το άλμπουμ δημιουργήθηκε';

  @override
  String get albumEmpty => 'Αυτό το άλμπουμ είναι άδειο';

  @override
  String get albumEmptyHint =>
      'Προσθέστε φωτογραφίες από το χρονολόγιο ή τους φακέλους.';

  @override
  String get addToAlbum => 'Προσθήκη σε άλμπουμ';

  @override
  String get chooseAlbum => 'Επιλέξτε άλμπουμ';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία προστέθηκαν στο άλμπουμ',
      one: '1 στοιχείο προστέθηκε στο άλμπουμ',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Κατάργηση από το άλμπουμ';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία καταργήθηκαν από το άλμπουμ',
      one: '1 στοιχείο καταργήθηκε από το άλμπουμ',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Κατάργηση από το άλμπουμ; Τα αρχεία δεν επηρεάζονται.';

  @override
  String get renameAlbum => 'Μετονομασία άλμπουμ';

  @override
  String get deleteAlbum => 'Διαγραφή άλμπουμ';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Διαγραφή του άλμπουμ \"$name\"; Τα αρχεία δεν επηρεάζονται.';
  }

  @override
  String get shareAlbum => 'Κοινοποίηση άλμπουμ';

  @override
  String get albumPublicLink => 'Δημόσιος σύνδεσμος άλμπουμ';

  @override
  String albumOwnerLabel(String name) {
    return 'Κάτοχος: $name';
  }

  @override
  String get albumPermView => 'Μόνο προβολή';

  @override
  String get albumPermWrite => 'Μπορεί να προσθέτει και να αφαιρεί';

  @override
  String get inAlbums => 'Σε άλμπουμ';

  @override
  String get albumDownload => 'Λήψη άλμπουμ ως ZIP';

  @override
  String get setAsCover => 'Ορισμός ως εξώφυλλο';

  @override
  String get coverSet => 'Το εξώφυλλο ενημερώθηκε';

  @override
  String get people => 'Άτομα';

  @override
  String get peopleEmpty => 'Δεν έχουν αναγνωριστεί ακόμη άτομα';

  @override
  String get peopleEmptyHint =>
      'Τα πρόσωπα ομαδοποιούνται αυτόματα μόλις γίνει η επεξεργασία των φωτογραφιών.';

  @override
  String get personUnnamed => 'Χωρίς όνομα';

  @override
  String get personSimilarTitle => 'Ίσως το ίδιο πρόσωπο';

  @override
  String get personSimilarMerge => 'Συγχώνευση';

  @override
  String get personSimilarNot => 'Δεν είναι';

  @override
  String get peopleShowUnnamed => 'Εμφάνιση χωρίς όνομα';

  @override
  String get peopleNoNamed => 'Δεν υπάρχουν ακόμη πρόσωπα με όνομα';

  @override
  String get peopleNoNamedHint =>
      'Δώστε ονόματα στα πρόσωπα για να τα βλέπετε εδώ. Βρέθηκαν και τα υπόλοιπα: εμφανίστε τα με «Εμφάνιση χωρίς όνομα».';

  @override
  String get personSortNewest => 'Πρώτα οι νεότερες';

  @override
  String get personSortOldest => 'Πρώτα οι παλαιότερες';

  @override
  String get personSortAlbum => 'Ανά άλμπουμ';

  @override
  String get personSortFolder => 'Ανά φάκελο';

  @override
  String get personNoAlbum => 'Εκτός άλμπουμ';

  @override
  String get personNoFolder => 'Μόνο μέσω κοινόχρηστων άλμπουμ';

  @override
  String get personGroupOrder => 'Σειρά των ομάδων';

  @override
  String get personGroupName => 'Κατά όνομα';

  @override
  String get personGroupCount =>
      'Πρώτα όσες έχουν τις περισσότερες φωτογραφίες';

  @override
  String get renamePerson => 'Ορισμός ονόματος';

  @override
  String get personName => 'Όνομα';

  @override
  String get mergePerson => 'Συγχώνευση με...';

  @override
  String get mergeChoose => 'Επιλέξτε άτομο για συγχώνευση';

  @override
  String get peopleActionsHint =>
      'Πατήστε ένα άτομο για να δείτε τις φωτογραφίες του. Πατήστε παρατεταμένα για ονομασία, συγχώνευση ή απόκρυψη.';

  @override
  String get mergeDone => 'Τα άτομα συγχωνεύτηκαν';

  @override
  String mergeConfirm(String source, String target) {
    return 'Συγχώνευση του \"$source\" στο \"$target\";';
  }

  @override
  String get hidePerson => 'Απόκρυψη αυτού του ατόμου';

  @override
  String get unhidePerson => 'Εμφάνιση αυτού του ατόμου';

  @override
  String get showHiddenPeople => 'Εμφάνιση κρυφών';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count πρόσωπα',
      one: '1 πρόσωπο',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Πρόσωπα σε αυτήν τη φωτογραφία';

  @override
  String get assignFace => 'Αλλαγή ατόμου';

  @override
  String get assignFaceNew => 'Νέο άτομο...';

  @override
  String get unassignFace => 'Κατάργηση από το άτομο';

  @override
  String get faceUpdated => 'Το πρόσωπο ενημερώθηκε';

  @override
  String get noFaces => 'Δεν εντοπίστηκαν πρόσωπα';

  @override
  String get choosePerson => 'Επιλέξτε άτομο';

  @override
  String get places => 'Τοποθεσίες';

  @override
  String get map => 'Χάρτης';

  @override
  String get mapEmpty => 'Δεν υπάρχουν φωτογραφίες με συντεταγμένες GPS';

  @override
  String get placesEmpty => 'Δεν υπάρχουν ακόμη τοποθεσίες';

  @override
  String get placesEmptyHint =>
      'Οι τοποθεσίες προκύπτουν από τις συντεταγμένες GPS των φωτογραφιών σας.';

  @override
  String get geonamesAttribution => 'Ονόματα τοποθεσιών: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© Συντελεστές του OpenStreetMap';

  @override
  String get openPlaces => 'Περιήγηση ανά τοποθεσία';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count φωτογραφίες',
      one: '1 φωτογραφία',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count πόλεις',
      one: '1 πόλη',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Τοποθεσία';

  @override
  String get previous => 'Προηγούμενο';

  @override
  String get next => 'Επόμενο';

  @override
  String get zoomIn => 'Μεγέθυνση';

  @override
  String get zoomOut => 'Σμίκρυνση';

  @override
  String get zoomFit => 'Προσαρμογή στην οθόνη';

  @override
  String get slideshowPlay => 'Έναρξη προβολής διαφανειών';

  @override
  String get slideshowPause => 'Παύση προβολής διαφανειών';

  @override
  String get slideshowInterval => 'Διάστημα προβολής διαφανειών';

  @override
  String secondsN(int n) {
    return '$n δ';
  }

  @override
  String get filmstrip => 'Ταινία μικρογραφιών';

  @override
  String get rotated => 'Η φωτογραφία περιστράφηκε';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Κλείσιμο';

  @override
  String get copiedTo => 'Αντιγράφηκε';

  @override
  String get downloadOriginal => 'Λήψη πρωτοτύπου';

  @override
  String get renamedOk => 'Μετονομάστηκε';

  @override
  String get dateChanged => 'Η ημερομηνία άλλαξε';

  @override
  String get viewerHelp =>
      'Βέλη: πλοήγηση. Διάστημα: προβολή διαφανειών ή παύση. Esc: κλείσιμο.';

  @override
  String get zoomYears => 'Έτη';

  @override
  String get zoomMonths => 'Μήνες';

  @override
  String get zoomDays => 'Ημέρες';

  @override
  String get timelineZoom => 'Ζουμ χρονολογίου';

  @override
  String get updateAvailable => 'Υπάρχει διαθέσιμη νέα έκδοση';

  @override
  String updateBody(String version, String current) {
    return 'Η έκδοση $version είναι έτοιμη για εγκατάσταση (εγκατεστημένη: $current).';
  }

  @override
  String get updateDownload => 'Λήψη και εγκατάσταση';

  @override
  String get updateLater => 'Αργότερα';

  @override
  String get checkUpdates => 'Έλεγχος για ενημερώσεις';

  @override
  String get upToDate => 'Έχετε την πιο πρόσφατη έκδοση';

  @override
  String get updateDownloading => 'Λήψη ενημέρωσης...';

  @override
  String get updateVerifyFailed =>
      'Το άθροισμα ελέγχου δεν ταιριάζει. Η ενημέρωση απορρίφθηκε.';

  @override
  String updateInstallFailed(String reason) {
    return 'Δεν ήταν δυνατή η εκκίνηση του προγράμματος εγκατάστασης: $reason';
  }

  @override
  String get updateIosLink => 'Άνοιγμα του συνδέσμου iOS';

  @override
  String get updateUnavailable =>
      'Ο διακομιστής δεν έχει δημοσιευμένη εφαρμογή.';

  @override
  String get appVersionLabel => 'Έκδοση εφαρμογής';

  @override
  String get updatePermission =>
      'Επιτρέψτε τις εγκαταστάσεις από αυτήν την πηγή και δοκιμάστε ξανά.';

  @override
  String moreCount(int count) {
    return '$count ακόμη';
  }

  @override
  String get selectionNoRights =>
      'Ορισμένα στοιχεία δεν επιτρέπουν αυτήν την ενέργεια.';

  @override
  String get reorderKeyboardHint =>
      'Χρησιμοποιήστε τα πλήκτρα βέλους για πλοήγηση.';

  @override
  String get scopeLibrary => 'Ολόκληρη η βιβλιοθήκη';

  @override
  String get allUsers => 'Όλοι οι χρήστες';

  @override
  String get allUsersHint => 'Οι προσωπικοί χώροι όλων';

  @override
  String get privateSpaceBanner =>
      'Βλέπετε τον προσωπικό χώρο άλλου χρήστη. Αυτή η πρόσβαση καταγράφεται στο αρχείο ελέγχου.';

  @override
  String get settingsPrivacy => 'Απόρρητο';

  @override
  String get fullAccessInactiveTitle => 'Η πλήρης πρόσβαση είναι ανενεργή';

  @override
  String get fullAccessInactiveHint =>
      'Ο λογαριασμός σας έχει πλήρη πρόσβαση, αλλά λειτουργεί μόνο όσο είναι ενεργός ο έλεγχος ταυτότητας δύο παραγόντων (2FA). Ενεργοποιήστε τον 2FA για να την ενεργοποιήσετε.';

  @override
  String get fullAccessYouHave => 'Έχετε πλήρη πρόσβαση';

  @override
  String get fullAccessYouHaveHint =>
      'Μπορείτε να βλέπετε και να αλλάζετε τους προσωπικούς χώρους όλων των χρηστών. Η είσοδος σε αυτούς καταγράφεται στο αρχείο ελέγχου.';

  @override
  String get privacyWhoCanSee => 'Ποιος μπορεί να βλέπει κάθε προσωπικό χώρο';

  @override
  String get privacyWhoCanSeeHint =>
      'Αυτοί οι λογαριασμοί έχουν πλήρη πρόσβαση στη βιβλιοθήκη, μαζί με τους προσωπικούς χώρους όλων των χρηστών.';

  @override
  String get privacyNobody => 'Δεν υπάρχουν τέτοιοι λογαριασμοί';

  @override
  String get privacyActive => 'ενεργή';

  @override
  String get privacyDormant => 'ανενεργή (χωρίς 2FA)';

  @override
  String get backupVaultBlocked =>
      'Τα αντίγραφα ασφαλείας έχουν τεθεί σε παύση: ο φάκελος αντιγράφων ασφαλείας βρίσκεται μέσα σε κλειδωμένο φάκελο (θησαυροφυλάκιο). Επιλέξτε άλλον φάκελο αντιγράφων ασφαλείας.';

  @override
  String get biometricDisabled =>
      'Το ξεκλείδωμα με δακτυλικό αποτύπωμα/πρόσωπο απενεργοποιήθηκε';

  @override
  String get biometricEnableBody =>
      'Ξεκλειδώστε αυτόν τον φάκελο με το δακτυλικό σας αποτύπωμα ή το πρόσωπό σας σε αυτήν τη συσκευή αντί να πληκτρολογείτε τον κωδικό πρόσβασης. Το κλειδί φυλάσσεται στο ασφαλές υλικό αυτής της συσκευής και αποδεσμεύεται μόνο μετά από βιομετρικό έλεγχο ταυτότητας.';

  @override
  String get biometricEnableFailed =>
      'Δεν ήταν δυνατή η ενεργοποίηση του βιομετρικού ξεκλειδώματος';

  @override
  String get biometricEnableTitle =>
      'Ενεργοποίηση ξεκλειδώματος με δακτυλικό αποτύπωμα/πρόσωπο σε αυτήν τη συσκευή;';

  @override
  String get biometricEnabled =>
      'Το ξεκλείδωμα με δακτυλικό αποτύπωμα/πρόσωπο ενεργοποιήθηκε';

  @override
  String get biometricEnabledOnDevice => 'Ενεργό σε αυτήν τη συσκευή';

  @override
  String get biometricFailed =>
      'Το βιομετρικό ξεκλείδωμα απέτυχε. Χρησιμοποιήστε τον κωδικό πρόσβασης.';

  @override
  String get biometricInvalidated =>
      'Τα βιομετρικά σας δεδομένα άλλαξαν, οπότε το αποθηκευμένο κλειδί ακυρώθηκε. Ξεκλειδώστε με τον κωδικό πρόσβασης· μπορείτε να ενεργοποιήσετε ξανά το βιομετρικό ξεκλείδωμα μετά.';

  @override
  String get biometricLockedOut =>
      'Πάρα πολλές αποτυχημένες απόπειρες. Χρησιμοποιήστε τον κωδικό πρόσβασης.';

  @override
  String get biometricOffHint =>
      'Ξεκλείδωμα με δακτυλικό αποτύπωμα ή πρόσωπο σε αυτήν τη συσκευή';

  @override
  String biometricPromptTitle(String name) {
    return 'Ξεκλείδωμα $name';
  }

  @override
  String get biometricRevoked =>
      'Αυτή η συσκευή καταργήθηκε από τον φάκελο στον διακομιστή. Ξεκλειδώστε με τον κωδικό πρόσβασης.';

  @override
  String get biometricUnlock => 'Ξεκλείδωμα με δακτυλικό αποτύπωμα / πρόσωπο';

  @override
  String get compactLayout => 'Συμπαγής διάταξη';

  @override
  String get compactLayoutHint =>
      'Μικρότερα κενά και πυκνότερες λίστες και γραμμές εφαρμογής';

  @override
  String confirmDeleteSelection(String summary) {
    return 'Μετακίνηση $summary στον κάδο;';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'πριν από $count ημέρες',
      one: 'πριν από 1 ημέρα',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'πριν από $count ώρες',
      one: 'πριν από 1 ώρα',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'πριν από $count λεπτά',
      one: 'πριν από 1 λεπτό',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Μόλις τώρα';

  @override
  String get deletePermanently => 'Οριστική διαγραφή';

  @override
  String get dontAskAgain => 'Να μην ερωτηθώ ξανά';

  @override
  String get enable => 'Ενεργοποίηση';

  @override
  String get notNow => 'Όχι τώρα';

  @override
  String get encryptNow => 'Κρυπτογράφηση τώρα';

  @override
  String get errUseVaultApi =>
      'Αυτός ο φάκελος είναι κλειδωμένος φάκελος· ανοίξτε τον από τη λίστα φακέλων.';

  @override
  String get errVaultBadSecret => 'Λάθος κωδικός πρόσβασης ή κλειδί ανάκτησης.';

  @override
  String get errVaultBusy =>
      'Ο φάκελος κρυπτογραφείται ή αποκρυπτογραφείται. Δοκιμάστε ξανά όταν ολοκληρωθεί.';

  @override
  String get errVaultLocked =>
      'Ο φάκελος είναι κλειδωμένος. Ξεκλειδώστε τον πρώτα.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders και $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count φάκελοι',
      one: '1 φάκελος',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία',
      one: '1 στοιχείο',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Εισαγωγή ($count)';
  }

  @override
  String get lastUsed => 'Τελευταία χρήση';

  @override
  String get leavesVaultTitle => 'Αυτό βγαίνει από τον κλειδωμένο φάκελο';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count αποκρυπτογραφημένες φωτογραφίες θα εγγραφούν',
      one: 'Η αποκρυπτογραφημένη φωτογραφία θα εγγραφεί',
    );
    return '$_temp0 εκτός του κλειδωμένου φακέλου και δεν θα προστατεύονται πλέον από αυτόν.';
  }

  @override
  String get lockBgImmediately => 'Αμέσως';

  @override
  String get lockBgOneMinute => 'Μετά από 1 λεπτό';

  @override
  String get lockBgServer => 'Σύμφωνα με το χρονικό όριο του διακομιστή';

  @override
  String get lockOnBackground =>
      'Κλείδωμα όταν η εφαρμογή περνά στο παρασκήνιο';

  @override
  String get lockThisFolder => 'Κλείδωμα αυτού του φακέλου';

  @override
  String lockFolderTitle(String name) {
    return 'Κλείδωμα \"$name\"';
  }

  @override
  String get lockFolderIntro =>
      'Ο φάκελος γίνεται θησαυροφυλάκιο: το περιεχόμενό του κρυπτογραφείται στον διακομιστή και μόνο εσείς μπορείτε να τον ανοίξετε.';

  @override
  String get lockConseq1 =>
      'Οι φωτογραφίες του εξαφανίζονται από το χρονολόγιο, την αναζήτηση, τον χάρτη, τις τοποθεσίες, τα άτομα, τις αναμνήσεις και τα αγαπημένα.';

  @override
  String get lockConseq2 =>
      'Δεν μπορεί να κοινοποιηθεί, να αποκτήσει σύνδεσμο ή να προστεθεί σε άλμπουμ. Οι υπάρχουσες κοινοποιήσεις και σύνδεσμοι πρέπει πρώτα να καταργηθούν.';

  @override
  String get lockConseq3 =>
      'Οι διαχειριστές και οι χρήστες με πλήρη πρόσβαση δεν μπορούν να τον ανοίξουν.';

  @override
  String get lockConseq4 =>
      'Αν χάσετε και τον κωδικό πρόσβασης και το κλειδί ανάκτησης, το περιεχόμενο δεν μπορεί να ανακτηθεί.';

  @override
  String get lockConseq5 =>
      'Το υπάρχον περιεχόμενο κρυπτογραφείται στο παρασκήνιο· ο φάκελος είναι μόνο για ανάγνωση μέχρι να ολοκληρωθεί.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count λεπτά',
      one: '1 λεπτό',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Οι κωδικοί πρόσβασης δεν ταιριάζουν';

  @override
  String get recoveryKey => 'Κλειδί ανάκτησης';

  @override
  String get recoveryKeyExplain =>
      'Αυτό το κλειδί ανάκτησης ξεκλειδώνει τον φάκελο αν ξεχάσετε τον κωδικό πρόσβασης. Εμφανίζεται μόνο μία φορά. Φυλάξτε το κάπου ασφαλές, εκτός αυτού του τηλεφώνου.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'Κλειδί ανάκτησης PhotoRack για το \"$name\"';
  }

  @override
  String get recoveryKeySavedConfirm => 'Αποθήκευσα το κλειδί ανάκτησης';

  @override
  String get recoveryKeyTitle => 'Κλειδί ανάκτησης';

  @override
  String get required => 'Υποχρεωτικό';

  @override
  String get revokeAccess => 'Ανάκληση';

  @override
  String get revokeOthersAction => 'Αποσύνδεση όλων των άλλων συνεδριών';

  @override
  String get revokeOthersBody =>
      'Κάθε άλλη συσκευή και πρόγραμμα περιήγησης που είναι συνδεδεμένα στον λογαριασμό σας θα πρέπει να συνδεθούν ξανά.';

  @override
  String get revokeOthersTitle => 'Αποσύνδεση όλων των άλλων συνεδριών;';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Αποσυνδέθηκαν $count συνεδρίες',
      one: 'Αποσυνδέθηκε 1 συνεδρία',
      zero: 'Δεν υπήρχαν άλλες ενεργές συνεδρίες',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Εκτέλεση στο παρασκήνιο';

  @override
  String get saveFile => 'Αποθήκευση αρχείου';

  @override
  String get sessionApiClient => 'Πρόγραμμα-πελάτης API';

  @override
  String get sessionApp => 'Εφαρμογή PhotoRack';

  @override
  String sessionAppOn(String device) {
    return 'Εφαρμογή PhotoRack σε $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser σε $os';
  }

  @override
  String get sessionWeb => 'Πρόγραμμα περιήγησης';

  @override
  String get strengthEmpty => 'Εισαγάγετε κωδικό πρόσβασης';

  @override
  String get strengthWeak => 'Αδύναμος';

  @override
  String get strengthFair => 'Μέτριος';

  @override
  String get strengthGood => 'Καλός';

  @override
  String get strengthStrong => 'Ισχυρός';

  @override
  String get unlock => 'Ξεκλείδωμα';

  @override
  String unlockTitle(String name) {
    return 'Ξεκλείδωμα \"$name\"';
  }

  @override
  String get unlockWithBiometrics => 'Χρήση δακτυλικού αποτυπώματος / προσώπου';

  @override
  String get usePassword => 'Χρήση κωδικού πρόσβασης';

  @override
  String get useRecoveryKey => 'Χρήση κλειδιού ανάκτησης';

  @override
  String get vaultAutoLock => 'Αυτόματο κλείδωμα';

  @override
  String get vaultAutoLockHint => 'Κλειδώνει μετά από τόση αδράνεια';

  @override
  String vaultAutoLockIn(String time) {
    return 'Αυτόματο κλείδωμα σε $time';
  }

  @override
  String get vaultChangePassword => 'Αλλαγή κωδικού πρόσβασης';

  @override
  String get vaultCreating => 'Κλείδωμα φακέλου...';

  @override
  String get vaultCurrentPassword => 'Τρέχων κωδικός πρόσβασης';

  @override
  String get vaultDecryptAction => 'Αποκρυπτογράφηση';

  @override
  String get vaultDecryptBody =>
      'Όλο το περιεχόμενο αποκρυπτογραφείται και ο φάκελος γίνεται ξανά κανονικός φάκελος. Θα είναι ξανά ορατός στα άτομα με τα οποία είναι κοινόχρηστος και στην ευρετηρίαση.';

  @override
  String get vaultDecryptHint => 'Μετατροπή ξανά σε κανονικό φάκελο';

  @override
  String get vaultDecryptTitle =>
      'Αποκρυπτογράφηση και μόνιμο ξεκλείδωμα φακέλου';

  @override
  String get vaultDecrypted => 'Ο φάκελος είναι ξανά κανονικός φάκελος';

  @override
  String get vaultDecrypting => 'Αποκρυπτογράφηση...';

  @override
  String get vaultDeleteConfirmBody =>
      'Τα στοιχεία που διαγράφονται από κλειδωμένο φάκελο ΔΕΝ μετακινούνται στον κάδο. Αυτή η ενέργεια δεν αναιρείται.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'Οριστική διαγραφή $summary;';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return 'Το \"$name\" και ΟΛΟ το περιεχόμενό του θα καταστραφούν. Δεν υπάρχει κάδος ούτε επιστροφή.';
  }

  @override
  String get vaultDeleteFinalTitle =>
      'Οριστική διαγραφή του κλειδωμένου φακέλου;';

  @override
  String get vaultDeleteHint =>
      'Καταστρέφει τον φάκελο και όλο το περιεχόμενό του';

  @override
  String get vaultDeleteNameMismatch => 'Το όνομα δεν ταιριάζει';

  @override
  String get vaultDeleteTitle => 'Οριστική διαγραφή';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Πληκτρολογήστε \"$name\" για επιβεβαίωση';
  }

  @override
  String vaultDeleted(String summary) {
    return '$summary: διαγράφηκαν οριστικά';
  }

  @override
  String get vaultDeletedForever => 'Ο κλειδωμένος φάκελος διαγράφηκε';

  @override
  String get vaultDevices => 'Συσκευές με βιομετρικό ξεκλείδωμα';

  @override
  String get vaultEmpty => 'Αυτός ο κλειδωμένος φάκελος είναι άδειος';

  @override
  String get vaultEmptyHint =>
      'Μεταφορτώστε φωτογραφίες ή εισαγάγετέ τες από τη βιβλιοθήκη σας.';

  @override
  String get vaultEncrypting => 'Κρυπτογράφηση...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary: θα αποκρυπτογραφηθούν στο $dest. Δεν θα προστατεύονται πλέον.';
  }

  @override
  String get vaultExportCopy => 'Αντιγραφή εκτός';

  @override
  String get vaultExportHere => 'Εξαγωγή εδώ';

  @override
  String get vaultExportMove => 'Μετακίνηση εκτός';

  @override
  String get vaultExportOut => 'Εξαγωγή στη βιβλιοθήκη...';

  @override
  String get vaultExportTo => 'Εξαγωγή σε φάκελο';

  @override
  String get vaultExportToDevice => 'Αποθήκευση στη συλλογή της συσκευής';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία εξήχθησαν',
      one: '1 στοιχείο εξήχθη',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Εξαγωγή...';

  @override
  String get vaultImportCopy => 'Αντιγραφή (διατήρηση του πρωτοτύπου)';

  @override
  String get vaultImportCopyHint =>
      'Το μη κρυπτογραφημένο πρωτότυπο παραμένει στη βιβλιοθήκη';

  @override
  String get vaultImportFromLibrary => 'Εισαγωγή από τη βιβλιοθήκη';

  @override
  String get vaultImportMove => 'Μετακίνηση (συνιστάται)';

  @override
  String get vaultImportMoveHint =>
      'Το πρωτότυπο καταργείται από τη βιβλιοθήκη';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Εισαγωγή $count στοιχείων',
      one: 'Εισαγωγή 1 στοιχείου',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία εισήχθησαν',
      one: '1 στοιχείο εισήχθη',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Εισαγωγή...';

  @override
  String get vaultJobFailed => 'Η ενέργεια απέτυχε';

  @override
  String get vaultLockFolderAction => 'Κλείδωμα φακέλου';

  @override
  String get vaultLockNow => 'Κλείδωμα τώρα';

  @override
  String get vaultLocked => 'Κλειδωμένο';

  @override
  String get vaultUnlocked => 'Ξεκλείδωτο';

  @override
  String get vaultNewPassword => 'Νέος κωδικός πρόσβασης';

  @override
  String get vaultNoDevices => 'Δεν υπάρχουν καταχωρισμένες συσκευές';

  @override
  String get vaultOwnerOnly =>
      'Μόνο ο κάτοχος μπορεί να ανοίξει αυτόν τον κλειδωμένο φάκελο';

  @override
  String get vaultPassword => 'Κωδικός πρόσβασης';

  @override
  String get vaultPasswordChanged => 'Ο κωδικός πρόσβασης άλλαξε';

  @override
  String get vaultPasswordConfirm => 'Επιβεβαίωση κωδικού πρόσβασης';

  @override
  String vaultPasswordHint(int min) {
    return 'Επιλέξτε έναν ισχυρό κωδικό πρόσβασης με τουλάχιστον $min χαρακτήρες. Θα τον χρειάζεστε για να ανοίγετε τον φάκελο.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Βρέθηκαν $count μη κρυπτογραφημένα αρχεία σε αυτόν τον φάκελο',
      one: 'Βρέθηκε 1 μη κρυπτογραφημένο αρχείο σε αυτόν τον φάκελο',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'Ο φάκελος είναι μόνο για ανάγνωση μέχρι να ολοκληρωθεί αυτό.';

  @override
  String get vaultRevokeDeviceBody =>
      'Αυτή η συσκευή δεν θα μπορεί πλέον να ξεκλειδώνει τον φάκελο με βιομετρικά στοιχεία.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'Ανάκληση \"$name\";';
  }

  @override
  String get vaultRootName => 'Κλειδωμένος φάκελος';

  @override
  String get vaultRotateKey => 'Αντικατάσταση κλειδιού ανάκτησης';

  @override
  String get vaultRotateKeyAction => 'Δημιουργία νέου κλειδιού';

  @override
  String get vaultRotateKeyHint =>
      'Το παλιό κλειδί ανάκτησης παύει να λειτουργεί';

  @override
  String get vaultSetPassword => 'Ορισμός κωδικού πρόσβασης';

  @override
  String get vaultSettings => 'Ρυθμίσεις κλειδωμένου φακέλου';

  @override
  String get errInsufficientStorage =>
      'Ο διακομιστής δεν έχει άλλο αποθηκευτικό χώρο. Ελευθερώστε χώρο στον διακομιστή και δοκιμάστε ξανά.';

  @override
  String get errVaultCorrupt =>
      'Αυτός ο φάκελος είναι κατεστραμμένος και δεν μπορεί να διαβαστεί. Επικοινωνήστε με τον διαχειριστή.';

  @override
  String get vaultPasswordNeededTitle =>
      'Εισαγάγετε τον κωδικό πρόσβασης του φακέλου για να συνεχίσετε';

  @override
  String get mapTruncated =>
      'Εμφανίζονται μόνο οι 50.000 πιο πρόσφατες τοποθεσίες';

  @override
  String get addToFavorites => 'Προσθήκη στα αγαπημένα';

  @override
  String get removeFromFavorites => 'Κατάργηση από τα αγαπημένα';

  @override
  String get favoritesFolders => 'Φάκελοι';

  @override
  String get favoritesCardHint =>
      'Φωτογραφίες, βίντεο και φάκελοι που επισημάνατε';

  @override
  String get linkedFolders => 'Συνδεδεμένοι φάκελοι';

  @override
  String get folderMissing => 'Λείπει';

  @override
  String get folderMissingHint => 'Αυτός ο φάκελος δεν υπάρχει πια.';

  @override
  String get removeLink => 'Κατάργηση σύνδεσης';

  @override
  String get removeLinkConfirm =>
      'Ο φάκελος παραμένει εκεί που είναι· καταργείται μόνο η σύνδεσή του με αυτό το άλμπουμ. Οι φωτογραφίες που προστέθηκαν μεμονωμένα παραμένουν στο άλμπουμ.';

  @override
  String get linkRemoved => 'Η σύνδεση καταργήθηκε';

  @override
  String get albumFolderModeTitle => 'Πώς να προστεθούν οι φάκελοι';

  @override
  String get albumFolderLink =>
      'Σύνδεση του φακέλου (οι νέες φωτογραφίες εμφανίζονται αυτόματα)';

  @override
  String get albumFolderSnapshot => 'Μόνο οι τρέχουσες φωτογραφίες';

  @override
  String get albumIncludeSubfolders => 'Συμπερίληψη υποφακέλων';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count φάκελοι συνδέθηκαν με το άλμπουμ',
      one: '1 φάκελος συνδέθηκε με το άλμπουμ',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Προστέθηκε στα αγαπημένα';

  @override
  String get favoritesRemovedFolders => 'Καταργήθηκε από τα αγαπημένα';

  @override
  String get favoritesFoldersEmptyHint =>
      'Πατήστε την καρδιά σε μια φωτογραφία ή έναν φάκελο για να τα προσθέσετε εδώ.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'Αυτός ο διακομιστής εκτελεί το PhotoRack $version, παλαιότερη από την $min που απαιτεί αυτή η εφαρμογή. Ορισμένες λειτουργίες μπορεί να μην δουλεύουν. Ζητήστε από τον διαχειριστή να ενημερώσει τον διακομιστή.';
  }

  @override
  String get serverApiNewerWarning =>
      'Αυτός ο διακομιστής χρησιμοποιεί νεότερο API από αυτό που κατανοεί η εφαρμογή. Ενημερώστε την εφαρμογή.';

  @override
  String get storageUnavailableWarning =>
      'Ο διακομιστής δεν έχει πρόσβαση στη βιβλιοθήκη φωτογραφιών αυτήν τη στιγμή. Η περιήγηση μπορεί να αποτύχει και δεν μπορεί να αλλάξει τίποτα μέχρι να το διορθώσει ένας διαχειριστής.';

  @override
  String get serverBuildLabel => 'Έκδοση διακομιστή';

  @override
  String get folderCoverMenu => 'Χρήση ως εξώφυλλο φακέλου';

  @override
  String get folderCoverTitle => 'Χρήση ως εξώφυλλο φακέλου';

  @override
  String get folderCoverHint =>
      'Επιλέξτε τον φάκελο που θα αντιπροσωπεύει αυτή η φωτογραφία. Μπορεί να τη χρησιμοποιήσει κάθε φάκελος στον κλάδο της, μέχρι την κορυφή του χώρου.';

  @override
  String get folderCoverCurrent => 'τρέχον';

  @override
  String get folderCoverNone =>
      'Δεν μπορείτε να αλλάξετε το εξώφυλλο κανενός φακέλου σε αυτόν τον κλάδο.';

  @override
  String folderCoverSet(String name) {
    return 'Αυτή η φωτογραφία είναι πλέον το εξώφυλλο του \"$name\"';
  }

  @override
  String get folderCoverReset => 'Χρήση αυτόματου εξωφύλλου';

  @override
  String folderCoverResetDone(String name) {
    return 'Το \"$name\" χρησιμοποιεί ξανά το αυτόματο εξώφυλλό του';
  }

  @override
  String get findAlbum => 'Εύρεση άλμπουμ';

  @override
  String get backupCameraHint =>
      'Φωτογραφίες και βίντεο που τραβήχτηκαν με την κάμερα (συνιστάται)';

  @override
  String get backupAllPhotosHint =>
      'Όλα όσα υπάρχουν στο τηλέφωνο: και στιγμιότυπα οθόνης, εικόνες από Viber, WhatsApp και άλλες εφαρμογές, καθώς και λήψεις';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Ανέβηκαν: $uploaded · Ήδη στον διακομιστή: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return 'Ανέβασμα $count αρχείων;';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '$send φωτογραφίες και βίντεο από αυτό το τηλέφωνο δεν υπάρχουν στον διακομιστή και θα ανέβουν. Άλλα $placed υπάρχουν ήδη στον διακομιστή· θα τοποθετηθούν μόνο στον φάκελο αντιγράφων, χωρίς ανέβασμα.\n\nΑν έχετε ήδη αντιγράψει αυτές τις φωτογραφίες στον διακομιστή με άλλο τρόπο, ακυρώστε και ελέγξτε ότι το αντίγραφο είναι στη βιβλιοθήκη.';
  }

  @override
  String get backupLargeGo => 'Ανέβασμα';

  @override
  String get backupTargetPick => 'Φάκελος αντιγράφων';

  @override
  String get backupTargetHere => 'Αντίγραφα εδώ';

  @override
  String get backupTargetPersonalOnly =>
      'Επιλέξτε φάκελο στον προσωπικό σας χώρο';

  @override
  String get backupLayout => 'Υποφάκελοι';

  @override
  String get backupLayoutYearMonth => 'Έτος και μήνας (2024/05)';

  @override
  String get backupLayoutYear => 'Έτος (2024)';

  @override
  String get backupLayoutNone => 'Κανένας, όλα σε έναν φάκελο';

  @override
  String get backupLayoutHint =>
      'Ισχύει για νέα ανεβάσματα· τα αρχεία που έχουν ήδη αντίγραφο μένουν όπου είναι.';

  @override
  String get viewerShowTools => 'Εμφάνιση εργαλείων';

  @override
  String get viewerOpenRaw => 'Άνοιγμα του αρχείου RAW';

  @override
  String get viewerBackFromRaw => 'Επιστροφή στη φωτογραφία';

  @override
  String get viewerHideTools => 'Απόκρυψη εργαλείων';

  @override
  String get accountsTitle => 'Διακομιστές και λογαριασμοί';

  @override
  String get accountAdd => 'Προσθήκη διακομιστή ή λογαριασμού';

  @override
  String get accountSignedOut => 'Αποσυνδεδεμένος: πατήστε για σύνδεση';

  @override
  String get accountBackupHere =>
      'Το αντίγραφο ασφαλείας του τηλεφώνου πηγαίνει εδώ';

  @override
  String get accountRemove => 'Αφαίρεση από αυτό το τηλέφωνο';

  @override
  String accountRemoveConfirm(String name, String url) {
    return 'Να αφαιρεθεί ο $name ($url) από αυτό το τηλέφωνο; Θα αποσυνδεθείτε και η καταγραφή του τι αντέγραψε εκεί αυτό το τηλέφωνο θα ξεχαστεί. Δεν διαγράφεται τίποτα στον διακομιστή.';
  }

  @override
  String get accountSignInThere => 'Σύνδεση εκεί';

  @override
  String get changeAddress => 'Αλλαγή διεύθυνσης';

  @override
  String get changeAddressHint =>
      'Η νέα διεύθυνση αυτού του διακομιστή, για παράδειγμα μετά από αλλαγή τομέα. Η σύνδεση, τα αντίγραφα ασφαλείας και οι ρυθμίσεις παραμένουν.';

  @override
  String get addressChanged => 'Η διεύθυνση άλλαξε';

  @override
  String get addressUnreachable =>
      'Κανένας διακομιστής PhotoRack δεν απαντά σε αυτή τη διεύθυνση.';

  @override
  String get addressOtherServer =>
      'Αυτή η διεύθυνση οδηγεί σε άλλον διακομιστή PhotoRack. Μπορείτε να τον προσθέσετε ως άλλο λογαριασμό.';

  @override
  String get addressCannotVerify =>
      'Δεν μπορεί να ελεγχθεί ότι πρόκειται για τον ίδιο διακομιστή (απαιτείται PhotoRack 1.6.0 ή νεότερο και η παλιά διεύθυνση πρέπει ακόμη να απαντά). Μπορείτε αντί γι\' αυτό να συνδεθείτε στη νέα διεύθυνση.';

  @override
  String get backupServer => 'Αντίγραφο ασφαλείας προς';

  @override
  String get backupServerPick =>
      'Ποιος διακομιστής λαμβάνει το αντίγραφο ασφαλείας του τηλεφώνου;';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Ορίζεται στον $name: μεταβείτε σε αυτόν τον λογαριασμό για να το αλλάξετε';
  }

  @override
  String get personUsePhoto => 'Ορισμός ως φωτογραφία του';

  @override
  String get personPhotoSet => 'Η φωτογραφία ορίστηκε';

  @override
  String get peopleMergeChoose =>
      'Επιλέξτε το άτομο που θα διατηρηθεί. Τα υπόλοιπα συγχωνεύονται σε αυτό.';

  @override
  String get peopleMergeInto => 'Συγχώνευση με άλλο άτομο';

  @override
  String get peopleMergeSelected => 'Συγχώνευση επιλεγμένων';

  @override
  String get peopleSelect => 'Επιλογή';

  @override
  String personNameSuggestedBy(String by, String name) {
    return 'Ο/Η $by αποκαλεί αυτό το άτομο $name';
  }

  @override
  String get personNameUse => 'Χρήση του ονόματος';

  @override
  String get inboxTitle => 'Ειδοποιήσεις';

  @override
  String get inboxEmpty => 'Καμία ειδοποίηση.';

  @override
  String get inboxMarkAll => 'Σήμανση όλων ως αναγνωσμένων';

  @override
  String get inboxClear => 'Εκκαθάριση';

  @override
  String inboxShare(String by, String name) {
    return 'Ο/Η $by μοιράστηκε μαζί σας τον φάκελο $name';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return 'Ο/Η $by μοιράστηκε μαζί σας το άλμπουμ $name';
  }

  @override
  String get inboxNewPeople => 'Βρέθηκαν νέα άτομα στις φωτογραφίες σας';

  @override
  String inboxSharedAdd(String by, String name) {
    return 'Ο/Η $by πρόσθεσε φωτογραφίες στο $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Ο σύνδεσμός σας $name άνοιξε';
  }

  @override
  String get twoStepChoose => 'Πώς θέλετε να λαμβάνετε τους κωδικούς;';

  @override
  String get twoStepApp => 'Εφαρμογή ελέγχου ταυτότητας';

  @override
  String get twoStepAppHint =>
      'Κωδικός από εφαρμογή όπως το Aegis ή το Google Authenticator. Το πιο ασφαλές· απαιτείται για πλήρη πρόσβαση.';

  @override
  String get twoStepEmail => 'Email';

  @override
  String get twoStepEmailHint =>
      'Σε κάθε σύνδεση σάς στέλνεται κωδικός με email.';

  @override
  String get twoStepEmailIntro =>
      'Σε κάθε σύνδεση θα στέλνεται εξαψήφιος κωδικός σε αυτή τη διεύθυνση.';

  @override
  String get twoStepAddress => 'Διεύθυνση email';

  @override
  String get twoStepSendCode => 'Αποστολή κωδικού';

  @override
  String twoStepSent(String addr) {
    return 'Στείλαμε κωδικό στο $addr.';
  }

  @override
  String get twoStepSendAgain => 'Αποστολή ξανά';

  @override
  String twoStepLoginHint(String addr) {
    return 'Στείλαμε εξαψήφιο κωδικό στο $addr. Πληκτρολογήστε τον εδώ ή έναν κωδικό ανάκτησης.';
  }

  @override
  String get twoStepMailWait =>
      'Μόλις στάλθηκε κωδικός: ελέγξτε το email σας (και τα ανεπιθύμητα).';

  @override
  String get twoStepMailFailed =>
      'Ο κωδικός δεν στάλθηκε με email. Δοκιμάστε ξανά σε λίγο ή χρησιμοποιήστε έναν κωδικό ανάκτησης.';

  @override
  String twoStepOnEmail(String addr) {
    return 'Η επαλήθευση δύο βημάτων είναι ενεργή: οι κωδικοί στέλνονται στο $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'Η πλήρης πρόσβαση απαιτεί την εφαρμογή ελέγχου ταυτότητας: οι κωδικοί με email δεν αρκούν. Απενεργοποιήστε την επαλήθευση δύο βημάτων και ενεργοποιήστε την ξανά με την εφαρμογή.';

  @override
  String get vaultLockOnLeave => 'Σε κάθε έξοδο (ρωτά κάθε φορά)';

  @override
  String get vaultLocksOnLeave => 'Κλειδώνει κατά την έξοδο';

  @override
  String get vaultPinTitle => 'PIN ή μοτίβο';

  @override
  String get vaultPinOffHint =>
      'Άνοιγμα αυτού του κλειδωμένου φακέλου σε αυτή τη συσκευή με δικό του PIN ή μοτίβο';

  @override
  String get vaultPinOnPin => 'Ενεργό: PIN σε αυτή τη συσκευή';

  @override
  String get vaultPinOnPattern => 'Ενεργό: μοτίβο σε αυτή τη συσκευή';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'Μοτίβο';

  @override
  String get vaultPinEnter => 'Εισαγάγετε PIN (τουλάχιστον 4 ψηφία)';

  @override
  String get vaultPinRepeat => 'Εισαγάγετε ξανά το PIN';

  @override
  String get vaultPatternDraw => 'Σχεδιάστε μοτίβο (τουλάχιστον 4 σημεία)';

  @override
  String get vaultPatternRepeat => 'Σχεδιάστε ξανά το μοτίβο';

  @override
  String get vaultPinMismatch => 'Δεν ταιριάζουν. Δοκιμάστε ξανά.';

  @override
  String get vaultPatternTooShort => 'Ενώστε τουλάχιστον 4 σημεία.';

  @override
  String get vaultPinSetupHint =>
      'Μόνο για αυτόν τον κλειδωμένο φάκελο σε αυτή τη συσκευή. Μετά από 5 λάθος προσπάθειες αφαιρείται και χρειάζεται ο κωδικός.';

  @override
  String get vaultPinEnabled => 'Το ξεκλείδωμα με PIN ενεργοποιήθηκε';

  @override
  String get vaultPinDisabled => 'Το ξεκλείδωμα με PIN απενεργοποιήθηκε';

  @override
  String vaultPinWrong(int n) {
    return 'Λάθος. Απομένουν προσπάθειες: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Πάρα πολλές λάθος προσπάθειες: ξεκλειδώστε με τον κωδικό και ορίστε ξανά PIN.';

  @override
  String get vaultUsePin => 'Χρήση PIN';

  @override
  String get vaultUsePattern => 'Χρήση μοτίβου';

  @override
  String get vaultPinUnlockHint => 'Εισαγάγετε το PIN';

  @override
  String get vaultPatternUnlockHint => 'Σχεδιάστε το μοτίβο';

  @override
  String get castToTv => 'Μετάδοση στην τηλεόραση';

  @override
  String get castChooseTv => 'Επιλέξτε τηλεόραση';

  @override
  String get castSearching => 'Αναζήτηση τηλεοράσεων…';

  @override
  String get castNoneFound =>
      'Δεν βρέθηκε ακόμη τηλεόραση. Ελέγξτε ότι είναι ανοιχτή, στο ίδιο δίκτυο Wi-Fi με το τηλέφωνο και ότι δεν είναι ενεργό VPN.';

  @override
  String get castUnavailable =>
      'Δεν ήταν δυνατή η έναρξη της μετάδοσης. Ελέγξτε ότι οι Υπηρεσίες Google Play είναι εγκατεστημένες και ενημερωμένες.';

  @override
  String castShowingOn(String name) {
    return 'Προβάλλεται στο $name';
  }

  @override
  String get castStop => 'Διακοπή μετάδοσης';

  @override
  String get castPreparing => 'Προετοιμασία του βίντεο για την τηλεόραση…';

  @override
  String get castUnsupported =>
      'Αυτό το αρχείο δεν μπορεί να προβληθεί στην τηλεόραση';

  @override
  String get castFailed => 'Δεν ήταν δυνατή η αποστολή στην τηλεόραση';

  @override
  String get castConnectFailed => 'Δεν ήταν δυνατή η σύνδεση με την τηλεόραση';

  @override
  String get castPlay => 'Αναπαραγωγή';

  @override
  String get castPause => 'Παύση';

  @override
  String get castBack10 => 'Πίσω 10 δευτερόλεπτα';

  @override
  String get castForward10 => 'Μπροστά 10 δευτερόλεπτα';

  @override
  String inboxBackupFailed(String name) {
    return 'Το αντίγραφο ασφαλείας $name απέτυχε';
  }

  @override
  String get themeColors => 'Χρώματα';

  @override
  String get themeHint =>
      'Τα χρώματα ανήκουν στον λογαριασμό σας: είναι ίδια σε κάθε πρόγραμμα περιήγησης και στην εφαρμογή. Τα υπόλοιπα προσαρμόζονται ώστε όλα να διαβάζονται. Η προβολή φωτογραφίας μένει σκούρα.';

  @override
  String get loginPicMenu => 'Χρήση στη σελίδα σύνδεσης';

  @override
  String get loginPicConfirm =>
      'Όποιος ανοίξει τη σελίδα σύνδεσης θα βλέπει αυτή τη φωτογραφία, ακόμη και χωρίς λογαριασμό.';

  @override
  String get loginPicSet => 'Η εικόνα είναι στη σελίδα σύνδεσης';

  @override
  String get themeOwnAccent => 'Δικό σας κύριο χρώμα';

  @override
  String get themeOwnBgLight => 'Φόντο στη φωτεινή λειτουργία';

  @override
  String get themeOwnBgDark => 'Φόντο στη σκούρα λειτουργία';

  @override
  String get themeNameGreen => 'Πράσινο';

  @override
  String get themeNameOcean => 'Ωκεανός';

  @override
  String get themeNameViolet => 'Βιολετί';

  @override
  String get themeNameRose => 'Ροζ';

  @override
  String get themeNameTerracotta => 'Τερακότα';

  @override
  String get themeNameGold => 'Χρυσό';

  @override
  String get themeNameGraphite => 'Γραφίτης';

  @override
  String get colorHue => 'Απόχρωση';

  @override
  String get colorSaturation => 'Κορεσμός';

  @override
  String get colorLightness => 'Φωτεινότητα';

  @override
  String get shareSaveIn => 'Οι νέες φωτογραφίες αποθηκεύονται σε';

  @override
  String get shareSaveHere => 'Αποθήκευση εδώ';

  @override
  String get shareSaveHint =>
      'Ό,τι υπάρχει ήδη στον διακομιστή δεν ανεβαίνει ξανά.';

  @override
  String get shareNoAlbum => 'Μόνο αποθήκευση, χωρίς άλμπουμ';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία είναι στον διακομιστή',
      one: '1 στοιχείο είναι στον διακομιστή',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία ήταν ήδη στο άλμπουμ',
      one: '1 στοιχείο ήταν ήδη στο άλμπουμ',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία δεν προστέθηκαν',
      one: '1 στοιχείο δεν προστέθηκε',
    );
    return '$_temp0: είναι ήδη στο άλμπουμ ή ο κάτοχός του δεν βλέπει τον φάκελο όπου αποθηκεύτηκαν.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Κάτοχος του άλμπουμ: $name. Εμφανίζει μόνο φωτογραφίες που βλέπει ο κάτοχος, γι’ αυτό αποθηκεύστε τις σε φάκελο στον οποίο έχετε πρόσβαση και οι δύο.';
  }

  @override
  String get sharePickFolder => 'Επιλογή φακέλου';

  @override
  String get shareOpenAlbum => 'Άνοιγμα άλμπουμ';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Επαναφορά τοποθεσίας φωτογραφιών $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Φωτογραφίες στον διακομιστή με επαναφορά τοποθεσίας: $count';
  }
}
