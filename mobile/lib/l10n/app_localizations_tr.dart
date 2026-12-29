// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get languageName => 'Türkçe';

  @override
  String get ok => 'Tamam';

  @override
  String get cancel => 'İptal';

  @override
  String get back => 'Geri';

  @override
  String get retry => 'Tekrar dene';

  @override
  String get save => 'Kaydet';

  @override
  String get delete => 'Sil';

  @override
  String get create => 'Oluştur';

  @override
  String get copy => 'Kopyala';

  @override
  String get copied => 'Kopyalandı';

  @override
  String get share => 'Paylaş';

  @override
  String get rename => 'Yeniden adlandır';

  @override
  String get edit => 'Düzenle';

  @override
  String get more => 'Daha fazla';

  @override
  String get info => 'Bilgi';

  @override
  String get done => 'Bitti';

  @override
  String get never => 'Hiçbir zaman';

  @override
  String get select => 'Seç';

  @override
  String get selectAll => 'Tümünü seç';

  @override
  String get reset => 'Sıfırla';

  @override
  String get discard => 'At';

  @override
  String get continueLabel => 'Devam';

  @override
  String get verify => 'Doğrula';

  @override
  String get date => 'Tarih';

  @override
  String get folder => 'Klasör';

  @override
  String get location => 'Konum';

  @override
  String get dimensions => 'Ayrıntılar';

  @override
  String get version => 'Sürüm';

  @override
  String get admin => 'yönetici';

  @override
  String selectedCount(int count) {
    return '$count seçildi';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe',
      one: '1 öğe',
      zero: 'Boş',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klasör',
      one: '$count klasör',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün',
      one: '1 gün',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Zaman tüneli';

  @override
  String get navFolders => 'Klasörler';

  @override
  String get navBackup => 'Yedekleme';

  @override
  String get navMore => 'Daha fazla';

  @override
  String get errNetwork =>
      'Sunucuya ulaşılamıyor. Bağlantınızı ve sunucu adresini kontrol edin.';

  @override
  String get errGeneric => 'Bir sorun oluştu.';

  @override
  String get errForbidden => 'Bunu yapma izniniz yok.';

  @override
  String get errNotFound => 'Bulunamadı.';

  @override
  String get errQuota => 'Depolama kotası aşıldı.';

  @override
  String get errUnsupported => 'Bu dosya türü desteklenmiyor.';

  @override
  String errTooMany(int seconds) {
    return 'Çok fazla deneme. $seconds sn sonra tekrar deneyin.';
  }

  @override
  String get errIpBlocked =>
      'Bu adres sunucunun yöneticisi tarafından engellendi.';

  @override
  String get errIpNotAllowed =>
      'Bu hesap bu adresten kullanılamaz. İzin verilen adresler web uygulamasında ayarlanır.';

  @override
  String get errCaptcha =>
      'Oturum açma doğrulaması başarısız oldu. Lütfen tekrar deneyin.';

  @override
  String get errInvalidName =>
      'Geçersiz ad. \"/\" veya başta nokta kullanmayın.';

  @override
  String get errInvalidUrl => 'Geçerli bir sunucu adresi girin.';

  @override
  String get errNoToken => 'Sunucu bir oturum belirteci döndürmedi.';

  @override
  String get errGalleryPermission =>
      'Fotoğraf kitaplığına erişim reddedildi. Sistem ayarlarından izin verin.';

  @override
  String get galleryLimitedTitle => 'Uygulama tüm fotoğrafları görmüyor';

  @override
  String get galleryLimitedText =>
      'Android ona yalnızca seçtiğiniz fotoğrafları verir ya da hiçbirini vermez. Albüm seçmek ve her şeyi yedeklemek için tüm fotoğraflara izin verin: İzinler > Fotoğraflar ve videolar > Tümüne izin ver.';

  @override
  String get connectToServer => 'Sunucunuza bağlanın';

  @override
  String get connectHint => 'PhotoRack sunucunuzun adresini girin.';

  @override
  String get serverUrl => 'Sunucu adresi';

  @override
  String get httpWarning =>
      'Bu bağlantı şifreli değil (http). Şifreniz ve fotoğraflarınız ele geçirilebilir. Yalnızca güvenilir bir yerel ağda kullanın.';

  @override
  String get signIn => 'Oturum aç';

  @override
  String get username => 'Kullanıcı adı';

  @override
  String get password => 'Şifre';

  @override
  String get showPassword => 'Şifreyi göster';

  @override
  String get hidePassword => 'Şifreyi gizle';

  @override
  String get server2faNote =>
      'Bu sunucu iki faktörlü kimlik doğrulama gerektiriyor.';

  @override
  String get twoFaTitle => 'İki faktörlü kimlik doğrulama';

  @override
  String get twoFaLoginHint =>
      'Kimlik doğrulama uygulamanızdaki 6 haneli kodu veya bir kurtarma kodunu girin.';

  @override
  String get twoFaCodeOrRecovery => 'Kod veya kurtarma kodu';

  @override
  String get twoFaCode => '6 haneli kod';

  @override
  String get twoFaRequiredTitle => 'İki faktörlü kimlik doğrulamayı ayarlayın';

  @override
  String get twoFaRequiredBody =>
      'Sunucu iki faktörlü kimlik doğrulama gerektiriyor. PhotoRack\'i kullanmaya devam etmek için şimdi ayarlayın.';

  @override
  String get twoFaSetupIntro =>
      'Kimlik doğrulama uygulamanız için bir gizli anahtar oluşturmak üzere şifrenizi onaylayın.';

  @override
  String get twoFaScanInstructions =>
      'QR kodunu bir kimlik doğrulama uygulamasıyla tarayın veya gizli anahtarı elle girin. Ardından 6 haneli kodu yazın.';

  @override
  String get twoFaSecretLabel => 'Gizli anahtar';

  @override
  String get verifyAndEnable => 'Doğrula ve etkinleştir';

  @override
  String get currentPassword => 'Mevcut şifre';

  @override
  String get recoveryCodesTitle => 'Kurtarma kodları';

  @override
  String get recoveryCodesHint =>
      'Bu kodları güvenli bir yerde saklayın. Kimlik doğrulama uygulamanıza erişimi kaybederseniz her biri bir kez kullanılabilir. Tekrar gösterilmeyecekler.';

  @override
  String get recoverySaved => 'Kodları kaydettim';

  @override
  String get logout => 'Oturumu kapat';

  @override
  String get logoutConfirm => 'Bu cihazda oturum kapatılsın mı?';

  @override
  String get scope => 'Kapsam';

  @override
  String get scopeAll => 'Tüm fotoğraflar';

  @override
  String get scopePersonal => 'Kişisel';

  @override
  String get scopeShared => 'Paylaşılan';

  @override
  String get search => 'Ara';

  @override
  String get timelineEmpty => 'Henüz fotoğraf yok';

  @override
  String get timelineEmptyHint =>
      'Burada görmek için fotoğraf yükleyin veya yedeklemeyi açın.';

  @override
  String get fastScroller => 'Hızlı kaydırma';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years yıl önce',
      one: '1 yıl önce',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Tüm klasörler';

  @override
  String get newFolder => 'Yeni klasör';

  @override
  String get folderName => 'Klasör adı';

  @override
  String get noSubfolders => 'Burada alt klasör yok';

  @override
  String get folderEmpty => 'Bu klasör boş';

  @override
  String get folderEmptyHint => 'Aşağıdaki düğmeyle fotoğraf yükleyin.';

  @override
  String get sort => 'Sırala';

  @override
  String get sortDate => 'Tarih';

  @override
  String get sortName => 'Ad';

  @override
  String get sortSize => 'Boyut';

  @override
  String get ascending => 'artan';

  @override
  String get descending => 'azalan';

  @override
  String get upload => 'Yükle';

  @override
  String get uploadHere => 'Buraya yükle';

  @override
  String get moveTo => 'Şuraya taşı...';

  @override
  String get copyTo => 'Şuraya kopyala...';

  @override
  String get moveHere => 'Buraya taşı';

  @override
  String get copyHere => 'Buraya kopyala';

  @override
  String get shareWithUser => 'Bir kullanıcıyla paylaş';

  @override
  String get searchUsers => 'Kullanıcı ara';

  @override
  String get alreadySharedWith => 'Paylaşılanlar';

  @override
  String get stopSharing => 'Paylaşımı durdur';

  @override
  String get permRead => 'Salt okunur';

  @override
  String get permWrite => 'Düzenleyebilir';

  @override
  String sharedWith(String name) {
    return 'Paylaşıldı: $name';
  }

  @override
  String get createLink => 'Herkese açık bağlantı oluştur';

  @override
  String get manageLinks => 'Herkese açık bağlantılar';

  @override
  String get linkCreated => 'Bağlantı oluşturuldu';

  @override
  String get allowDownload => 'İndirmeye izin ver';

  @override
  String get linkExpires => 'Son geçerlilik';

  @override
  String get linkPasswordOptional => 'Şifre (isteğe bağlı)';

  @override
  String get passwordProtected => 'Şifre korumalı';

  @override
  String get noLinks => 'Bu klasör için herkese açık bağlantı yok.';

  @override
  String get downloadZip => 'ZIP olarak indir';

  @override
  String get preparingZip => 'ZIP arşivi hazırlanıyor...';

  @override
  String get downloading => 'İndiriliyor...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe silinsin mi?',
      one: '1 öğe silinsin mi?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return '\"$name\" silinsin mi?';
  }

  @override
  String get deleteGoesToTrash =>
      'Öğeler çöp kutusuna taşınır ve geri yüklenebilir.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe çöp kutusuna taşındı',
      one: '1 öğe çöp kutusuna taşındı',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe taşındı',
      one: '1 öğe taşındı',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe kopyalandı',
      one: '1 öğe kopyalandı',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return '$count başarısız';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe galerinize kaydedildi',
      one: '1 öğe galerinize kaydedildi',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Cihaza kaydet';

  @override
  String get favorite => 'Favori';

  @override
  String get showInFolder => 'Klasörde göster';

  @override
  String get editDate => 'Tarihi düzenle';

  @override
  String get videoFailed => 'Video oynatma için hazırlanamadı.';

  @override
  String get videoWatch1080 => '1080p olarak izle';

  @override
  String videoProcessing(int percent) {
    return 'Video hazırlanıyor... %$percent';
  }

  @override
  String get saveChanges => 'Değişiklikleri kaydet';

  @override
  String get saveOverwrite => 'Orijinalin yerine koy';

  @override
  String get saveOverwriteHint => 'Orijinal çöp kutusuna gider.';

  @override
  String get saveCopy => 'Kopya olarak kaydet';

  @override
  String get saveCopyHint => 'Orijinalin yanında yeni bir dosya oluşturur.';

  @override
  String get saving => 'Kaydediliyor...';

  @override
  String get discardChanges => 'Değişiklikler atılsın mı?';

  @override
  String get rotateLeft => 'Sola döndür';

  @override
  String get rotateRight => 'Sağa döndür';

  @override
  String get flipHorizontal => 'Yatay çevir';

  @override
  String get flipVertical => 'Dikey çevir';

  @override
  String get toolRotate => 'Döndür';

  @override
  String get toolCrop => 'Kırp';

  @override
  String get toolAdjust => 'Ayarla';

  @override
  String get cropFree => 'Serbest';

  @override
  String get brightness => 'Parlaklık';

  @override
  String get contrast => 'Kontrast';

  @override
  String get saturation => 'Doygunluk';

  @override
  String get mute => 'Sesi kapat';

  @override
  String trimLength(String duration) {
    return 'Uzunluk: $duration';
  }

  @override
  String get pickMedia => 'Fotoğraf ve video seçin';

  @override
  String get allPhotos => 'Tüm fotoğraflar';

  @override
  String get noDeviceMedia => 'Bu cihazda fotoğraf veya video yok';

  @override
  String uploadCount(int count) {
    return 'Yükle ($count)';
  }

  @override
  String get uploading => 'Yükleniyor';

  @override
  String get uploadFinished => 'Yükleme tamamlandı';

  @override
  String uploadingFile(int index, int total) {
    return 'Dosya $index / $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hata',
      one: '1 hata',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Bu cihazı yedekle';

  @override
  String get backupNoAlbums => 'Yedeklenecek albümleri seçin';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count albüm seçildi',
      one: '1 albüm seçildi',
      zero: 'Albüm seçilmedi',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Yedeklenecek albümler';

  @override
  String get chooseAlbumsHint =>
      'Seçili albümlerdeki fotoğraflar ve videolar sunucunuza yüklenir.';

  @override
  String get backupTotal => 'Cihazda';

  @override
  String get backupDone => 'Yedeklendi';

  @override
  String get backupRemaining => 'Kalan';

  @override
  String get backupNow => 'Şimdi yedekle';

  @override
  String get backupIdle => 'Hazır';

  @override
  String get backupCancelled => 'Yedekleme iptal edildi';

  @override
  String get backupFinished => 'Her şey yedeklendi';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hata',
      one: '1 hata',
    );
    return 'Tamamlandı, $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Yedekleme durdu: $reason';
  }

  @override
  String get backupAlreadyRunning => 'Zaten bir yedekleme çalışıyor.';

  @override
  String get backupPhaseScanning => 'Cihaz taranıyor...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Dosyalar hazırlanıyor $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Sunucuyla karşılaştırılıyor...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Yükleniyor $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dosya başarısız oldu',
      one: '1 dosya başarısız oldu',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Yedekleme ayarları';

  @override
  String get backupWifiOnly => 'Yalnızca Wi-Fi';

  @override
  String get backupChargingOnly => 'Yalnızca şarj olurken';

  @override
  String get backupIncludeVideos => 'Videoları dahil et';

  @override
  String get backupBackground => 'Arka planda yedekleme';

  @override
  String get backupBackgroundHint =>
      'Uygulama kapalıyken bile düzenli aralıklarla çalışır. Tam zamanlamayı sistem belirler.';

  @override
  String get backupBatteryTitle => 'Android yedeklemeyi durdurabilir';

  @override
  String get backupBatteryText =>
      'Yedeklemenin ekran kapalıyken ve arka planda sürmesi için PhotoRack\'in pili kısıtlama olmadan kullanmasına izin verin.';

  @override
  String get backupBatterySamsung =>
      'Samsung: Ayarlar → Pil → Arka plan kullanım sınırları bölümünü de açın ve PhotoRack\'in Uyuyan uygulamalar veya Derin uyuyan uygulamalar arasında olmadığını kontrol edin.';

  @override
  String get backupBatteryAllow => 'İzin ver';

  @override
  String get backupBatterySettings => 'Uygulama ayarları';

  @override
  String get deviceName => 'Cihaz adı';

  @override
  String get backupTarget => 'Sunucu klasörü';

  @override
  String get backupFolderName => 'Yedekleme klasörü adı';

  @override
  String get constraintsNotMet => 'Yedekleme koşulları karşılanmıyor';

  @override
  String get notOnWifi => 'Wi-Fi\'ye bağlı değilsiniz.';

  @override
  String get notCharging => 'Cihaz şarj olmuyor.';

  @override
  String get runAnyway => 'Yine de çalıştır';

  @override
  String get backupNotifTitle => 'PhotoRack yedekleme';

  @override
  String get backupNotifChannel => 'Yedekleme ilerlemesi';

  @override
  String backupNotifUploading(int done, int total) {
    return 'Yüklendi: $done / $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dosya yedeklendi',
      one: '1 dosya yedeklendi',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count yedeklendi, $errors başarısız';
  }

  @override
  String get backupNotifFailed =>
      'Yedekleme durdu. Daha sonra yeniden denenecek.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Yedekleme durdu: $reason. Daha sonra yeniden denenecek.';
  }

  @override
  String get favorites => 'Favoriler';

  @override
  String get favoritesEmpty => 'Henüz favori yok';

  @override
  String get favoritesEmptyHint =>
      'Buraya eklemek için bir fotoğraf veya klasördeki kalbe dokunun.';

  @override
  String get searchFieldHint => 'Dosya adı, klasör veya kamera';

  @override
  String get searchHint => 'Ada göre arayın veya bir filtre seçin';

  @override
  String get searchNoResults => 'Hiçbir şey bulunamadı';

  @override
  String get typeImages => 'Fotoğraflar';

  @override
  String get typeVideos => 'Videolar';

  @override
  String get typeAll => 'Tümü';

  @override
  String get mediaTypeFilter => 'Tür';

  @override
  String get includeSubfolders => 'Alt klasörleri dahil et';

  @override
  String get dateRange => 'Tarih aralığı';

  @override
  String get memories => 'Anılar';

  @override
  String get memoriesEmpty => 'Bugün için anı yok';

  @override
  String get memoriesEmptyHint =>
      'Önceki yıllarda bu gün çekilen fotoğraflar burada görünür.';

  @override
  String get sharedWithMe => 'Benimle paylaşılanlar';

  @override
  String get sharedByMe => 'Paylaştıklarım';

  @override
  String get sharedEmpty => 'Henüz paylaşılan bir şey yok';

  @override
  String get sharedEmptyHint =>
      'Başkalarının sizinle paylaştığı klasörler burada görünür.';

  @override
  String get trash => 'Çöp Kutusu';

  @override
  String get trashEmpty => 'Çöp kutusu boş';

  @override
  String get trashEmptyHint =>
      'Silinen öğeler kalıcı olarak silinene kadar burada kalır.';

  @override
  String get restore => 'Geri yükle';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe geri yüklendi',
      one: '1 öğe geri yüklendi',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Kalıcı olarak sil';

  @override
  String get emptyTrash => 'Çöp kutusunu boşalt';

  @override
  String get emptyTrashConfirm =>
      'Çöp kutusundaki her şey kalıcı olarak silinsin mi?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe kalıcı olarak silinsin mi?',
      one: '1 öğe kalıcı olarak silinsin mi?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'Bu işlem geri alınamaz.';

  @override
  String get settings => 'Ayarlar';

  @override
  String get settingsServer => 'Sunucu';

  @override
  String get settingsAccount => 'Hesap';

  @override
  String get settingsLibrary => 'Kitaplık';

  @override
  String get settingsAppearance => 'Görünüm';

  @override
  String get settingsStorage => 'Depolama';

  @override
  String get changePassword => 'Şifreyi değiştir';

  @override
  String get newPassword => 'Yeni şifre';

  @override
  String get repeatPassword => 'Yeni şifreyi tekrarlayın';

  @override
  String get passwordMin => 'En az 10 karakter';

  @override
  String get passwordsDiffer => 'Şifreler eşleşmiyor';

  @override
  String get passwordChanged =>
      'Şifre değiştirildi. Diğer oturumlar kapatıldı.';

  @override
  String get twoFaOn => 'Etkin';

  @override
  String get twoFaOff => 'Devre dışı';

  @override
  String get twoFaEnable => 'İki faktörlü kimlik doğrulamayı etkinleştir';

  @override
  String get twoFaDisable => 'İki faktörlü kimlik doğrulamayı devre dışı bırak';

  @override
  String get twoFaDisabled =>
      'İki faktörlü kimlik doğrulama devre dışı bırakıldı';

  @override
  String get regenerateRecovery => 'Yeni kurtarma kodları oluştur';

  @override
  String get sessions => 'Etkin oturumlar';

  @override
  String get thisDevice => 'Bu cihaz';

  @override
  String get lastSeen => 'Son etkinlik';

  @override
  String get revoke => 'Bu oturumu kapat';

  @override
  String get visibilityFilter => 'Görünür dosya türleri';

  @override
  String get visibilityHint =>
      'Gizli dosyalar sunucuda kalır ve asla silinmez. Yalnızca listelenmezler.';

  @override
  String visibilityCustom(int count) {
    return '$count uzantı görünür';
  }

  @override
  String get presetAll => 'Tümü';

  @override
  String get presetOnlyJpeg => 'Yalnızca JPEG';

  @override
  String get presetNoRaw => 'RAW hariç';

  @override
  String get catImages => 'Görüntüler';

  @override
  String get catRaw => 'RAW fotoğraflar';

  @override
  String get catVideos => 'Videolar';

  @override
  String extCount(int visible, int total) {
    return '$visible / $total';
  }

  @override
  String get rawPairs => 'RAW dosyası olan fotoğraflar';

  @override
  String get rawPairsHint =>
      'Aynı klasörde bir RAW dosyası ile JPEG, HEIC, PNG veya başka bir görüntü aynı adı taşıdığında göster:';

  @override
  String get rawPairsJpeg => 'Görüntü (JPEG, HEIC, ...), RAW indirme olarak';

  @override
  String get rawPairsRaw => 'RAW dosyası';

  @override
  String get rawPairsBoth => 'Her iki dosya';

  @override
  String get defaultView => 'Başlangıç ekranı';

  @override
  String get language => 'Dil';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get clearCache => 'Görüntü önbelleğini temizle';

  @override
  String get cacheCleared => 'Önbellek temizlendi';

  @override
  String get resetBackupState => 'Yedekleme durumunu sıfırla';

  @override
  String get resetBackupStateHint =>
      'Hangi dosyaların yedeklendiğini unut. Sunucuda zaten olan dosyalar yeniden algılanır, hiçbir şey iki kez yüklenmez.';

  @override
  String get errBadRequest => 'Geçersiz istek.';

  @override
  String get errUnauthorized =>
      'Oturumunuzun süresi doldu veya kimlik bilgileri yanlış.';

  @override
  String get errMfaRequired => 'İki faktörlü doğrulama kodu gerekli.';

  @override
  String get errMfaEnrollment =>
      'Önce iki faktörlü kimlik doğrulamayı ayarlayın.';

  @override
  String get errConflict =>
      'Çakışma: aynı ada veya duruma sahip bir öğe zaten var.';

  @override
  String get errTooLarge => 'Dosya çok büyük.';

  @override
  String get errInternal => 'Sunucu hatası. Daha sonra tekrar deneyin.';

  @override
  String get errFacesDisabled => 'Sunucuda yüz tanıma etkin değil.';

  @override
  String get rightsTitle => 'İzinler';

  @override
  String get rightRead => 'Görüntüleme ve indirme';

  @override
  String get rightCreate => 'Dosya ekleme';

  @override
  String get rightEdit => 'Düzenleme';

  @override
  String get rightMove => 'Taşıma ve yeniden adlandırma';

  @override
  String get rightDelete => 'Silme';

  @override
  String get rightShare => 'Bağlantıyla paylaşma';

  @override
  String get presetViewer => 'Görüntüleyen';

  @override
  String get presetContributor => 'Katkıda bulunan';

  @override
  String get presetEditor => 'Düzenleyen';

  @override
  String get presetManager => 'Yönetici';

  @override
  String get presetCustom => 'Özel';

  @override
  String get traverseOnlyTitle => 'Bu klasöre erişim yok';

  @override
  String get traverseOnlyHint =>
      'Yalnızca erişiminiz olan alt klasörlere devam edebilirsiniz.';

  @override
  String get noRightsHere => 'Burada bunu yapmanıza izin verilmiyor.';

  @override
  String get shareFolderTitle => 'Klasörü paylaş';

  @override
  String get shareWithUserTab => 'Kullanıcı';

  @override
  String get shareWithGroupTab => 'Grup';

  @override
  String get searchGroups => 'Grup ara';

  @override
  String get noGroups => 'Grup bulunamadı';

  @override
  String viaGroup(String name) {
    return 'grup üzerinden: $name';
  }

  @override
  String get shareRightsUpdated => 'İzinler güncellendi';

  @override
  String groupLabel(String name) {
    return 'Grup: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'Paylaşan: $owner';
  }

  @override
  String get albums => 'Albümler';

  @override
  String get albumsMine => 'Benim';

  @override
  String get albumsShared => 'Benimle paylaşılanlar';

  @override
  String get albumsEmpty => 'Henüz albüm yok';

  @override
  String get albumsEmptyHint =>
      'Bir albüm oluşturun ve herhangi bir klasörden fotoğraf ekleyin.';

  @override
  String get newAlbum => 'Yeni albüm';

  @override
  String get albumName => 'Albüm adı';

  @override
  String get albumCreated => 'Albüm oluşturuldu';

  @override
  String get albumEmpty => 'Bu albüm boş';

  @override
  String get albumEmptyHint =>
      'Zaman çizelgesinden veya klasörlerden fotoğraf ekleyin.';

  @override
  String get addToAlbum => 'Albüme ekle';

  @override
  String get chooseAlbum => 'Bir albüm seçin';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe albüme eklendi',
      one: '1 öğe albüme eklendi',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Albümden kaldır';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe albümden kaldırıldı',
      one: '1 öğe albümden kaldırıldı',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Albümden kaldırılsın mı? Dosyalara dokunulmaz.';

  @override
  String get renameAlbum => 'Albümü yeniden adlandır';

  @override
  String get deleteAlbum => 'Albümü sil';

  @override
  String deleteAlbumConfirm(String name) {
    return '\"$name\" albümü silinsin mi? Dosyalara dokunulmaz.';
  }

  @override
  String get shareAlbum => 'Albümü paylaş';

  @override
  String get albumPublicLink => 'Herkese açık albüm bağlantısı';

  @override
  String albumOwnerLabel(String name) {
    return 'Sahibi: $name';
  }

  @override
  String get albumPermView => 'Yalnızca görüntüleme';

  @override
  String get albumPermWrite => 'Ekleyip kaldırabilir';

  @override
  String get inAlbums => 'Albümlerde';

  @override
  String get albumDownload => 'Albümü ZIP olarak indir';

  @override
  String get setAsCover => 'Kapak yap';

  @override
  String get coverSet => 'Kapak güncellendi';

  @override
  String get people => 'Kişiler';

  @override
  String get peopleEmpty => 'Henüz tanınan kişi yok';

  @override
  String get peopleEmptyHint =>
      'Fotoğraflar işlendikten sonra yüzler otomatik olarak gruplanır.';

  @override
  String get personUnnamed => 'Adsız';

  @override
  String get personSimilarTitle => 'Belki aynı kişi';

  @override
  String get personSimilarMerge => 'Birleştir';

  @override
  String get personSimilarNot => 'Değil';

  @override
  String get peopleShowUnnamed => 'Adsızları göster';

  @override
  String get peopleNoNamed => 'Henüz adı verilmiş kişi yok';

  @override
  String get peopleNoNamedHint =>
      'Kişileri burada görmek için onlara ad verin. Diğerleri de bulundu: Adsızları göster ile görüntüleyin.';

  @override
  String get personSortNewest => 'Önce en yeni';

  @override
  String get personSortOldest => 'Önce en eski';

  @override
  String get personSortAlbum => 'Albüme göre';

  @override
  String get personSortFolder => 'Klasöre göre';

  @override
  String get personNoAlbum => 'Albümde değil';

  @override
  String get personNoFolder => 'Yalnızca paylaşılan albümlerden';

  @override
  String get personGroupOrder => 'Grupların sırası';

  @override
  String get personGroupName => 'Ada göre';

  @override
  String get personGroupCount => 'En çok fotoğraf önce';

  @override
  String get renamePerson => 'Ad belirle';

  @override
  String get personName => 'Ad';

  @override
  String get mergePerson => 'Şununla birleştir...';

  @override
  String get mergeChoose => 'Birleştirilecek kişiyi seçin';

  @override
  String get peopleActionsHint =>
      'Fotoğraflarını görmek için bir kişiye dokunun. Ad vermek, birleştirmek veya gizlemek için basılı tutun.';

  @override
  String get mergeDone => 'Kişiler birleştirildi';

  @override
  String mergeConfirm(String source, String target) {
    return '\"$source\", \"$target\" ile birleştirilsin mi?';
  }

  @override
  String get hidePerson => 'Bu kişiyi gizle';

  @override
  String get unhidePerson => 'Bu kişiyi göster';

  @override
  String get showHiddenPeople => 'Gizlileri göster';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count yüz',
      one: '1 yüz',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Bu fotoğraftaki yüzler';

  @override
  String get assignFace => 'Kişiyi değiştir';

  @override
  String get assignFaceNew => 'Yeni kişi...';

  @override
  String get unassignFace => 'Kişiden kaldır';

  @override
  String get faceUpdated => 'Yüz güncellendi';

  @override
  String get noFaces => 'Yüz algılanmadı';

  @override
  String get choosePerson => 'Bir kişi seçin';

  @override
  String get places => 'Yerler';

  @override
  String get map => 'Harita';

  @override
  String get mapEmpty => 'GPS koordinatı olan fotoğraf yok';

  @override
  String get placesEmpty => 'Henüz yer yok';

  @override
  String get placesEmptyHint =>
      'Yerler, fotoğraflarınızın GPS koordinatlarından elde edilir.';

  @override
  String get geonamesAttribution => 'Yer adları: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© OpenStreetMap katkıda bulunanları';

  @override
  String get openPlaces => 'Yere göre göz at';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotoğraf',
      one: '1 fotoğraf',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count şehir',
      one: '1 şehir',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Yer';

  @override
  String get previous => 'Önceki';

  @override
  String get next => 'Sonraki';

  @override
  String get zoomIn => 'Yakınlaştır';

  @override
  String get zoomOut => 'Uzaklaştır';

  @override
  String get zoomFit => 'Ekrana sığdır';

  @override
  String get slideshowPlay => 'Slayt gösterisini başlat';

  @override
  String get slideshowPause => 'Slayt gösterisini duraklat';

  @override
  String get slideshowInterval => 'Slayt gösterisi aralığı';

  @override
  String secondsN(int n) {
    return '$n sn';
  }

  @override
  String get filmstrip => 'Film şeridi';

  @override
  String get rotated => 'Fotoğraf döndürüldü';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Kapat';

  @override
  String get copiedTo => 'Kopyalandı';

  @override
  String get downloadOriginal => 'Orijinali indir';

  @override
  String get renamedOk => 'Yeniden adlandırıldı';

  @override
  String get dateChanged => 'Tarih değiştirildi';

  @override
  String get viewerHelp =>
      'Oklar: gezinme. Boşluk: slayt gösterisi veya duraklatma. Esc: kapatma.';

  @override
  String get zoomYears => 'Yıllar';

  @override
  String get zoomMonths => 'Aylar';

  @override
  String get zoomDays => 'Günler';

  @override
  String get timelineZoom => 'Zaman çizelgesi yakınlaştırması';

  @override
  String get updateAvailable => 'Yeni bir sürüm mevcut';

  @override
  String updateBody(String version, String current) {
    return '$version sürümü yüklenmeye hazır (yüklü: $current).';
  }

  @override
  String get updateDownload => 'İndir ve yükle';

  @override
  String get updateLater => 'Daha sonra';

  @override
  String get checkUpdates => 'Güncellemeleri denetle';

  @override
  String get upToDate => 'En son sürümü kullanıyorsunuz';

  @override
  String get updateDownloading => 'Güncelleme indiriliyor...';

  @override
  String get updateVerifyFailed =>
      'Sağlama toplamı eşleşmiyor. Güncelleme reddedildi.';

  @override
  String updateInstallFailed(String reason) {
    return 'Yükleyici başlatılamadı: $reason';
  }

  @override
  String get updateIosLink => 'iOS bağlantısını aç';

  @override
  String get updateUnavailable => 'Sunucuda yayınlanmış bir uygulama yok.';

  @override
  String get appVersionLabel => 'Uygulama sürümü';

  @override
  String get updatePermission =>
      'Bu kaynaktan yüklemeye izin verin ve tekrar deneyin.';

  @override
  String moreCount(int count) {
    return '$count tane daha';
  }

  @override
  String get selectionNoRights => 'Bazı öğeler bu işleme izin vermiyor.';

  @override
  String get reorderKeyboardHint => 'Gezinmek için ok tuşlarını kullanın.';

  @override
  String get scopeLibrary => 'Tüm kitaplık';

  @override
  String get allUsers => 'Tüm kullanıcılar';

  @override
  String get allUsersHint => 'Herkesin kişisel alanları';

  @override
  String get privateSpaceBanner =>
      'Başka bir kullanıcının kişisel alanını görüntülüyorsunuz. Bu erişim denetim günlüğüne kaydedilir.';

  @override
  String get settingsPrivacy => 'Gizlilik';

  @override
  String get fullAccessInactiveTitle => 'Tam erişim etkin değil';

  @override
  String get fullAccessInactiveHint =>
      'Hesabınızın tam erişimi var, ancak yalnızca iki faktörlü kimlik doğrulama (2FA) etkinken çalışır. Etkinleştirmek için 2FA\'yı açın.';

  @override
  String get fullAccessYouHave => 'Tam erişiminiz var';

  @override
  String get fullAccessYouHaveHint =>
      'Tüm kullanıcıların kişisel alanlarını görebilir ve değiştirebilirsiniz. Bu alanlara girişler denetim günlüğüne kaydedilir.';

  @override
  String get privacyWhoCanSee => 'Her kişisel alanı kimler görebilir';

  @override
  String get privacyWhoCanSeeHint =>
      'Bu hesaplar, tüm kullanıcıların kişisel alanları dahil kitaplığa tam erişime sahiptir.';

  @override
  String get privacyNobody => 'Böyle bir hesap yok';

  @override
  String get privacyActive => 'etkin';

  @override
  String get privacyDormant => 'etkin değil (2FA yok)';

  @override
  String get backupVaultBlocked =>
      'Yedekleme duraklatıldı: yedekleme klasörü kilitli bir klasörün (kasa) içinde. Başka bir yedekleme klasörü seçin.';

  @override
  String get biometricDisabled => 'Parmak izi/yüz ile kilit açma kapatıldı';

  @override
  String get biometricEnableBody =>
      'Bu klasörün kilidini şifre yazmak yerine bu cihazda parmak izinizle veya yüzünüzle açın. Anahtar bu cihazın güvenli donanımında saklanır ve yalnızca biyometrik kimlik doğrulamadan sonra kullanılır.';

  @override
  String get biometricEnableFailed =>
      'Biyometrik kilit açma etkinleştirilemedi';

  @override
  String get biometricEnableTitle =>
      'Bu cihazda parmak izi/yüz ile kilit açma etkinleştirilsin mi?';

  @override
  String get biometricEnabled =>
      'Parmak izi/yüz ile kilit açma etkinleştirildi';

  @override
  String get biometricEnabledOnDevice => 'Bu cihazda etkin';

  @override
  String get biometricFailed =>
      'Biyometrik kilit açma başarısız oldu. Şifreyi kullanın.';

  @override
  String get biometricInvalidated =>
      'Biyometrik verileriniz değişti, bu yüzden saklanan anahtar geçersiz kılındı. Şifreyle kilidi açın; ardından biyometrik kilit açmayı yeniden etkinleştirebilirsiniz.';

  @override
  String get biometricLockedOut =>
      'Çok fazla başarısız deneme. Şifreyi kullanın.';

  @override
  String get biometricOffHint => 'Bu cihazda parmak izi veya yüzle kilidi açın';

  @override
  String biometricPromptTitle(String name) {
    return 'Kilidi aç: $name';
  }

  @override
  String get biometricRevoked =>
      'Bu cihaz sunucuda klasörden kaldırıldı. Şifreyle kilidi açın.';

  @override
  String get biometricUnlock => 'Parmak izi / yüz ile kilit açma';

  @override
  String get compactLayout => 'Sıkı yerleşim';

  @override
  String get compactLayoutHint =>
      'Daha küçük boşluklar, daha sıkı listeler ve uygulama çubukları';

  @override
  String confirmDeleteSelection(String summary) {
    return 'Çöp kutusuna taşınsın mı: $summary?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün önce',
      one: '1 gün önce',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saat önce',
      one: '1 saat önce',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dakika önce',
      one: '1 dakika önce',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Az önce';

  @override
  String get deletePermanently => 'Kalıcı olarak sil';

  @override
  String get dontAskAgain => 'Bir daha sorma';

  @override
  String get enable => 'Etkinleştir';

  @override
  String get notNow => 'Şimdi değil';

  @override
  String get encryptNow => 'Şimdi şifrele';

  @override
  String get errUseVaultApi =>
      'Bu klasör kilitli bir klasör; klasör listesinden açın.';

  @override
  String get errVaultBadSecret => 'Şifre veya kurtarma anahtarı yanlış.';

  @override
  String get errVaultBusy =>
      'Klasör şifreleniyor veya şifresi çözülüyor. İşlem bittiğinde tekrar deneyin.';

  @override
  String get errVaultLocked => 'Klasör kilitli. Önce kilidini açın.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders ve $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klasör',
      one: '1 klasör',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe',
      one: '1 öğe',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'İçe aktar ($count)';
  }

  @override
  String get lastUsed => 'Son kullanım';

  @override
  String get leavesVaultTitle => 'Bu işlem kilitli klasörün dışına çıkarır';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Şifresi çözülen $count fotoğraf',
      one: 'Şifresi çözülen fotoğraf',
    );
    return '$_temp0 kilitli klasörün dışına yazılacak ve artık onun tarafından korunmayacak.';
  }

  @override
  String get lockBgImmediately => 'Hemen';

  @override
  String get lockBgOneMinute => '1 dakika sonra';

  @override
  String get lockBgServer => 'Sunucu zaman aşımını izle';

  @override
  String get lockOnBackground => 'Uygulama arka plana geçtiğinde kilitle';

  @override
  String get lockThisFolder => 'Bu klasörü kilitle';

  @override
  String lockFolderTitle(String name) {
    return 'Kilitle: \"$name\"';
  }

  @override
  String get lockFolderIntro =>
      'Klasör bir kasaya dönüşür: içeriği sunucuda şifrelenir ve yalnızca siz açabilirsiniz.';

  @override
  String get lockConseq1 =>
      'İçindeki fotoğraflar zaman çizelgesinden, aramadan, haritadan, yerlerden, kişilerden, anılardan ve favorilerden kaybolur.';

  @override
  String get lockConseq2 =>
      'Paylaşılamaz, bağlantısı oluşturulamaz veya albümlere eklenemez. Önce mevcut paylaşımlar ve bağlantılar kaldırılmalıdır.';

  @override
  String get lockConseq3 => 'Yöneticiler ve tam erişimli kullanıcılar açamaz.';

  @override
  String get lockConseq4 =>
      'Hem şifreyi hem de kurtarma anahtarını kaybederseniz içerik kurtarılamaz.';

  @override
  String get lockConseq5 =>
      'Mevcut içerik arka planda şifrelenir; bu bitene kadar klasör salt okunurdur.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dakika',
      one: '1 dakika',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Şifreler eşleşmiyor';

  @override
  String get recoveryKey => 'Kurtarma anahtarı';

  @override
  String get recoveryKeyExplain =>
      'Şifreyi unutursanız bu kurtarma anahtarı klasörün kilidini açar. Yalnızca bir kez gösterilir. Bu telefonun dışında, güvenli bir yerde saklayın.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'PhotoRack kurtarma anahtarı: \"$name\"';
  }

  @override
  String get recoveryKeySavedConfirm => 'Kurtarma anahtarını kaydettim';

  @override
  String get recoveryKeyTitle => 'Kurtarma anahtarı';

  @override
  String get required => 'Zorunlu';

  @override
  String get revokeAccess => 'İptal et';

  @override
  String get revokeOthersAction => 'Diğer tüm oturumları kapat';

  @override
  String get revokeOthersBody =>
      'Hesabınızda oturum açmış diğer tüm cihazların ve tarayıcıların yeniden oturum açması gerekecek.';

  @override
  String get revokeOthersTitle => 'Diğer tüm oturumlar kapatılsın mı?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count oturum kapatıldı',
      one: '1 oturum kapatıldı',
      zero: 'Başka etkin oturum yoktu',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Arka planda çalıştır';

  @override
  String get saveFile => 'Dosyayı kaydet';

  @override
  String get sessionApiClient => 'API istemcisi';

  @override
  String get sessionApp => 'PhotoRack uygulaması';

  @override
  String sessionAppOn(String device) {
    return 'PhotoRack uygulaması - $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser - $os';
  }

  @override
  String get sessionWeb => 'Web tarayıcısı';

  @override
  String get strengthEmpty => 'Bir şifre girin';

  @override
  String get strengthWeak => 'Zayıf';

  @override
  String get strengthFair => 'Orta';

  @override
  String get strengthGood => 'İyi';

  @override
  String get strengthStrong => 'Güçlü';

  @override
  String get unlock => 'Kilidi aç';

  @override
  String unlockTitle(String name) {
    return 'Kilidi aç: \"$name\"';
  }

  @override
  String get unlockWithBiometrics => 'Parmak izi / yüz kullan';

  @override
  String get usePassword => 'Şifreyi kullan';

  @override
  String get useRecoveryKey => 'Kurtarma anahtarını kullan';

  @override
  String get vaultAutoLock => 'Otomatik kilit';

  @override
  String get vaultAutoLockHint => 'Bu süre boyunca işlem yapılmazsa kilitlenir';

  @override
  String vaultAutoLockIn(String time) {
    return 'Otomatik kilitlenmeye kalan: $time';
  }

  @override
  String get vaultChangePassword => 'Şifreyi değiştir';

  @override
  String get vaultCreating => 'Klasör kilitleniyor...';

  @override
  String get vaultCurrentPassword => 'Mevcut şifre';

  @override
  String get vaultDecryptAction => 'Şifreyi çöz';

  @override
  String get vaultDecryptBody =>
      'Tüm içeriğin şifresi çözülür ve klasör yeniden normal bir klasör olur. Paylaşıldığı kişiler tarafından yeniden görülebilir ve dizine eklenir.';

  @override
  String get vaultDecryptHint => 'Yeniden normal bir klasöre dönüştür';

  @override
  String get vaultDecryptTitle =>
      'Şifreyi çöz ve klasörün kilidini kalıcı olarak aç';

  @override
  String get vaultDecrypted => 'Klasör yeniden normal bir klasör';

  @override
  String get vaultDecrypting => 'Şifre çözülüyor...';

  @override
  String get vaultDeleteConfirmBody =>
      'Kilitli bir klasörden silinen öğeler çöp kutusuna TAŞINMAZ. Bu işlem geri alınamaz.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'Kalıcı olarak silinsin mi: $summary?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '\"$name\" ve TÜM içeriği yok edilecek. Çöp kutusu ve geri dönüş yolu yoktur.';
  }

  @override
  String get vaultDeleteFinalTitle =>
      'Kilitli klasör kalıcı olarak silinsin mi?';

  @override
  String get vaultDeleteHint => 'Klasörü ve içindeki her şeyi yok eder';

  @override
  String get vaultDeleteNameMismatch => 'Ad eşleşmiyor';

  @override
  String get vaultDeleteTitle => 'Kalıcı olarak sil';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Onaylamak için \"$name\" yazın';
  }

  @override
  String vaultDeleted(String summary) {
    return 'Kalıcı olarak silindi: $summary';
  }

  @override
  String get vaultDeletedForever => 'Kilitli klasör silindi';

  @override
  String get vaultDevices => 'Biyometrik kilit açma kullanan cihazlar';

  @override
  String get vaultEmpty => 'Bu kilitli klasör boş';

  @override
  String get vaultEmptyHint =>
      'Fotoğraf yükleyin veya kitaplığınızdan içe aktarın.';

  @override
  String get vaultEncrypting => 'Şifreleniyor...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary şifresi çözülerek şuraya aktarılacak: $dest. Artık korunmayacaklar.';
  }

  @override
  String get vaultExportCopy => 'Dışarı kopyala';

  @override
  String get vaultExportHere => 'Buraya aktar';

  @override
  String get vaultExportMove => 'Dışarı taşı';

  @override
  String get vaultExportOut => 'Kitaplığa aktar...';

  @override
  String get vaultExportTo => 'Klasöre aktar';

  @override
  String get vaultExportToDevice => 'Cihaz galerisine kaydet';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe dışarı aktarıldı',
      one: '1 öğe dışarı aktarıldı',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Dışarı aktarılıyor...';

  @override
  String get vaultImportCopy => 'Kopyala (orijinali tut)';

  @override
  String get vaultImportCopyHint => 'Şifrelenmemiş orijinal kitaplıkta kalır';

  @override
  String get vaultImportFromLibrary => 'Kitaplıktan içe aktar';

  @override
  String get vaultImportMove => 'Taşı (önerilen)';

  @override
  String get vaultImportMoveHint => 'Orijinal kitaplıktan kaldırılır';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğeyi içe aktar',
      one: '1 öğeyi içe aktar',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe içe aktarıldı',
      one: '1 öğe içe aktarıldı',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'İçe aktarılıyor...';

  @override
  String get vaultJobFailed => 'İşlem başarısız oldu';

  @override
  String get vaultLockFolderAction => 'Klasörü kilitle';

  @override
  String get vaultLockNow => 'Şimdi kilitle';

  @override
  String get vaultLocked => 'Kilitli';

  @override
  String get vaultUnlocked => 'Kilidi açık';

  @override
  String get vaultNewPassword => 'Yeni şifre';

  @override
  String get vaultNoDevices => 'Kayıtlı cihaz yok';

  @override
  String get vaultOwnerOnly => 'Bu kilitli klasörü yalnızca sahibi açabilir';

  @override
  String get vaultPassword => 'Şifre';

  @override
  String get vaultPasswordChanged => 'Şifre değiştirildi';

  @override
  String get vaultPasswordConfirm => 'Şifreyi onaylayın';

  @override
  String vaultPasswordHint(int min) {
    return 'En az $min karakterden oluşan güçlü bir şifre seçin. Klasörü açmak için bu şifreye ihtiyacınız olacak.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu klasörde şifrelenmemiş $count dosya bulundu',
      one: 'Bu klasörde şifrelenmemiş 1 dosya bulundu',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'Bu işlem bitene kadar klasör salt okunurdur.';

  @override
  String get vaultRevokeDeviceBody =>
      'Bu cihaz artık klasörün kilidini biyometriyle açamayacak.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'Erişim iptal edilsin mi: \"$name\"?';
  }

  @override
  String get vaultRootName => 'Kilitli klasör';

  @override
  String get vaultRotateKey => 'Kurtarma anahtarını yenile';

  @override
  String get vaultRotateKeyAction => 'Yeni anahtar oluştur';

  @override
  String get vaultRotateKeyHint => 'Eski kurtarma anahtarı çalışmayı durdurur';

  @override
  String get vaultSetPassword => 'Şifre belirleyin';

  @override
  String get vaultSettings => 'Kilitli klasör ayarları';

  @override
  String get errInsufficientStorage =>
      'Sunucuda depolama alanı kalmadı. Sunucuda yer açıp tekrar deneyin.';

  @override
  String get errVaultCorrupt =>
      'Bu klasör hasarlı ve okunamıyor. Yöneticiye başvurun.';

  @override
  String get vaultPasswordNeededTitle =>
      'Devam etmek için klasör şifresini girin';

  @override
  String get mapTruncated => 'Yalnızca en yeni 50.000 yer gösteriliyor';

  @override
  String get addToFavorites => 'Favorilere ekle';

  @override
  String get removeFromFavorites => 'Favorilerden kaldır';

  @override
  String get favoritesFolders => 'Klasörler';

  @override
  String get favoritesCardHint =>
      'İşaretlediğiniz fotoğraflar, videolar ve klasörler';

  @override
  String get linkedFolders => 'Bağlı klasörler';

  @override
  String get folderMissing => 'Eksik';

  @override
  String get folderMissingHint => 'Bu klasör artık mevcut değil.';

  @override
  String get removeLink => 'Bağlantıyı kaldır';

  @override
  String get removeLinkConfirm =>
      'Klasör yerinde kalır; yalnızca bu albüme olan bağlantısı kaldırılır. Tek tek eklenen fotoğraflar albümde kalır.';

  @override
  String get linkRemoved => 'Bağlantı kaldırıldı';

  @override
  String get albumFolderModeTitle => 'Klasörler nasıl eklensin';

  @override
  String get albumFolderLink =>
      'Klasörü bağla (yeni fotoğraflar otomatik olarak görünür)';

  @override
  String get albumFolderSnapshot => 'Yalnızca mevcut fotoğraflar';

  @override
  String get albumIncludeSubfolders => 'Alt klasörleri dahil et';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klasör albüme bağlandı',
      one: '1 klasör albüme bağlandı',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Favorilere eklendi';

  @override
  String get favoritesRemovedFolders => 'Favorilerden kaldırıldı';

  @override
  String get favoritesFoldersEmptyHint =>
      'Buraya eklemek için bir fotoğraf veya klasördeki kalbe dokunun.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'Bu sunucu PhotoRack $version sürümünü çalıştırıyor; bu, uygulamanın gerektirdiği $min sürümünden eski. Bazı özellikler çalışmayabilir. Yöneticiden sunucuyu güncellemesini isteyin.';
  }

  @override
  String get serverApiNewerWarning =>
      'Bu sunucu, bu uygulamanın anlayabileceğinden daha yeni bir API kullanıyor. Lütfen uygulamayı güncelleyin.';

  @override
  String get storageUnavailableWarning =>
      'Sunucu şu anda fotoğraf kitaplığına erişemiyor. Bir yönetici sorunu düzeltene kadar göz atma başarısız olabilir ve hiçbir şey değiştirilemez.';

  @override
  String get serverBuildLabel => 'Sunucu derlemesi';

  @override
  String get folderCoverMenu => 'Klasör kapağı yap';

  @override
  String get folderCoverTitle => 'Klasör kapağı yap';

  @override
  String get folderCoverHint =>
      'Bu fotoğrafın temsil edeceği klasörü seçin. Dalındaki her klasör, alanın en üstüne kadar bunu kullanabilir.';

  @override
  String get folderCoverCurrent => 'geçerli';

  @override
  String get folderCoverNone =>
      'Bu daldaki hiçbir klasörün kapağını değiştiremezsiniz.';

  @override
  String folderCoverSet(String name) {
    return 'Bu fotoğraf artık şu klasörün kapağı: \"$name\"';
  }

  @override
  String get folderCoverReset => 'Otomatik kapağı kullan';

  @override
  String folderCoverResetDone(String name) {
    return '\"$name\" yeniden otomatik kapağını kullanıyor';
  }

  @override
  String get findAlbum => 'Albüm bul';

  @override
  String get backupCameraHint =>
      'Kamerayla çekilen fotoğraflar ve videolar (önerilen)';

  @override
  String get backupAllPhotosHint =>
      'Telefondaki her şey: ekran görüntüleri, Viber, WhatsApp ve diğer uygulamalardan gelen görüntüler ve indirilenler dahil';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Yüklenen: $uploaded · Zaten sunucuda: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return '$count dosya yüklensin mi?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return 'Bu telefondaki $send fotoğraf ve video sunucuda yok ve yüklenecek. $placed tanesi daha zaten sunucuda; bunlar yüklenmeden yalnızca yedek klasörüne konacak.\n\nBu fotoğrafları sunucuya başka bir yolla zaten kopyaladıysanız iptal edin ve kopyanın kitaplıkta olup olmadığını kontrol edin.';
  }

  @override
  String get backupLargeGo => 'Yükle';

  @override
  String get backupTargetPick => 'Yedek klasörü';

  @override
  String get backupTargetHere => 'Buraya yedekle';

  @override
  String get backupTargetPersonalOnly => 'Kişisel alanınızdan bir klasör seçin';

  @override
  String get backupLayout => 'Alt klasörler';

  @override
  String get backupLayoutYearMonth => 'Yıl ve ay (2024/05)';

  @override
  String get backupLayoutYear => 'Yıl (2024)';

  @override
  String get backupLayoutNone => 'Yok, hepsi tek klasörde';

  @override
  String get backupLayoutHint =>
      'Yeni yüklemeler için geçerlidir; zaten yedeklenmiş dosyalar yerinde kalır.';

  @override
  String get viewerShowTools => 'Araçları göster';

  @override
  String get viewerOpenRaw => 'RAW dosyasını aç';

  @override
  String get viewerBackFromRaw => 'Fotoğrafa dön';

  @override
  String get viewerHideTools => 'Araçları gizle';

  @override
  String get accountsTitle => 'Sunucular ve hesaplar';

  @override
  String get accountAdd => 'Sunucu veya hesap ekle';

  @override
  String get accountSignedOut => 'Oturum kapalı: oturum açmak için dokunun';

  @override
  String get accountBackupHere => 'Telefon yedeği buraya gider';

  @override
  String get accountRemove => 'Bu telefondan kaldır';

  @override
  String accountRemoveConfirm(String name, String url) {
    return '$name ($url) bu telefondan kaldırılsın mı? Oturumunuz kapatılır ve bu telefonun oraya yedeklediklerinin kaydı unutulur. Sunucuda hiçbir şey silinmez.';
  }

  @override
  String get accountSignInThere => 'Orada oturum aç';

  @override
  String get changeAddress => 'Adresi değiştir';

  @override
  String get changeAddressHint =>
      'Bu sunucunun yeni adresi, örneğin alan adı değişikliğinden sonra. Oturum, yedekleme ve ayarlar korunur.';

  @override
  String get addressChanged => 'Adres değiştirildi';

  @override
  String get addressUnreachable =>
      'Bu adreste yanıt veren bir PhotoRack sunucusu yok.';

  @override
  String get addressOtherServer =>
      'Bu adres başka bir PhotoRack sunucusuna gidiyor. Onu ayrı bir hesap olarak ekleyebilirsiniz.';

  @override
  String get addressCannotVerify =>
      'Bunun aynı sunucu olduğu doğrulanamıyor (PhotoRack 1.6.0 veya üstü gerekir ve eski adres hâlâ yanıt vermelidir). Bunun yerine yeni adreste oturum açabilirsiniz.';

  @override
  String get backupServer => 'Yedekleme hedefi';

  @override
  String get backupServerPick => 'Telefon yedeğini hangi sunucu alsın?';

  @override
  String backupTargetOtherAccount(String name) {
    return '$name hesabında ayarlanır: değiştirmek için o hesaba geçin';
  }

  @override
  String get personUsePhoto => 'Kişinin fotoğrafı yap';

  @override
  String get personPhotoSet => 'Fotoğraf ayarlandı';

  @override
  String get peopleMergeChoose =>
      'Tutulacak kişiyi seçin. Diğerleri bu kişiyle birleştirilir.';

  @override
  String get peopleMergeInto => 'Başka bir kişiyle birleştir';

  @override
  String get peopleMergeSelected => 'Seçilenleri birleştir';

  @override
  String get peopleSelect => 'Seç';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by bu kişiye $name diyor';
  }

  @override
  String get personNameUse => 'Bu adı kullan';

  @override
  String get inboxTitle => 'Bildirimler';

  @override
  String get inboxEmpty => 'Bildirim yok.';

  @override
  String get inboxMarkAll => 'Tümünü okundu işaretle';

  @override
  String get inboxClear => 'Temizle';

  @override
  String inboxShare(String by, String name) {
    return '$by sizinle $name klasörünü paylaştı';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by sizinle $name albümünü paylaştı';
  }

  @override
  String get inboxNewPeople => 'Fotoğraflarınızda yeni kişiler bulundu';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by, $name klasörüne fotoğraf ekledi';
  }

  @override
  String inboxLinkOpened(String name) {
    return '$name bağlantınız açıldı';
  }

  @override
  String get twoStepChoose => 'Kodları nasıl almak istersiniz?';

  @override
  String get twoStepApp => 'Kimlik doğrulama uygulaması';

  @override
  String get twoStepAppHint =>
      'Aegis veya Google Authenticator gibi bir uygulamadan kod. En güvenlisi; tam erişim için gerekir.';

  @override
  String get twoStepEmail => 'E-posta';

  @override
  String get twoStepEmailHint =>
      'Her girişte size e-postayla bir kod gönderilir.';

  @override
  String get twoStepEmailIntro =>
      'Her girişte bu adrese 6 haneli bir kod gönderilecek.';

  @override
  String get twoStepAddress => 'E-posta adresi';

  @override
  String get twoStepSendCode => 'Kod gönder';

  @override
  String twoStepSent(String addr) {
    return '$addr adresine bir kod gönderdik.';
  }

  @override
  String get twoStepSendAgain => 'Yeniden gönder';

  @override
  String twoStepLoginHint(String addr) {
    return '$addr adresine 6 haneli bir kod gönderdik. Buraya girin veya bir kurtarma kodu girin.';
  }

  @override
  String get twoStepMailWait =>
      'Az önce bir kod gönderildi: e-postanızı (ve istenmeyen klasörünü) kontrol edin.';

  @override
  String get twoStepMailFailed =>
      'Kod e-postayla gönderilemedi. Birazdan yeniden deneyin veya bir kurtarma kodu kullanın.';

  @override
  String twoStepOnEmail(String addr) {
    return 'İki adımlı doğrulama açık: kodlar $addr adresine gönderilir.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'Tam erişim kimlik doğrulama uygulaması gerektirir: e-posta kodları yetmez. İki adımlı doğrulamayı kapatıp uygulamayla yeniden açın.';

  @override
  String get vaultLockOnLeave => 'Her çıkışta (her seferinde sorar)';

  @override
  String get vaultLocksOnLeave => 'Çıkınca kilitlenir';

  @override
  String get vaultPinTitle => 'PIN veya desen';

  @override
  String get vaultPinOffHint =>
      'Bu kilitli klasörü bu cihazda kendi PIN’i veya deseniyle aç';

  @override
  String get vaultPinOnPin => 'Açık: bu cihazda PIN';

  @override
  String get vaultPinOnPattern => 'Açık: bu cihazda desen';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'Desen';

  @override
  String get vaultPinEnter => 'PIN girin (en az 4 rakam)';

  @override
  String get vaultPinRepeat => 'PIN’i tekrar girin';

  @override
  String get vaultPatternDraw => 'Desen çizin (en az 4 nokta)';

  @override
  String get vaultPatternRepeat => 'Deseni tekrar çizin';

  @override
  String get vaultPinMismatch => 'Eşleşmiyor. Tekrar deneyin.';

  @override
  String get vaultPatternTooShort => 'En az 4 noktayı birleştirin.';

  @override
  String get vaultPinSetupHint =>
      'Yalnızca bu cihazdaki bu kilitli klasör için. 5 yanlış denemeden sonra kaldırılır ve şifre gerekir.';

  @override
  String get vaultPinEnabled => 'PIN ile kilit açma açık';

  @override
  String get vaultPinDisabled => 'PIN ile kilit açma kapalı';

  @override
  String vaultPinWrong(int n) {
    return 'Yanlış. Kalan deneme: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Çok fazla yanlış deneme: şifreyle kilidi açın ve PIN’i yeniden ayarlayın.';

  @override
  String get vaultUsePin => 'PIN kullan';

  @override
  String get vaultUsePattern => 'Desen kullan';

  @override
  String get vaultPinUnlockHint => 'PIN’i girin';

  @override
  String get vaultPatternUnlockHint => 'Deseni çizin';

  @override
  String get castToTv => 'TV\'ye yansıt';

  @override
  String get castChooseTv => 'Bir TV seçin';

  @override
  String get castSearching => 'TV aranıyor…';

  @override
  String get castNoneFound =>
      'Henüz TV bulunamadı. TV\'nin açık olduğunu, telefonla aynı Wi-Fi ağında olduğunu ve VPN\'in kapalı olduğunu kontrol edin.';

  @override
  String get castUnavailable =>
      'Yayınlama başlatılamadı. Google Play Hizmetleri\'nin yüklü ve güncel olduğunu kontrol edin.';

  @override
  String castShowingOn(String name) {
    return '$name üzerinde gösteriliyor';
  }

  @override
  String get castStop => 'Yansıtmayı durdur';

  @override
  String get castPreparing => 'Video TV için hazırlanıyor…';

  @override
  String get castUnsupported => 'Bu dosya TV’de gösterilemiyor';

  @override
  String get castFailed => 'TV\'ye gönderilemedi';

  @override
  String get castConnectFailed => 'TV\'ye bağlanılamadı';

  @override
  String get castPlay => 'Oynat';

  @override
  String get castPause => 'Duraklat';

  @override
  String get castBack10 => '10 saniye geri';

  @override
  String get castForward10 => '10 saniye ileri';

  @override
  String inboxBackupFailed(String name) {
    return '$name yedeği başarısız oldu';
  }

  @override
  String get themeColors => 'Renkler';

  @override
  String get themeHint =>
      'Renkler hesabınıza bağlıdır: her tarayıcıda ve uygulamada aynıdır. Geri kalanlar her şey okunabilsin diye bunlara göre ayarlanır. Fotoğraf görünümü koyu kalır.';

  @override
  String get loginPicMenu => 'Giriş sayfasında kullan';

  @override
  String get loginPicConfirm =>
      'Giriş sayfasını açan herkes, hesabı olmasa da bu fotoğrafı görecek.';

  @override
  String get loginPicSet => 'Resim giriş sayfasında';

  @override
  String get themeOwnAccent => 'Kendi ana rengin';

  @override
  String get themeOwnBgLight => 'Açık modda arka plan';

  @override
  String get themeOwnBgDark => 'Koyu modda arka plan';

  @override
  String get themeNameGreen => 'Yeşil';

  @override
  String get themeNameOcean => 'Okyanus';

  @override
  String get themeNameViolet => 'Mor';

  @override
  String get themeNameRose => 'Gül';

  @override
  String get themeNameTerracotta => 'Terakota';

  @override
  String get themeNameGold => 'Altın';

  @override
  String get themeNameGraphite => 'Grafit';

  @override
  String get colorHue => 'Renk tonu';

  @override
  String get colorSaturation => 'Doygunluk';

  @override
  String get colorLightness => 'Açıklık';

  @override
  String get shareSaveIn => 'Yeni fotoğraflar şuraya kaydedilir';

  @override
  String get shareSaveHere => 'Buraya kaydet';

  @override
  String get shareSaveHint => 'Sunucuda zaten bulunanlar yeniden yüklenmez.';

  @override
  String get shareNoAlbum => 'Yalnızca kaydet, albüm olmadan';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe sunucuda',
      one: '1 öğe sunucuda',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe zaten albümdeydi',
      one: '1 öğe zaten albümdeydi',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe eklenmedi',
      one: '1 öğe eklenmedi',
    );
    return '$_temp0: zaten albümde veya albümün sahibi kaydedildikleri klasörü göremiyor.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Bu albümün sahibi: $name. Albüm yalnızca sahibinin görebildiği fotoğrafları gösterir; bu yüzden ikinizin de erişebildiği bir klasöre kaydedin.';
  }

  @override
  String get sharePickFolder => 'Klasör seç';

  @override
  String get shareOpenAlbum => 'Albümü aç';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Fotoğrafların konumu geri yükleniyor $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Sunucuda konumu geri yüklenen fotoğraflar: $count';
  }
}
