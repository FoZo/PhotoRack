// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get languageName => 'हिन्दी';

  @override
  String get ok => 'ठीक है';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get back => 'वापस';

  @override
  String get retry => 'फिर से कोशिश करें';

  @override
  String get save => 'सेव करें';

  @override
  String get delete => 'मिटाएँ';

  @override
  String get create => 'बनाएँ';

  @override
  String get copy => 'कॉपी करें';

  @override
  String get copied => 'कॉपी हो गया';

  @override
  String get share => 'शेयर करें';

  @override
  String get rename => 'नाम बदलें';

  @override
  String get edit => 'बदलाव करें';

  @override
  String get more => 'और';

  @override
  String get info => 'जानकारी';

  @override
  String get done => 'हो गया';

  @override
  String get never => 'कभी नहीं';

  @override
  String get select => 'चुनें';

  @override
  String get selectAll => 'सभी चुनें';

  @override
  String get reset => 'रीसेट करें';

  @override
  String get discard => 'छोड़ें';

  @override
  String get continueLabel => 'जारी रखें';

  @override
  String get verify => 'पुष्टि करें';

  @override
  String get date => 'तारीख';

  @override
  String get folder => 'फ़ोल्डर';

  @override
  String get location => 'लोकेशन';

  @override
  String get dimensions => 'विवरण';

  @override
  String get version => 'वर्शन';

  @override
  String get admin => 'एडमिन';

  @override
  String selectedCount(int count) {
    return '$count चुने गए';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
      one: '1 आइटम',
      zero: 'खाली',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ोल्डर',
      one: '$count फ़ोल्डर',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन',
      one: '1 दिन',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'टाइमलाइन';

  @override
  String get navFolders => 'फ़ोल्डर';

  @override
  String get navBackup => 'बैकअप';

  @override
  String get navMore => 'और';

  @override
  String get errNetwork =>
      'सर्वर से कनेक्ट नहीं हो पा रहा। अपना कनेक्शन और सर्वर का पता जाँचें।';

  @override
  String get errGeneric => 'कुछ गड़बड़ हो गई।';

  @override
  String get errForbidden => 'आपको ऐसा करने की अनुमति नहीं है।';

  @override
  String get errNotFound => 'नहीं मिला।';

  @override
  String get errQuota => 'स्टोरेज कोटा पार हो गया है।';

  @override
  String get errUnsupported => 'यह फ़ाइल प्रकार समर्थित नहीं है।';

  @override
  String errTooMany(int seconds) {
    return 'बहुत ज़्यादा कोशिशें। $seconds सेकंड बाद फिर कोशिश करें।';
  }

  @override
  String get errIpBlocked => 'सर्वर के एडमिन ने इस पते को रोक दिया है।';

  @override
  String get errIpNotAllowed =>
      'इस खाते का इस्तेमाल इस पते से नहीं किया जा सकता। अनुमति वाले पते वेब ऐप में सेट किए जाते हैं।';

  @override
  String get errCaptcha => 'साइन इन की जाँच विफल रही। कृपया फिर से कोशिश करें।';

  @override
  String get errInvalidName =>
      'अमान्य नाम। \"/\" या शुरुआत में डॉट का इस्तेमाल न करें।';

  @override
  String get errInvalidUrl => 'सर्वर का सही पता डालें।';

  @override
  String get errNoToken => 'सर्वर ने सेशन टोकन नहीं भेजा।';

  @override
  String get errGalleryPermission =>
      'फ़ोटो लाइब्रेरी तक पहुँच की अनुमति नहीं मिली। सिस्टम सेटिंग में इसकी अनुमति दें।';

  @override
  String get galleryLimitedTitle => 'ऐप सभी फ़ोटो नहीं देख पा रहा है';

  @override
  String get galleryLimitedText =>
      'Android उसे केवल आपकी चुनी हुई फ़ोटो देता है, या कोई नहीं। एल्बम चुनने और सबका बैकअप लेने के लिए सभी फ़ोटो की अनुमति दें: अनुमतियां > फ़ोटो और वीडियो > सभी को अनुमति दें।';

  @override
  String get connectToServer => 'अपने सर्वर से कनेक्ट करें';

  @override
  String get connectHint => 'अपने PhotoRack सर्वर का पता डालें।';

  @override
  String get serverUrl => 'सर्वर का पता';

  @override
  String get httpWarning =>
      'यह कनेक्शन एन्क्रिप्ट नहीं है (http)। आपका पासवर्ड और फ़ोटो बीच में पकड़े जा सकते हैं। इसका इस्तेमाल सिर्फ़ भरोसेमंद लोकल नेटवर्क पर करें।';

  @override
  String get signIn => 'साइन इन करें';

  @override
  String get username => 'यूज़रनेम';

  @override
  String get password => 'पासवर्ड';

  @override
  String get showPassword => 'पासवर्ड दिखाएँ';

  @override
  String get hidePassword => 'पासवर्ड छिपाएँ';

  @override
  String get server2faNote => 'इस सर्वर के लिए दो-चरणीय पुष्टि ज़रूरी है।';

  @override
  String get twoFaTitle => 'दो-चरणीय पुष्टि';

  @override
  String get twoFaLoginHint =>
      'अपने ऑथेंटिकेटर ऐप से 6 अंकों का कोड या कोई रिकवरी कोड डालें।';

  @override
  String get twoFaCodeOrRecovery => 'कोड या रिकवरी कोड';

  @override
  String get twoFaCode => '6 अंकों का कोड';

  @override
  String get twoFaRequiredTitle => 'दो-चरणीय पुष्टि सेट अप करें';

  @override
  String get twoFaRequiredBody =>
      'सर्वर के लिए दो-चरणीय पुष्टि ज़रूरी है। PhotoRack इस्तेमाल करते रहने के लिए इसे अभी सेट अप करें।';

  @override
  String get twoFaSetupIntro =>
      'अपने ऑथेंटिकेटर ऐप के लिए सीक्रेट बनाने के लिए अपने पासवर्ड की पुष्टि करें।';

  @override
  String get twoFaScanInstructions =>
      'ऑथेंटिकेटर ऐप से QR कोड स्कैन करें या सीक्रेट खुद डालें। फिर 6 अंकों का कोड लिखें।';

  @override
  String get twoFaSecretLabel => 'सीक्रेट कुंजी';

  @override
  String get verifyAndEnable => 'पुष्टि करें और चालू करें';

  @override
  String get currentPassword => 'मौजूदा पासवर्ड';

  @override
  String get recoveryCodesTitle => 'रिकवरी कोड';

  @override
  String get recoveryCodesHint =>
      'ये कोड सुरक्षित रखें। ऑथेंटिकेटर ऐप तक पहुँच खो जाने पर हर कोड एक बार इस्तेमाल किया जा सकता है। ये दोबारा नहीं दिखाए जाएँगे।';

  @override
  String get recoverySaved => 'मैंने कोड सेव कर लिए हैं';

  @override
  String get logout => 'लॉग आउट करें';

  @override
  String get logoutConfirm => 'इस डिवाइस से लॉग आउट करें?';

  @override
  String get scope => 'दायरा';

  @override
  String get scopeAll => 'सभी फ़ोटो';

  @override
  String get scopePersonal => 'निजी';

  @override
  String get scopeShared => 'शेयर किए गए';

  @override
  String get search => 'खोजें';

  @override
  String get timelineEmpty => 'अभी कोई फ़ोटो नहीं है';

  @override
  String get timelineEmptyHint =>
      'उन्हें यहाँ देखने के लिए फ़ोटो अपलोड करें या बैकअप चालू करें।';

  @override
  String get fastScroller => 'तेज़ स्क्रॉल';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years साल पहले',
      one: '1 साल पहले',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'सभी फ़ोल्डर';

  @override
  String get newFolder => 'नया फ़ोल्डर';

  @override
  String get folderName => 'फ़ोल्डर का नाम';

  @override
  String get noSubfolders => 'यहाँ कोई सबफ़ोल्डर नहीं है';

  @override
  String get folderEmpty => 'यह फ़ोल्डर खाली है';

  @override
  String get folderEmptyHint => 'नीचे दिए बटन से फ़ोटो अपलोड करें।';

  @override
  String get sort => 'क्रम';

  @override
  String get sortDate => 'तारीख';

  @override
  String get sortName => 'नाम';

  @override
  String get sortSize => 'साइज़';

  @override
  String get ascending => 'बढ़ते क्रम में';

  @override
  String get descending => 'घटते क्रम में';

  @override
  String get upload => 'अपलोड करें';

  @override
  String get uploadHere => 'यहाँ अपलोड करें';

  @override
  String get moveTo => 'यहाँ ले जाएँ...';

  @override
  String get copyTo => 'यहाँ कॉपी करें...';

  @override
  String get moveHere => 'यहाँ ले जाएँ';

  @override
  String get copyHere => 'यहाँ कॉपी करें';

  @override
  String get shareWithUser => 'किसी यूज़र के साथ शेयर करें';

  @override
  String get searchUsers => 'यूज़र खोजें';

  @override
  String get alreadySharedWith => 'इनके साथ शेयर किया गया';

  @override
  String get stopSharing => 'शेयर करना बंद करें';

  @override
  String get permRead => 'सिर्फ़ देखें';

  @override
  String get permWrite => 'बदलाव कर सकते हैं';

  @override
  String sharedWith(String name) {
    return '$name के साथ शेयर किया गया';
  }

  @override
  String get createLink => 'सार्वजनिक लिंक बनाएँ';

  @override
  String get manageLinks => 'सार्वजनिक लिंक';

  @override
  String get linkCreated => 'लिंक बन गया';

  @override
  String get allowDownload => 'डाउनलोड करने दें';

  @override
  String get linkExpires => 'समय-सीमा';

  @override
  String get linkPasswordOptional => 'पासवर्ड (वैकल्पिक)';

  @override
  String get passwordProtected => 'पासवर्ड से सुरक्षित';

  @override
  String get noLinks => 'इस फ़ोल्डर के लिए कोई सार्वजनिक लिंक नहीं है।';

  @override
  String get downloadZip => 'ZIP के रूप में डाउनलोड करें';

  @override
  String get preparingZip => 'ZIP आर्काइव तैयार हो रहा है...';

  @override
  String get downloading => 'डाउनलोड हो रहा है...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम मिटाएँ?',
      one: '1 आइटम मिटाएँ?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return '\"$name\" मिटाएँ?';
  }

  @override
  String get deleteGoesToTrash =>
      'आइटम ट्रैश में चले जाते हैं और वापस लाए जा सकते हैं।';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम ट्रैश में भेजे गए',
      one: '1 आइटम ट्रैश में भेजा गया',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम ले जाए गए',
      one: '1 आइटम ले जाया गया',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम कॉपी किए गए',
      one: '1 आइटम कॉपी किया गया',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return '$count विफल रहे';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम आपकी गैलरी में सेव हुए',
      one: '1 आइटम आपकी गैलरी में सेव हुआ',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'डिवाइस में सेव करें';

  @override
  String get favorite => 'पसंदीदा';

  @override
  String get showInFolder => 'फ़ोल्डर में दिखाएँ';

  @override
  String get editDate => 'तारीख बदलें';

  @override
  String get videoFailed => 'वीडियो को चलाने के लिए तैयार नहीं किया जा सका।';

  @override
  String get videoWatch1080 => '1080p में देखें';

  @override
  String videoProcessing(int percent) {
    return 'वीडियो तैयार हो रहा है... $percent%';
  }

  @override
  String get saveChanges => 'बदलाव सेव करें';

  @override
  String get saveOverwrite => 'ओरिजिनल को बदलें';

  @override
  String get saveOverwriteHint => 'ओरिजिनल ट्रैश में चला जाता है।';

  @override
  String get saveCopy => 'कॉपी के रूप में सेव करें';

  @override
  String get saveCopyHint => 'ओरिजिनल के बगल में एक नई फ़ाइल बनाता है।';

  @override
  String get saving => 'सेव हो रहा है...';

  @override
  String get discardChanges => 'बदलाव छोड़ें?';

  @override
  String get rotateLeft => 'बाईं ओर घुमाएँ';

  @override
  String get rotateRight => 'दाईं ओर घुमाएँ';

  @override
  String get flipHorizontal => 'आड़ा पलटें';

  @override
  String get flipVertical => 'खड़ा पलटें';

  @override
  String get toolRotate => 'घुमाएँ';

  @override
  String get toolCrop => 'क्रॉप करें';

  @override
  String get toolAdjust => 'एडजस्ट करें';

  @override
  String get cropFree => 'मुक्त';

  @override
  String get brightness => 'चमक';

  @override
  String get contrast => 'कंट्रास्ट';

  @override
  String get saturation => 'सैचुरेशन';

  @override
  String get mute => 'म्यूट करें';

  @override
  String trimLength(String duration) {
    return 'लंबाई $duration';
  }

  @override
  String get pickMedia => 'फ़ोटो और वीडियो चुनें';

  @override
  String get allPhotos => 'सभी फ़ोटो';

  @override
  String get noDeviceMedia => 'इस डिवाइस पर कोई फ़ोटो या वीडियो नहीं है';

  @override
  String uploadCount(int count) {
    return 'अपलोड करें ($count)';
  }

  @override
  String get uploading => 'अपलोड हो रहा है';

  @override
  String get uploadFinished => 'अपलोड पूरा हुआ';

  @override
  String uploadingFile(int index, int total) {
    return '$total में से फ़ाइल $index';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गड़बड़ियाँ',
      one: '1 गड़बड़ी',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'इस डिवाइस का बैकअप लें';

  @override
  String get backupNoAlbums => 'बैकअप के लिए एल्बम चुनें';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count एल्बम चुने गए',
      one: '1 एल्बम चुना गया',
      zero: 'कोई एल्बम नहीं चुना गया',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'बैकअप के लिए एल्बम';

  @override
  String get chooseAlbumsHint =>
      'चुने गए एल्बम की फ़ोटो और वीडियो आपके सर्वर पर अपलोड होते हैं।';

  @override
  String get backupTotal => 'डिवाइस पर';

  @override
  String get backupDone => 'बैकअप हो गया';

  @override
  String get backupRemaining => 'बाकी';

  @override
  String get backupNow => 'अभी बैकअप लें';

  @override
  String get backupIdle => 'तैयार';

  @override
  String get backupCancelled => 'बैकअप रद्द किया गया';

  @override
  String get backupFinished => 'सब कुछ का बैकअप हो गया है';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गड़बड़ियों के साथ पूरा हुआ',
      one: '1 गड़बड़ी के साथ पूरा हुआ',
    );
    return '$_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'बैकअप रुक गया: $reason';
  }

  @override
  String get backupAlreadyRunning => 'एक बैकअप पहले से चल रहा है।';

  @override
  String get backupPhaseScanning => 'डिवाइस स्कैन हो रहा है...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'फ़ाइलें तैयार हो रही हैं $done / $total';
  }

  @override
  String get backupPhaseChecking => 'सर्वर से मिलान हो रहा है...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'अपलोड हो रहा है $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ाइलें विफल रहीं',
      one: '1 फ़ाइल विफल रही',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'बैकअप सेटिंग';

  @override
  String get backupWifiOnly => 'सिर्फ़ वाई-फ़ाई पर';

  @override
  String get backupChargingOnly => 'सिर्फ़ चार्ज होते समय';

  @override
  String get backupIncludeVideos => 'वीडियो भी शामिल करें';

  @override
  String get backupBackground => 'बैकग्राउंड बैकअप';

  @override
  String get backupBackgroundHint =>
      'ऐप बंद होने पर भी समय-समय पर चलता है। ठीक समय सिस्टम तय करता है।';

  @override
  String get backupBatteryTitle => 'Android बैकअप रोक सकता है';

  @override
  String get backupBatteryText =>
      'PhotoRack को बिना प्रतिबंध के बैटरी इस्तेमाल करने दें, ताकि स्क्रीन बंद होने पर और बैकग्राउंड में भी बैकअप चलता रहे।';

  @override
  String get backupBatterySamsung =>
      'Samsung: सेटिंग्स → बैटरी → बैकग्राउंड उपयोग सीमाएँ भी खोलें और जाँचें कि PhotoRack स्लीपिंग ऐप्स या डीप स्लीपिंग ऐप्स में नहीं है।';

  @override
  String get backupBatteryAllow => 'अनुमति दें';

  @override
  String get backupBatterySettings => 'ऐप सेटिंग्स';

  @override
  String get deviceName => 'डिवाइस का नाम';

  @override
  String get backupTarget => 'सर्वर फ़ोल्डर';

  @override
  String get backupFolderName => 'बैकअप फ़ोल्डर का नाम';

  @override
  String get constraintsNotMet => 'बैकअप की शर्तें पूरी नहीं हुई हैं';

  @override
  String get notOnWifi => 'आप वाई-फ़ाई से कनेक्ट नहीं हैं।';

  @override
  String get notCharging => 'डिवाइस चार्ज नहीं हो रहा है।';

  @override
  String get runAnyway => 'फिर भी चलाएँ';

  @override
  String get backupNotifTitle => 'PhotoRack बैकअप';

  @override
  String get backupNotifChannel => 'बैकअप की प्रगति';

  @override
  String backupNotifUploading(int done, int total) {
    return '$total में से $done अपलोड हुए';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ाइलों का बैकअप हुआ',
      one: '1 फ़ाइल का बैकअप हुआ',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count का बैकअप हुआ, $errors विफल रहे';
  }

  @override
  String get backupNotifFailed => 'बैकअप रुक गया। बाद में फिर कोशिश होगी।';

  @override
  String backupNotifFailedReason(String reason) {
    return 'बैकअप रुक गया: $reason। बाद में फिर कोशिश होगी।';
  }

  @override
  String get favorites => 'पसंदीदा';

  @override
  String get favoritesEmpty => 'अभी कुछ पसंदीदा नहीं है';

  @override
  String get favoritesEmptyHint =>
      'किसी फ़ोटो या फ़ोल्डर को यहाँ जोड़ने के लिए उस पर दिल के निशान पर टैप करें।';

  @override
  String get searchFieldHint => 'फ़ाइल का नाम, फ़ोल्डर या कैमरा';

  @override
  String get searchHint => 'नाम से खोजें या कोई फ़िल्टर चुनें';

  @override
  String get searchNoResults => 'कुछ नहीं मिला';

  @override
  String get typeImages => 'फ़ोटो';

  @override
  String get typeVideos => 'वीडियो';

  @override
  String get typeAll => 'सभी';

  @override
  String get mediaTypeFilter => 'प्रकार';

  @override
  String get includeSubfolders => 'सबफ़ोल्डर शामिल करें';

  @override
  String get dateRange => 'तारीख की सीमा';

  @override
  String get memories => 'यादें';

  @override
  String get memoriesEmpty => 'आज कोई याद नहीं';

  @override
  String get memoriesEmptyHint =>
      'पिछले सालों में इसी दिन खींची गई फ़ोटो यहाँ दिखेंगी।';

  @override
  String get sharedWithMe => 'मेरे साथ शेयर किए गए';

  @override
  String get sharedByMe => 'मेरे शेयर किए गए';

  @override
  String get sharedEmpty => 'अभी कुछ शेयर नहीं किया गया';

  @override
  String get sharedEmptyHint =>
      'दूसरे लोग आपके साथ जो फ़ोल्डर शेयर करेंगे, वे यहाँ दिखेंगे।';

  @override
  String get trash => 'ट्रैश';

  @override
  String get trashEmpty => 'ट्रैश खाली है';

  @override
  String get trashEmptyHint =>
      'मिटाए गए आइटम हमेशा के लिए मिटाए जाने तक यहाँ रहते हैं।';

  @override
  String get restore => 'वापस लाएँ';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम वापस लाए गए',
      one: '1 आइटम वापस लाया गया',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'हमेशा के लिए मिटाएँ';

  @override
  String get emptyTrash => 'ट्रैश खाली करें';

  @override
  String get emptyTrashConfirm => 'ट्रैश में मौजूद सब कुछ हमेशा के लिए मिटाएँ?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम हमेशा के लिए मिटाएँ?',
      one: '1 आइटम हमेशा के लिए मिटाएँ?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'यह वापस नहीं हो सकता।';

  @override
  String get settings => 'सेटिंग';

  @override
  String get settingsServer => 'सर्वर';

  @override
  String get settingsAccount => 'खाता';

  @override
  String get settingsLibrary => 'लाइब्रेरी';

  @override
  String get settingsAppearance => 'रूप-रंग';

  @override
  String get settingsStorage => 'स्टोरेज';

  @override
  String get changePassword => 'पासवर्ड बदलें';

  @override
  String get newPassword => 'नया पासवर्ड';

  @override
  String get repeatPassword => 'नया पासवर्ड दोबारा डालें';

  @override
  String get passwordMin => 'कम से कम 10 अक्षर';

  @override
  String get passwordsDiffer => 'पासवर्ड मेल नहीं खाते';

  @override
  String get passwordChanged =>
      'पासवर्ड बदल गया। बाकी सेशन से साइन आउट कर दिया गया।';

  @override
  String get twoFaOn => 'चालू';

  @override
  String get twoFaOff => 'बंद';

  @override
  String get twoFaEnable => 'दो-चरणीय पुष्टि चालू करें';

  @override
  String get twoFaDisable => 'दो-चरणीय पुष्टि बंद करें';

  @override
  String get twoFaDisabled => 'दो-चरणीय पुष्टि बंद कर दी गई';

  @override
  String get regenerateRecovery => 'नए रिकवरी कोड बनाएँ';

  @override
  String get sessions => 'चालू सेशन';

  @override
  String get thisDevice => 'यह डिवाइस';

  @override
  String get lastSeen => 'पिछली बार सक्रिय';

  @override
  String get revoke => 'इस सेशन से साइन आउट करें';

  @override
  String get visibilityFilter => 'दिखने वाले फ़ाइल प्रकार';

  @override
  String get visibilityHint =>
      'छिपी हुई फ़ाइलें सर्वर पर रहती हैं और कभी मिटाई नहीं जातीं। वे बस सूची में नहीं दिखतीं।';

  @override
  String visibilityCustom(int count) {
    return '$count एक्सटेंशन दिख रहे हैं';
  }

  @override
  String get presetAll => 'सभी';

  @override
  String get presetOnlyJpeg => 'सिर्फ़ JPEG';

  @override
  String get presetNoRaw => 'RAW के बिना';

  @override
  String get catImages => 'इमेज';

  @override
  String get catRaw => 'RAW फ़ोटो';

  @override
  String get catVideos => 'वीडियो';

  @override
  String extCount(int visible, int total) {
    return '$total में से $visible';
  }

  @override
  String get rawPairs => 'RAW फ़ाइल वाली फ़ोटो';

  @override
  String get rawPairsHint =>
      'जब एक ही फ़ोल्डर में RAW फ़ाइल और JPEG, HEIC, PNG या दूसरी इमेज का नाम एक जैसा हो, तो दिखाएँ:';

  @override
  String get rawPairsJpeg => 'इमेज (JPEG, HEIC, ...), RAW डाउनलोड के लिए';

  @override
  String get rawPairsRaw => 'RAW फ़ाइल';

  @override
  String get rawPairsBoth => 'दोनों फ़ाइलें';

  @override
  String get defaultView => 'शुरुआती स्क्रीन';

  @override
  String get language => 'भाषा';

  @override
  String get theme => 'थीम';

  @override
  String get themeSystem => 'सिस्टम';

  @override
  String get themeLight => 'लाइट';

  @override
  String get themeDark => 'डार्क';

  @override
  String get clearCache => 'इमेज कैश साफ़ करें';

  @override
  String get cacheCleared => 'कैश साफ़ हो गया';

  @override
  String get resetBackupState => 'बैकअप की स्थिति रीसेट करें';

  @override
  String get resetBackupStateHint =>
      'भूल जाएँ कि किन फ़ाइलों का बैकअप हुआ था। सर्वर पर पहले से मौजूद फ़ाइलें फिर से पहचानी जाती हैं, कुछ भी दो बार अपलोड नहीं होता।';

  @override
  String get errBadRequest => 'अमान्य अनुरोध।';

  @override
  String get errUnauthorized =>
      'आपका सेशन खत्म हो गया है या लॉगिन जानकारी गलत है।';

  @override
  String get errMfaRequired => 'दो-चरणीय पुष्टि का कोड ज़रूरी है।';

  @override
  String get errMfaEnrollment => 'पहले दो-चरणीय पुष्टि सेट अप करें।';

  @override
  String get errConflict =>
      'टकराव: उसी नाम या स्थिति वाला आइटम पहले से मौजूद है।';

  @override
  String get errTooLarge => 'फ़ाइल बहुत बड़ी है।';

  @override
  String get errInternal => 'सर्वर में गड़बड़ी। बाद में फिर कोशिश करें।';

  @override
  String get errFacesDisabled => 'सर्वर पर चेहरा पहचानना चालू नहीं है।';

  @override
  String get rightsTitle => 'अनुमतियाँ';

  @override
  String get rightRead => 'देखें और डाउनलोड करें';

  @override
  String get rightCreate => 'फ़ाइलें जोड़ें';

  @override
  String get rightEdit => 'बदलाव करें';

  @override
  String get rightMove => 'ले जाएँ और नाम बदलें';

  @override
  String get rightDelete => 'मिटाएँ';

  @override
  String get rightShare => 'लिंक से शेयर करें';

  @override
  String get presetViewer => 'दर्शक';

  @override
  String get presetContributor => 'योगदानकर्ता';

  @override
  String get presetEditor => 'संपादक';

  @override
  String get presetManager => 'मैनेजर';

  @override
  String get presetCustom => 'कस्टम';

  @override
  String get traverseOnlyTitle => 'इस फ़ोल्डर तक पहुँच नहीं है';

  @override
  String get traverseOnlyHint =>
      'आप सिर्फ़ उन सबफ़ोल्डर में आगे जा सकते हैं जिन तक आपकी पहुँच है।';

  @override
  String get noRightsHere => 'आपको यहाँ ऐसा करने की अनुमति नहीं है।';

  @override
  String get shareFolderTitle => 'फ़ोल्डर शेयर करें';

  @override
  String get shareWithUserTab => 'यूज़र';

  @override
  String get shareWithGroupTab => 'ग्रुप';

  @override
  String get searchGroups => 'ग्रुप खोजें';

  @override
  String get noGroups => 'कोई ग्रुप नहीं मिला';

  @override
  String viaGroup(String name) {
    return 'ग्रुप $name के ज़रिए';
  }

  @override
  String get shareRightsUpdated => 'अनुमतियाँ अपडेट हो गईं';

  @override
  String groupLabel(String name) {
    return 'ग्रुप: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return '$owner से';
  }

  @override
  String get albums => 'एल्बम';

  @override
  String get albumsMine => 'मेरे';

  @override
  String get albumsShared => 'मेरे साथ शेयर किए गए';

  @override
  String get albumsEmpty => 'अभी कोई एल्बम नहीं है';

  @override
  String get albumsEmptyHint =>
      'एक एल्बम बनाएँ और किसी भी फ़ोल्डर से फ़ोटो जोड़ें।';

  @override
  String get newAlbum => 'नया एल्बम';

  @override
  String get albumName => 'एल्बम का नाम';

  @override
  String get albumCreated => 'एल्बम बन गया';

  @override
  String get albumEmpty => 'यह एल्बम खाली है';

  @override
  String get albumEmptyHint => 'टाइमलाइन या फ़ोल्डर से फ़ोटो जोड़ें।';

  @override
  String get addToAlbum => 'एल्बम में जोड़ें';

  @override
  String get chooseAlbum => 'एल्बम चुनें';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम एल्बम में जोड़े गए',
      one: '1 आइटम एल्बम में जोड़ा गया',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'एल्बम से हटाएँ';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम एल्बम से हटाए गए',
      one: '1 आइटम एल्बम से हटाया गया',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'एल्बम से हटाएँ? फ़ाइलों पर कोई असर नहीं होगा।';

  @override
  String get renameAlbum => 'एल्बम का नाम बदलें';

  @override
  String get deleteAlbum => 'एल्बम मिटाएँ';

  @override
  String deleteAlbumConfirm(String name) {
    return 'एल्बम \"$name\" मिटाएँ? फ़ाइलों पर कोई असर नहीं होगा।';
  }

  @override
  String get shareAlbum => 'एल्बम शेयर करें';

  @override
  String get albumPublicLink => 'एल्बम का सार्वजनिक लिंक';

  @override
  String albumOwnerLabel(String name) {
    return 'मालिक: $name';
  }

  @override
  String get albumPermView => 'सिर्फ़ देखें';

  @override
  String get albumPermWrite => 'जोड़ और हटा सकते हैं';

  @override
  String get inAlbums => 'एल्बम में';

  @override
  String get albumDownload => 'एल्बम को ZIP के रूप में डाउनलोड करें';

  @override
  String get setAsCover => 'कवर बनाएँ';

  @override
  String get coverSet => 'कवर अपडेट हो गया';

  @override
  String get people => 'लोग';

  @override
  String get peopleEmpty => 'अभी तक कोई व्यक्ति नहीं पहचाना गया';

  @override
  String get peopleEmptyHint =>
      'फ़ोटो प्रोसेस होने के बाद चेहरे अपने-आप समूहों में बँट जाते हैं।';

  @override
  String get personUnnamed => 'बिना नाम';

  @override
  String get personSimilarTitle => 'शायद वही व्यक्ति';

  @override
  String get personSimilarMerge => 'मिलाएँ';

  @override
  String get personSimilarNot => 'यह नहीं';

  @override
  String get peopleShowUnnamed => 'बिना नाम वाले दिखाएँ';

  @override
  String get peopleNoNamed => 'अभी तक किसी व्यक्ति का नाम नहीं है';

  @override
  String get peopleNoNamedHint =>
      'लोगों को यहाँ देखने के लिए उन्हें नाम दें। बाकी लोग भी मिल गए हैं: उन्हें «बिना नाम वाले दिखाएँ» से देखें।';

  @override
  String get personSortNewest => 'सबसे नई पहले';

  @override
  String get personSortOldest => 'सबसे पुरानी पहले';

  @override
  String get personSortAlbum => 'एल्बम के अनुसार';

  @override
  String get personSortFolder => 'फ़ोल्डर के अनुसार';

  @override
  String get personNoAlbum => 'किसी एल्बम में नहीं';

  @override
  String get personNoFolder => 'केवल साझा एल्बम के ज़रिए';

  @override
  String get personGroupOrder => 'समूहों का क्रम';

  @override
  String get personGroupName => 'नाम के अनुसार';

  @override
  String get personGroupCount => 'सबसे ज़्यादा फ़ोटो पहले';

  @override
  String get renamePerson => 'नाम रखें';

  @override
  String get personName => 'नाम';

  @override
  String get mergePerson => 'इसके साथ मिलाएँ...';

  @override
  String get mergeChoose => 'मिलाने के लिए व्यक्ति चुनें';

  @override
  String get peopleActionsHint =>
      'किसी व्यक्ति की फ़ोटो देखने के लिए उस पर टैप करें। नाम देने, मर्ज करने या छिपाने के लिए दबाकर रखें।';

  @override
  String get mergeDone => 'लोगों को मिला दिया गया';

  @override
  String mergeConfirm(String source, String target) {
    return '\"$source\" को \"$target\" में मिलाएँ?';
  }

  @override
  String get hidePerson => 'इस व्यक्ति को छिपाएँ';

  @override
  String get unhidePerson => 'इस व्यक्ति को दिखाएँ';

  @override
  String get showHiddenPeople => 'छिपे हुए दिखाएँ';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चेहरे',
      one: '1 चेहरा',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'इस फ़ोटो में चेहरे';

  @override
  String get assignFace => 'व्यक्ति बदलें';

  @override
  String get assignFaceNew => 'नया व्यक्ति...';

  @override
  String get unassignFace => 'व्यक्ति से हटाएँ';

  @override
  String get faceUpdated => 'चेहरा अपडेट हो गया';

  @override
  String get noFaces => 'कोई चेहरा नहीं मिला';

  @override
  String get choosePerson => 'व्यक्ति चुनें';

  @override
  String get places => 'जगहें';

  @override
  String get map => 'मैप';

  @override
  String get mapEmpty => 'GPS कोऑर्डिनेट वाली कोई फ़ोटो नहीं';

  @override
  String get placesEmpty => 'अभी कोई जगह नहीं';

  @override
  String get placesEmptyHint =>
      'जगहें आपकी फ़ोटो के GPS कोऑर्डिनेट से निकाली जाती हैं।';

  @override
  String get geonamesAttribution => 'जगहों के नाम: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© OpenStreetMap योगदानकर्ता';

  @override
  String get openPlaces => 'जगह के हिसाब से देखें';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ोटो',
      one: '1 फ़ोटो',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count शहर',
      one: '1 शहर',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'जगह';

  @override
  String get previous => 'पिछला';

  @override
  String get next => 'अगला';

  @override
  String get zoomIn => 'ज़ूम इन करें';

  @override
  String get zoomOut => 'ज़ूम आउट करें';

  @override
  String get zoomFit => 'स्क्रीन में फ़िट करें';

  @override
  String get slideshowPlay => 'स्लाइडशो शुरू करें';

  @override
  String get slideshowPause => 'स्लाइडशो रोकें';

  @override
  String get slideshowInterval => 'स्लाइडशो का अंतराल';

  @override
  String secondsN(int n) {
    return '$n सेकंड';
  }

  @override
  String get filmstrip => 'फ़िल्मस्ट्रिप';

  @override
  String get rotated => 'फ़ोटो घुमा दी गई';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'बंद करें';

  @override
  String get copiedTo => 'कॉपी हो गया';

  @override
  String get downloadOriginal => 'ओरिजिनल डाउनलोड करें';

  @override
  String get renamedOk => 'नाम बदल दिया गया';

  @override
  String get dateChanged => 'तारीख बदल दी गई';

  @override
  String get viewerHelp =>
      'ऐरो: आगे-पीछे जाएँ। Space: स्लाइडशो या रोकें। Esc: बंद करें।';

  @override
  String get zoomYears => 'साल';

  @override
  String get zoomMonths => 'महीने';

  @override
  String get zoomDays => 'दिन';

  @override
  String get timelineZoom => 'टाइमलाइन ज़ूम';

  @override
  String get updateAvailable => 'नया वर्शन उपलब्ध है';

  @override
  String updateBody(String version, String current) {
    return 'वर्शन $version इंस्टॉल करने के लिए तैयार है (इंस्टॉल किया गया: $current)।';
  }

  @override
  String get updateDownload => 'डाउनलोड और इंस्टॉल करें';

  @override
  String get updateLater => 'बाद में';

  @override
  String get checkUpdates => 'अपडेट की जाँच करें';

  @override
  String get upToDate => 'आपके पास सबसे नया वर्शन है';

  @override
  String get updateDownloading => 'अपडेट डाउनलोड हो रहा है...';

  @override
  String get updateVerifyFailed =>
      'चेकसम मेल नहीं खाता। अपडेट अस्वीकार कर दिया गया।';

  @override
  String updateInstallFailed(String reason) {
    return 'इंस्टॉलर शुरू नहीं हो सका: $reason';
  }

  @override
  String get updateIosLink => 'iOS लिंक खोलें';

  @override
  String get updateUnavailable => 'सर्वर पर कोई ऐप प्रकाशित नहीं है।';

  @override
  String get appVersionLabel => 'ऐप वर्शन';

  @override
  String get updatePermission =>
      'इस स्रोत से इंस्टॉल करने की अनुमति दें और फिर से कोशिश करें।';

  @override
  String moreCount(int count) {
    return '$count और';
  }

  @override
  String get selectionNoRights => 'कुछ आइटम पर यह कार्रवाई नहीं की जा सकती।';

  @override
  String get reorderKeyboardHint =>
      'आगे-पीछे जाने के लिए ऐरो कुंजियों का इस्तेमाल करें।';

  @override
  String get scopeLibrary => 'पूरी लाइब्रेरी';

  @override
  String get allUsers => 'सभी यूज़र';

  @override
  String get allUsersHint => 'सभी के निजी स्पेस';

  @override
  String get privateSpaceBanner =>
      'आप किसी दूसरे यूज़र का निजी स्पेस देख रहे हैं। यह पहुँच ऑडिट लॉग में दर्ज होती है।';

  @override
  String get settingsPrivacy => 'निजता';

  @override
  String get fullAccessInactiveTitle => 'पूरी पहुँच निष्क्रिय है';

  @override
  String get fullAccessInactiveHint =>
      'आपके खाते के पास पूरी पहुँच है, लेकिन यह सिर्फ़ तभी काम करती है जब दो-चरणीय पुष्टि (2FA) चालू हो। इसे सक्रिय करने के लिए 2FA चालू करें।';

  @override
  String get fullAccessYouHave => 'आपके पास पूरी पहुँच है';

  @override
  String get fullAccessYouHaveHint =>
      'आप सभी यूज़र के निजी स्पेस देख और बदल सकते हैं। उनमें जाना ऑडिट लॉग में दर्ज होता है।';

  @override
  String get privacyWhoCanSee => 'हर निजी स्पेस कौन देख सकता है';

  @override
  String get privacyWhoCanSeeHint =>
      'इन खातों के पास लाइब्रेरी तक पूरी पहुँच है, जिसमें सभी यूज़र के निजी स्पेस शामिल हैं।';

  @override
  String get privacyNobody => 'ऐसा कोई खाता नहीं';

  @override
  String get privacyActive => 'सक्रिय';

  @override
  String get privacyDormant => 'निष्क्रिय (2FA नहीं)';

  @override
  String get backupVaultBlocked =>
      'बैकअप रुका हुआ है: बैकअप फ़ोल्डर एक लॉक फ़ोल्डर (तिजोरी) के अंदर है। कोई दूसरा बैकअप फ़ोल्डर चुनें।';

  @override
  String get biometricDisabled => 'फ़िंगरप्रिंट/चेहरे से अनलॉक बंद किया गया';

  @override
  String get biometricEnableBody =>
      'इस डिवाइस पर पासवर्ड लिखने के बजाय अपने फ़िंगरप्रिंट या चेहरे से यह फ़ोल्डर अनलॉक करें। कुंजी इस डिवाइस के सुरक्षित हार्डवेयर में रखी जाती है और सिर्फ़ बायोमेट्रिक पुष्टि के बाद ही मिलती है।';

  @override
  String get biometricEnableFailed => 'बायोमेट्रिक अनलॉक चालू नहीं हो सका';

  @override
  String get biometricEnableTitle =>
      'इस डिवाइस पर फ़िंगरप्रिंट/चेहरे से अनलॉक चालू करें?';

  @override
  String get biometricEnabled => 'फ़िंगरप्रिंट/चेहरे से अनलॉक चालू किया गया';

  @override
  String get biometricEnabledOnDevice => 'इस डिवाइस पर चालू है';

  @override
  String get biometricFailed =>
      'बायोमेट्रिक अनलॉक विफल रहा। पासवर्ड इस्तेमाल करें।';

  @override
  String get biometricInvalidated =>
      'आपका बायोमेट्रिक डेटा बदल गया है, इसलिए सेव की गई कुंजी अमान्य हो गई। पासवर्ड से अनलॉक करें; उसके बाद आप बायोमेट्रिक अनलॉक फिर से चालू कर सकते हैं।';

  @override
  String get biometricLockedOut =>
      'बहुत ज़्यादा विफल कोशिशें। पासवर्ड इस्तेमाल करें।';

  @override
  String get biometricOffHint =>
      'इस डिवाइस पर फ़िंगरप्रिंट या चेहरे से अनलॉक करें';

  @override
  String biometricPromptTitle(String name) {
    return '$name अनलॉक करें';
  }

  @override
  String get biometricRevoked =>
      'यह डिवाइस सर्वर पर फ़ोल्डर से हटा दिया गया था। पासवर्ड से अनलॉक करें।';

  @override
  String get biometricUnlock => 'फ़िंगरप्रिंट / चेहरे से अनलॉक';

  @override
  String get compactLayout => 'कॉम्पैक्ट लेआउट';

  @override
  String get compactLayoutHint => 'कम खाली जगह और घनी सूचियाँ और ऐप बार';

  @override
  String confirmDeleteSelection(String summary) {
    return '$summary ट्रैश में भेजें?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन पहले',
      one: '1 दिन पहले',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count घंटे पहले',
      one: '1 घंटा पहले',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count मिनट पहले',
      one: '1 मिनट पहले',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'अभी-अभी';

  @override
  String get deletePermanently => 'हमेशा के लिए मिटाएँ';

  @override
  String get dontAskAgain => 'फिर से न पूछें';

  @override
  String get enable => 'चालू करें';

  @override
  String get notNow => 'अभी नहीं';

  @override
  String get encryptNow => 'अभी एन्क्रिप्ट करें';

  @override
  String get errUseVaultApi =>
      'यह एक लॉक फ़ोल्डर है; इसे फ़ोल्डर की सूची से खोलें।';

  @override
  String get errVaultBadSecret => 'गलत पासवर्ड या रिकवरी कुंजी।';

  @override
  String get errVaultBusy =>
      'फ़ोल्डर एन्क्रिप्ट या डिक्रिप्ट हो रहा है। यह पूरा होने पर फिर कोशिश करें।';

  @override
  String get errVaultLocked => 'फ़ोल्डर लॉक है। पहले इसे अनलॉक करें।';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders और $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ोल्डर',
      one: '1 फ़ोल्डर',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
      one: '1 आइटम',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'लाएँ ($count)';
  }

  @override
  String get lastUsed => 'पिछली बार इस्तेमाल';

  @override
  String get leavesVaultTitle => 'यह लॉक फ़ोल्डर से बाहर जाएगा';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'डिक्रिप्ट की गई $count फ़ोटो',
      one: 'डिक्रिप्ट की गई फ़ोटो',
    );
    return '$_temp0 लॉक फ़ोल्डर के बाहर लिखी जाएगी और अब उससे सुरक्षित नहीं रहेगी।';
  }

  @override
  String get lockBgImmediately => 'तुरंत';

  @override
  String get lockBgOneMinute => '1 मिनट बाद';

  @override
  String get lockBgServer => 'सर्वर के टाइमआउट के हिसाब से';

  @override
  String get lockOnBackground => 'ऐप के बैकग्राउंड में जाने पर लॉक करें';

  @override
  String get lockThisFolder => 'यह फ़ोल्डर लॉक करें';

  @override
  String lockFolderTitle(String name) {
    return '\"$name\" लॉक करें';
  }

  @override
  String get lockFolderIntro =>
      'फ़ोल्डर तिजोरी बन जाता है: इसका कॉन्टेंट सर्वर पर एन्क्रिप्ट होता है और सिर्फ़ आप इसे खोल सकते हैं।';

  @override
  String get lockConseq1 =>
      'इसकी फ़ोटो टाइमलाइन, खोज, मैप, जगहों, लोगों, यादों और पसंदीदा से गायब हो जाती हैं।';

  @override
  String get lockConseq2 =>
      'इसे शेयर, लिंक या एल्बम में नहीं जोड़ा जा सकता। मौजूदा शेयर और लिंक पहले हटाने होंगे।';

  @override
  String get lockConseq3 => 'एडमिन और पूरी पहुँच वाले यूज़र इसे नहीं खोल सकते।';

  @override
  String get lockConseq4 =>
      'अगर पासवर्ड और रिकवरी कुंजी दोनों खो गए, तो कॉन्टेंट वापस नहीं पाया जा सकता।';

  @override
  String get lockConseq5 =>
      'मौजूदा कॉन्टेंट बैकग्राउंड में एन्क्रिप्ट होता है; यह पूरा होने तक फ़ोल्डर सिर्फ़ पढ़ने के लिए है।';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count मिनट',
      one: '1 मिनट',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'पासवर्ड मेल नहीं खाते';

  @override
  String get recoveryKey => 'रिकवरी कुंजी';

  @override
  String get recoveryKeyExplain =>
      'पासवर्ड भूल जाने पर यह रिकवरी कुंजी फ़ोल्डर अनलॉक करती है। यह सिर्फ़ एक बार दिखाई जाती है। इसे इस फ़ोन के बाहर किसी सुरक्षित जगह पर रखें।';

  @override
  String recoveryKeyFileHeader(String name) {
    return '\"$name\" के लिए PhotoRack रिकवरी कुंजी';
  }

  @override
  String get recoveryKeySavedConfirm => 'मैंने रिकवरी कुंजी सेव कर ली है';

  @override
  String get recoveryKeyTitle => 'रिकवरी कुंजी';

  @override
  String get required => 'ज़रूरी';

  @override
  String get revokeAccess => 'हटाएँ';

  @override
  String get revokeOthersAction => 'बाकी सभी सेशन से साइन आउट करें';

  @override
  String get revokeOthersBody =>
      'आपके खाते में साइन इन किए गए बाकी सभी डिवाइस और ब्राउज़र को फिर से साइन इन करना होगा।';

  @override
  String get revokeOthersTitle => 'बाकी सभी सेशन से साइन आउट करें?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सेशन से साइन आउट किया गया',
      one: '1 सेशन से साइन आउट किया गया',
      zero: 'कोई दूसरा सेशन सक्रिय नहीं था',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'बैकग्राउंड में चलाएँ';

  @override
  String get saveFile => 'फ़ाइल सेव करें';

  @override
  String get sessionApiClient => 'API क्लाइंट';

  @override
  String get sessionApp => 'PhotoRack ऐप';

  @override
  String sessionAppOn(String device) {
    return '$device पर PhotoRack ऐप';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$os पर $browser';
  }

  @override
  String get sessionWeb => 'वेब ब्राउज़र';

  @override
  String get strengthEmpty => 'पासवर्ड डालें';

  @override
  String get strengthWeak => 'कमज़ोर';

  @override
  String get strengthFair => 'ठीक-ठाक';

  @override
  String get strengthGood => 'अच्छा';

  @override
  String get strengthStrong => 'मज़बूत';

  @override
  String get unlock => 'अनलॉक करें';

  @override
  String unlockTitle(String name) {
    return '\"$name\" अनलॉक करें';
  }

  @override
  String get unlockWithBiometrics => 'फ़िंगरप्रिंट / चेहरा इस्तेमाल करें';

  @override
  String get usePassword => 'पासवर्ड इस्तेमाल करें';

  @override
  String get useRecoveryKey => 'रिकवरी कुंजी इस्तेमाल करें';

  @override
  String get vaultAutoLock => 'अपने-आप लॉक';

  @override
  String get vaultAutoLockHint => 'इतनी देर इस्तेमाल न होने पर लॉक होता है';

  @override
  String vaultAutoLockIn(String time) {
    return '$time में अपने-आप लॉक';
  }

  @override
  String get vaultChangePassword => 'पासवर्ड बदलें';

  @override
  String get vaultCreating => 'फ़ोल्डर लॉक हो रहा है...';

  @override
  String get vaultCurrentPassword => 'मौजूदा पासवर्ड';

  @override
  String get vaultDecryptAction => 'डिक्रिप्ट करें';

  @override
  String get vaultDecryptBody =>
      'सारा कॉन्टेंट डिक्रिप्ट हो जाता है और फ़ोल्डर फिर से सामान्य फ़ोल्डर बन जाता है। यह फिर से उन लोगों को दिखेगा जिनके साथ यह शेयर है, और इंडेक्स भी होगा।';

  @override
  String get vaultDecryptHint => 'इसे फिर से सामान्य फ़ोल्डर बनाएँ';

  @override
  String get vaultDecryptTitle =>
      'फ़ोल्डर को डिक्रिप्ट करें और हमेशा के लिए अनलॉक करें';

  @override
  String get vaultDecrypted => 'फ़ोल्डर फिर से सामान्य फ़ोल्डर है';

  @override
  String get vaultDecrypting => 'डिक्रिप्ट हो रहा है...';

  @override
  String get vaultDeleteConfirmBody =>
      'लॉक फ़ोल्डर से मिटाए गए आइटम ट्रैश में नहीं जाते। यह वापस नहीं हो सकता।';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return '$summary हमेशा के लिए मिटाएँ?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '\"$name\" और उसका पूरा कॉन्टेंट नष्ट हो जाएगा। कोई ट्रैश नहीं है और वापसी का कोई रास्ता नहीं।';
  }

  @override
  String get vaultDeleteFinalTitle => 'लॉक फ़ोल्डर हमेशा के लिए मिटाएँ?';

  @override
  String get vaultDeleteHint => 'फ़ोल्डर और उसमें मौजूद सब कुछ नष्ट कर देता है';

  @override
  String get vaultDeleteNameMismatch => 'नाम मेल नहीं खाता';

  @override
  String get vaultDeleteTitle => 'हमेशा के लिए मिटाएँ';

  @override
  String vaultDeleteTypeName(String name) {
    return 'पुष्टि के लिए \"$name\" लिखें';
  }

  @override
  String vaultDeleted(String summary) {
    return '$summary हमेशा के लिए मिटा दिया गया';
  }

  @override
  String get vaultDeletedForever => 'लॉक फ़ोल्डर मिटा दिया गया';

  @override
  String get vaultDevices => 'बायोमेट्रिक अनलॉक वाले डिवाइस';

  @override
  String get vaultEmpty => 'यह लॉक फ़ोल्डर खाली है';

  @override
  String get vaultEmptyHint => 'फ़ोटो अपलोड करें या अपनी लाइब्रेरी से लाएँ।';

  @override
  String get vaultEncrypting => 'एन्क्रिप्ट हो रहा है...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary को $dest में डिक्रिप्ट किया जाएगा। वे अब सुरक्षित नहीं रहेंगे।';
  }

  @override
  String get vaultExportCopy => 'बाहर कॉपी करें';

  @override
  String get vaultExportHere => 'यहाँ निकालें';

  @override
  String get vaultExportMove => 'बाहर ले जाएँ';

  @override
  String get vaultExportOut => 'लाइब्रेरी में निकालें...';

  @override
  String get vaultExportTo => 'फ़ोल्डर में निकालें';

  @override
  String get vaultExportToDevice => 'डिवाइस की गैलरी में सेव करें';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम बाहर निकाले गए',
      one: '1 आइटम बाहर निकाला गया',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'बाहर निकाला जा रहा है...';

  @override
  String get vaultImportCopy => 'कॉपी करें (ओरिजिनल रखें)';

  @override
  String get vaultImportCopyHint =>
      'बिना एन्क्रिप्शन वाला ओरिजिनल लाइब्रेरी में रहता है';

  @override
  String get vaultImportFromLibrary => 'लाइब्रेरी से लाएँ';

  @override
  String get vaultImportMove => 'ले जाएँ (सुझाया गया)';

  @override
  String get vaultImportMoveHint => 'ओरिजिनल लाइब्रेरी से हटा दिया जाता है';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम लाएँ',
      one: '1 आइटम लाएँ',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम लाए गए',
      one: '1 आइटम लाया गया',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'लाया जा रहा है...';

  @override
  String get vaultJobFailed => 'कार्रवाई विफल रही';

  @override
  String get vaultLockFolderAction => 'फ़ोल्डर लॉक करें';

  @override
  String get vaultLockNow => 'अभी लॉक करें';

  @override
  String get vaultLocked => 'लॉक है';

  @override
  String get vaultUnlocked => 'अनलॉक है';

  @override
  String get vaultNewPassword => 'नया पासवर्ड';

  @override
  String get vaultNoDevices => 'कोई डिवाइस नहीं जोड़ा गया';

  @override
  String get vaultOwnerOnly =>
      'इस लॉक फ़ोल्डर को सिर्फ़ इसका मालिक खोल सकता है';

  @override
  String get vaultPassword => 'पासवर्ड';

  @override
  String get vaultPasswordChanged => 'पासवर्ड बदल गया';

  @override
  String get vaultPasswordConfirm => 'पासवर्ड की पुष्टि करें';

  @override
  String vaultPasswordHint(int min) {
    return 'कम से कम $min अक्षरों का मज़बूत पासवर्ड चुनें। फ़ोल्डर खोलने के लिए आपको इसकी ज़रूरत होगी।';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इस फ़ोल्डर में बिना एन्क्रिप्शन वाली $count फ़ाइलें मिलीं',
      one: 'इस फ़ोल्डर में बिना एन्क्रिप्शन वाली 1 फ़ाइल मिली',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'यह पूरा होने तक फ़ोल्डर सिर्फ़ पढ़ने के लिए है।';

  @override
  String get vaultRevokeDeviceBody =>
      'यह डिवाइस अब बायोमेट्रिक से फ़ोल्डर अनलॉक नहीं कर पाएगा।';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return '\"$name\" हटाएँ?';
  }

  @override
  String get vaultRootName => 'लॉक फ़ोल्डर';

  @override
  String get vaultRotateKey => 'रिकवरी कुंजी बदलें';

  @override
  String get vaultRotateKeyAction => 'नई कुंजी बनाएँ';

  @override
  String get vaultRotateKeyHint => 'पुरानी रिकवरी कुंजी काम करना बंद कर देगी';

  @override
  String get vaultSetPassword => 'पासवर्ड सेट करें';

  @override
  String get vaultSettings => 'लॉक फ़ोल्डर की सेटिंग';

  @override
  String get errInsufficientStorage =>
      'सर्वर पर स्टोरेज की जगह खत्म हो गई है। सर्वर पर जगह खाली करें और फिर से कोशिश करें।';

  @override
  String get errVaultCorrupt =>
      'यह फ़ोल्डर खराब हो गया है और पढ़ा नहीं जा सकता। एडमिन से संपर्क करें।';

  @override
  String get vaultPasswordNeededTitle =>
      'आगे बढ़ने के लिए फ़ोल्डर का पासवर्ड डालें';

  @override
  String get mapTruncated => 'सिर्फ़ सबसे नई 50,000 जगहें दिखाई गई हैं';

  @override
  String get addToFavorites => 'पसंदीदा में जोड़ें';

  @override
  String get removeFromFavorites => 'पसंदीदा से हटाएँ';

  @override
  String get favoritesFolders => 'फ़ोल्डर';

  @override
  String get favoritesCardHint => 'आपकी चिह्नित की गई फ़ोटो, वीडियो और फ़ोल्डर';

  @override
  String get linkedFolders => 'जुड़े हुए फ़ोल्डर';

  @override
  String get folderMissing => 'मौजूद नहीं';

  @override
  String get folderMissingHint => 'यह फ़ोल्डर अब मौजूद नहीं है।';

  @override
  String get removeLink => 'लिंक हटाएँ';

  @override
  String get removeLinkConfirm =>
      'फ़ोल्डर अपनी जगह पर रहता है; सिर्फ़ इस एल्बम से उसका लिंक हटाया जाता है। अलग से जोड़ी गई फ़ोटो एल्बम में बनी रहती हैं।';

  @override
  String get linkRemoved => 'लिंक हटा दिया गया';

  @override
  String get albumFolderModeTitle => 'फ़ोल्डर कैसे जोड़ें';

  @override
  String get albumFolderLink => 'फ़ोल्डर लिंक करें (नई फ़ोटो अपने-आप दिखेंगी)';

  @override
  String get albumFolderSnapshot => 'सिर्फ़ मौजूदा फ़ोटो';

  @override
  String get albumIncludeSubfolders => 'सबफ़ोल्डर शामिल करें';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ोल्डर एल्बम से लिंक किए गए',
      one: '1 फ़ोल्डर एल्बम से लिंक किया गया',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'पसंदीदा में जोड़ा गया';

  @override
  String get favoritesRemovedFolders => 'पसंदीदा से हटाया गया';

  @override
  String get favoritesFoldersEmptyHint =>
      'किसी फ़ोटो या फ़ोल्डर को यहाँ जोड़ने के लिए उस पर दिल के निशान पर टैप करें।';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'यह सर्वर PhotoRack $version चलाता है, जो इस ऐप के लिए ज़रूरी $min से पुराना है। कुछ सुविधाएँ शायद काम न करें। एडमिन से सर्वर अपडेट करने को कहें।';
  }

  @override
  String get serverApiNewerWarning =>
      'यह सर्वर ऐसे नए API का इस्तेमाल करता है जिसे यह ऐप नहीं समझता। कृपया ऐप अपडेट करें।';

  @override
  String get storageUnavailableWarning =>
      'सर्वर अभी फ़ोटो लाइब्रेरी तक नहीं पहुँच पा रहा है। ब्राउज़ करना विफल हो सकता है, और जब तक एडमिन इसे ठीक नहीं करता, कुछ भी बदला नहीं जा सकता।';

  @override
  String get serverBuildLabel => 'सर्वर बिल्ड';

  @override
  String get folderCoverMenu => 'फ़ोल्डर कवर बनाएँ';

  @override
  String get folderCoverTitle => 'फ़ोल्डर कवर बनाएँ';

  @override
  String get folderCoverHint =>
      'चुनें कि यह फ़ोटो किस फ़ोल्डर का कवर हो। इसकी शाखा का हर फ़ोल्डर, स्पेस के सबसे ऊपर तक, इसे इस्तेमाल कर सकता है।';

  @override
  String get folderCoverCurrent => 'मौजूदा';

  @override
  String get folderCoverNone =>
      'आप इस शाखा के किसी भी फ़ोल्डर का कवर नहीं बदल सकते।';

  @override
  String folderCoverSet(String name) {
    return 'यह फ़ोटो अब \"$name\" का कवर है';
  }

  @override
  String get folderCoverReset => 'अपने-आप चुना गया कवर इस्तेमाल करें';

  @override
  String folderCoverResetDone(String name) {
    return '\"$name\" फिर से अपने-आप चुना गया कवर इस्तेमाल करता है';
  }

  @override
  String get findAlbum => 'एल्बम खोजें';

  @override
  String get backupCameraHint => 'कैमरे से ली गई फ़ोटो और वीडियो (सुझाया गया)';

  @override
  String get backupAllPhotosHint =>
      'फ़ोन पर मौजूद सब कुछ: स्क्रीनशॉट, Viber, WhatsApp और दूसरे ऐप की इमेज, और डाउनलोड भी';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'अपलोड हुईं: $uploaded · सर्वर पर पहले से: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return '$count फ़ाइलें अपलोड करें?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return 'इस फ़ोन की $send फ़ोटो और वीडियो सर्वर पर नहीं हैं और अपलोड होंगी। $placed और सर्वर पर पहले से हैं; उन्हें बिना अपलोड किए केवल बैकअप फ़ोल्डर में रखा जाएगा।\n\nअगर आपने ये फ़ोटो किसी और तरीके से पहले ही सर्वर पर कॉपी कर दी हैं, तो रद्द करें और देखें कि कॉपी लाइब्रेरी में है।';
  }

  @override
  String get backupLargeGo => 'अपलोड करें';

  @override
  String get backupTargetPick => 'बैकअप फ़ोल्डर';

  @override
  String get backupTargetHere => 'यहाँ बैकअप लें';

  @override
  String get backupTargetPersonalOnly => 'अपने निजी स्पेस का कोई फ़ोल्डर चुनें';

  @override
  String get backupLayout => 'सबफ़ोल्डर';

  @override
  String get backupLayoutYearMonth => 'साल और महीना (2024/05)';

  @override
  String get backupLayoutYear => 'साल (2024)';

  @override
  String get backupLayoutNone => 'कोई नहीं, सब एक फ़ोल्डर में';

  @override
  String get backupLayoutHint =>
      'नए अपलोड पर लागू होता है; पहले से बैकअप हुई फ़ाइलें अपनी जगह रहती हैं।';

  @override
  String get viewerShowTools => 'टूल दिखाएँ';

  @override
  String get viewerOpenRaw => 'RAW फ़ाइल खोलें';

  @override
  String get viewerBackFromRaw => 'फ़ोटो पर वापस जाएँ';

  @override
  String get viewerHideTools => 'टूल छिपाएँ';

  @override
  String get accountsTitle => 'सर्वर और खाते';

  @override
  String get accountAdd => 'सर्वर या खाता जोड़ें';

  @override
  String get accountSignedOut => 'साइन आउट: साइन इन करने के लिए टैप करें';

  @override
  String get accountBackupHere => 'फ़ोन का बैकअप यहाँ जाता है';

  @override
  String get accountRemove => 'इस फ़ोन से हटाएँ';

  @override
  String accountRemoveConfirm(String name, String url) {
    return '$name ($url) को इस फ़ोन से हटाएँ? आप उससे साइन आउट हो जाएँगे और इस फ़ोन ने वहाँ जो बैकअप किया उसका रिकॉर्ड भुला दिया जाएगा। सर्वर पर कुछ भी नहीं हटाया जाता।';
  }

  @override
  String get accountSignInThere => 'वहाँ साइन इन करें';

  @override
  String get changeAddress => 'पता बदलें';

  @override
  String get changeAddressHint =>
      'इस सर्वर का नया पता, जैसे डोमेन बदलने के बाद। साइन-इन, बैकअप और सेटिंग्स वैसे ही रहते हैं।';

  @override
  String get addressChanged => 'पता बदल गया';

  @override
  String get addressUnreachable =>
      'इस पते पर कोई PhotoRack सर्वर जवाब नहीं देता।';

  @override
  String get addressOtherServer =>
      'यह पता किसी दूसरे PhotoRack सर्वर पर ले जाता है। आप इसे दूसरे खाते के रूप में जोड़ सकते हैं।';

  @override
  String get addressCannotVerify =>
      'जाँचा नहीं जा सकता कि यह वही सर्वर है (PhotoRack 1.6.0 या नया चाहिए और पुराना पता अभी भी जवाब देना चाहिए)। इसके बजाय आप नए पते पर साइन इन कर सकते हैं।';

  @override
  String get backupServer => 'बैकअप यहाँ';

  @override
  String get backupServerPick => 'फ़ोन का बैकअप कौन-सा सर्वर पाए?';

  @override
  String backupTargetOtherAccount(String name) {
    return '$name में सेट है: बदलने के लिए उस खाते पर जाएँ';
  }

  @override
  String get personUsePhoto => 'इस व्यक्ति की फ़ोटो बनाएँ';

  @override
  String get personPhotoSet => 'फ़ोटो सेट हो गई';

  @override
  String get peopleMergeChoose =>
      'वह व्यक्ति चुनें जिसे रखना है। बाकी उसमें मिला दिए जाएँगे।';

  @override
  String get peopleMergeInto => 'किसी दूसरे व्यक्ति में मिलाएँ';

  @override
  String get peopleMergeSelected => 'चुने गए को मिलाएँ';

  @override
  String get peopleSelect => 'चुनें';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by इस व्यक्ति को $name कहते हैं';
  }

  @override
  String get personNameUse => 'यह नाम इस्तेमाल करें';

  @override
  String get inboxTitle => 'सूचनाएँ';

  @override
  String get inboxEmpty => 'कोई सूचना नहीं।';

  @override
  String get inboxMarkAll => 'सभी को पढ़ा हुआ चिह्नित करें';

  @override
  String get inboxClear => 'साफ़ करें';

  @override
  String inboxShare(String by, String name) {
    return '$by ने आपके साथ फ़ोल्डर $name साझा किया';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by ने आपके साथ एल्बम $name साझा किया';
  }

  @override
  String get inboxNewPeople => 'आपकी फ़ोटो में नए लोग मिले';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by ने $name में फ़ोटो जोड़ीं';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'आपका लिंक $name खोला गया';
  }

  @override
  String get twoStepChoose => 'आप कोड कैसे पाना चाहते हैं?';

  @override
  String get twoStepApp => 'ऑथेंटिकेटर ऐप';

  @override
  String get twoStepAppHint =>
      'Aegis या Google Authenticator जैसे ऐप से कोड। सबसे सुरक्षित; पूर्ण पहुँच के लिए ज़रूरी।';

  @override
  String get twoStepEmail => 'ईमेल';

  @override
  String get twoStepEmailHint => 'हर साइन-इन पर आपको ईमेल से कोड भेजा जाता है।';

  @override
  String get twoStepEmailIntro =>
      'हर साइन-इन पर इस पते पर 6 अंकों का कोड भेजा जाएगा।';

  @override
  String get twoStepAddress => 'ईमेल पता';

  @override
  String get twoStepSendCode => 'कोड भेजें';

  @override
  String twoStepSent(String addr) {
    return 'हमने $addr पर कोड भेजा है।';
  }

  @override
  String get twoStepSendAgain => 'फिर से भेजें';

  @override
  String twoStepLoginHint(String addr) {
    return 'हमने $addr पर 6 अंकों का कोड भेजा है। उसे यहाँ डालें, या कोई रिकवरी कोड।';
  }

  @override
  String get twoStepMailWait =>
      'अभी-अभी एक कोड भेजा गया था: अपना ईमेल (और स्पैम फ़ोल्डर) देखें।';

  @override
  String get twoStepMailFailed =>
      'कोड ईमेल से नहीं भेजा जा सका। थोड़ी देर में फिर कोशिश करें या रिकवरी कोड इस्तेमाल करें।';

  @override
  String twoStepOnEmail(String addr) {
    return 'दो-चरणीय सत्यापन चालू है: कोड $addr पर भेजे जाते हैं।';
  }

  @override
  String get twoStepFullNeedsApp =>
      'पूर्ण पहुँच के लिए ऑथेंटिकेटर ऐप चाहिए: ईमेल कोड काफ़ी नहीं हैं। दो-चरणीय सत्यापन बंद करें और ऐप के साथ फिर से चालू करें।';

  @override
  String get vaultLockOnLeave => 'हर बार छोड़ने पर (हर बार पूछे)';

  @override
  String get vaultLocksOnLeave => 'छोड़ने पर लॉक होता है';

  @override
  String get vaultPinTitle => 'PIN या पैटर्न';

  @override
  String get vaultPinOffHint =>
      'इस डिवाइस पर इस लॉक फ़ोल्डर को उसके अपने PIN या पैटर्न से खोलें';

  @override
  String get vaultPinOnPin => 'चालू: इस डिवाइस पर PIN';

  @override
  String get vaultPinOnPattern => 'चालू: इस डिवाइस पर पैटर्न';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'पैटर्न';

  @override
  String get vaultPinEnter => 'PIN डालें (कम से कम 4 अंक)';

  @override
  String get vaultPinRepeat => 'PIN फिर से डालें';

  @override
  String get vaultPatternDraw => 'पैटर्न बनाएँ (कम से कम 4 बिंदु)';

  @override
  String get vaultPatternRepeat => 'पैटर्न फिर से बनाएँ';

  @override
  String get vaultPinMismatch => 'मेल नहीं खाते। फिर से कोशिश करें।';

  @override
  String get vaultPatternTooShort => 'कम से कम 4 बिंदु जोड़ें।';

  @override
  String get vaultPinSetupHint =>
      'केवल इस डिवाइस पर इस लॉक फ़ोल्डर के लिए। 5 गलत कोशिशों के बाद यह हट जाता है और पासवर्ड चाहिए।';

  @override
  String get vaultPinEnabled => 'PIN से अनलॉक चालू है';

  @override
  String get vaultPinDisabled => 'PIN से अनलॉक बंद है';

  @override
  String vaultPinWrong(int n) {
    return 'गलत। बची कोशिशें: $n';
  }

  @override
  String get vaultPinRemoved =>
      'बहुत ज़्यादा गलत कोशिशें: पासवर्ड से अनलॉक करें और PIN फिर से सेट करें।';

  @override
  String get vaultUsePin => 'PIN इस्तेमाल करें';

  @override
  String get vaultUsePattern => 'पैटर्न इस्तेमाल करें';

  @override
  String get vaultPinUnlockHint => 'PIN डालें';

  @override
  String get vaultPatternUnlockHint => 'पैटर्न बनाएँ';

  @override
  String get castToTv => 'टीवी पर कास्ट करें';

  @override
  String get castChooseTv => 'टीवी चुनें';

  @override
  String get castSearching => 'टीवी खोजे जा रहे हैं…';

  @override
  String get castNoneFound =>
      'अभी तक कोई टीवी नहीं मिला। जाँचें कि टीवी चालू है, फ़ोन वाले Wi-Fi नेटवर्क पर ही है और कोई VPN चालू नहीं है।';

  @override
  String get castUnavailable =>
      'कास्ट शुरू नहीं हो सका। जाँचें कि Google Play सेवाएँ इंस्टॉल और अपडेट हैं।';

  @override
  String castShowingOn(String name) {
    return '$name पर दिख रहा है';
  }

  @override
  String get castStop => 'कास्ट करना बंद करें';

  @override
  String get castPreparing => 'टीवी के लिए वीडियो तैयार हो रहा है…';

  @override
  String get castUnsupported => 'यह फ़ाइल टीवी पर नहीं दिखाई जा सकती';

  @override
  String get castFailed => 'टीवी पर नहीं भेजा जा सका';

  @override
  String get castConnectFailed => 'टीवी से कनेक्ट नहीं हो सका';

  @override
  String get castPlay => 'चलाएँ';

  @override
  String get castPause => 'रोकें';

  @override
  String get castBack10 => '10 सेकंड पीछे';

  @override
  String get castForward10 => '10 सेकंड आगे';

  @override
  String inboxBackupFailed(String name) {
    return 'बैकअप $name विफल रहा';
  }

  @override
  String get themeColors => 'रंग';

  @override
  String get themeHint =>
      'रंग आपके खाते से जुड़े हैं: हर ब्राउज़र और ऐप में एक जैसे रहते हैं। बाकी सब इनके अनुसार बदलता है ताकि सब कुछ पढ़ा जा सके। फ़ोटो देखने का दृश्य गहरा ही रहता है।';

  @override
  String get loginPicMenu => 'साइन-इन पृष्ठ पर लगाएँ';

  @override
  String get loginPicConfirm =>
      'साइन-इन पृष्ठ खोलने वाला हर व्यक्ति यह फ़ोटो देखेगा, बिना खाते के भी।';

  @override
  String get loginPicSet => 'तस्वीर साइन-इन पृष्ठ पर है';

  @override
  String get themeOwnAccent => 'अपना मुख्य रंग';

  @override
  String get themeOwnBgLight => 'लाइट मोड में पृष्ठभूमि';

  @override
  String get themeOwnBgDark => 'डार्क मोड में पृष्ठभूमि';

  @override
  String get themeNameGreen => 'हरा';

  @override
  String get themeNameOcean => 'महासागर';

  @override
  String get themeNameViolet => 'बैंगनी';

  @override
  String get themeNameRose => 'गुलाबी';

  @override
  String get themeNameTerracotta => 'टेराकोटा';

  @override
  String get themeNameGold => 'सुनहरा';

  @override
  String get themeNameGraphite => 'ग्रेफ़ाइट';

  @override
  String get colorHue => 'रंगत';

  @override
  String get colorSaturation => 'संतृप्ति';

  @override
  String get colorLightness => 'चमक';

  @override
  String get shareSaveIn => 'नई फ़ोटो यहाँ सहेजी जाती हैं';

  @override
  String get shareSaveHere => 'यहाँ सहेजें';

  @override
  String get shareSaveHint =>
      'जो पहले से सर्वर पर है वह दोबारा अपलोड नहीं होता।';

  @override
  String get shareNoAlbum => 'केवल सहेजें, एल्बम के बिना';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम सर्वर पर हैं',
      one: '1 आइटम सर्वर पर है',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम पहले से एल्बम में थे',
      one: '1 आइटम पहले से एल्बम में था',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम नहीं जोड़े गए',
      one: '1 आइटम नहीं जोड़ा गया',
    );
    return '$_temp0: वे पहले से एल्बम में हैं, या एल्बम का स्वामी वह फ़ोल्डर नहीं देख सकता जिसमें वे सहेजे गए हैं।';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'यह एल्बम $name का है। इसमें केवल वही फ़ोटो दिखती हैं जिन्हें $name देख सकते हैं, इसलिए उन्हें ऐसे फ़ोल्डर में सहेजें जिस तक आप दोनों की पहुँच हो।';
  }

  @override
  String get sharePickFolder => 'फ़ोल्डर चुनें';

  @override
  String get shareOpenAlbum => 'एल्बम खोलें';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'फ़ोटो का स्थान बहाल हो रहा है $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'सर्वर पर जिन फ़ोटो का स्थान बहाल हुआ: $count';
  }
}
