// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get languageName => '中文';

  @override
  String get ok => '确定';

  @override
  String get cancel => '取消';

  @override
  String get back => '返回';

  @override
  String get retry => '重试';

  @override
  String get save => '保存';

  @override
  String get delete => '删除';

  @override
  String get create => '创建';

  @override
  String get copy => '复制';

  @override
  String get copied => '已复制';

  @override
  String get share => '共享';

  @override
  String get rename => '重命名';

  @override
  String get edit => '编辑';

  @override
  String get more => '更多';

  @override
  String get info => '信息';

  @override
  String get done => '完成';

  @override
  String get never => '从不';

  @override
  String get select => '选择';

  @override
  String get selectAll => '全选';

  @override
  String get reset => '重置';

  @override
  String get discard => '放弃';

  @override
  String get continueLabel => '继续';

  @override
  String get verify => '验证';

  @override
  String get date => '日期';

  @override
  String get folder => '文件夹';

  @override
  String get location => '位置';

  @override
  String get dimensions => '详细信息';

  @override
  String get version => '版本';

  @override
  String get admin => '管理员';

  @override
  String selectedCount(int count) {
    return '已选择 $count 项';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项',
      one: '1 项',
      zero: '空',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件夹',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
      one: '1 天',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => '时间线';

  @override
  String get navFolders => '文件夹';

  @override
  String get navBackup => '备份';

  @override
  String get navMore => '更多';

  @override
  String get errNetwork => '无法连接服务器。请检查网络连接和服务器地址。';

  @override
  String get errGeneric => '出了点问题。';

  @override
  String get errForbidden => '您无权执行此操作。';

  @override
  String get errNotFound => '未找到。';

  @override
  String get errQuota => '已超出存储配额。';

  @override
  String get errUnsupported => '不支持此文件类型。';

  @override
  String errTooMany(int seconds) {
    return '尝试次数过多，请在 $seconds 秒后重试。';
  }

  @override
  String get errIpBlocked => '此地址已被服务器管理员阻止。';

  @override
  String get errIpNotAllowed => '此账户不能从当前地址使用。允许的地址可在网页版中设置。';

  @override
  String get errCaptcha => '登录验证失败，请重试。';

  @override
  String get errInvalidName => '名称无效。请勿使用“/”，也不要以点开头。';

  @override
  String get errInvalidUrl => '请输入有效的服务器地址。';

  @override
  String get errNoToken => '服务器未返回会话令牌。';

  @override
  String get errGalleryPermission => '访问照片图库的权限被拒绝。请在系统设置中允许访问。';

  @override
  String get galleryLimitedTitle => '应用无法看到所有照片';

  @override
  String get galleryLimitedText =>
      'Android 只向它提供您选择的照片，或不提供任何照片。要选择相册并备份全部内容，请允许访问所有照片：权限 > 照片和视频 > 全部允许。';

  @override
  String get connectToServer => '连接到您的服务器';

  @override
  String get connectHint => '输入您的 PhotoRack 服务器地址。';

  @override
  String get serverUrl => '服务器地址';

  @override
  String get httpWarning => '此连接未加密（http），您的密码和照片可能被截获。请仅在可信的本地网络中使用。';

  @override
  String get signIn => '登录';

  @override
  String get username => '用户名';

  @override
  String get password => '密码';

  @override
  String get showPassword => '显示密码';

  @override
  String get hidePassword => '隐藏密码';

  @override
  String get server2faNote => '此服务器要求使用双重验证。';

  @override
  String get twoFaTitle => '双重验证';

  @override
  String get twoFaLoginHint => '输入身份验证器应用中的 6 位验证码或恢复码。';

  @override
  String get twoFaCodeOrRecovery => '验证码或恢复码';

  @override
  String get twoFaCode => '6 位验证码';

  @override
  String get twoFaRequiredTitle => '设置双重验证';

  @override
  String get twoFaRequiredBody => '服务器要求使用双重验证。请立即设置，以继续使用 PhotoRack。';

  @override
  String get twoFaSetupIntro => '确认密码，以便为身份验证器应用生成密钥。';

  @override
  String get twoFaScanInstructions => '用身份验证器应用扫描二维码，或手动输入密钥，然后输入 6 位验证码。';

  @override
  String get twoFaSecretLabel => '密钥';

  @override
  String get verifyAndEnable => '验证并启用';

  @override
  String get currentPassword => '当前密码';

  @override
  String get recoveryCodesTitle => '恢复码';

  @override
  String get recoveryCodesHint =>
      '请妥善保存这些恢复码。如果无法使用身份验证器应用，每个恢复码可使用一次。恢复码不会再次显示。';

  @override
  String get recoverySaved => '我已保存恢复码';

  @override
  String get logout => '退出登录';

  @override
  String get logoutConfirm => '在此设备上退出登录？';

  @override
  String get scope => '范围';

  @override
  String get scopeAll => '所有照片';

  @override
  String get scopePersonal => '个人';

  @override
  String get scopeShared => '共享';

  @override
  String get search => '搜索';

  @override
  String get timelineEmpty => '还没有照片';

  @override
  String get timelineEmptyHint => '上传照片或开启备份，即可在此查看。';

  @override
  String get fastScroller => '快速滚动';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years 年前',
      one: '1 年前',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => '所有文件夹';

  @override
  String get newFolder => '新建文件夹';

  @override
  String get folderName => '文件夹名称';

  @override
  String get noSubfolders => '这里没有子文件夹';

  @override
  String get folderEmpty => '此文件夹为空';

  @override
  String get folderEmptyHint => '使用下方按钮上传照片。';

  @override
  String get sort => '排序';

  @override
  String get sortDate => '日期';

  @override
  String get sortName => '名称';

  @override
  String get sortSize => '大小';

  @override
  String get ascending => '升序';

  @override
  String get descending => '降序';

  @override
  String get upload => '上传';

  @override
  String get uploadHere => '上传到此处';

  @override
  String get moveTo => '移动到…';

  @override
  String get copyTo => '复制到…';

  @override
  String get moveHere => '移动到此处';

  @override
  String get copyHere => '复制到此处';

  @override
  String get shareWithUser => '与用户共享';

  @override
  String get searchUsers => '搜索用户';

  @override
  String get alreadySharedWith => '共享对象';

  @override
  String get stopSharing => '停止共享';

  @override
  String get permRead => '只读';

  @override
  String get permWrite => '可编辑';

  @override
  String sharedWith(String name) {
    return '已与 $name 共享';
  }

  @override
  String get createLink => '创建公开链接';

  @override
  String get manageLinks => '公开链接';

  @override
  String get linkCreated => '链接已创建';

  @override
  String get allowDownload => '允许下载';

  @override
  String get linkExpires => '到期时间';

  @override
  String get linkPasswordOptional => '密码（可选）';

  @override
  String get passwordProtected => '受密码保护';

  @override
  String get noLinks => '此文件夹没有公开链接。';

  @override
  String get downloadZip => '下载为 ZIP';

  @override
  String get preparingZip => '正在准备 ZIP 压缩包…';

  @override
  String get downloading => '正在下载…';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 个项目？',
      one: '删除 1 个项目？',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return '删除“$name”？';
  }

  @override
  String get deleteGoesToTrash => '项目将被移到回收站，可以恢复。';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个项目移到回收站',
      one: '已将 1 个项目移到回收站',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已移动 $count 个项目',
      one: '已移动 1 个项目',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已复制 $count 个项目',
      one: '已复制 1 个项目',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return '$count 个失败';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个项目保存到相册',
      one: '已将 1 个项目保存到相册',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => '保存到设备';

  @override
  String get favorite => '收藏';

  @override
  String get showInFolder => '在文件夹中显示';

  @override
  String get editDate => '编辑日期';

  @override
  String get videoFailed => '无法准备视频播放。';

  @override
  String get videoWatch1080 => '以 1080p 观看';

  @override
  String videoProcessing(int percent) {
    return '正在准备视频… $percent%';
  }

  @override
  String get saveChanges => '保存更改';

  @override
  String get saveOverwrite => '替换原图';

  @override
  String get saveOverwriteHint => '原图将移到回收站。';

  @override
  String get saveCopy => '另存为副本';

  @override
  String get saveCopyHint => '在原图旁边创建一个新文件。';

  @override
  String get saving => '正在保存…';

  @override
  String get discardChanges => '放弃更改？';

  @override
  String get rotateLeft => '向左旋转';

  @override
  String get rotateRight => '向右旋转';

  @override
  String get flipHorizontal => '水平翻转';

  @override
  String get flipVertical => '垂直翻转';

  @override
  String get toolRotate => '旋转';

  @override
  String get toolCrop => '裁剪';

  @override
  String get toolAdjust => '调整';

  @override
  String get cropFree => '自由';

  @override
  String get brightness => '亮度';

  @override
  String get contrast => '对比度';

  @override
  String get saturation => '饱和度';

  @override
  String get mute => '静音';

  @override
  String trimLength(String duration) {
    return '时长 $duration';
  }

  @override
  String get pickMedia => '选择照片和视频';

  @override
  String get allPhotos => '所有照片';

  @override
  String get noDeviceMedia => '此设备上没有照片或视频';

  @override
  String uploadCount(int count) {
    return '上传（$count）';
  }

  @override
  String get uploading => '正在上传';

  @override
  String get uploadFinished => '上传完成';

  @override
  String uploadingFile(int index, int total) {
    return '第 $index 个文件，共 $total 个';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个错误',
      one: '1 个错误',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => '备份此设备';

  @override
  String get backupNoAlbums => '选择要备份的相册';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选择 $count 个相册',
      one: '已选择 1 个相册',
      zero: '未选择相册',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => '要备份的相册';

  @override
  String get chooseAlbumsHint => '所选相册中的照片和视频将上传到您的服务器。';

  @override
  String get backupTotal => '设备上';

  @override
  String get backupDone => '已备份';

  @override
  String get backupRemaining => '剩余';

  @override
  String get backupNow => '立即备份';

  @override
  String get backupIdle => '就绪';

  @override
  String get backupCancelled => '备份已取消';

  @override
  String get backupFinished => '已全部备份';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个错误',
      one: '有 1 个错误',
    );
    return '已完成，$_temp0';
  }

  @override
  String backupFailed(String reason) {
    return '备份已停止：$reason';
  }

  @override
  String get backupAlreadyRunning => '已有备份正在运行。';

  @override
  String get backupPhaseScanning => '正在扫描设备…';

  @override
  String backupPhaseHashing(int done, int total) {
    return '正在准备文件 $done / $total';
  }

  @override
  String get backupPhaseChecking => '正在与服务器比对…';

  @override
  String backupPhaseUploading(int done, int total) {
    return '正在上传 $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件失败',
      one: '1 个文件失败',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => '备份设置';

  @override
  String get backupWifiOnly => '仅限 Wi-Fi';

  @override
  String get backupChargingOnly => '仅在充电时';

  @override
  String get backupIncludeVideos => '包括视频';

  @override
  String get backupBackground => '后台备份';

  @override
  String get backupBackgroundHint => '即使应用已关闭也会定期运行，具体时间由系统决定。';

  @override
  String get backupBatteryTitle => 'Android 可能会停止备份';

  @override
  String get backupBatteryText => '允许 PhotoRack 不受限制地使用电池，这样备份在锁屏和后台时也能继续。';

  @override
  String get backupBatterySamsung =>
      '三星：还请打开 设置 → 电池 → 后台使用限制，确认 PhotoRack 不在“休眠应用程序”或“深度休眠应用程序”中。';

  @override
  String get backupBatteryAllow => '允许';

  @override
  String get backupBatterySettings => '应用设置';

  @override
  String get deviceName => '设备名称';

  @override
  String get backupTarget => '服务器文件夹';

  @override
  String get backupFolderName => '备份文件夹名称';

  @override
  String get constraintsNotMet => '未满足备份条件';

  @override
  String get notOnWifi => '未连接到 Wi-Fi。';

  @override
  String get notCharging => '设备未在充电。';

  @override
  String get runAnyway => '仍然运行';

  @override
  String get backupNotifTitle => 'PhotoRack 备份';

  @override
  String get backupNotifChannel => '备份进度';

  @override
  String backupNotifUploading(int done, int total) {
    return '已上传 $done / $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已备份 $count 个文件',
      one: '已备份 1 个文件',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '已备份 $count 个，失败 $errors 个';
  }

  @override
  String get backupNotifFailed => '备份已停止，稍后将重试。';

  @override
  String backupNotifFailedReason(String reason) {
    return '备份已停止：$reason。稍后将重试。';
  }

  @override
  String get favorites => '收藏';

  @override
  String get favoritesEmpty => '还没有收藏';

  @override
  String get favoritesEmptyHint => '点按照片或文件夹上的心形图标，即可添加到这里。';

  @override
  String get searchFieldHint => '文件名、文件夹或相机';

  @override
  String get searchHint => '按名称搜索或选择筛选条件';

  @override
  String get searchNoResults => '未找到任何内容';

  @override
  String get typeImages => '照片';

  @override
  String get typeVideos => '视频';

  @override
  String get typeAll => '全部';

  @override
  String get mediaTypeFilter => '类型';

  @override
  String get includeSubfolders => '包含子文件夹';

  @override
  String get dateRange => '日期范围';

  @override
  String get memories => '回忆';

  @override
  String get memoriesEmpty => '今天没有回忆';

  @override
  String get memoriesEmptyHint => '往年今日拍摄的照片将显示在这里。';

  @override
  String get sharedWithMe => '与我共享';

  @override
  String get sharedByMe => '我共享的';

  @override
  String get sharedEmpty => '还没有共享内容';

  @override
  String get sharedEmptyHint => '其他人与您共享的文件夹将显示在这里。';

  @override
  String get trash => '回收站';

  @override
  String get trashEmpty => '回收站为空';

  @override
  String get trashEmptyHint => '已删除的项目会保留在这里，直到被彻底清除。';

  @override
  String get restore => '恢复';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已恢复 $count 个项目',
      one: '已恢复 1 个项目',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => '永久删除';

  @override
  String get emptyTrash => '清空回收站';

  @override
  String get emptyTrashConfirm => '永久删除回收站中的所有内容？';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '永久删除 $count 个项目？',
      one: '永久删除 1 个项目？',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => '此操作无法撤销。';

  @override
  String get settings => '设置';

  @override
  String get settingsServer => '服务器';

  @override
  String get settingsAccount => '账户';

  @override
  String get settingsLibrary => '图库';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsStorage => '存储';

  @override
  String get changePassword => '更改密码';

  @override
  String get newPassword => '新密码';

  @override
  String get repeatPassword => '再次输入新密码';

  @override
  String get passwordMin => '至少 10 个字符';

  @override
  String get passwordsDiffer => '两次输入的密码不一致';

  @override
  String get passwordChanged => '密码已更改，其他会话已退出登录。';

  @override
  String get twoFaOn => '已启用';

  @override
  String get twoFaOff => '已停用';

  @override
  String get twoFaEnable => '启用双重验证';

  @override
  String get twoFaDisable => '停用双重验证';

  @override
  String get twoFaDisabled => '双重验证已停用';

  @override
  String get regenerateRecovery => '生成新的恢复码';

  @override
  String get sessions => '活动会话';

  @override
  String get thisDevice => '此设备';

  @override
  String get lastSeen => '上次活动';

  @override
  String get revoke => '退出此会话';

  @override
  String get visibilityFilter => '可见的文件类型';

  @override
  String get visibilityHint => '隐藏的文件仍保留在服务器上，永远不会被删除，只是不会列出。';

  @override
  String visibilityCustom(int count) {
    return '$count 种扩展名可见';
  }

  @override
  String get presetAll => '全部';

  @override
  String get presetOnlyJpeg => '仅 JPEG';

  @override
  String get presetNoRaw => '不含 RAW';

  @override
  String get catImages => '图片';

  @override
  String get catRaw => 'RAW 照片';

  @override
  String get catVideos => '视频';

  @override
  String extCount(int visible, int total) {
    return '$visible / $total';
  }

  @override
  String get rawPairs => '带 RAW 文件的照片';

  @override
  String get rawPairsHint => '当同一文件夹中的 RAW 文件与 JPEG、HEIC、PNG 或其他图片同名时，显示：';

  @override
  String get rawPairsJpeg => '图片（JPEG、HEIC 等），RAW 可供下载';

  @override
  String get rawPairsRaw => 'RAW 文件';

  @override
  String get rawPairsBoth => '两个文件';

  @override
  String get defaultView => '起始界面';

  @override
  String get language => '语言';

  @override
  String get theme => '主题';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get clearCache => '清除图片缓存';

  @override
  String get cacheCleared => '缓存已清除';

  @override
  String get resetBackupState => '重置备份状态';

  @override
  String get resetBackupStateHint => '清除已备份文件的记录。服务器上已有的文件会被重新识别，不会重复上传。';

  @override
  String get errBadRequest => '请求无效。';

  @override
  String get errUnauthorized => '会话已过期或登录信息错误。';

  @override
  String get errMfaRequired => '需要双重验证码。';

  @override
  String get errMfaEnrollment => '请先设置双重验证。';

  @override
  String get errConflict => '冲突：已存在同名或状态相同的项目。';

  @override
  String get errTooLarge => '文件过大。';

  @override
  String get errInternal => '服务器错误，请稍后重试。';

  @override
  String get errFacesDisabled => '服务器未启用人脸识别。';

  @override
  String get rightsTitle => '权限';

  @override
  String get rightRead => '查看和下载';

  @override
  String get rightCreate => '添加文件';

  @override
  String get rightEdit => '编辑';

  @override
  String get rightMove => '移动和重命名';

  @override
  String get rightDelete => '删除';

  @override
  String get rightShare => '通过链接共享';

  @override
  String get presetViewer => '查看者';

  @override
  String get presetContributor => '贡献者';

  @override
  String get presetEditor => '编辑者';

  @override
  String get presetManager => '管理者';

  @override
  String get presetCustom => '自定义';

  @override
  String get traverseOnlyTitle => '无权访问此文件夹';

  @override
  String get traverseOnlyHint => '您只能进入有访问权限的子文件夹。';

  @override
  String get noRightsHere => '您无权在此执行此操作。';

  @override
  String get shareFolderTitle => '共享文件夹';

  @override
  String get shareWithUserTab => '用户';

  @override
  String get shareWithGroupTab => '群组';

  @override
  String get searchGroups => '搜索群组';

  @override
  String get noGroups => '未找到群组';

  @override
  String viaGroup(String name) {
    return '通过群组 $name';
  }

  @override
  String get shareRightsUpdated => '权限已更新';

  @override
  String groupLabel(String name) {
    return '群组：$name';
  }

  @override
  String sharedByOwner(String owner) {
    return '来自 $owner';
  }

  @override
  String get albums => '相册';

  @override
  String get albumsMine => '我的';

  @override
  String get albumsShared => '与我共享';

  @override
  String get albumsEmpty => '还没有相册';

  @override
  String get albumsEmptyHint => '创建相册，并从任意文件夹添加照片。';

  @override
  String get newAlbum => '新建相册';

  @override
  String get albumName => '相册名称';

  @override
  String get albumCreated => '相册已创建';

  @override
  String get albumEmpty => '此相册为空';

  @override
  String get albumEmptyHint => '从时间线或文件夹中添加照片。';

  @override
  String get addToAlbum => '添加到相册';

  @override
  String get chooseAlbum => '选择相册';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个项目添加到相册',
      one: '已将 1 个项目添加到相册',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => '从相册中移除';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已从相册中移除 $count 个项目',
      one: '已从相册中移除 1 个项目',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm => '从相册中移除？文件本身不受影响。';

  @override
  String get renameAlbum => '重命名相册';

  @override
  String get deleteAlbum => '删除相册';

  @override
  String deleteAlbumConfirm(String name) {
    return '删除相册“$name”？文件本身不受影响。';
  }

  @override
  String get shareAlbum => '共享相册';

  @override
  String get albumPublicLink => '相册公开链接';

  @override
  String albumOwnerLabel(String name) {
    return '所有者：$name';
  }

  @override
  String get albumPermView => '仅查看';

  @override
  String get albumPermWrite => '可添加和移除';

  @override
  String get inAlbums => '所在相册';

  @override
  String get albumDownload => '将相册下载为 ZIP';

  @override
  String get setAsCover => '设为封面';

  @override
  String get coverSet => '封面已更新';

  @override
  String get people => '人物';

  @override
  String get peopleEmpty => '还没有识别出人物';

  @override
  String get peopleEmptyHint => '照片处理完成后，人脸会自动分组。';

  @override
  String get personUnnamed => '未命名';

  @override
  String get personSimilarTitle => '可能是同一个人';

  @override
  String get personSimilarMerge => '合并';

  @override
  String get personSimilarNot => '不是';

  @override
  String get peopleShowUnnamed => '显示未命名';

  @override
  String get peopleNoNamed => '还没有已命名的人物';

  @override
  String get peopleNoNamedHint => '为人物命名后即可在此看到。其他人物也已找到：点击“显示未命名”即可查看。';

  @override
  String get personSortNewest => '最新的在前';

  @override
  String get personSortOldest => '最早的在前';

  @override
  String get personSortAlbum => '按相册';

  @override
  String get personSortFolder => '按文件夹';

  @override
  String get personNoAlbum => '不在相册中';

  @override
  String get personNoFolder => '仅通过共享相册';

  @override
  String get personGroupOrder => '分组顺序';

  @override
  String get personGroupName => '按名称';

  @override
  String get personGroupCount => '照片最多的在前';

  @override
  String get renamePerson => '设置名称';

  @override
  String get personName => '名称';

  @override
  String get mergePerson => '合并到…';

  @override
  String get mergeChoose => '选择要合并的人物';

  @override
  String get peopleActionsHint => '点按人物查看其照片。长按可命名、合并或隐藏。';

  @override
  String get mergeDone => '人物已合并';

  @override
  String mergeConfirm(String source, String target) {
    return '将“$source”合并到“$target”？';
  }

  @override
  String get hidePerson => '隐藏此人物';

  @override
  String get unhidePerson => '显示此人物';

  @override
  String get showHiddenPeople => '显示已隐藏';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 张人脸',
      one: '1 张人脸',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => '此照片中的人脸';

  @override
  String get assignFace => '更改人物';

  @override
  String get assignFaceNew => '新人物…';

  @override
  String get unassignFace => '从人物中移除';

  @override
  String get faceUpdated => '人脸已更新';

  @override
  String get noFaces => '未检测到人脸';

  @override
  String get choosePerson => '选择人物';

  @override
  String get places => '地点';

  @override
  String get map => '地图';

  @override
  String get mapEmpty => '没有带 GPS 坐标的照片';

  @override
  String get placesEmpty => '还没有地点';

  @override
  String get placesEmptyHint => '地点根据照片的 GPS 坐标得出。';

  @override
  String get geonamesAttribution => '地名：GeoNames（CC BY 4.0）';

  @override
  String get osmAttribution => '© OpenStreetMap 贡献者';

  @override
  String get openPlaces => '按地点浏览';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 张照片',
      one: '1 张照片',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个城市',
      one: '1 个城市',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => '地点';

  @override
  String get previous => '上一项';

  @override
  String get next => '下一项';

  @override
  String get zoomIn => '放大';

  @override
  String get zoomOut => '缩小';

  @override
  String get zoomFit => '适应屏幕';

  @override
  String get slideshowPlay => '开始幻灯片放映';

  @override
  String get slideshowPause => '暂停幻灯片放映';

  @override
  String get slideshowInterval => '幻灯片间隔';

  @override
  String secondsN(int n) {
    return '$n 秒';
  }

  @override
  String get filmstrip => '胶片条';

  @override
  String get rotated => '照片已旋转';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => '关闭';

  @override
  String get copiedTo => '已复制';

  @override
  String get downloadOriginal => '下载原图';

  @override
  String get renamedOk => '已重命名';

  @override
  String get dateChanged => '日期已更改';

  @override
  String get viewerHelp => '方向键：切换。空格：幻灯片放映或暂停。Esc：关闭。';

  @override
  String get zoomYears => '年';

  @override
  String get zoomMonths => '月';

  @override
  String get zoomDays => '日';

  @override
  String get timelineZoom => '时间线缩放';

  @override
  String get updateAvailable => '有新版本可用';

  @override
  String updateBody(String version, String current) {
    return '版本 $version 已可安装（当前版本：$current）。';
  }

  @override
  String get updateDownload => '下载并安装';

  @override
  String get updateLater => '稍后';

  @override
  String get checkUpdates => '检查更新';

  @override
  String get upToDate => '已是最新版本';

  @override
  String get updateDownloading => '正在下载更新…';

  @override
  String get updateVerifyFailed => '校验和不匹配，更新已被拒绝。';

  @override
  String updateInstallFailed(String reason) {
    return '无法启动安装程序：$reason';
  }

  @override
  String get updateIosLink => '打开 iOS 链接';

  @override
  String get updateUnavailable => '服务器上没有已发布的应用。';

  @override
  String get appVersionLabel => '应用版本';

  @override
  String get updatePermission => '请允许从此来源安装应用，然后重试。';

  @override
  String moreCount(int count) {
    return '还有 $count 项';
  }

  @override
  String get selectionNoRights => '部分项目不允许执行此操作。';

  @override
  String get reorderKeyboardHint => '使用方向键进行切换。';

  @override
  String get scopeLibrary => '整个图库';

  @override
  String get allUsers => '所有用户';

  @override
  String get allUsersHint => '所有人的个人空间';

  @override
  String get privateSpaceBanner => '您正在查看其他用户的个人空间。此次访问已记入审计日志。';

  @override
  String get settingsPrivacy => '隐私';

  @override
  String get fullAccessInactiveTitle => '完全访问权限未生效';

  @override
  String get fullAccessInactiveHint =>
      '您的账户拥有完全访问权限，但仅在开启双重验证（2FA）时有效。请开启 2FA 以激活该权限。';

  @override
  String get fullAccessYouHave => '您拥有完全访问权限';

  @override
  String get fullAccessYouHaveHint => '您可以查看和更改所有用户的个人空间。进入这些空间的操作会记入审计日志。';

  @override
  String get privacyWhoCanSee => '谁可以查看所有个人空间';

  @override
  String get privacyWhoCanSeeHint => '这些账户拥有对图库的完全访问权限，包括所有用户的个人空间。';

  @override
  String get privacyNobody => '没有此类账户';

  @override
  String get privacyActive => '已生效';

  @override
  String get privacyDormant => '未生效（未开启 2FA）';

  @override
  String get backupVaultBlocked => '备份已暂停：备份文件夹位于加锁文件夹（保险箱）中。请选择其他备份文件夹。';

  @override
  String get biometricDisabled => '指纹/面容解锁已关闭';

  @override
  String get biometricEnableBody =>
      '在此设备上使用指纹或面容解锁此文件夹，无需输入密码。密钥保存在此设备的安全硬件中，仅在生物识别验证通过后才会释放。';

  @override
  String get biometricEnableFailed => '无法启用生物识别解锁';

  @override
  String get biometricEnableTitle => '在此设备上启用指纹/面容解锁？';

  @override
  String get biometricEnabled => '指纹/面容解锁已启用';

  @override
  String get biometricEnabledOnDevice => '已在此设备上启用';

  @override
  String get biometricFailed => '生物识别解锁失败，请使用密码。';

  @override
  String get biometricInvalidated =>
      '您的生物识别数据已更改，已存储的密钥因此失效。请使用密码解锁，之后可以重新启用生物识别解锁。';

  @override
  String get biometricLockedOut => '失败次数过多，请使用密码。';

  @override
  String get biometricOffHint => '在此设备上使用指纹或面容解锁';

  @override
  String biometricPromptTitle(String name) {
    return '解锁 $name';
  }

  @override
  String get biometricRevoked => '此设备已在服务器上从该文件夹中移除。请使用密码解锁。';

  @override
  String get biometricUnlock => '指纹 / 面容解锁';

  @override
  String get compactLayout => '紧凑布局';

  @override
  String get compactLayoutHint => '更小的间距，更紧凑的列表和应用栏';

  @override
  String confirmDeleteSelection(String summary) {
    return '将$summary移到回收站？';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天前',
      one: '1 天前',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 小时前',
      one: '1 小时前',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分钟前',
      one: '1 分钟前',
    );
    return '$_temp0';
  }

  @override
  String get justNow => '刚刚';

  @override
  String get deletePermanently => '永久删除';

  @override
  String get dontAskAgain => '不再询问';

  @override
  String get enable => '启用';

  @override
  String get notNow => '以后再说';

  @override
  String get encryptNow => '立即加密';

  @override
  String get errUseVaultApi => '此文件夹是加锁文件夹，请从文件夹列表中打开。';

  @override
  String get errVaultBadSecret => '密码或恢复密钥错误。';

  @override
  String get errVaultBusy => '该文件夹正在加密或解密，请在完成后重试。';

  @override
  String get errVaultLocked => '该文件夹已锁定，请先解锁。';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders和$items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件夹',
      one: '1 个文件夹',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个项目',
      one: '1 个项目',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return '导入（$count）';
  }

  @override
  String get lastUsed => '上次使用';

  @override
  String get leavesVaultTitle => '内容将离开加锁文件夹';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 张解密后的照片将',
      one: '解密后的照片将',
    );
    return '$_temp0写入加锁文件夹之外，不再受其保护。';
  }

  @override
  String get lockBgImmediately => '立即';

  @override
  String get lockBgOneMinute => '1 分钟后';

  @override
  String get lockBgServer => '跟随服务器超时设置';

  @override
  String get lockOnBackground => '应用转入后台时锁定';

  @override
  String get lockThisFolder => '锁定此文件夹';

  @override
  String lockFolderTitle(String name) {
    return '锁定“$name”';
  }

  @override
  String get lockFolderIntro => '该文件夹将变为保险箱：其内容在服务器上加密，只有您能打开。';

  @override
  String get lockConseq1 => '其中的照片将从时间线、搜索、地图、地点、人物、回忆和收藏中消失。';

  @override
  String get lockConseq2 => '无法共享、生成链接或添加到相册。必须先移除现有的共享和链接。';

  @override
  String get lockConseq3 => '管理员和拥有完全访问权限的用户无法打开它。';

  @override
  String get lockConseq4 => '如果密码和恢复密钥都丢失，内容将无法恢复。';

  @override
  String get lockConseq5 => '现有内容将在后台加密；完成前该文件夹为只读状态。';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分钟',
      one: '1 分钟',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => '两次输入的密码不一致';

  @override
  String get recoveryKey => '恢复密钥';

  @override
  String get recoveryKeyExplain => '忘记密码时，可用此恢复密钥解锁文件夹。它只显示一次，请保存在此手机以外的安全位置。';

  @override
  String recoveryKeyFileHeader(String name) {
    return '“$name”的 PhotoRack 恢复密钥';
  }

  @override
  String get recoveryKeySavedConfirm => '我已保存恢复密钥';

  @override
  String get recoveryKeyTitle => '恢复密钥';

  @override
  String get required => '必填';

  @override
  String get revokeAccess => '撤销';

  @override
  String get revokeOthersAction => '退出所有其他会话';

  @override
  String get revokeOthersBody => '已登录您账户的所有其他设备和浏览器都需要重新登录。';

  @override
  String get revokeOthersTitle => '退出所有其他会话？';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已退出 $count 个会话',
      one: '已退出 1 个会话',
      zero: '没有其他活动会话',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => '在后台运行';

  @override
  String get saveFile => '保存文件';

  @override
  String get sessionApiClient => 'API 客户端';

  @override
  String get sessionApp => 'PhotoRack 应用';

  @override
  String sessionAppOn(String device) {
    return '$device 上的 PhotoRack 应用';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$os 上的 $browser';
  }

  @override
  String get sessionWeb => '网页浏览器';

  @override
  String get strengthEmpty => '请输入密码';

  @override
  String get strengthWeak => '弱';

  @override
  String get strengthFair => '一般';

  @override
  String get strengthGood => '良好';

  @override
  String get strengthStrong => '强';

  @override
  String get unlock => '解锁';

  @override
  String unlockTitle(String name) {
    return '解锁“$name”';
  }

  @override
  String get unlockWithBiometrics => '使用指纹 / 面容';

  @override
  String get usePassword => '使用密码';

  @override
  String get useRecoveryKey => '使用恢复密钥';

  @override
  String get vaultAutoLock => '自动锁定';

  @override
  String get vaultAutoLockHint => '无操作达到此时长后锁定';

  @override
  String vaultAutoLockIn(String time) {
    return '$time 后自动锁定';
  }

  @override
  String get vaultChangePassword => '更改密码';

  @override
  String get vaultCreating => '正在锁定文件夹…';

  @override
  String get vaultCurrentPassword => '当前密码';

  @override
  String get vaultDecryptAction => '解密';

  @override
  String get vaultDecryptBody => '所有内容将被解密，该文件夹将恢复为普通文件夹，并重新对共享对象可见、重新被索引。';

  @override
  String get vaultDecryptHint => '恢复为普通文件夹';

  @override
  String get vaultDecryptTitle => '解密并永久解锁文件夹';

  @override
  String get vaultDecrypted => '该文件夹已恢复为普通文件夹';

  @override
  String get vaultDecrypting => '正在解密…';

  @override
  String get vaultDeleteConfirmBody => '从加锁文件夹中删除的项目不会移到回收站。此操作无法撤销。';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return '永久删除$summary？';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '“$name”及其全部内容将被销毁。没有回收站，也无法挽回。';
  }

  @override
  String get vaultDeleteFinalTitle => '永久删除此加锁文件夹？';

  @override
  String get vaultDeleteHint => '销毁该文件夹及其中的所有内容';

  @override
  String get vaultDeleteNameMismatch => '名称不匹配';

  @override
  String get vaultDeleteTitle => '永久删除';

  @override
  String vaultDeleteTypeName(String name) {
    return '输入“$name”以确认';
  }

  @override
  String vaultDeleted(String summary) {
    return '已永久删除$summary';
  }

  @override
  String get vaultDeletedForever => '加锁文件夹已删除';

  @override
  String get vaultDevices => '支持生物识别解锁的设备';

  @override
  String get vaultEmpty => '此加锁文件夹为空';

  @override
  String get vaultEmptyHint => '上传照片或从图库导入。';

  @override
  String get vaultEncrypting => '正在加密…';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary将被解密到 $dest，不再受保护。';
  }

  @override
  String get vaultExportCopy => '复制出';

  @override
  String get vaultExportHere => '导出到此处';

  @override
  String get vaultExportMove => '移出';

  @override
  String get vaultExportOut => '导出到图库…';

  @override
  String get vaultExportTo => '导出到文件夹';

  @override
  String get vaultExportToDevice => '保存到设备相册';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导出 $count 个项目',
      one: '已导出 1 个项目',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => '正在导出…';

  @override
  String get vaultImportCopy => '复制（保留原件）';

  @override
  String get vaultImportCopyHint => '未加密的原件将保留在图库中';

  @override
  String get vaultImportFromLibrary => '从图库导入';

  @override
  String get vaultImportMove => '移动（推荐）';

  @override
  String get vaultImportMoveHint => '原件将从图库中移除';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '导入 $count 个项目',
      one: '导入 1 个项目',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 个项目',
      one: '已导入 1 个项目',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => '正在导入…';

  @override
  String get vaultJobFailed => '操作失败';

  @override
  String get vaultLockFolderAction => '锁定文件夹';

  @override
  String get vaultLockNow => '立即锁定';

  @override
  String get vaultLocked => '已锁定';

  @override
  String get vaultUnlocked => '已解锁';

  @override
  String get vaultNewPassword => '新密码';

  @override
  String get vaultNoDevices => '没有已注册的设备';

  @override
  String get vaultOwnerOnly => '只有所有者可以打开此加锁文件夹';

  @override
  String get vaultPassword => '密码';

  @override
  String get vaultPasswordChanged => '密码已更改';

  @override
  String get vaultPasswordConfirm => '确认密码';

  @override
  String vaultPasswordHint(int min) {
    return '请设置一个至少 $min 个字符的强密码。打开该文件夹时需要使用它。';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此文件夹中发现 $count 个未加密文件',
      one: '此文件夹中发现 1 个未加密文件',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob => '完成前该文件夹为只读状态。';

  @override
  String get vaultRevokeDeviceBody => '此设备将无法再通过生物识别解锁该文件夹。';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return '撤销“$name”？';
  }

  @override
  String get vaultRootName => '加锁文件夹';

  @override
  String get vaultRotateKey => '更换恢复密钥';

  @override
  String get vaultRotateKeyAction => '创建新密钥';

  @override
  String get vaultRotateKeyHint => '旧的恢复密钥将失效';

  @override
  String get vaultSetPassword => '设置密码';

  @override
  String get vaultSettings => '加锁文件夹设置';

  @override
  String get errInsufficientStorage => '服务器存储空间不足。请释放服务器空间后重试。';

  @override
  String get errVaultCorrupt => '此文件夹已损坏，无法读取。请联系管理员。';

  @override
  String get vaultPasswordNeededTitle => '输入文件夹密码以继续';

  @override
  String get mapTruncated => '仅显示最新的 50,000 个地点';

  @override
  String get addToFavorites => '添加到收藏';

  @override
  String get removeFromFavorites => '从收藏中移除';

  @override
  String get favoritesFolders => '文件夹';

  @override
  String get favoritesCardHint => '您标记的照片、视频和文件夹';

  @override
  String get linkedFolders => '关联的文件夹';

  @override
  String get folderMissing => '缺失';

  @override
  String get folderMissingHint => '此文件夹已不存在。';

  @override
  String get removeLink => '移除关联';

  @override
  String get removeLinkConfirm => '文件夹保持原位，仅移除它与此相册的关联。单独添加的照片仍保留在相册中。';

  @override
  String get linkRemoved => '关联已移除';

  @override
  String get albumFolderModeTitle => '文件夹添加方式';

  @override
  String get albumFolderLink => '关联文件夹（新照片自动显示）';

  @override
  String get albumFolderSnapshot => '仅当前照片';

  @override
  String get albumIncludeSubfolders => '包含子文件夹';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个文件夹关联到相册',
      one: '已将 1 个文件夹关联到相册',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => '已添加到收藏';

  @override
  String get favoritesRemovedFolders => '已从收藏中移除';

  @override
  String get favoritesFoldersEmptyHint => '点按照片或文件夹上的心形图标，即可添加到这里。';

  @override
  String serverTooOldWarning(String version, String min) {
    return '此服务器运行的是 PhotoRack $version，低于此应用所需的 $min，部分功能可能无法使用。请联系管理员更新服务器。';
  }

  @override
  String get serverApiNewerWarning => '此服务器使用的 API 比此应用支持的版本更新。请更新应用。';

  @override
  String get storageUnavailableWarning =>
      '服务器当前无法访问照片库。在管理员修复之前，浏览可能失败，且无法进行任何更改。';

  @override
  String get serverBuildLabel => '服务器构建版本';

  @override
  String get folderCoverMenu => '设为文件夹封面';

  @override
  String get folderCoverTitle => '设为文件夹封面';

  @override
  String get folderCoverHint => '选择此照片要代表的文件夹。从该分支直到空间顶层的每个文件夹都可以使用它。';

  @override
  String get folderCoverCurrent => '当前';

  @override
  String get folderCoverNone => '您无法更改此分支上任何文件夹的封面。';

  @override
  String folderCoverSet(String name) {
    return '此照片现已成为“$name”的封面';
  }

  @override
  String get folderCoverReset => '使用自动封面';

  @override
  String folderCoverResetDone(String name) {
    return '“$name”已恢复使用自动封面';
  }

  @override
  String get findAlbum => '查找相册';

  @override
  String get backupCameraHint => '用相机拍摄的照片和视频（推荐）';

  @override
  String get backupAllPhotosHint =>
      '手机上的所有内容：包括截图、来自 Viber、WhatsApp 等应用的图片以及下载的文件';

  @override
  String backupRunSummary(int uploaded, int already) {
    return '已上传：$uploaded · 已在服务器上：$already';
  }

  @override
  String backupLargeTitle(int count) {
    return '上传 $count 个文件？';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '此手机上有 $send 张照片和视频不在服务器上，将会上传。另有 $placed 个已在服务器上，只会被放入备份文件夹，无需上传。\n\n如果你已经用其他方式把这些照片复制到服务器，请取消，并确认该副本在媒体库中。';
  }

  @override
  String get backupLargeGo => '上传';

  @override
  String get backupTargetPick => '备份文件夹';

  @override
  String get backupTargetHere => '备份到这里';

  @override
  String get backupTargetPersonalOnly => '请选择你个人空间中的文件夹';

  @override
  String get backupLayout => '子文件夹';

  @override
  String get backupLayoutYearMonth => '年和月（2024/05）';

  @override
  String get backupLayoutYear => '年（2024）';

  @override
  String get backupLayoutNone => '不用，全部放在一个文件夹';

  @override
  String get backupLayoutHint => '适用于新的上传；已备份的文件保持原位。';

  @override
  String get viewerShowTools => '显示工具';

  @override
  String get viewerOpenRaw => '打开 RAW 文件';

  @override
  String get viewerBackFromRaw => '返回照片';

  @override
  String get viewerHideTools => '隐藏工具';

  @override
  String get accountsTitle => '服务器和账户';

  @override
  String get accountAdd => '添加服务器或账户';

  @override
  String get accountSignedOut => '已退出：点按以登录';

  @override
  String get accountBackupHere => '手机备份发送到此处';

  @override
  String get accountRemove => '从此手机移除';

  @override
  String accountRemoveConfirm(String name, String url) {
    return '要从此手机移除 $name（$url）吗？您将退出该账户，并忘记此手机已备份到那里的记录。服务器上不会删除任何内容。';
  }

  @override
  String get accountSignInThere => '在那里登录';

  @override
  String get changeAddress => '更改地址';

  @override
  String get changeAddressHint => '此服务器的新地址，例如更换域名后。登录、备份和设置都会保留。';

  @override
  String get addressChanged => '地址已更改';

  @override
  String get addressUnreachable => '此地址没有 PhotoRack 服务器响应。';

  @override
  String get addressOtherServer => '此地址指向另一个 PhotoRack 服务器。您可以将其添加为另一个账户。';

  @override
  String get addressCannotVerify =>
      '无法确认这是同一台服务器（需要 PhotoRack 1.6.0 或更高版本，且旧地址仍须可以访问）。您可以改为在新地址登录。';

  @override
  String get backupServer => '备份到';

  @override
  String get backupServerPick => '哪台服务器接收手机备份？';

  @override
  String backupTargetOtherAccount(String name) {
    return '在 $name 中设置：切换到该账户即可更改';
  }

  @override
  String get personUsePhoto => '设为此人的照片';

  @override
  String get personPhotoSet => '照片已设置';

  @override
  String get peopleMergeChoose => '选择要保留的人物，其他人物将合并到其中。';

  @override
  String get peopleMergeInto => '合并到其他人物';

  @override
  String get peopleMergeSelected => '合并所选';

  @override
  String get peopleSelect => '选择';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by 称此人为 $name';
  }

  @override
  String get personNameUse => '使用此名字';

  @override
  String get inboxTitle => '通知';

  @override
  String get inboxEmpty => '没有通知。';

  @override
  String get inboxMarkAll => '全部标为已读';

  @override
  String get inboxClear => '清除';

  @override
  String inboxShare(String by, String name) {
    return '$by 与您共享了文件夹 $name';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by 与您共享了相册 $name';
  }

  @override
  String get inboxNewPeople => '在您的照片中发现了新的人物';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by 向 $name 添加了照片';
  }

  @override
  String inboxLinkOpened(String name) {
    return '您的链接 $name 已被打开';
  }

  @override
  String get twoStepChoose => '您希望如何接收验证码？';

  @override
  String get twoStepApp => '身份验证器应用';

  @override
  String get twoStepAppHint =>
      '来自 Aegis 或 Google Authenticator 等应用的验证码。最安全；完全访问权限需要它。';

  @override
  String get twoStepEmail => '电子邮件';

  @override
  String get twoStepEmailHint => '每次登录时都会通过电子邮件向您发送验证码。';

  @override
  String get twoStepEmailIntro => '每次登录时都会向此地址发送 6 位验证码。';

  @override
  String get twoStepAddress => '电子邮件地址';

  @override
  String get twoStepSendCode => '发送验证码';

  @override
  String twoStepSent(String addr) {
    return '我们已向 $addr 发送验证码。';
  }

  @override
  String get twoStepSendAgain => '重新发送';

  @override
  String twoStepLoginHint(String addr) {
    return '我们已向 $addr 发送 6 位验证码。请在此输入，或输入恢复码。';
  }

  @override
  String get twoStepMailWait => '刚刚已发送过验证码：请查看您的邮箱（以及垃圾邮件文件夹）。';

  @override
  String get twoStepMailFailed => '无法通过电子邮件发送验证码。请稍后重试，或使用恢复码。';

  @override
  String twoStepOnEmail(String addr) {
    return '两步验证已开启：验证码发送至 $addr。';
  }

  @override
  String get twoStepFullNeedsApp =>
      '完全访问权限需要身份验证器应用：电子邮件验证码不够。请关闭两步验证，然后使用应用重新开启。';

  @override
  String get vaultLockOnLeave => '每次离开时（每次都询问）';

  @override
  String get vaultLocksOnLeave => '离开时锁定';

  @override
  String get vaultPinTitle => 'PIN 码或图案';

  @override
  String get vaultPinOffHint => '在此设备上用专属 PIN 码或图案打开此加锁文件夹';

  @override
  String get vaultPinOnPin => '已开启：此设备上的 PIN 码';

  @override
  String get vaultPinOnPattern => '已开启：此设备上的图案';

  @override
  String get vaultPinKindPin => 'PIN 码';

  @override
  String get vaultPinKindPattern => '图案';

  @override
  String get vaultPinEnter => '输入 PIN 码（至少 4 位数字）';

  @override
  String get vaultPinRepeat => '再次输入 PIN 码';

  @override
  String get vaultPatternDraw => '绘制图案（至少 4 个点）';

  @override
  String get vaultPatternRepeat => '再次绘制图案';

  @override
  String get vaultPinMismatch => '不一致，请重试。';

  @override
  String get vaultPatternTooShort => '至少连接 4 个点。';

  @override
  String get vaultPinSetupHint => '仅用于此设备上的这个加锁文件夹。错误 5 次后将被移除，需要使用密码。';

  @override
  String get vaultPinEnabled => 'PIN 码解锁已开启';

  @override
  String get vaultPinDisabled => 'PIN 码解锁已关闭';

  @override
  String vaultPinWrong(int n) {
    return '错误。剩余次数：$n';
  }

  @override
  String get vaultPinRemoved => '错误次数过多：请用密码解锁并重新设置 PIN 码。';

  @override
  String get vaultUsePin => '使用 PIN 码';

  @override
  String get vaultUsePattern => '使用图案';

  @override
  String get vaultPinUnlockHint => '输入 PIN 码';

  @override
  String get vaultPatternUnlockHint => '绘制图案';

  @override
  String get castToTv => '投放到电视';

  @override
  String get castChooseTv => '选择电视';

  @override
  String get castSearching => '正在查找电视…';

  @override
  String get castNoneFound => '尚未找到电视。请确认电视已开机、与手机连接同一 Wi-Fi 网络，并且没有开启 VPN。';

  @override
  String get castUnavailable => '无法启动投放。请确认已安装 Google Play 服务并更新到最新版本。';

  @override
  String castShowingOn(String name) {
    return '正在 $name 上显示';
  }

  @override
  String get castStop => '停止投放';

  @override
  String get castPreparing => '正在为电视准备视频…';

  @override
  String get castUnsupported => '此文件无法在电视上显示';

  @override
  String get castFailed => '无法发送到电视';

  @override
  String get castConnectFailed => '无法连接到电视';

  @override
  String get castPlay => '播放';

  @override
  String get castPause => '暂停';

  @override
  String get castBack10 => '后退 10 秒';

  @override
  String get castForward10 => '快进 10 秒';

  @override
  String inboxBackupFailed(String name) {
    return '备份 $name 失败';
  }

  @override
  String get themeColors => '颜色';

  @override
  String get themeHint =>
      '颜色属于您的账户：在每个浏览器和应用中都相同。其余颜色会随之调整，确保一切清晰可读。查看照片时仍为深色。';

  @override
  String get loginPicMenu => '用于登录页面';

  @override
  String get loginPicConfirm => '任何打开登录页面的人都会看到这张照片，即使没有账户。';

  @override
  String get loginPicSet => '图片已用于登录页面';

  @override
  String get themeOwnAccent => '自定义主色';

  @override
  String get themeOwnBgLight => '浅色模式背景';

  @override
  String get themeOwnBgDark => '深色模式背景';

  @override
  String get themeNameGreen => '绿色';

  @override
  String get themeNameOcean => '海洋';

  @override
  String get themeNameViolet => '紫罗兰';

  @override
  String get themeNameRose => '玫瑰';

  @override
  String get themeNameTerracotta => '赤陶';

  @override
  String get themeNameGold => '金色';

  @override
  String get themeNameGraphite => '石墨';

  @override
  String get colorHue => '色相';

  @override
  String get colorSaturation => '饱和度';

  @override
  String get colorLightness => '亮度';

  @override
  String get shareSaveIn => '新照片保存到';

  @override
  String get shareSaveHere => '保存在此处';

  @override
  String get shareSaveHint => '服务器上已有的内容不会再次上传。';

  @override
  String get shareNoAlbum => '仅保存，不加入相册';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个项目已在服务器上',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个项目之前已在相册中',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个项目未添加',
    );
    return '$_temp0：已在相册中，或者相册所有者看不到保存它们的文件夹。';
  }

  @override
  String shareOtherAlbum(String name) {
    return '此相册属于 $name。相册只显示 $name 能看到的照片，请将照片保存到你们双方都能访问的文件夹。';
  }

  @override
  String get sharePickFolder => '选择文件夹';

  @override
  String get shareOpenAlbum => '打开相册';

  @override
  String backupPhasePlaces(int done, int total) {
    return '正在恢复照片位置 $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return '服务器上已恢复位置的照片：$count';
  }
}
