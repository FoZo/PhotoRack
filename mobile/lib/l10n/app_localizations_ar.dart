// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get languageName => 'العربية';

  @override
  String get ok => 'حسنًا';

  @override
  String get cancel => 'إلغاء';

  @override
  String get back => 'رجوع';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get save => 'حفظ';

  @override
  String get delete => 'حذف';

  @override
  String get create => 'إنشاء';

  @override
  String get copy => 'نسخ';

  @override
  String get copied => 'تم النسخ';

  @override
  String get share => 'مشاركة';

  @override
  String get rename => 'إعادة تسمية';

  @override
  String get edit => 'تعديل';

  @override
  String get more => 'المزيد';

  @override
  String get info => 'المعلومات';

  @override
  String get done => 'تم';

  @override
  String get never => 'أبدًا';

  @override
  String get select => 'تحديد';

  @override
  String get selectAll => 'تحديد الكل';

  @override
  String get reset => 'إعادة ضبط';

  @override
  String get discard => 'تجاهل';

  @override
  String get continueLabel => 'متابعة';

  @override
  String get verify => 'تحقق';

  @override
  String get date => 'التاريخ';

  @override
  String get folder => 'المجلد';

  @override
  String get location => 'الموقع';

  @override
  String get dimensions => 'التفاصيل';

  @override
  String get version => 'الإصدار';

  @override
  String get admin => 'مسؤول';

  @override
  String selectedCount(int count) {
    return 'المحدد: $count';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر',
      many: '$count عنصرًا',
      few: '$count عناصر',
      two: 'عنصران',
      one: 'عنصر واحد',
      zero: 'فارغ',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مجلد',
      many: '$count مجلدًا',
      few: '$count مجلدات',
      two: 'مجلدان',
      one: 'مجلد واحد',
      zero: 'لا مجلدات',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
      zero: '$count يوم',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'المخطط الزمني';

  @override
  String get navFolders => 'المجلدات';

  @override
  String get navBackup => 'النسخ الاحتياطي';

  @override
  String get navMore => 'المزيد';

  @override
  String get errNetwork =>
      'تعذّر الاتصال بالخادم. تحقق من اتصالك ومن عنوان الخادم.';

  @override
  String get errGeneric => 'حدث خطأ ما.';

  @override
  String get errForbidden => 'ليس لديك إذن للقيام بذلك.';

  @override
  String get errNotFound => 'غير موجود.';

  @override
  String get errQuota => 'تم تجاوز حصة التخزين.';

  @override
  String get errUnsupported => 'نوع الملف هذا غير مدعوم.';

  @override
  String errTooMany(int seconds) {
    return 'محاولات كثيرة جدًا. حاول مجددًا بعد $seconds ث.';
  }

  @override
  String get errIpBlocked => 'هذا العنوان محظور من قِبل مسؤول الخادم.';

  @override
  String get errIpNotAllowed =>
      'لا يمكن استخدام هذا الحساب من هذا العنوان. تُضبط العناوين المسموح بها في تطبيق الويب.';

  @override
  String get errCaptcha =>
      'فشل التحقق عند تسجيل الدخول. يُرجى المحاولة مجددًا.';

  @override
  String get errInvalidName =>
      'اسم غير صالح. لا تستخدم \"/\" أو نقطة في البداية.';

  @override
  String get errInvalidUrl => 'أدخل عنوان خادم صالحًا.';

  @override
  String get errNoToken => 'لم يُرجع الخادم رمز جلسة.';

  @override
  String get errGalleryPermission =>
      'تم رفض الوصول إلى مكتبة الصور. اسمح به في إعدادات النظام.';

  @override
  String get galleryLimitedTitle => 'لا يرى التطبيق كل الصور';

  @override
  String get galleryLimitedText =>
      'يمنحه Android الصور التي اخترتها فقط، أو لا شيء. لاختيار الألبومات ونسخ كل شيء احتياطيًا، اسمح بكل الصور: الأذونات > الصور والفيديوهات > السماح بالكل.';

  @override
  String get connectToServer => 'الاتصال بخادمك';

  @override
  String get connectHint => 'أدخل عنوان خادم PhotoRack الخاص بك.';

  @override
  String get serverUrl => 'عنوان الخادم';

  @override
  String get httpWarning =>
      'هذا الاتصال غير مشفّر (http). يمكن اعتراض كلمة المرور والصور. استخدمه فقط على شبكة محلية موثوقة.';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get username => 'اسم المستخدم';

  @override
  String get password => 'كلمة المرور';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get server2faNote => 'يتطلب هذا الخادم المصادقة الثنائية.';

  @override
  String get twoFaTitle => 'المصادقة الثنائية';

  @override
  String get twoFaLoginHint =>
      'أدخل الرمز المكوّن من 6 أرقام من تطبيق المصادقة أو رمز استرداد.';

  @override
  String get twoFaCodeOrRecovery => 'الرمز أو رمز الاسترداد';

  @override
  String get twoFaCode => 'رمز من 6 أرقام';

  @override
  String get twoFaRequiredTitle => 'إعداد المصادقة الثنائية';

  @override
  String get twoFaRequiredBody =>
      'يتطلب الخادم المصادقة الثنائية. أعدّها الآن لمتابعة استخدام PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'أكّد كلمة المرور لإنشاء مفتاح سري لتطبيق المصادقة.';

  @override
  String get twoFaScanInstructions =>
      'امسح رمز QR بتطبيق مصادقة، أو أدخل المفتاح السري يدويًا. ثم اكتب الرمز المكوّن من 6 أرقام.';

  @override
  String get twoFaSecretLabel => 'المفتاح السري';

  @override
  String get verifyAndEnable => 'تحقق وفعّل';

  @override
  String get currentPassword => 'كلمة المرور الحالية';

  @override
  String get recoveryCodesTitle => 'رموز الاسترداد';

  @override
  String get recoveryCodesHint =>
      'احفظ هذه الرموز في مكان آمن. يمكن استخدام كل رمز مرة واحدة إذا فقدت الوصول إلى تطبيق المصادقة. لن تُعرض مرة أخرى.';

  @override
  String get recoverySaved => 'حفظت الرموز';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get logoutConfirm => 'تسجيل الخروج من هذا الجهاز؟';

  @override
  String get scope => 'النطاق';

  @override
  String get scopeAll => 'كل الصور';

  @override
  String get scopePersonal => 'شخصي';

  @override
  String get scopeShared => 'مشترك';

  @override
  String get search => 'بحث';

  @override
  String get timelineEmpty => 'لا توجد صور بعد';

  @override
  String get timelineEmptyHint =>
      'ارفع صورًا أو فعّل النسخ الاحتياطي لتظهر هنا.';

  @override
  String get fastScroller => 'تمرير سريع';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'منذ $years سنة',
      many: 'منذ $years سنة',
      few: 'منذ $years سنوات',
      two: 'منذ سنتين',
      one: 'منذ سنة',
      zero: 'هذا العام',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'كل المجلدات';

  @override
  String get newFolder => 'مجلد جديد';

  @override
  String get folderName => 'اسم المجلد';

  @override
  String get noSubfolders => 'لا توجد مجلدات فرعية هنا';

  @override
  String get folderEmpty => 'هذا المجلد فارغ';

  @override
  String get folderEmptyHint => 'ارفع صورًا باستخدام الزر أدناه.';

  @override
  String get sort => 'ترتيب';

  @override
  String get sortDate => 'التاريخ';

  @override
  String get sortName => 'الاسم';

  @override
  String get sortSize => 'الحجم';

  @override
  String get ascending => 'تصاعدي';

  @override
  String get descending => 'تنازلي';

  @override
  String get upload => 'رفع';

  @override
  String get uploadHere => 'الرفع هنا';

  @override
  String get moveTo => 'نقل إلى...';

  @override
  String get copyTo => 'نسخ إلى...';

  @override
  String get moveHere => 'النقل إلى هنا';

  @override
  String get copyHere => 'النسخ إلى هنا';

  @override
  String get shareWithUser => 'مشاركة مع مستخدم';

  @override
  String get searchUsers => 'البحث عن مستخدمين';

  @override
  String get alreadySharedWith => 'تمت المشاركة مع';

  @override
  String get stopSharing => 'إيقاف المشاركة';

  @override
  String get permRead => 'قراءة فقط';

  @override
  String get permWrite => 'يمكنه التعديل';

  @override
  String sharedWith(String name) {
    return 'تمت المشاركة مع $name';
  }

  @override
  String get createLink => 'إنشاء رابط عام';

  @override
  String get manageLinks => 'الروابط العامة';

  @override
  String get linkCreated => 'تم إنشاء الرابط';

  @override
  String get allowDownload => 'السماح بالتنزيل';

  @override
  String get linkExpires => 'ينتهي في';

  @override
  String get linkPasswordOptional => 'كلمة المرور (اختياري)';

  @override
  String get passwordProtected => 'محمي بكلمة مرور';

  @override
  String get noLinks => 'لا توجد روابط عامة لهذا المجلد.';

  @override
  String get downloadZip => 'تنزيل كملف ZIP';

  @override
  String get preparingZip => 'جارٍ تجهيز أرشيف ZIP...';

  @override
  String get downloading => 'جارٍ التنزيل...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حذف $count عنصر؟',
      many: 'حذف $count عنصرًا؟',
      few: 'حذف $count عناصر؟',
      two: 'حذف عنصرين؟',
      one: 'حذف عنصر واحد؟',
      zero: 'لا شيء للحذف',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return 'حذف \"$name\"؟';
  }

  @override
  String get deleteGoesToTrash =>
      'تُنقل العناصر إلى سلة المهملات ويمكن استعادتها.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم نقل $count عنصر إلى سلة المهملات',
      many: 'تم نقل $count عنصرًا إلى سلة المهملات',
      few: 'تم نقل $count عناصر إلى سلة المهملات',
      two: 'تم نقل عنصرين إلى سلة المهملات',
      one: 'تم نقل عنصر واحد إلى سلة المهملات',
      zero: 'لم يُنقل أي عنصر إلى سلة المهملات',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم نقل $count عنصر',
      many: 'تم نقل $count عنصرًا',
      few: 'تم نقل $count عناصر',
      two: 'تم نقل عنصرين',
      one: 'تم نقل عنصر واحد',
      zero: 'لم يُنقل أي عنصر',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم نسخ $count عنصر',
      many: 'تم نسخ $count عنصرًا',
      few: 'تم نسخ $count عناصر',
      two: 'تم نسخ عنصرين',
      one: 'تم نسخ عنصر واحد',
      zero: 'لم يُنسخ أي عنصر',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return 'فشل: $count';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم حفظ $count عنصر في المعرض',
      many: 'تم حفظ $count عنصرًا في المعرض',
      few: 'تم حفظ $count عناصر في المعرض',
      two: 'تم حفظ عنصرين في المعرض',
      one: 'تم حفظ عنصر واحد في المعرض',
      zero: 'لم يُحفظ أي عنصر في المعرض',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'حفظ على الجهاز';

  @override
  String get favorite => 'مفضلة';

  @override
  String get showInFolder => 'إظهار في المجلد';

  @override
  String get editDate => 'تعديل التاريخ';

  @override
  String get videoFailed => 'تعذّر تجهيز الفيديو للتشغيل.';

  @override
  String get videoWatch1080 => 'المشاهدة بدقة 1080p';

  @override
  String videoProcessing(int percent) {
    return 'جارٍ تجهيز الفيديو... $percent%';
  }

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get saveOverwrite => 'استبدال الأصل';

  @override
  String get saveOverwriteHint => 'ينتقل الأصل إلى سلة المهملات.';

  @override
  String get saveCopy => 'حفظ كنسخة';

  @override
  String get saveCopyHint => 'ينشئ ملفًا جديدًا بجانب الأصل.';

  @override
  String get saving => 'جارٍ الحفظ...';

  @override
  String get discardChanges => 'تجاهل التغييرات؟';

  @override
  String get rotateLeft => 'تدوير لليسار';

  @override
  String get rotateRight => 'تدوير لليمين';

  @override
  String get flipHorizontal => 'قلب أفقي';

  @override
  String get flipVertical => 'قلب عمودي';

  @override
  String get toolRotate => 'تدوير';

  @override
  String get toolCrop => 'قص';

  @override
  String get toolAdjust => 'ضبط';

  @override
  String get cropFree => 'حر';

  @override
  String get brightness => 'السطوع';

  @override
  String get contrast => 'التباين';

  @override
  String get saturation => 'التشبع';

  @override
  String get mute => 'كتم الصوت';

  @override
  String trimLength(String duration) {
    return 'الطول $duration';
  }

  @override
  String get pickMedia => 'اختيار صور وفيديوهات';

  @override
  String get allPhotos => 'كل الصور';

  @override
  String get noDeviceMedia => 'لا توجد صور أو فيديوهات على هذا الجهاز';

  @override
  String uploadCount(int count) {
    return 'رفع ($count)';
  }

  @override
  String get uploading => 'جارٍ الرفع';

  @override
  String get uploadFinished => 'اكتمل الرفع';

  @override
  String uploadingFile(int index, int total) {
    return 'الملف $index من $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count خطأ',
      many: '$count خطأً',
      few: '$count أخطاء',
      two: 'خطآن',
      one: 'خطأ واحد',
      zero: 'لا أخطاء',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'النسخ الاحتياطي لهذا الجهاز';

  @override
  String get backupNoAlbums => 'اختر الألبومات المراد نسخها احتياطيًا';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديد $count ألبوم',
      many: 'تم تحديد $count ألبومًا',
      few: 'تم تحديد $count ألبومات',
      two: 'تم تحديد ألبومين',
      one: 'تم تحديد ألبوم واحد',
      zero: 'لم يُحدَّد أي ألبوم',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'الألبومات المراد نسخها احتياطيًا';

  @override
  String get chooseAlbumsHint =>
      'تُرفع الصور والفيديوهات في الألبومات المحددة إلى خادمك.';

  @override
  String get backupTotal => 'على الجهاز';

  @override
  String get backupDone => 'تم نسخها احتياطيًا';

  @override
  String get backupRemaining => 'المتبقي';

  @override
  String get backupNow => 'النسخ الاحتياطي الآن';

  @override
  String get backupIdle => 'جاهز';

  @override
  String get backupCancelled => 'تم إلغاء النسخ الاحتياطي';

  @override
  String get backupFinished => 'تم نسخ كل شيء احتياطيًا';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count خطأ',
      many: '$count خطأً',
      few: '$count أخطاء',
      two: 'خطأين',
      one: 'خطأ واحد',
      zero: 'عدم وجود أخطاء',
    );
    return 'اكتمل مع $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'توقف النسخ الاحتياطي: $reason';
  }

  @override
  String get backupAlreadyRunning => 'يجري نسخ احتياطي بالفعل.';

  @override
  String get backupPhaseScanning => 'جارٍ فحص الجهاز...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'جارٍ تجهيز الملفات $done / $total';
  }

  @override
  String get backupPhaseChecking => 'جارٍ المقارنة مع الخادم...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'جارٍ الرفع $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فشل $count ملف',
      many: 'فشل $count ملفًا',
      few: 'فشلت $count ملفات',
      two: 'فشل ملفان',
      one: 'فشل ملف واحد',
      zero: 'لم يفشل أي ملف',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'إعدادات النسخ الاحتياطي';

  @override
  String get backupWifiOnly => 'عبر Wi-Fi فقط';

  @override
  String get backupChargingOnly => 'أثناء الشحن فقط';

  @override
  String get backupIncludeVideos => 'تضمين الفيديوهات';

  @override
  String get backupBackground => 'النسخ الاحتياطي في الخلفية';

  @override
  String get backupBackgroundHint =>
      'يعمل دوريًا حتى عندما يكون التطبيق مغلقًا. يحدد النظام التوقيت الدقيق.';

  @override
  String get backupBatteryTitle => 'قد يوقف Android النسخ الاحتياطي';

  @override
  String get backupBatteryText =>
      'اسمح لـ PhotoRack باستخدام البطارية دون قيود، حتى يستمر النسخ الاحتياطي والشاشة مطفأة وفي الخلفية.';

  @override
  String get backupBatterySamsung =>
      'Samsung: افتح أيضًا الإعدادات ← البطارية ← حدود الاستخدام في الخلفية وتأكد من أن PhotoRack ليس ضمن التطبيقات الخاملة أو التطبيقات الخاملة بعمق.';

  @override
  String get backupBatteryAllow => 'سماح';

  @override
  String get backupBatterySettings => 'إعدادات التطبيق';

  @override
  String get deviceName => 'اسم الجهاز';

  @override
  String get backupTarget => 'مجلد الخادم';

  @override
  String get backupFolderName => 'اسم مجلد النسخ الاحتياطي';

  @override
  String get constraintsNotMet => 'شروط النسخ الاحتياطي غير مستوفاة';

  @override
  String get notOnWifi => 'أنت غير متصل بشبكة Wi-Fi.';

  @override
  String get notCharging => 'الجهاز لا يُشحن.';

  @override
  String get runAnyway => 'التشغيل على أي حال';

  @override
  String get backupNotifTitle => 'النسخ الاحتياطي في PhotoRack';

  @override
  String get backupNotifChannel => 'تقدم النسخ الاحتياطي';

  @override
  String backupNotifUploading(int done, int total) {
    return 'تم رفع $done من $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم نسخ $count ملف احتياطيًا',
      many: 'تم نسخ $count ملفًا احتياطيًا',
      few: 'تم نسخ $count ملفات احتياطيًا',
      two: 'تم نسخ ملفين احتياطيًا',
      one: 'تم نسخ ملف واحد احتياطيًا',
      zero: 'لم يُنسخ أي ملف احتياطيًا',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return 'تم نسخ $count احتياطيًا، وفشل $errors';
  }

  @override
  String get backupNotifFailed =>
      'توقف النسخ الاحتياطي. ستتم إعادة المحاولة لاحقًا.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'توقّف النسخ الاحتياطي: $reason. ستتم إعادة المحاولة لاحقًا.';
  }

  @override
  String get favorites => 'المفضلة';

  @override
  String get favoritesEmpty => 'لا توجد مفضلات بعد';

  @override
  String get favoritesEmptyHint =>
      'اضغط على القلب في صورة أو مجلد لإضافته هنا.';

  @override
  String get searchFieldHint => 'اسم الملف أو المجلد أو الكاميرا';

  @override
  String get searchHint => 'ابحث بالاسم أو اختر عامل تصفية';

  @override
  String get searchNoResults => 'لم يتم العثور على شيء';

  @override
  String get typeImages => 'الصور';

  @override
  String get typeVideos => 'الفيديوهات';

  @override
  String get typeAll => 'الكل';

  @override
  String get mediaTypeFilter => 'النوع';

  @override
  String get includeSubfolders => 'تضمين المجلدات الفرعية';

  @override
  String get dateRange => 'النطاق الزمني';

  @override
  String get memories => 'الذكريات';

  @override
  String get memoriesEmpty => 'لا توجد ذكريات اليوم';

  @override
  String get memoriesEmptyHint =>
      'تظهر هنا الصور الملتقطة في مثل هذا اليوم في السنوات السابقة.';

  @override
  String get sharedWithMe => 'تمت مشاركته معي';

  @override
  String get sharedByMe => 'شاركته أنا';

  @override
  String get sharedEmpty => 'لم تتم مشاركة أي شيء بعد';

  @override
  String get sharedEmptyHint => 'تظهر هنا المجلدات التي يشاركها الآخرون معك.';

  @override
  String get trash => 'سلة المهملات';

  @override
  String get trashEmpty => 'سلة المهملات فارغة';

  @override
  String get trashEmptyHint => 'تبقى العناصر المحذوفة هنا حتى تُحذف نهائيًا.';

  @override
  String get restore => 'استعادة';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت استعادة $count عنصر',
      many: 'تمت استعادة $count عنصرًا',
      few: 'تمت استعادة $count عناصر',
      two: 'تمت استعادة عنصرين',
      one: 'تمت استعادة عنصر واحد',
      zero: 'لم تُستعد أي عناصر',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'حذف نهائي';

  @override
  String get emptyTrash => 'إفراغ سلة المهملات';

  @override
  String get emptyTrashConfirm => 'حذف كل ما في سلة المهملات نهائيًا؟';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حذف $count عنصر نهائيًا؟',
      many: 'حذف $count عنصرًا نهائيًا؟',
      few: 'حذف $count عناصر نهائيًا؟',
      two: 'حذف عنصرين نهائيًا؟',
      one: 'حذف عنصر واحد نهائيًا؟',
      zero: 'لا شيء للحذف',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'لا يمكن التراجع عن ذلك.';

  @override
  String get settings => 'الإعدادات';

  @override
  String get settingsServer => 'الخادم';

  @override
  String get settingsAccount => 'الحساب';

  @override
  String get settingsLibrary => 'المكتبة';

  @override
  String get settingsAppearance => 'المظهر';

  @override
  String get settingsStorage => 'التخزين';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get repeatPassword => 'أعد إدخال كلمة المرور الجديدة';

  @override
  String get passwordMin => '10 أحرف على الأقل';

  @override
  String get passwordsDiffer => 'كلمتا المرور غير متطابقتين';

  @override
  String get passwordChanged =>
      'تم تغيير كلمة المرور. تم تسجيل الخروج من الجلسات الأخرى.';

  @override
  String get twoFaOn => 'مفعّلة';

  @override
  String get twoFaOff => 'معطّلة';

  @override
  String get twoFaEnable => 'تفعيل المصادقة الثنائية';

  @override
  String get twoFaDisable => 'تعطيل المصادقة الثنائية';

  @override
  String get twoFaDisabled => 'تم تعطيل المصادقة الثنائية';

  @override
  String get regenerateRecovery => 'إنشاء رموز استرداد جديدة';

  @override
  String get sessions => 'الجلسات النشطة';

  @override
  String get thisDevice => 'هذا الجهاز';

  @override
  String get lastSeen => 'آخر نشاط';

  @override
  String get revoke => 'تسجيل الخروج من هذه الجلسة';

  @override
  String get visibilityFilter => 'أنواع الملفات الظاهرة';

  @override
  String get visibilityHint =>
      'تبقى الملفات المخفية على الخادم ولا تُحذف أبدًا. هي فقط لا تُعرض في القوائم.';

  @override
  String visibilityCustom(int count) {
    return 'الامتدادات الظاهرة: $count';
  }

  @override
  String get presetAll => 'الكل';

  @override
  String get presetOnlyJpeg => 'JPEG فقط';

  @override
  String get presetNoRaw => 'بدون RAW';

  @override
  String get catImages => 'الصور';

  @override
  String get catRaw => 'صور RAW';

  @override
  String get catVideos => 'الفيديوهات';

  @override
  String extCount(int visible, int total) {
    return '$visible من $total';
  }

  @override
  String get rawPairs => 'صور لها ملف RAW';

  @override
  String get rawPairsHint =>
      'عندما يحمل ملف RAW وصورة JPEG أو HEIC أو PNG أو غيرها الاسم نفسه في المجلد نفسه، اعرض:';

  @override
  String get rawPairsJpeg => 'الصورة (JPEG وHEIC وغيرها)، وملف RAW للتنزيل';

  @override
  String get rawPairsRaw => 'ملف RAW';

  @override
  String get rawPairsBoth => 'الملفين معًا';

  @override
  String get defaultView => 'شاشة البدء';

  @override
  String get language => 'اللغة';

  @override
  String get theme => 'السمة';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeLight => 'فاتحة';

  @override
  String get themeDark => 'داكنة';

  @override
  String get clearCache => 'مسح ذاكرة التخزين المؤقت للصور';

  @override
  String get cacheCleared => 'تم مسح ذاكرة التخزين المؤقت';

  @override
  String get resetBackupState => 'إعادة ضبط حالة النسخ الاحتياطي';

  @override
  String get resetBackupStateHint =>
      'نسيان الملفات التي تم نسخها احتياطيًا. يُعاد اكتشاف الملفات الموجودة على الخادم، ولا يُرفع أي شيء مرتين.';

  @override
  String get errBadRequest => 'طلب غير صالح.';

  @override
  String get errUnauthorized =>
      'انتهت صلاحية جلستك أو بيانات الدخول غير صحيحة.';

  @override
  String get errMfaRequired => 'رمز المصادقة الثنائية مطلوب.';

  @override
  String get errMfaEnrollment => 'أعدّ المصادقة الثنائية أولًا.';

  @override
  String get errConflict => 'تعارض: يوجد بالفعل عنصر بالاسم أو الحالة نفسها.';

  @override
  String get errTooLarge => 'الملف كبير جدًا.';

  @override
  String get errInternal => 'خطأ في الخادم. حاول مجددًا لاحقًا.';

  @override
  String get errFacesDisabled => 'التعرّف على الوجوه غير مفعّل على الخادم.';

  @override
  String get rightsTitle => 'الصلاحيات';

  @override
  String get rightRead => 'العرض والتنزيل';

  @override
  String get rightCreate => 'إضافة ملفات';

  @override
  String get rightEdit => 'تعديل';

  @override
  String get rightMove => 'النقل وإعادة التسمية';

  @override
  String get rightDelete => 'حذف';

  @override
  String get rightShare => 'المشاركة برابط';

  @override
  String get presetViewer => 'مشاهد';

  @override
  String get presetContributor => 'مساهم';

  @override
  String get presetEditor => 'محرر';

  @override
  String get presetManager => 'مدير';

  @override
  String get presetCustom => 'مخصص';

  @override
  String get traverseOnlyTitle => 'لا وصول إلى هذا المجلد';

  @override
  String get traverseOnlyHint =>
      'يمكنك فقط المتابعة إلى المجلدات الفرعية التي لديك وصول إليها.';

  @override
  String get noRightsHere => 'غير مسموح لك بالقيام بذلك هنا.';

  @override
  String get shareFolderTitle => 'مشاركة المجلد';

  @override
  String get shareWithUserTab => 'مستخدم';

  @override
  String get shareWithGroupTab => 'مجموعة';

  @override
  String get searchGroups => 'البحث عن مجموعات';

  @override
  String get noGroups => 'لم يتم العثور على مجموعات';

  @override
  String viaGroup(String name) {
    return 'عبر المجموعة $name';
  }

  @override
  String get shareRightsUpdated => 'تم تحديث الصلاحيات';

  @override
  String groupLabel(String name) {
    return 'المجموعة: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'من $owner';
  }

  @override
  String get albums => 'الألبومات';

  @override
  String get albumsMine => 'ألبوماتي';

  @override
  String get albumsShared => 'تمت مشاركته معي';

  @override
  String get albumsEmpty => 'لا توجد ألبومات بعد';

  @override
  String get albumsEmptyHint => 'أنشئ ألبومًا وأضف إليه صورًا من أي مجلد.';

  @override
  String get newAlbum => 'ألبوم جديد';

  @override
  String get albumName => 'اسم الألبوم';

  @override
  String get albumCreated => 'تم إنشاء الألبوم';

  @override
  String get albumEmpty => 'هذا الألبوم فارغ';

  @override
  String get albumEmptyHint => 'أضف صورًا من المخطط الزمني أو المجلدات.';

  @override
  String get addToAlbum => 'إضافة إلى ألبوم';

  @override
  String get chooseAlbum => 'اختر ألبومًا';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت إضافة $count عنصر إلى الألبوم',
      many: 'تمت إضافة $count عنصرًا إلى الألبوم',
      few: 'تمت إضافة $count عناصر إلى الألبوم',
      two: 'تمت إضافة عنصرين إلى الألبوم',
      one: 'تمت إضافة عنصر واحد إلى الألبوم',
      zero: 'لم يُضف أي عنصر إلى الألبوم',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'إزالة من الألبوم';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت إزالة $count عنصر من الألبوم',
      many: 'تمت إزالة $count عنصرًا من الألبوم',
      few: 'تمت إزالة $count عناصر من الألبوم',
      two: 'تمت إزالة عنصرين من الألبوم',
      one: 'تمت إزالة عنصر واحد من الألبوم',
      zero: 'لم تُزل أي عناصر من الألبوم',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm => 'الإزالة من الألبوم؟ لن تتأثر الملفات.';

  @override
  String get renameAlbum => 'إعادة تسمية الألبوم';

  @override
  String get deleteAlbum => 'حذف الألبوم';

  @override
  String deleteAlbumConfirm(String name) {
    return 'حذف الألبوم \"$name\"؟ لن تتأثر الملفات.';
  }

  @override
  String get shareAlbum => 'مشاركة الألبوم';

  @override
  String get albumPublicLink => 'رابط عام للألبوم';

  @override
  String albumOwnerLabel(String name) {
    return 'المالك: $name';
  }

  @override
  String get albumPermView => 'عرض فقط';

  @override
  String get albumPermWrite => 'يمكنه الإضافة والإزالة';

  @override
  String get inAlbums => 'في الألبومات';

  @override
  String get albumDownload => 'تنزيل الألبوم كملف ZIP';

  @override
  String get setAsCover => 'تعيين كغلاف';

  @override
  String get coverSet => 'تم تحديث الغلاف';

  @override
  String get people => 'الأشخاص';

  @override
  String get peopleEmpty => 'لم يتم التعرّف على أي أشخاص بعد';

  @override
  String get peopleEmptyHint => 'تُجمَّع الوجوه تلقائيًا بعد معالجة الصور.';

  @override
  String get personUnnamed => 'بلا اسم';

  @override
  String get personSimilarTitle => 'ربما الشخص نفسه';

  @override
  String get personSimilarMerge => 'دمج';

  @override
  String get personSimilarNot => 'ليس هو';

  @override
  String get peopleShowUnnamed => 'إظهار غير المسمَّين';

  @override
  String get peopleNoNamed => 'لا يوجد أشخاص بأسماء بعد';

  @override
  String get peopleNoNamedHint =>
      'سمِّ الأشخاص لتراهم هنا. تم العثور على الآخرين أيضًا: اعرضهم عبر «إظهار غير المسمَّين».';

  @override
  String get personSortNewest => 'الأحدث أولًا';

  @override
  String get personSortOldest => 'الأقدم أولًا';

  @override
  String get personSortAlbum => 'حسب الألبوم';

  @override
  String get personSortFolder => 'حسب المجلد';

  @override
  String get personNoAlbum => 'ليست في ألبوم';

  @override
  String get personNoFolder => 'عبر الألبومات المشتركة فقط';

  @override
  String get personGroupOrder => 'ترتيب المجموعات';

  @override
  String get personGroupName => 'حسب الاسم';

  @override
  String get personGroupCount => 'الأكثر صورًا أولًا';

  @override
  String get renamePerson => 'تعيين الاسم';

  @override
  String get personName => 'الاسم';

  @override
  String get mergePerson => 'الدمج مع...';

  @override
  String get mergeChoose => 'اختر شخصًا لدمجه';

  @override
  String get peopleActionsHint =>
      'اضغط على شخص لعرض صوره. اضغط مطولًا لتسميته أو دمجه أو إخفائه.';

  @override
  String get mergeDone => 'تم دمج الأشخاص';

  @override
  String mergeConfirm(String source, String target) {
    return 'دمج \"$source\" في \"$target\"؟';
  }

  @override
  String get hidePerson => 'إخفاء هذا الشخص';

  @override
  String get unhidePerson => 'إظهار هذا الشخص';

  @override
  String get showHiddenPeople => 'إظهار المخفيين';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count وجه',
      many: '$count وجهًا',
      few: '$count وجوه',
      two: 'وجهان',
      one: 'وجه واحد',
      zero: 'لا وجوه',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'الوجوه في هذه الصورة';

  @override
  String get assignFace => 'تغيير الشخص';

  @override
  String get assignFaceNew => 'شخص جديد...';

  @override
  String get unassignFace => 'إزالة من الشخص';

  @override
  String get faceUpdated => 'تم تحديث الوجه';

  @override
  String get noFaces => 'لم يتم اكتشاف وجوه';

  @override
  String get choosePerson => 'اختر شخصًا';

  @override
  String get places => 'الأماكن';

  @override
  String get map => 'الخريطة';

  @override
  String get mapEmpty => 'لا توجد صور بإحداثيات GPS';

  @override
  String get placesEmpty => 'لا توجد أماكن بعد';

  @override
  String get placesEmptyHint => 'تُستخلص الأماكن من إحداثيات GPS لصورك.';

  @override
  String get geonamesAttribution => 'أسماء الأماكن: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© المساهمون في OpenStreetMap';

  @override
  String get openPlaces => 'التصفح حسب المكان';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صورة',
      many: '$count صورة',
      few: '$count صور',
      two: 'صورتان',
      one: 'صورة واحدة',
      zero: 'لا صور',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مدينة',
      many: '$count مدينة',
      few: '$count مدن',
      two: 'مدينتان',
      one: 'مدينة واحدة',
      zero: 'لا مدن',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'المكان';

  @override
  String get previous => 'السابق';

  @override
  String get next => 'التالي';

  @override
  String get zoomIn => 'تكبير';

  @override
  String get zoomOut => 'تصغير';

  @override
  String get zoomFit => 'ملاءمة الشاشة';

  @override
  String get slideshowPlay => 'بدء عرض الشرائح';

  @override
  String get slideshowPause => 'إيقاف عرض الشرائح مؤقتًا';

  @override
  String get slideshowInterval => 'الفاصل الزمني لعرض الشرائح';

  @override
  String secondsN(int n) {
    return '$n ث';
  }

  @override
  String get filmstrip => 'شريط الصور المصغرة';

  @override
  String get rotated => 'تم تدوير الصورة';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'إغلاق';

  @override
  String get copiedTo => 'تم النسخ';

  @override
  String get downloadOriginal => 'تنزيل الأصل';

  @override
  String get renamedOk => 'تمت إعادة التسمية';

  @override
  String get dateChanged => 'تم تغيير التاريخ';

  @override
  String get viewerHelp =>
      'الأسهم: التنقل. المسافة: عرض الشرائح أو الإيقاف المؤقت. Esc: إغلاق.';

  @override
  String get zoomYears => 'السنوات';

  @override
  String get zoomMonths => 'الأشهر';

  @override
  String get zoomDays => 'الأيام';

  @override
  String get timelineZoom => 'تكبير المخطط الزمني';

  @override
  String get updateAvailable => 'يتوفر إصدار جديد';

  @override
  String updateBody(String version, String current) {
    return 'الإصدار $version جاهز للتثبيت (المثبت: $current).';
  }

  @override
  String get updateDownload => 'التنزيل والتثبيت';

  @override
  String get updateLater => 'لاحقًا';

  @override
  String get checkUpdates => 'التحقق من وجود تحديثات';

  @override
  String get upToDate => 'لديك أحدث إصدار';

  @override
  String get updateDownloading => 'جارٍ تنزيل التحديث...';

  @override
  String get updateVerifyFailed =>
      'المجموع الاختباري غير مطابق. تم رفض التحديث.';

  @override
  String updateInstallFailed(String reason) {
    return 'تعذّر تشغيل المثبّت: $reason';
  }

  @override
  String get updateIosLink => 'فتح رابط iOS';

  @override
  String get updateUnavailable => 'لا يوجد تطبيق منشور على الخادم.';

  @override
  String get appVersionLabel => 'إصدار التطبيق';

  @override
  String get updatePermission => 'اسمح بالتثبيت من هذا المصدر وحاول مجددًا.';

  @override
  String moreCount(int count) {
    return '$count أخرى';
  }

  @override
  String get selectionNoRights => 'بعض العناصر لا تسمح بهذا الإجراء.';

  @override
  String get reorderKeyboardHint => 'استخدم مفاتيح الأسهم للتنقل.';

  @override
  String get scopeLibrary => 'المكتبة كاملة';

  @override
  String get allUsers => 'كل المستخدمين';

  @override
  String get allUsersHint => 'المساحات الشخصية للجميع';

  @override
  String get privateSpaceBanner =>
      'أنت تعرض المساحة الشخصية لمستخدم آخر. يُسجَّل هذا الوصول في سجل التدقيق.';

  @override
  String get settingsPrivacy => 'الخصوصية';

  @override
  String get fullAccessInactiveTitle => 'الوصول الكامل غير نشط';

  @override
  String get fullAccessInactiveHint =>
      'لدى حسابك وصول كامل، لكنه لا يعمل إلا ما دامت المصادقة الثنائية (2FA) مفعّلة. فعّل 2FA لتنشيطه.';

  @override
  String get fullAccessYouHave => 'لديك وصول كامل';

  @override
  String get fullAccessYouHaveHint =>
      'يمكنك رؤية المساحات الشخصية لكل المستخدمين وتغييرها. يُسجَّل دخولها في سجل التدقيق.';

  @override
  String get privacyWhoCanSee => 'مَن يمكنه رؤية كل المساحات الشخصية';

  @override
  String get privacyWhoCanSeeHint =>
      'لدى هذه الحسابات وصول كامل إلى المكتبة، بما في ذلك المساحات الشخصية لكل المستخدمين.';

  @override
  String get privacyNobody => 'لا توجد حسابات كهذه';

  @override
  String get privacyActive => 'نشط';

  @override
  String get privacyDormant => 'غير نشط (لا يوجد 2FA)';

  @override
  String get backupVaultBlocked =>
      'النسخ الاحتياطي متوقف مؤقتًا: مجلد النسخ الاحتياطي داخل مجلد مقفل (خزنة). اختر مجلدًا آخر للنسخ الاحتياطي.';

  @override
  String get biometricDisabled => 'تم إيقاف الفتح ببصمة الإصبع/الوجه';

  @override
  String get biometricEnableBody =>
      'افتح هذا المجلد ببصمة الإصبع أو الوجه على هذا الجهاز بدلًا من كتابة كلمة المرور. يُحفظ المفتاح في العتاد الآمن لهذا الجهاز ولا يُستخدم إلا بعد المصادقة بالقياسات الحيوية.';

  @override
  String get biometricEnableFailed => 'تعذّر تفعيل الفتح بالقياسات الحيوية';

  @override
  String get biometricEnableTitle =>
      'تفعيل الفتح ببصمة الإصبع/الوجه على هذا الجهاز؟';

  @override
  String get biometricEnabled => 'تم تفعيل الفتح ببصمة الإصبع/الوجه';

  @override
  String get biometricEnabledOnDevice => 'مفعّل على هذا الجهاز';

  @override
  String get biometricFailed =>
      'فشل الفتح بالقياسات الحيوية. استخدم كلمة المرور.';

  @override
  String get biometricInvalidated =>
      'تغيّرت بياناتك الحيوية، لذا أُبطل المفتاح المحفوظ. افتح القفل بكلمة المرور؛ يمكنك تفعيل الفتح بالقياسات الحيوية مجددًا بعد ذلك.';

  @override
  String get biometricLockedOut =>
      'محاولات فاشلة كثيرة جدًا. استخدم كلمة المرور.';

  @override
  String get biometricOffHint => 'الفتح ببصمة الإصبع أو الوجه على هذا الجهاز';

  @override
  String biometricPromptTitle(String name) {
    return 'فتح قفل $name';
  }

  @override
  String get biometricRevoked =>
      'أُزيل هذا الجهاز من المجلد على الخادم. افتح القفل بكلمة المرور.';

  @override
  String get biometricUnlock => 'الفتح ببصمة الإصبع / الوجه';

  @override
  String get compactLayout => 'تخطيط مضغوط';

  @override
  String get compactLayoutHint => 'فراغات أصغر وقوائم وأشرطة تطبيق أكثف';

  @override
  String confirmDeleteSelection(String summary) {
    return 'نقل $summary إلى سلة المهملات؟';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $count يوم',
      many: 'منذ $count يومًا',
      few: 'منذ $count أيام',
      two: 'منذ يومين',
      one: 'منذ يوم',
      zero: 'اليوم',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $count ساعة',
      many: 'منذ $count ساعة',
      few: 'منذ $count ساعات',
      two: 'منذ ساعتين',
      one: 'منذ ساعة',
      zero: 'الآن',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $count دقيقة',
      many: 'منذ $count دقيقة',
      few: 'منذ $count دقائق',
      two: 'منذ دقيقتين',
      one: 'منذ دقيقة',
      zero: 'الآن',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'الآن';

  @override
  String get deletePermanently => 'حذف نهائي';

  @override
  String get dontAskAgain => 'عدم السؤال مجددًا';

  @override
  String get enable => 'تفعيل';

  @override
  String get notNow => 'ليس الآن';

  @override
  String get encryptNow => 'التشفير الآن';

  @override
  String get errUseVaultApi => 'هذا المجلد مجلد مقفل؛ افتحه من قائمة المجلدات.';

  @override
  String get errVaultBadSecret => 'كلمة المرور أو مفتاح الاسترداد غير صحيح.';

  @override
  String get errVaultBusy =>
      'يجري تشفير المجلد أو فك تشفيره. حاول مجددًا عند انتهاء ذلك.';

  @override
  String get errVaultLocked => 'المجلد مقفل. افتح قفله أولًا.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders و$items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مجلد',
      many: '$count مجلدًا',
      few: '$count مجلدات',
      two: 'مجلدان',
      one: 'مجلد واحد',
      zero: 'لا مجلدات',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر',
      many: '$count عنصرًا',
      few: '$count عناصر',
      two: 'عنصران',
      one: 'عنصر واحد',
      zero: 'لا عناصر',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'استيراد ($count)';
  }

  @override
  String get lastUsed => 'آخر استخدام';

  @override
  String get leavesVaultTitle => 'سيخرج هذا من المجلد المقفل';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستُكتب $count صورة بعد فك تشفيرها',
      many: 'ستُكتب $count صورة بعد فك تشفيرها',
      few: 'ستُكتب $count صور بعد فك تشفيرها',
      two: 'ستُكتب الصورتان بعد فك تشفيرهما',
      one: 'ستُكتب الصورة بعد فك تشفيرها',
      zero: 'لن تُكتب أي صور',
    );
    return '$_temp0 خارج المجلد المقفل ولن تكون محمية به بعد الآن.';
  }

  @override
  String get lockBgImmediately => 'فورًا';

  @override
  String get lockBgOneMinute => 'بعد دقيقة واحدة';

  @override
  String get lockBgServer => 'اتباع مهلة الخادم';

  @override
  String get lockOnBackground => 'القفل عند انتقال التطبيق إلى الخلفية';

  @override
  String get lockThisFolder => 'قفل هذا المجلد';

  @override
  String lockFolderTitle(String name) {
    return 'قفل \"$name\"';
  }

  @override
  String get lockFolderIntro =>
      'يصبح المجلد خزنة: يُشفَّر محتواه على الخادم ولا يستطيع فتحه أحد غيرك.';

  @override
  String get lockConseq1 =>
      'تختفي الصور التي فيه من المخطط الزمني والبحث والخريطة والأماكن والأشخاص والذكريات والمفضلة.';

  @override
  String get lockConseq2 =>
      'لا يمكن مشاركته أو إنشاء روابط له أو إضافته إلى الألبومات. يجب إزالة المشاركات والروابط الحالية أولًا.';

  @override
  String get lockConseq3 => 'لا يستطيع المسؤولون وأصحاب الوصول الكامل فتحه.';

  @override
  String get lockConseq4 =>
      'إذا فقدت كلمة المرور ومفتاح الاسترداد معًا، فلا يمكن استعادة المحتوى.';

  @override
  String get lockConseq5 =>
      'يُشفَّر المحتوى الموجود في الخلفية؛ ويبقى المجلد للقراءة فقط حتى انتهاء ذلك.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دقيقة',
      many: '$count دقيقة',
      few: '$count دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
      zero: '$count دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get recoveryKey => 'مفتاح الاسترداد';

  @override
  String get recoveryKeyExplain =>
      'يفتح مفتاح الاسترداد هذا المجلد إذا نسيت كلمة المرور. لا يُعرض إلا مرة واحدة. احفظه في مكان آمن خارج هذا الهاتف.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'مفتاح استرداد PhotoRack للمجلد \"$name\"';
  }

  @override
  String get recoveryKeySavedConfirm => 'حفظت مفتاح الاسترداد';

  @override
  String get recoveryKeyTitle => 'مفتاح الاسترداد';

  @override
  String get required => 'مطلوب';

  @override
  String get revokeAccess => 'إبطال';

  @override
  String get revokeOthersAction => 'تسجيل الخروج من كل الجلسات الأخرى';

  @override
  String get revokeOthersBody =>
      'سيتعين على كل جهاز ومتصفح آخر مسجّل الدخول إلى حسابك تسجيل الدخول مجددًا.';

  @override
  String get revokeOthersTitle => 'تسجيل الخروج من كل الجلسات الأخرى؟';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تسجيل الخروج من $count جلسة',
      many: 'تم تسجيل الخروج من $count جلسة',
      few: 'تم تسجيل الخروج من $count جلسات',
      two: 'تم تسجيل الخروج من جلستين',
      one: 'تم تسجيل الخروج من جلسة واحدة',
      zero: 'لم تكن هناك جلسات أخرى نشطة',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'التشغيل في الخلفية';

  @override
  String get saveFile => 'حفظ الملف';

  @override
  String get sessionApiClient => 'عميل API';

  @override
  String get sessionApp => 'تطبيق PhotoRack';

  @override
  String sessionAppOn(String device) {
    return 'تطبيق PhotoRack على $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser على $os';
  }

  @override
  String get sessionWeb => 'متصفح ويب';

  @override
  String get strengthEmpty => 'أدخل كلمة مرور';

  @override
  String get strengthWeak => 'ضعيفة';

  @override
  String get strengthFair => 'مقبولة';

  @override
  String get strengthGood => 'جيدة';

  @override
  String get strengthStrong => 'قوية';

  @override
  String get unlock => 'فتح القفل';

  @override
  String unlockTitle(String name) {
    return 'فتح قفل \"$name\"';
  }

  @override
  String get unlockWithBiometrics => 'استخدام بصمة الإصبع / الوجه';

  @override
  String get usePassword => 'استخدام كلمة المرور';

  @override
  String get useRecoveryKey => 'استخدام مفتاح الاسترداد';

  @override
  String get vaultAutoLock => 'القفل التلقائي';

  @override
  String get vaultAutoLockHint => 'يُقفل بعد هذه المدة من عدم النشاط';

  @override
  String vaultAutoLockIn(String time) {
    return 'القفل التلقائي خلال $time';
  }

  @override
  String get vaultChangePassword => 'تغيير كلمة المرور';

  @override
  String get vaultCreating => 'جارٍ قفل المجلد...';

  @override
  String get vaultCurrentPassword => 'كلمة المرور الحالية';

  @override
  String get vaultDecryptAction => 'فك التشفير';

  @override
  String get vaultDecryptBody =>
      'يُفك تشفير كل المحتوى ويعود المجلد مجلدًا عاديًا. سيصبح مرئيًا مجددًا للأشخاص الذين تمت مشاركته معهم وللفهرسة.';

  @override
  String get vaultDecryptHint => 'إعادته إلى مجلد عادي';

  @override
  String get vaultDecryptTitle => 'فك تشفير المجلد وفتح قفله نهائيًا';

  @override
  String get vaultDecrypted => 'عاد المجلد مجلدًا عاديًا';

  @override
  String get vaultDecrypting => 'جارٍ فك التشفير...';

  @override
  String get vaultDeleteConfirmBody =>
      'العناصر المحذوفة من مجلد مقفل لا تُنقل إلى سلة المهملات. لا يمكن التراجع عن ذلك.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'حذف $summary نهائيًا؟';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return 'سيُتلف \"$name\" وكل محتواه. لا توجد سلة مهملات ولا طريق للعودة.';
  }

  @override
  String get vaultDeleteFinalTitle => 'حذف المجلد المقفل إلى الأبد؟';

  @override
  String get vaultDeleteHint => 'يُتلف المجلد وكل ما فيه';

  @override
  String get vaultDeleteNameMismatch => 'الاسم غير مطابق';

  @override
  String get vaultDeleteTitle => 'حذف نهائي';

  @override
  String vaultDeleteTypeName(String name) {
    return 'اكتب \"$name\" للتأكيد';
  }

  @override
  String vaultDeleted(String summary) {
    return 'تم حذف $summary نهائيًا';
  }

  @override
  String get vaultDeletedForever => 'تم حذف المجلد المقفل';

  @override
  String get vaultDevices => 'الأجهزة ذات الفتح بالقياسات الحيوية';

  @override
  String get vaultEmpty => 'هذا المجلد المقفل فارغ';

  @override
  String get vaultEmptyHint => 'ارفع صورًا أو استوردها من مكتبتك.';

  @override
  String get vaultEncrypting => 'جارٍ التشفير...';

  @override
  String vaultExportBody(String summary, String dest) {
    return 'سيُفك تشفير $summary إلى $dest. ولن تكون محمية بعد الآن.';
  }

  @override
  String get vaultExportCopy => 'النسخ إلى الخارج';

  @override
  String get vaultExportHere => 'التصدير إلى هنا';

  @override
  String get vaultExportMove => 'النقل إلى الخارج';

  @override
  String get vaultExportOut => 'التصدير إلى المكتبة...';

  @override
  String get vaultExportTo => 'التصدير إلى مجلد';

  @override
  String get vaultExportToDevice => 'الحفظ في معرض الجهاز';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تصدير $count عنصر',
      many: 'تم تصدير $count عنصرًا',
      few: 'تم تصدير $count عناصر',
      two: 'تم تصدير عنصرين',
      one: 'تم تصدير عنصر واحد',
      zero: 'لم يُصدَّر أي عنصر',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'جارٍ التصدير...';

  @override
  String get vaultImportCopy => 'النسخ (الاحتفاظ بالأصل)';

  @override
  String get vaultImportCopyHint => 'يبقى الأصل غير المشفّر في المكتبة';

  @override
  String get vaultImportFromLibrary => 'الاستيراد من المكتبة';

  @override
  String get vaultImportMove => 'النقل (موصى به)';

  @override
  String get vaultImportMoveHint => 'يُزال الأصل من المكتبة';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'استيراد $count عنصر',
      many: 'استيراد $count عنصرًا',
      few: 'استيراد $count عناصر',
      two: 'استيراد عنصرين',
      one: 'استيراد عنصر واحد',
      zero: 'لا شيء للاستيراد',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم استيراد $count عنصر',
      many: 'تم استيراد $count عنصرًا',
      few: 'تم استيراد $count عناصر',
      two: 'تم استيراد عنصرين',
      one: 'تم استيراد عنصر واحد',
      zero: 'لم يُستورد أي عنصر',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'جارٍ الاستيراد...';

  @override
  String get vaultJobFailed => 'فشلت العملية';

  @override
  String get vaultLockFolderAction => 'قفل المجلد';

  @override
  String get vaultLockNow => 'القفل الآن';

  @override
  String get vaultLocked => 'مقفل';

  @override
  String get vaultUnlocked => 'مفتوح';

  @override
  String get vaultNewPassword => 'كلمة المرور الجديدة';

  @override
  String get vaultNoDevices => 'لا توجد أجهزة مسجّلة';

  @override
  String get vaultOwnerOnly => 'لا يستطيع فتح هذا المجلد المقفل إلا مالكه';

  @override
  String get vaultPassword => 'كلمة المرور';

  @override
  String get vaultPasswordChanged => 'تم تغيير كلمة المرور';

  @override
  String get vaultPasswordConfirm => 'تأكيد كلمة المرور';

  @override
  String vaultPasswordHint(int min) {
    return 'اختر كلمة مرور قوية من $min أحرف على الأقل. ستحتاج إليها لفتح المجلد.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عُثر على $count ملف غير مشفّر في هذا المجلد',
      many: 'عُثر على $count ملفًا غير مشفّر في هذا المجلد',
      few: 'عُثر على $count ملفات غير مشفّرة في هذا المجلد',
      two: 'عُثر على ملفين غير مشفّرين في هذا المجلد',
      one: 'عُثر على ملف واحد غير مشفّر في هذا المجلد',
      zero: 'لم يُعثر على ملفات غير مشفّرة في هذا المجلد',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'المجلد للقراءة فقط حتى انتهاء هذه العملية.';

  @override
  String get vaultRevokeDeviceBody =>
      'لن يتمكن هذا الجهاز بعد الآن من فتح المجلد بالقياسات الحيوية.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'إبطال \"$name\"؟';
  }

  @override
  String get vaultRootName => 'مجلد مقفل';

  @override
  String get vaultRotateKey => 'تجديد مفتاح الاسترداد';

  @override
  String get vaultRotateKeyAction => 'إنشاء مفتاح جديد';

  @override
  String get vaultRotateKeyHint => 'يتوقف مفتاح الاسترداد القديم عن العمل';

  @override
  String get vaultSetPassword => 'تعيين كلمة مرور';

  @override
  String get vaultSettings => 'إعدادات المجلد المقفل';

  @override
  String get errInsufficientStorage =>
      'نفدت مساحة التخزين على الخادم. حرّر مساحة على الخادم وحاول مجددًا.';

  @override
  String get errVaultCorrupt =>
      'هذا المجلد تالف ولا يمكن قراءته. تواصل مع المسؤول.';

  @override
  String get vaultPasswordNeededTitle => 'أدخل كلمة مرور المجلد للمتابعة';

  @override
  String get mapTruncated => 'تُعرض أحدث 50,000 مكان فقط';

  @override
  String get addToFavorites => 'إضافة إلى المفضلة';

  @override
  String get removeFromFavorites => 'إزالة من المفضلة';

  @override
  String get favoritesFolders => 'المجلدات';

  @override
  String get favoritesCardHint => 'الصور والفيديوهات والمجلدات التي ميّزتها';

  @override
  String get linkedFolders => 'المجلدات المرتبطة';

  @override
  String get folderMissing => 'مفقود';

  @override
  String get folderMissingHint => 'هذا المجلد لم يعد موجودًا.';

  @override
  String get removeLink => 'إزالة الربط';

  @override
  String get removeLinkConfirm =>
      'يبقى المجلد في مكانه؛ يُزال فقط ربطه بهذا الألبوم. تبقى الصور المضافة بشكل منفرد في الألبوم.';

  @override
  String get linkRemoved => 'تمت إزالة الربط';

  @override
  String get albumFolderModeTitle => 'طريقة إضافة المجلدات';

  @override
  String get albumFolderLink => 'ربط المجلد (تظهر الصور الجديدة تلقائيًا)';

  @override
  String get albumFolderSnapshot => 'الصور الحالية فقط';

  @override
  String get albumIncludeSubfolders => 'تضمين المجلدات الفرعية';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم ربط $count مجلد بالألبوم',
      many: 'تم ربط $count مجلدًا بالألبوم',
      few: 'تم ربط $count مجلدات بالألبوم',
      two: 'تم ربط مجلدين بالألبوم',
      one: 'تم ربط مجلد واحد بالألبوم',
      zero: 'لم يُربط أي مجلد بالألبوم',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'تمت الإضافة إلى المفضلة';

  @override
  String get favoritesRemovedFolders => 'تمت الإزالة من المفضلة';

  @override
  String get favoritesFoldersEmptyHint =>
      'اضغط على القلب في صورة أو مجلد لإضافته هنا.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'يعمل هذا الخادم بالإصدار $version من PhotoRack، وهو أقدم من الإصدار $min الذي يحتاجه هذا التطبيق. قد لا تعمل بعض الميزات. اطلب من المسؤول تحديث الخادم.';
  }

  @override
  String get serverApiNewerWarning =>
      'يستخدم هذا الخادم واجهة API أحدث مما يفهمه هذا التطبيق. يُرجى تحديث التطبيق.';

  @override
  String get storageUnavailableWarning =>
      'لا يستطيع الخادم الوصول إلى مكتبة الصور حاليًا. قد يفشل التصفح ولا يمكن تغيير أي شيء حتى يصلح المسؤول المشكلة.';

  @override
  String get serverBuildLabel => 'إصدار بناء الخادم';

  @override
  String get folderCoverMenu => 'استخدام كغلاف للمجلد';

  @override
  String get folderCoverTitle => 'استخدام كغلاف للمجلد';

  @override
  String get folderCoverHint =>
      'اختر المجلد الذي يجب أن تمثّله هذه الصورة. يمكن لأي مجلد في فرعها استخدامها، حتى أعلى المساحة.';

  @override
  String get folderCoverCurrent => 'الحالي';

  @override
  String get folderCoverNone => 'لا يمكنك تغيير غلاف أي مجلد في هذا الفرع.';

  @override
  String folderCoverSet(String name) {
    return 'أصبحت هذه الصورة غلاف \"$name\"';
  }

  @override
  String get folderCoverReset => 'استخدام الغلاف التلقائي';

  @override
  String folderCoverResetDone(String name) {
    return 'عاد \"$name\" إلى استخدام غلافه التلقائي';
  }

  @override
  String get findAlbum => 'البحث عن ألبوم';

  @override
  String get backupCameraHint =>
      'الصور والفيديوهات الملتقطة بالكاميرا (موصى به)';

  @override
  String get backupAllPhotosHint =>
      'كل ما على الهاتف: بما في ذلك لقطات الشاشة والصور من Viber وWhatsApp والتطبيقات الأخرى والتنزيلات';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'المرفوعة: $uploaded · موجودة على الخادم: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return 'رفع $count ملف؟';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '$send من صور هذا الهاتف ومقاطعه غير موجودة على الخادم وسيتم رفعها. و$placed أخرى موجودة على الخادم بالفعل؛ ستوضع فقط في مجلد النسخ الاحتياطي دون رفع.\n\nإذا كنت قد نسخت هذه الصور إلى الخادم بطريقة أخرى، فألغِ وتحقق من أن النسخة موجودة في المكتبة.';
  }

  @override
  String get backupLargeGo => 'رفع';

  @override
  String get backupTargetPick => 'مجلد النسخ الاحتياطي';

  @override
  String get backupTargetHere => 'انسخ هنا';

  @override
  String get backupTargetPersonalOnly => 'اختر مجلدًا في مساحتك الشخصية';

  @override
  String get backupLayout => 'المجلدات الفرعية';

  @override
  String get backupLayoutYearMonth => 'السنة والشهر (2024/05)';

  @override
  String get backupLayoutYear => 'السنة (2024)';

  @override
  String get backupLayoutNone => 'بدون، كل شيء في مجلد واحد';

  @override
  String get backupLayoutHint =>
      'ينطبق على عمليات الرفع الجديدة؛ تبقى الملفات المنسوخة سابقًا في مكانها.';

  @override
  String get viewerShowTools => 'إظهار الأدوات';

  @override
  String get viewerOpenRaw => 'فتح ملف RAW';

  @override
  String get viewerBackFromRaw => 'العودة إلى الصورة';

  @override
  String get viewerHideTools => 'إخفاء الأدوات';

  @override
  String get accountsTitle => 'الخوادم والحسابات';

  @override
  String get accountAdd => 'إضافة خادم أو حساب';

  @override
  String get accountSignedOut => 'تم تسجيل الخروج: اضغط لتسجيل الدخول';

  @override
  String get accountBackupHere => 'النسخ الاحتياطي للهاتف يذهب إلى هنا';

  @override
  String get accountRemove => 'إزالة من هذا الهاتف';

  @override
  String accountRemoveConfirm(String name, String url) {
    return 'هل تريد إزالة $name ($url) من هذا الهاتف؟ سيتم تسجيل خروجك ونسيان سجل ما نسخه هذا الهاتف احتياطيًا هناك. لا يُحذف شيء على الخادم.';
  }

  @override
  String get accountSignInThere => 'تسجيل الدخول هناك';

  @override
  String get changeAddress => 'تغيير العنوان';

  @override
  String get changeAddressHint =>
      'العنوان الجديد لهذا الخادم، مثلًا بعد تغيير النطاق. يبقى تسجيل الدخول والنسخ الاحتياطي والإعدادات كما هي.';

  @override
  String get addressChanged => 'تم تغيير العنوان';

  @override
  String get addressUnreachable =>
      'لا يستجيب أي خادم PhotoRack على هذا العنوان.';

  @override
  String get addressOtherServer =>
      'هذا العنوان يقود إلى خادم PhotoRack آخر. يمكنك إضافته كحساب آخر.';

  @override
  String get addressCannotVerify =>
      'لا يمكن التحقق من أنه الخادم نفسه (يلزم PhotoRack 1.6.0 أو أحدث ويجب أن يظل العنوان القديم يستجيب). يمكنك بدلًا من ذلك تسجيل الدخول على العنوان الجديد.';

  @override
  String get backupServer => 'النسخ الاحتياطي إلى';

  @override
  String get backupServerPick => 'أي خادم يستقبل النسخ الاحتياطي للهاتف؟';

  @override
  String backupTargetOtherAccount(String name) {
    return 'يُضبط في $name: انتقل إلى ذلك الحساب لتغييره';
  }

  @override
  String get personUsePhoto => 'استخدامها صورة للشخص';

  @override
  String get personPhotoSet => 'تم تعيين الصورة';

  @override
  String get peopleMergeChoose =>
      'اختر الشخص الذي تريد الإبقاء عليه. سيُدمج الآخرون فيه.';

  @override
  String get peopleMergeInto => 'الدمج في شخص آخر';

  @override
  String get peopleMergeSelected => 'دمج المحددين';

  @override
  String get peopleSelect => 'تحديد';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by يسمي هذا الشخص $name';
  }

  @override
  String get personNameUse => 'استخدام الاسم';

  @override
  String get inboxTitle => 'الإشعارات';

  @override
  String get inboxEmpty => 'لا توجد إشعارات.';

  @override
  String get inboxMarkAll => 'تعليم الكل كمقروء';

  @override
  String get inboxClear => 'مسح';

  @override
  String inboxShare(String by, String name) {
    return 'شارك $by معك المجلد $name';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return 'شارك $by معك الألبوم $name';
  }

  @override
  String get inboxNewPeople => 'تم العثور على أشخاص جدد في صورك';

  @override
  String inboxSharedAdd(String by, String name) {
    return 'أضاف $by صورًا إلى $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'تم فتح رابطك $name';
  }

  @override
  String get twoStepChoose => 'كيف تريد استلام الرموز؟';

  @override
  String get twoStepApp => 'تطبيق المصادقة';

  @override
  String get twoStepAppHint =>
      'رمز من تطبيق مثل Aegis أو Google Authenticator. الأكثر أمانًا؛ ومطلوب للوصول الكامل.';

  @override
  String get twoStepEmail => 'البريد الإلكتروني';

  @override
  String get twoStepEmailHint => 'يُرسل إليك رمز بالبريد عند كل تسجيل دخول.';

  @override
  String get twoStepEmailIntro =>
      'عند كل تسجيل دخول سيُرسل رمز من 6 أرقام إلى هذا العنوان.';

  @override
  String get twoStepAddress => 'عنوان البريد الإلكتروني';

  @override
  String get twoStepSendCode => 'إرسال رمز';

  @override
  String twoStepSent(String addr) {
    return 'أرسلنا رمزًا إلى $addr.';
  }

  @override
  String get twoStepSendAgain => 'إرسال مرة أخرى';

  @override
  String twoStepLoginHint(String addr) {
    return 'أرسلنا رمزًا من 6 أرقام إلى $addr. أدخله هنا، أو رمز استرداد.';
  }

  @override
  String get twoStepMailWait =>
      'أُرسل رمز قبل لحظات: تحقّق من بريدك (ومجلد الرسائل غير المرغوب فيها).';

  @override
  String get twoStepMailFailed =>
      'تعذّر إرسال الرمز بالبريد. حاول مجددًا بعد قليل أو استخدم رمز استرداد.';

  @override
  String twoStepOnEmail(String addr) {
    return 'التحقق بخطوتين مفعّل: تُرسل الرموز إلى $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'يتطلب الوصول الكامل تطبيق المصادقة: رموز البريد لا تكفي. أوقف التحقق بخطوتين ثم فعّله من جديد بالتطبيق.';

  @override
  String get vaultLockOnLeave => 'عند المغادرة (يسأل في كل مرة)';

  @override
  String get vaultLocksOnLeave => 'يُقفل عند المغادرة';

  @override
  String get vaultPinTitle => 'رمز PIN أو نمط';

  @override
  String get vaultPinOffHint =>
      'افتح هذا المجلد المقفل برمز PIN أو نمط خاص به على هذا الجهاز';

  @override
  String get vaultPinOnPin => 'مفعّل: رمز PIN على هذا الجهاز';

  @override
  String get vaultPinOnPattern => 'مفعّل: نمط على هذا الجهاز';

  @override
  String get vaultPinKindPin => 'رمز PIN';

  @override
  String get vaultPinKindPattern => 'نمط';

  @override
  String get vaultPinEnter => 'أدخل رمز PIN (4 أرقام على الأقل)';

  @override
  String get vaultPinRepeat => 'أدخل رمز PIN مرة أخرى';

  @override
  String get vaultPatternDraw => 'ارسم نمطًا (4 نقاط على الأقل)';

  @override
  String get vaultPatternRepeat => 'ارسم النمط مرة أخرى';

  @override
  String get vaultPinMismatch => 'غير متطابقين. حاول مرة أخرى.';

  @override
  String get vaultPatternTooShort => 'صِل 4 نقاط على الأقل.';

  @override
  String get vaultPinSetupHint =>
      'لهذا المجلد المقفل على هذا الجهاز فقط. بعد 5 محاولات خاطئة يُزال وتلزم كلمة المرور.';

  @override
  String get vaultPinEnabled => 'تم تفعيل فتح القفل برمز PIN';

  @override
  String get vaultPinDisabled => 'تم إيقاف فتح القفل برمز PIN';

  @override
  String vaultPinWrong(int n) {
    return 'خطأ. المحاولات المتبقية: $n';
  }

  @override
  String get vaultPinRemoved =>
      'محاولات خاطئة كثيرة: افتح القفل بكلمة المرور وعيّن رمز PIN من جديد.';

  @override
  String get vaultUsePin => 'استخدام رمز PIN';

  @override
  String get vaultUsePattern => 'استخدام النمط';

  @override
  String get vaultPinUnlockHint => 'أدخل رمز PIN';

  @override
  String get vaultPatternUnlockHint => 'ارسم النمط';

  @override
  String get castToTv => 'البث إلى التلفزيون';

  @override
  String get castChooseTv => 'اختر تلفزيونًا';

  @override
  String get castSearching => 'جارٍ البحث عن أجهزة تلفزيون…';

  @override
  String get castNoneFound =>
      'لم يُعثر على تلفزيون بعد. تأكد من أنه قيد التشغيل وعلى شبكة Wi-Fi نفسها التي يتصل بها الهاتف، ومن عدم تشغيل VPN.';

  @override
  String get castUnavailable =>
      'تعذّر بدء البث. تأكد من تثبيت خدمات Google Play وتحديثها.';

  @override
  String castShowingOn(String name) {
    return 'يُعرض على $name';
  }

  @override
  String get castStop => 'إيقاف البث';

  @override
  String get castPreparing => 'جارٍ تجهيز الفيديو للتلفزيون…';

  @override
  String get castUnsupported => 'لا يمكن عرض هذا الملف على التلفزيون';

  @override
  String get castFailed => 'تعذّر الإرسال إلى التلفزيون';

  @override
  String get castConnectFailed => 'تعذّر الاتصال بالتلفزيون';

  @override
  String get castPlay => 'تشغيل';

  @override
  String get castPause => 'إيقاف مؤقت';

  @override
  String get castBack10 => 'رجوع 10 ثوانٍ';

  @override
  String get castForward10 => 'تقديم 10 ثوانٍ';

  @override
  String inboxBackupFailed(String name) {
    return 'فشلت النسخة الاحتياطية $name';
  }

  @override
  String get themeColors => 'الألوان';

  @override
  String get themeHint =>
      'الألوان مرتبطة بحسابك: هي نفسها في كل متصفح وفي التطبيق. ويُضبط الباقي وفقها ليبقى كل شيء مقروءًا. يبقى عرض الصورة داكنًا.';

  @override
  String get loginPicMenu => 'استخدام في صفحة الدخول';

  @override
  String get loginPicConfirm =>
      'سيرى هذه الصورة كل من يفتح صفحة الدخول، حتى دون حساب.';

  @override
  String get loginPicSet => 'الصورة الآن في صفحة الدخول';

  @override
  String get themeOwnAccent => 'لون رئيسي خاص';

  @override
  String get themeOwnBgLight => 'الخلفية في الوضع الفاتح';

  @override
  String get themeOwnBgDark => 'الخلفية في الوضع الداكن';

  @override
  String get themeNameGreen => 'أخضر';

  @override
  String get themeNameOcean => 'محيط';

  @override
  String get themeNameViolet => 'بنفسجي';

  @override
  String get themeNameRose => 'وردي';

  @override
  String get themeNameTerracotta => 'طيني';

  @override
  String get themeNameGold => 'ذهبي';

  @override
  String get themeNameGraphite => 'غرافيت';

  @override
  String get colorHue => 'تدرج اللون';

  @override
  String get colorSaturation => 'التشبع';

  @override
  String get colorLightness => 'الإضاءة';

  @override
  String get shareSaveIn => 'تُحفظ الصور الجديدة في';

  @override
  String get shareSaveHere => 'احفظ هنا';

  @override
  String get shareSaveHint => 'ما هو موجود على الخادم لا يُرفع مرة أخرى.';

  @override
  String get shareNoAlbum => 'حفظ فقط، بدون ألبوم';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count من العناصر على الخادم',
      one: 'عنصر واحد على الخادم',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count من العناصر كانت في الألبوم من قبل',
      one: 'عنصر واحد كان في الألبوم من قبل',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لم يُضف $count من العناصر',
      one: 'لم يُضف عنصر واحد',
    );
    return '$_temp0: موجودة في الألبوم من قبل، أو أن مالكه لا يرى المجلد المحفوظة فيه.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'مالك هذا الألبوم هو $name. لا يعرض الألبوم إلا الصور التي يمكن للمالك رؤيتها، لذا احفظها في مجلد يمكن لكليكما الوصول إليه.';
  }

  @override
  String get sharePickFolder => 'اختيار مجلد';

  @override
  String get shareOpenAlbum => 'فتح الألبوم';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'جارٍ استعادة مواقع الصور $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'الصور التي استُعيد موقعها على الخادم: $count';
  }
}
