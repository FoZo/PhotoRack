// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get languageName => '日本語';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'キャンセル';

  @override
  String get back => '戻る';

  @override
  String get retry => '再試行';

  @override
  String get save => '保存';

  @override
  String get delete => '削除';

  @override
  String get create => '作成';

  @override
  String get copy => 'コピー';

  @override
  String get copied => 'コピーしました';

  @override
  String get share => '共有';

  @override
  String get rename => '名前を変更';

  @override
  String get edit => '編集';

  @override
  String get more => 'その他';

  @override
  String get info => '情報';

  @override
  String get done => '完了';

  @override
  String get never => 'なし';

  @override
  String get select => '選択';

  @override
  String get selectAll => 'すべて選択';

  @override
  String get reset => 'リセット';

  @override
  String get discard => '破棄';

  @override
  String get continueLabel => '続行';

  @override
  String get verify => '確認';

  @override
  String get date => '日付';

  @override
  String get folder => 'フォルダ';

  @override
  String get location => '場所';

  @override
  String get dimensions => '詳細';

  @override
  String get version => 'バージョン';

  @override
  String get admin => '管理者';

  @override
  String selectedCount(int count) {
    return '$count 件選択中';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件',
      one: '1 件',
      zero: '空',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のフォルダ',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 日',
      one: '1 日',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'タイムライン';

  @override
  String get navFolders => 'フォルダ';

  @override
  String get navBackup => 'バックアップ';

  @override
  String get navMore => 'その他';

  @override
  String get errNetwork => 'サーバーに接続できません。接続とサーバーアドレスを確認してください。';

  @override
  String get errGeneric => '問題が発生しました。';

  @override
  String get errForbidden => 'この操作を行う権限がありません。';

  @override
  String get errNotFound => '見つかりません。';

  @override
  String get errQuota => 'ストレージの容量制限を超えました。';

  @override
  String get errUnsupported => 'このファイル形式には対応していません。';

  @override
  String errTooMany(int seconds) {
    return '試行回数が多すぎます。$seconds 秒後にもう一度お試しください。';
  }

  @override
  String get errIpBlocked => 'このアドレスはサーバーの管理者によってブロックされています。';

  @override
  String get errIpNotAllowed =>
      'このアドレスからはこのアカウントを使用できません。許可するアドレスはウェブアプリで設定します。';

  @override
  String get errCaptcha => 'ログイン時の確認に失敗しました。もう一度お試しください。';

  @override
  String get errInvalidName => '名前が無効です。\"/\" を使用したり、ドットで始めたりしないでください。';

  @override
  String get errInvalidUrl => '有効なサーバーアドレスを入力してください。';

  @override
  String get errNoToken => 'サーバーからセッショントークンが返されませんでした。';

  @override
  String get errGalleryPermission => 'フォトライブラリへのアクセスが拒否されました。システム設定で許可してください。';

  @override
  String get galleryLimitedTitle => 'アプリがすべての写真を表示できません';

  @override
  String get galleryLimitedText =>
      'Android は選択した写真のみ、またはまったく写真を渡していません。アルバムを選んですべてバックアップするには、すべての写真を許可してください：権限 > 写真と動画 > すべて許可。';

  @override
  String get connectToServer => 'サーバーに接続';

  @override
  String get connectHint => 'PhotoRack サーバーのアドレスを入力してください。';

  @override
  String get serverUrl => 'サーバーアドレス';

  @override
  String get httpWarning =>
      'この接続は暗号化されていません (http)。パスワードや写真が傍受される可能性があります。信頼できるローカルネットワークでのみ使用してください。';

  @override
  String get signIn => 'ログイン';

  @override
  String get username => 'ユーザー名';

  @override
  String get password => 'パスワード';

  @override
  String get showPassword => 'パスワードを表示';

  @override
  String get hidePassword => 'パスワードを非表示';

  @override
  String get server2faNote => 'このサーバーでは 2 段階認証が必要です。';

  @override
  String get twoFaTitle => '2 段階認証';

  @override
  String get twoFaLoginHint => '認証アプリに表示される 6 桁のコード、またはリカバリーコードを入力してください。';

  @override
  String get twoFaCodeOrRecovery => 'コードまたはリカバリーコード';

  @override
  String get twoFaCode => '6 桁のコード';

  @override
  String get twoFaRequiredTitle => '2 段階認証を設定';

  @override
  String get twoFaRequiredBody =>
      'このサーバーでは 2 段階認証が必要です。PhotoRack を引き続き使用するには、今すぐ設定してください。';

  @override
  String get twoFaSetupIntro => 'パスワードを確認すると、認証アプリ用のシークレットが生成されます。';

  @override
  String get twoFaScanInstructions =>
      '認証アプリで QR コードをスキャンするか、シークレットを手動で入力してください。その後、6 桁のコードを入力してください。';

  @override
  String get twoFaSecretLabel => 'シークレットキー';

  @override
  String get verifyAndEnable => '確認して有効化';

  @override
  String get currentPassword => '現在のパスワード';

  @override
  String get recoveryCodesTitle => 'リカバリーコード';

  @override
  String get recoveryCodesHint =>
      'これらのコードを安全に保管してください。認証アプリにアクセスできなくなった場合、各コードを 1 回ずつ使用できます。再表示はされません。';

  @override
  String get recoverySaved => 'コードを保存しました';

  @override
  String get logout => 'ログアウト';

  @override
  String get logoutConfirm => 'このデバイスからログアウトしますか？';

  @override
  String get scope => '範囲';

  @override
  String get scopeAll => 'すべての写真';

  @override
  String get scopePersonal => '個人';

  @override
  String get scopeShared => '共有';

  @override
  String get search => '検索';

  @override
  String get timelineEmpty => '写真はまだありません';

  @override
  String get timelineEmptyHint => '写真をアップロードするか、バックアップをオンにすると、ここに表示されます。';

  @override
  String get fastScroller => '高速スクロール';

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
  String get rootFolder => 'すべてのフォルダ';

  @override
  String get newFolder => '新しいフォルダ';

  @override
  String get folderName => 'フォルダ名';

  @override
  String get noSubfolders => 'サブフォルダはありません';

  @override
  String get folderEmpty => 'このフォルダは空です';

  @override
  String get folderEmptyHint => '下のボタンから写真をアップロードしてください。';

  @override
  String get sort => '並べ替え';

  @override
  String get sortDate => '日付';

  @override
  String get sortName => '名前';

  @override
  String get sortSize => 'サイズ';

  @override
  String get ascending => '昇順';

  @override
  String get descending => '降順';

  @override
  String get upload => 'アップロード';

  @override
  String get uploadHere => 'ここにアップロード';

  @override
  String get moveTo => '移動...';

  @override
  String get copyTo => 'コピー...';

  @override
  String get moveHere => 'ここに移動';

  @override
  String get copyHere => 'ここにコピー';

  @override
  String get shareWithUser => 'ユーザーと共有';

  @override
  String get searchUsers => 'ユーザーを検索';

  @override
  String get alreadySharedWith => '共有先';

  @override
  String get stopSharing => '共有を停止';

  @override
  String get permRead => '閲覧のみ';

  @override
  String get permWrite => '編集可';

  @override
  String sharedWith(String name) {
    return '$name と共有中';
  }

  @override
  String get createLink => '公開リンクを作成';

  @override
  String get manageLinks => '公開リンク';

  @override
  String get linkCreated => 'リンクを作成しました';

  @override
  String get allowDownload => 'ダウンロードを許可';

  @override
  String get linkExpires => '有効期限';

  @override
  String get linkPasswordOptional => 'パスワード (任意)';

  @override
  String get passwordProtected => 'パスワード保護';

  @override
  String get noLinks => 'このフォルダには公開リンクがありません。';

  @override
  String get downloadZip => 'ZIP でダウンロード';

  @override
  String get preparingZip => 'ZIP アーカイブを準備しています...';

  @override
  String get downloading => 'ダウンロード中...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目を削除しますか？',
      one: '1 件の項目を削除しますか？',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return '「$name」を削除しますか？';
  }

  @override
  String get deleteGoesToTrash => '項目はゴミ箱に移動され、復元できます。';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目をゴミ箱に移動しました',
      one: '1 件の項目をゴミ箱に移動しました',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目を移動しました',
      one: '1 件の項目を移動しました',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目をコピーしました',
      one: '1 件の項目をコピーしました',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return '$count 件が失敗';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目をギャラリーに保存しました',
      one: '1 件の項目をギャラリーに保存しました',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'デバイスに保存';

  @override
  String get favorite => 'お気に入り';

  @override
  String get showInFolder => 'フォルダで表示';

  @override
  String get editDate => '日付を編集';

  @override
  String get videoFailed => '再生用に動画を準備できませんでした。';

  @override
  String get videoWatch1080 => '1080p で見る';

  @override
  String videoProcessing(int percent) {
    return '動画を準備しています... $percent%';
  }

  @override
  String get saveChanges => '変更を保存';

  @override
  String get saveOverwrite => 'オリジナルを置き換え';

  @override
  String get saveOverwriteHint => 'オリジナルはゴミ箱に移動されます。';

  @override
  String get saveCopy => 'コピーとして保存';

  @override
  String get saveCopyHint => 'オリジナルの隣に新しいファイルを作成します。';

  @override
  String get saving => '保存中...';

  @override
  String get discardChanges => '変更を破棄しますか？';

  @override
  String get rotateLeft => '左に回転';

  @override
  String get rotateRight => '右に回転';

  @override
  String get flipHorizontal => '左右に反転';

  @override
  String get flipVertical => '上下に反転';

  @override
  String get toolRotate => '回転';

  @override
  String get toolCrop => '切り抜き';

  @override
  String get toolAdjust => '調整';

  @override
  String get cropFree => '自由';

  @override
  String get brightness => '明るさ';

  @override
  String get contrast => 'コントラスト';

  @override
  String get saturation => '彩度';

  @override
  String get mute => 'ミュート';

  @override
  String trimLength(String duration) {
    return '長さ $duration';
  }

  @override
  String get pickMedia => '写真と動画を選択';

  @override
  String get allPhotos => 'すべての写真';

  @override
  String get noDeviceMedia => 'このデバイスには写真や動画がありません';

  @override
  String uploadCount(int count) {
    return 'アップロード ($count)';
  }

  @override
  String get uploading => 'アップロード中';

  @override
  String get uploadFinished => 'アップロード完了';

  @override
  String uploadingFile(int index, int total) {
    return 'ファイル $index / $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のエラー',
      one: '1 件のエラー',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'このデバイスをバックアップ';

  @override
  String get backupNoAlbums => 'バックアップするアルバムを選択';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のアルバムを選択中',
      one: '1 個のアルバムを選択中',
      zero: 'アルバムが選択されていません',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'バックアップするアルバム';

  @override
  String get chooseAlbumsHint => '選択したアルバム内の写真と動画がサーバーにアップロードされます。';

  @override
  String get backupTotal => 'デバイス上';

  @override
  String get backupDone => 'バックアップ済み';

  @override
  String get backupRemaining => '残り';

  @override
  String get backupNow => '今すぐバックアップ';

  @override
  String get backupIdle => '準備完了';

  @override
  String get backupCancelled => 'バックアップをキャンセルしました';

  @override
  String get backupFinished => 'すべてバックアップされました';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のエラー',
      one: '1 件のエラー',
    );
    return '完了しました ($_temp0)';
  }

  @override
  String backupFailed(String reason) {
    return 'バックアップが停止しました: $reason';
  }

  @override
  String get backupAlreadyRunning => 'バックアップは既に実行中です。';

  @override
  String get backupPhaseScanning => 'デバイスをスキャンしています...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'ファイルを準備しています $done / $total';
  }

  @override
  String get backupPhaseChecking => 'サーバーと比較しています...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'アップロード中 $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のファイルが失敗しました',
      one: '1 個のファイルが失敗しました',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'バックアップの設定';

  @override
  String get backupWifiOnly => 'Wi-Fi 接続時のみ';

  @override
  String get backupChargingOnly => '充電中のみ';

  @override
  String get backupIncludeVideos => '動画を含める';

  @override
  String get backupBackground => 'バックグラウンドでのバックアップ';

  @override
  String get backupBackgroundHint =>
      'アプリを閉じていても定期的に実行されます。正確なタイミングはシステムが決定します。';

  @override
  String get backupBatteryTitle => 'Android がバックアップを停止することがあります';

  @override
  String get backupBatteryText =>
      '画面オフやバックグラウンドでもバックアップが続くように、PhotoRack に電池の使用を制限なしで許可してください。';

  @override
  String get backupBatterySamsung =>
      'Samsung：設定 → バッテリー → バックグラウンドでの使用制限 も開き、PhotoRack が「スリープ中のアプリ」や「ディープスリープ中のアプリ」に入っていないことを確認してください。';

  @override
  String get backupBatteryAllow => '許可';

  @override
  String get backupBatterySettings => 'アプリの設定';

  @override
  String get deviceName => 'デバイス名';

  @override
  String get backupTarget => 'サーバーのフォルダ';

  @override
  String get backupFolderName => 'バックアップフォルダ名';

  @override
  String get constraintsNotMet => 'バックアップの条件を満たしていません';

  @override
  String get notOnWifi => 'Wi-Fi に接続されていません。';

  @override
  String get notCharging => 'デバイスは充電中ではありません。';

  @override
  String get runAnyway => 'それでも実行';

  @override
  String get backupNotifTitle => 'PhotoRack のバックアップ';

  @override
  String get backupNotifChannel => 'バックアップの進行状況';

  @override
  String backupNotifUploading(int done, int total) {
    return '$total 件中 $done 件をアップロードしました';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のファイルをバックアップしました',
      one: '1 個のファイルをバックアップしました',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count 件をバックアップ、$errors 件が失敗';
  }

  @override
  String get backupNotifFailed => 'バックアップが停止しました。後で再試行されます。';

  @override
  String backupNotifFailedReason(String reason) {
    return 'バックアップが停止しました：$reason。後で再試行します。';
  }

  @override
  String get favorites => 'お気に入り';

  @override
  String get favoritesEmpty => 'お気に入りはまだありません';

  @override
  String get favoritesEmptyHint => '写真やフォルダのハートをタップすると、ここに追加されます。';

  @override
  String get searchFieldHint => 'ファイル名、フォルダ、カメラ';

  @override
  String get searchHint => '名前で検索するか、フィルタを選択してください';

  @override
  String get searchNoResults => '見つかりませんでした';

  @override
  String get typeImages => '写真';

  @override
  String get typeVideos => '動画';

  @override
  String get typeAll => 'すべて';

  @override
  String get mediaTypeFilter => '種類';

  @override
  String get includeSubfolders => 'サブフォルダーを含める';

  @override
  String get dateRange => '期間';

  @override
  String get memories => '思い出';

  @override
  String get memoriesEmpty => '今日の思い出はありません';

  @override
  String get memoriesEmptyHint => '過去の同じ日に撮った写真がここに表示されます。';

  @override
  String get sharedWithMe => '共有アイテム';

  @override
  String get sharedByMe => '自分が共有';

  @override
  String get sharedEmpty => 'まだ何も共有されていません';

  @override
  String get sharedEmptyHint => '他のユーザーが共有したフォルダがここに表示されます。';

  @override
  String get trash => 'ゴミ箱';

  @override
  String get trashEmpty => 'ゴミ箱は空です';

  @override
  String get trashEmptyHint => '削除した項目は、完全に削除されるまでここに残ります。';

  @override
  String get restore => '復元';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目を復元しました',
      one: '1 件の項目を復元しました',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => '完全に削除';

  @override
  String get emptyTrash => 'ゴミ箱を空にする';

  @override
  String get emptyTrashConfirm => 'ゴミ箱内のすべての項目を完全に削除しますか？';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目を完全に削除しますか？',
      one: '1 件の項目を完全に削除しますか？',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'この操作は元に戻せません。';

  @override
  String get settings => '設定';

  @override
  String get settingsServer => 'サーバー';

  @override
  String get settingsAccount => 'アカウント';

  @override
  String get settingsLibrary => 'ライブラリ';

  @override
  String get settingsAppearance => '外観';

  @override
  String get settingsStorage => 'ストレージ';

  @override
  String get changePassword => 'パスワードを変更';

  @override
  String get newPassword => '新しいパスワード';

  @override
  String get repeatPassword => '新しいパスワード (確認)';

  @override
  String get passwordMin => '10 文字以上';

  @override
  String get passwordsDiffer => 'パスワードが一致しません';

  @override
  String get passwordChanged => 'パスワードを変更しました。他のセッションはログアウトされました。';

  @override
  String get twoFaOn => '有効';

  @override
  String get twoFaOff => '無効';

  @override
  String get twoFaEnable => '2 段階認証を有効にする';

  @override
  String get twoFaDisable => '2 段階認証を無効にする';

  @override
  String get twoFaDisabled => '2 段階認証を無効にしました';

  @override
  String get regenerateRecovery => '新しいリカバリーコードを生成';

  @override
  String get sessions => 'アクティブなセッション';

  @override
  String get thisDevice => 'このデバイス';

  @override
  String get lastSeen => '最終アクティブ';

  @override
  String get revoke => 'このセッションをログアウト';

  @override
  String get visibilityFilter => '表示するファイルの種類';

  @override
  String get visibilityHint => '非表示のファイルはサーバーに残り、削除されることはありません。一覧に表示されないだけです。';

  @override
  String visibilityCustom(int count) {
    return '$count 個の拡張子を表示';
  }

  @override
  String get presetAll => 'すべて';

  @override
  String get presetOnlyJpeg => 'JPEG のみ';

  @override
  String get presetNoRaw => 'RAW を除く';

  @override
  String get catImages => '画像';

  @override
  String get catRaw => 'RAW 写真';

  @override
  String get catVideos => '動画';

  @override
  String extCount(int visible, int total) {
    return '$visible / $total';
  }

  @override
  String get rawPairs => 'RAW ファイルがある写真';

  @override
  String get rawPairsHint =>
      '同じフォルダーに同じ名前の RAW ファイルと JPEG、HEIC、PNG などの画像がある場合に表示するもの：';

  @override
  String get rawPairsJpeg => '画像（JPEG、HEIC など）、RAW はダウンロード用';

  @override
  String get rawPairsRaw => 'RAW ファイル';

  @override
  String get rawPairsBoth => '両方のファイル';

  @override
  String get defaultView => 'スタート画面';

  @override
  String get language => '言語';

  @override
  String get theme => 'テーマ';

  @override
  String get themeSystem => 'システム';

  @override
  String get themeLight => 'ライト';

  @override
  String get themeDark => 'ダーク';

  @override
  String get clearCache => '画像キャッシュをクリア';

  @override
  String get cacheCleared => 'キャッシュをクリアしました';

  @override
  String get resetBackupState => 'バックアップの状態をリセット';

  @override
  String get resetBackupStateHint =>
      'どのファイルをバックアップしたかの記録を消去します。サーバーに既にあるファイルは再検出されるため、二重にアップロードされることはありません。';

  @override
  String get errBadRequest => 'リクエストが無効です。';

  @override
  String get errUnauthorized => 'セッションの有効期限が切れたか、ログイン情報が正しくありません。';

  @override
  String get errMfaRequired => '2 段階認証のコードが必要です。';

  @override
  String get errMfaEnrollment => '先に 2 段階認証を設定してください。';

  @override
  String get errConflict => '競合: 同じ名前または状態の項目が既に存在します。';

  @override
  String get errTooLarge => 'ファイルが大きすぎます。';

  @override
  String get errInternal => 'サーバーエラーです。しばらくしてからもう一度お試しください。';

  @override
  String get errFacesDisabled => 'サーバーで顔認識が有効になっていません。';

  @override
  String get rightsTitle => '権限';

  @override
  String get rightRead => '閲覧とダウンロード';

  @override
  String get rightCreate => 'ファイルの追加';

  @override
  String get rightEdit => '編集';

  @override
  String get rightMove => '移動と名前の変更';

  @override
  String get rightDelete => '削除';

  @override
  String get rightShare => 'リンクで共有';

  @override
  String get presetViewer => '閲覧者';

  @override
  String get presetContributor => '投稿者';

  @override
  String get presetEditor => '編集者';

  @override
  String get presetManager => '管理者';

  @override
  String get presetCustom => 'カスタム';

  @override
  String get traverseOnlyTitle => 'このフォルダへのアクセス権がありません';

  @override
  String get traverseOnlyHint => 'アクセス権のあるサブフォルダにのみ進むことができます。';

  @override
  String get noRightsHere => 'ここではこの操作は許可されていません。';

  @override
  String get shareFolderTitle => 'フォルダを共有';

  @override
  String get shareWithUserTab => 'ユーザー';

  @override
  String get shareWithGroupTab => 'グループ';

  @override
  String get searchGroups => 'グループを検索';

  @override
  String get noGroups => 'グループが見つかりません';

  @override
  String viaGroup(String name) {
    return 'グループ $name 経由';
  }

  @override
  String get shareRightsUpdated => '権限を更新しました';

  @override
  String groupLabel(String name) {
    return 'グループ: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return '共有元: $owner';
  }

  @override
  String get albums => 'アルバム';

  @override
  String get albumsMine => '自分のアルバム';

  @override
  String get albumsShared => '共有アイテム';

  @override
  String get albumsEmpty => 'アルバムはまだありません';

  @override
  String get albumsEmptyHint => 'アルバムを作成し、任意のフォルダから写真を追加してください。';

  @override
  String get newAlbum => '新しいアルバム';

  @override
  String get albumName => 'アルバム名';

  @override
  String get albumCreated => 'アルバムを作成しました';

  @override
  String get albumEmpty => 'このアルバムは空です';

  @override
  String get albumEmptyHint => 'タイムラインやフォルダから写真を追加してください。';

  @override
  String get addToAlbum => 'アルバムに追加';

  @override
  String get chooseAlbum => 'アルバムを選択';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目をアルバムに追加しました',
      one: '1 件の項目をアルバムに追加しました',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'アルバムから削除';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目をアルバムから削除しました',
      one: '1 件の項目をアルバムから削除しました',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm => 'アルバムから削除しますか？ファイルには影響しません。';

  @override
  String get renameAlbum => 'アルバム名を変更';

  @override
  String get deleteAlbum => 'アルバムを削除';

  @override
  String deleteAlbumConfirm(String name) {
    return 'アルバム「$name」を削除しますか？ファイルには影響しません。';
  }

  @override
  String get shareAlbum => 'アルバムを共有';

  @override
  String get albumPublicLink => 'アルバムの公開リンク';

  @override
  String albumOwnerLabel(String name) {
    return '所有者: $name';
  }

  @override
  String get albumPermView => '閲覧のみ';

  @override
  String get albumPermWrite => '追加と削除が可能';

  @override
  String get inAlbums => '含まれるアルバム';

  @override
  String get albumDownload => 'アルバムを ZIP でダウンロード';

  @override
  String get setAsCover => 'カバーに設定';

  @override
  String get coverSet => 'カバーを更新しました';

  @override
  String get people => '人物';

  @override
  String get peopleEmpty => '認識された人物はまだいません';

  @override
  String get peopleEmptyHint => '写真の処理が終わると、顔は自動的にグループ化されます。';

  @override
  String get personUnnamed => '名前なし';

  @override
  String get personSimilarTitle => '同じ人物かもしれません';

  @override
  String get personSimilarMerge => '統合';

  @override
  String get personSimilarNot => '別人';

  @override
  String get peopleShowUnnamed => '名前のない人を表示';

  @override
  String get peopleNoNamed => '名前の付いた人物はまだいません';

  @override
  String get peopleNoNamedHint =>
      '人物に名前を付けるとここに表示されます。ほかの人物も見つかっています：「名前のない人を表示」で表示できます。';

  @override
  String get personSortNewest => '新しい順';

  @override
  String get personSortOldest => '古い順';

  @override
  String get personSortAlbum => 'アルバム別';

  @override
  String get personSortFolder => 'フォルダ別';

  @override
  String get personNoAlbum => 'アルバムに未登録';

  @override
  String get personNoFolder => '共有アルバム経由のみ';

  @override
  String get personGroupOrder => 'グループの並び順';

  @override
  String get personGroupName => '名前順';

  @override
  String get personGroupCount => '写真の多い順';

  @override
  String get renamePerson => '名前を設定';

  @override
  String get personName => '名前';

  @override
  String get mergePerson => '統合...';

  @override
  String get mergeChoose => '統合する人物を選択';

  @override
  String get peopleActionsHint => '人物をタップすると写真を表示します。長押しで名前の設定、統合、非表示ができます。';

  @override
  String get mergeDone => '人物を統合しました';

  @override
  String mergeConfirm(String source, String target) {
    return '「$source」を「$target」に統合しますか？';
  }

  @override
  String get hidePerson => 'この人物を非表示';

  @override
  String get unhidePerson => 'この人物を表示';

  @override
  String get showHiddenPeople => '非表示の人物を表示';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個の顔',
      one: '1 個の顔',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'この写真の顔';

  @override
  String get assignFace => '人物を変更';

  @override
  String get assignFaceNew => '新しい人物...';

  @override
  String get unassignFace => '人物から外す';

  @override
  String get faceUpdated => '顔を更新しました';

  @override
  String get noFaces => '顔は検出されませんでした';

  @override
  String get choosePerson => '人物を選択';

  @override
  String get places => '場所';

  @override
  String get map => 'マップ';

  @override
  String get mapEmpty => 'GPS 座標のある写真はありません';

  @override
  String get placesEmpty => '場所はまだありません';

  @override
  String get placesEmptyHint => '場所は写真の GPS 座標から割り出されます。';

  @override
  String get geonamesAttribution => '地名: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© OpenStreetMap 貢献者';

  @override
  String get openPlaces => '場所で探す';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 枚の写真',
      one: '1 枚の写真',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 都市',
      one: '1 都市',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => '場所';

  @override
  String get previous => '前へ';

  @override
  String get next => '次へ';

  @override
  String get zoomIn => '拡大';

  @override
  String get zoomOut => '縮小';

  @override
  String get zoomFit => '画面に合わせる';

  @override
  String get slideshowPlay => 'スライドショーを開始';

  @override
  String get slideshowPause => 'スライドショーを一時停止';

  @override
  String get slideshowInterval => 'スライドショーの間隔';

  @override
  String secondsN(int n) {
    return '$n 秒';
  }

  @override
  String get filmstrip => 'フィルムストリップ';

  @override
  String get rotated => '写真を回転しました';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => '閉じる';

  @override
  String get copiedTo => 'コピーしました';

  @override
  String get downloadOriginal => 'オリジナルをダウンロード';

  @override
  String get renamedOk => '名前を変更しました';

  @override
  String get dateChanged => '日付を変更しました';

  @override
  String get viewerHelp => '矢印キー: 移動。スペース: スライドショー / 一時停止。Esc: 閉じる。';

  @override
  String get zoomYears => '年';

  @override
  String get zoomMonths => '月';

  @override
  String get zoomDays => '日';

  @override
  String get timelineZoom => 'タイムラインのズーム';

  @override
  String get updateAvailable => '新しいバージョンがあります';

  @override
  String updateBody(String version, String current) {
    return 'バージョン $version をインストールできます (インストール済み: $current)。';
  }

  @override
  String get updateDownload => 'ダウンロードしてインストール';

  @override
  String get updateLater => '後で';

  @override
  String get checkUpdates => 'アップデートを確認';

  @override
  String get upToDate => '最新バージョンです';

  @override
  String get updateDownloading => 'アップデートをダウンロードしています...';

  @override
  String get updateVerifyFailed => 'チェックサムが一致しません。アップデートは拒否されました。';

  @override
  String updateInstallFailed(String reason) {
    return 'インストーラーを起動できませんでした: $reason';
  }

  @override
  String get updateIosLink => 'iOS のリンクを開く';

  @override
  String get updateUnavailable => 'サーバーに公開されているアプリはありません。';

  @override
  String get appVersionLabel => 'アプリのバージョン';

  @override
  String get updatePermission => 'この提供元からのインストールを許可して、もう一度お試しください。';

  @override
  String moreCount(int count) {
    return '他 $count 件';
  }

  @override
  String get selectionNoRights => '一部の項目ではこの操作を実行できません。';

  @override
  String get reorderKeyboardHint => '矢印キーで移動します。';

  @override
  String get scopeLibrary => 'ライブラリ全体';

  @override
  String get allUsers => 'すべてのユーザー';

  @override
  String get allUsersHint => '全員の個人スペース';

  @override
  String get privateSpaceBanner => '他のユーザーの個人スペースを表示しています。このアクセスは監査ログに記録されます。';

  @override
  String get settingsPrivacy => 'プライバシー';

  @override
  String get fullAccessInactiveTitle => 'フルアクセスは無効です';

  @override
  String get fullAccessInactiveHint =>
      'このアカウントにはフルアクセスがありますが、2 段階認証 (2FA) が有効な場合のみ機能します。有効にするには 2FA をオンにしてください。';

  @override
  String get fullAccessYouHave => 'フルアクセスを持っています';

  @override
  String get fullAccessYouHaveHint =>
      'すべてのユーザーの個人スペースを表示・変更できます。アクセスすると監査ログに記録されます。';

  @override
  String get privacyWhoCanSee => 'すべての個人スペースを表示できるユーザー';

  @override
  String get privacyWhoCanSeeHint =>
      'これらのアカウントは、すべてのユーザーの個人スペースを含め、ライブラリへのフルアクセスを持っています。';

  @override
  String get privacyNobody => '該当するアカウントはありません';

  @override
  String get privacyActive => '有効';

  @override
  String get privacyDormant => '無効 (2FA なし)';

  @override
  String get backupVaultBlocked =>
      'バックアップは一時停止中です: バックアップフォルダがロックされたフォルダ (金庫) 内にあります。別のバックアップフォルダを選択してください。';

  @override
  String get biometricDisabled => '指紋 / 顔によるロック解除をオフにしました';

  @override
  String get biometricEnableBody =>
      'このデバイスでは、パスワードを入力する代わりに指紋または顔でこのフォルダのロックを解除できます。キーはこのデバイスのセキュアハードウェアに保管され、生体認証の後にのみ取り出されます。';

  @override
  String get biometricEnableFailed => '生体認証によるロック解除を有効にできませんでした';

  @override
  String get biometricEnableTitle => 'このデバイスで指紋 / 顔によるロック解除を有効にしますか？';

  @override
  String get biometricEnabled => '指紋 / 顔によるロック解除を有効にしました';

  @override
  String get biometricEnabledOnDevice => 'このデバイスで有効';

  @override
  String get biometricFailed => '生体認証によるロック解除に失敗しました。パスワードを使用してください。';

  @override
  String get biometricInvalidated =>
      '生体情報が変更されたため、保存されていたキーは無効になりました。パスワードでロックを解除してください。その後、生体認証によるロック解除を再度有効にできます。';

  @override
  String get biometricLockedOut => '失敗した試行が多すぎます。パスワードを使用してください。';

  @override
  String get biometricOffHint => 'このデバイスで指紋または顔によりロック解除';

  @override
  String biometricPromptTitle(String name) {
    return '$name のロックを解除';
  }

  @override
  String get biometricRevoked =>
      'このデバイスはサーバー上でフォルダから削除されました。パスワードでロックを解除してください。';

  @override
  String get biometricUnlock => '指紋 / 顔によるロック解除';

  @override
  String get compactLayout => 'コンパクトなレイアウト';

  @override
  String get compactLayoutHint => '間隔を狭め、リストやアプリバーを詰めて表示します';

  @override
  String confirmDeleteSelection(String summary) {
    return '$summaryをゴミ箱に移動しますか？';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 日前',
      one: '1 日前',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 時間前',
      one: '1 時間前',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分前',
      one: '1 分前',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'たった今';

  @override
  String get deletePermanently => '完全に削除';

  @override
  String get dontAskAgain => '今後は確認しない';

  @override
  String get enable => '有効にする';

  @override
  String get notNow => '後で';

  @override
  String get encryptNow => '今すぐ暗号化';

  @override
  String get errUseVaultApi => 'このフォルダはロックされたフォルダです。フォルダ一覧から開いてください。';

  @override
  String get errVaultBadSecret => 'パスワードまたはリカバリーキーが正しくありません。';

  @override
  String get errVaultBusy => 'フォルダは暗号化または復号の処理中です。完了してからもう一度お試しください。';

  @override
  String get errVaultLocked => 'フォルダはロックされています。先にロックを解除してください。';

  @override
  String foldersAndItems(String folders, String items) {
    return '$foldersと$items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のフォルダ',
      one: '1 個のフォルダ',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目',
      one: '1 件の項目',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return '取り込み ($count)';
  }

  @override
  String get lastUsed => '最終使用';

  @override
  String get leavesVaultTitle => 'ロックされたフォルダの外に出ます';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '復号された $count 枚の写真は',
      one: '復号された写真は',
    );
    return '$_temp0ロックされたフォルダの外に書き出され、保護されなくなります。';
  }

  @override
  String get lockBgImmediately => 'すぐに';

  @override
  String get lockBgOneMinute => '1 分後';

  @override
  String get lockBgServer => 'サーバーのタイムアウトに従う';

  @override
  String get lockOnBackground => 'アプリがバックグラウンドに移ったらロック';

  @override
  String get lockThisFolder => 'このフォルダをロック';

  @override
  String lockFolderTitle(String name) {
    return '「$name」をロック';
  }

  @override
  String get lockFolderIntro => 'このフォルダは金庫になります。中身はサーバー上で暗号化され、本人だけが開くことができます。';

  @override
  String get lockConseq1 => '中の写真は、タイムライン、検索、マップ、場所、人物、思い出、お気に入りに表示されなくなります。';

  @override
  String get lockConseq2 => '共有、リンク、アルバムへの追加はできません。既存の共有とリンクは先に削除する必要があります。';

  @override
  String get lockConseq3 => '管理者やフルアクセスを持つユーザーも開くことはできません。';

  @override
  String get lockConseq4 => 'パスワードとリカバリーキーの両方を紛失すると、中身は復元できません。';

  @override
  String get lockConseq5 => '既存の中身はバックグラウンドで暗号化されます。完了するまでフォルダは読み取り専用です。';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分',
      one: '1 分',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'パスワードが一致しません';

  @override
  String get recoveryKey => 'リカバリーキー';

  @override
  String get recoveryKeyExplain =>
      'パスワードを忘れた場合、このリカバリーキーでフォルダのロックを解除できます。表示されるのは一度だけです。このスマートフォン以外の安全な場所に保管してください。';

  @override
  String recoveryKeyFileHeader(String name) {
    return '「$name」の PhotoRack リカバリーキー';
  }

  @override
  String get recoveryKeySavedConfirm => 'リカバリーキーを保存しました';

  @override
  String get recoveryKeyTitle => 'リカバリーキー';

  @override
  String get required => '必須';

  @override
  String get revokeAccess => '取り消し';

  @override
  String get revokeOthersAction => '他のすべてのセッションをログアウト';

  @override
  String get revokeOthersBody =>
      'このアカウントにログインしている他のすべてのデバイスとブラウザで、再度ログインが必要になります。';

  @override
  String get revokeOthersTitle => '他のすべてのセッションをログアウトしますか？';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のセッションをログアウトしました',
      one: '1 件のセッションをログアウトしました',
      zero: '他にアクティブなセッションはありませんでした',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'バックグラウンドで実行';

  @override
  String get saveFile => 'ファイルを保存';

  @override
  String get sessionApiClient => 'API クライアント';

  @override
  String get sessionApp => 'PhotoRack アプリ';

  @override
  String sessionAppOn(String device) {
    return '$device の PhotoRack アプリ';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$os の $browser';
  }

  @override
  String get sessionWeb => 'ウェブブラウザ';

  @override
  String get strengthEmpty => 'パスワードを入力してください';

  @override
  String get strengthWeak => '弱い';

  @override
  String get strengthFair => '普通';

  @override
  String get strengthGood => '良い';

  @override
  String get strengthStrong => '強い';

  @override
  String get unlock => 'ロック解除';

  @override
  String unlockTitle(String name) {
    return '「$name」のロックを解除';
  }

  @override
  String get unlockWithBiometrics => '指紋 / 顔を使用';

  @override
  String get usePassword => 'パスワードを使用';

  @override
  String get useRecoveryKey => 'リカバリーキーを使用';

  @override
  String get vaultAutoLock => '自動ロック';

  @override
  String get vaultAutoLockHint => 'この時間操作がないとロックされます';

  @override
  String vaultAutoLockIn(String time) {
    return '$time 後に自動ロック';
  }

  @override
  String get vaultChangePassword => 'パスワードを変更';

  @override
  String get vaultCreating => 'フォルダをロックしています...';

  @override
  String get vaultCurrentPassword => '現在のパスワード';

  @override
  String get vaultDecryptAction => '復号';

  @override
  String get vaultDecryptBody =>
      'すべての中身が復号され、フォルダは通常のフォルダに戻ります。共有相手から再び見えるようになり、インデックスの対象にもなります。';

  @override
  String get vaultDecryptHint => '通常のフォルダに戻す';

  @override
  String get vaultDecryptTitle => '復号してフォルダのロックを完全に解除';

  @override
  String get vaultDecrypted => 'フォルダは通常のフォルダに戻りました';

  @override
  String get vaultDecrypting => '復号中...';

  @override
  String get vaultDeleteConfirmBody =>
      'ロックされたフォルダから削除した項目はゴミ箱に移動されません。この操作は元に戻せません。';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return '$summaryを完全に削除しますか？';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '「$name」とそのすべての中身が破棄されます。ゴミ箱はなく、元に戻す方法もありません。';
  }

  @override
  String get vaultDeleteFinalTitle => 'ロックされたフォルダを完全に削除しますか？';

  @override
  String get vaultDeleteHint => 'フォルダとその中身をすべて破棄します';

  @override
  String get vaultDeleteNameMismatch => '名前が一致しません';

  @override
  String get vaultDeleteTitle => '完全に削除';

  @override
  String vaultDeleteTypeName(String name) {
    return '確認のため「$name」と入力してください';
  }

  @override
  String vaultDeleted(String summary) {
    return '$summaryを完全に削除しました';
  }

  @override
  String get vaultDeletedForever => 'ロックされたフォルダを削除しました';

  @override
  String get vaultDevices => '生体認証でロック解除できるデバイス';

  @override
  String get vaultEmpty => 'このロックされたフォルダは空です';

  @override
  String get vaultEmptyHint => '写真をアップロードするか、ライブラリから取り込んでください。';

  @override
  String get vaultEncrypting => '暗号化中...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summaryは $dest に復号されます。保護されなくなります。';
  }

  @override
  String get vaultExportCopy => 'コピーして書き出し';

  @override
  String get vaultExportHere => 'ここに書き出し';

  @override
  String get vaultExportMove => '移動して書き出し';

  @override
  String get vaultExportOut => 'ライブラリに書き出し...';

  @override
  String get vaultExportTo => 'フォルダに書き出し';

  @override
  String get vaultExportToDevice => 'デバイスのギャラリーに保存';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目を書き出しました',
      one: '1 件の項目を書き出しました',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => '書き出し中...';

  @override
  String get vaultImportCopy => 'コピー (オリジナルを残す)';

  @override
  String get vaultImportCopyHint => '暗号化されていないオリジナルはライブラリに残ります';

  @override
  String get vaultImportFromLibrary => 'ライブラリから取り込み';

  @override
  String get vaultImportMove => '移動 (推奨)';

  @override
  String get vaultImportMoveHint => 'オリジナルはライブラリから削除されます';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目を取り込み',
      one: '1 件の項目を取り込み',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の項目を取り込みました',
      one: '1 件の項目を取り込みました',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => '取り込み中...';

  @override
  String get vaultJobFailed => '操作に失敗しました';

  @override
  String get vaultLockFolderAction => 'フォルダをロック';

  @override
  String get vaultLockNow => '今すぐロック';

  @override
  String get vaultLocked => 'ロック中';

  @override
  String get vaultUnlocked => 'ロック解除中';

  @override
  String get vaultNewPassword => '新しいパスワード';

  @override
  String get vaultNoDevices => '登録されているデバイスはありません';

  @override
  String get vaultOwnerOnly => 'このロックされたフォルダは所有者だけが開けます';

  @override
  String get vaultPassword => 'パスワード';

  @override
  String get vaultPasswordChanged => 'パスワードを変更しました';

  @override
  String get vaultPasswordConfirm => 'パスワード (確認)';

  @override
  String vaultPasswordHint(int min) {
    return '$min 文字以上の強力なパスワードを設定してください。フォルダを開くときに必要になります。';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このフォルダで暗号化されていないファイルが $count 個見つかりました',
      one: 'このフォルダで暗号化されていないファイルが 1 個見つかりました',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob => '完了するまでフォルダは読み取り専用です。';

  @override
  String get vaultRevokeDeviceBody => 'このデバイスでは、生体認証でフォルダのロックを解除できなくなります。';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return '「$name」を取り消しますか？';
  }

  @override
  String get vaultRootName => 'ロックされたフォルダ';

  @override
  String get vaultRotateKey => 'リカバリーキーを更新';

  @override
  String get vaultRotateKeyAction => '新しいキーを作成';

  @override
  String get vaultRotateKeyHint => '古いリカバリーキーは使用できなくなります';

  @override
  String get vaultSetPassword => 'パスワードを設定';

  @override
  String get vaultSettings => 'ロックされたフォルダの設定';

  @override
  String get errInsufficientStorage =>
      'サーバーのストレージ容量が不足しています。サーバーの空き容量を確保してから、もう一度お試しください。';

  @override
  String get errVaultCorrupt => 'このフォルダは破損しているため読み取れません。管理者にお問い合わせください。';

  @override
  String get vaultPasswordNeededTitle => '続行するにはフォルダのパスワードを入力してください';

  @override
  String get mapTruncated => '最新の 50,000 か所のみ表示しています';

  @override
  String get addToFavorites => 'お気に入りに追加';

  @override
  String get removeFromFavorites => 'お気に入りから削除';

  @override
  String get favoritesFolders => 'フォルダ';

  @override
  String get favoritesCardHint => 'お気に入りに登録した写真、動画、フォルダ';

  @override
  String get linkedFolders => 'リンクされたフォルダ';

  @override
  String get folderMissing => '見つかりません';

  @override
  String get folderMissingHint => 'このフォルダは存在しなくなりました。';

  @override
  String get removeLink => 'リンクを削除';

  @override
  String get removeLinkConfirm =>
      'フォルダはそのまま残り、このアルバムへのリンクのみが削除されます。個別に追加した写真はアルバムに残ります。';

  @override
  String get linkRemoved => 'リンクを削除しました';

  @override
  String get albumFolderModeTitle => 'フォルダの追加方法';

  @override
  String get albumFolderLink => 'フォルダをリンク (新しい写真が自動的に表示されます)';

  @override
  String get albumFolderSnapshot => '現在の写真のみ';

  @override
  String get albumIncludeSubfolders => 'サブフォルダを含める';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のフォルダをアルバムにリンクしました',
      one: '1 個のフォルダをアルバムにリンクしました',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'お気に入りに追加しました';

  @override
  String get favoritesRemovedFolders => 'お気に入りから削除しました';

  @override
  String get favoritesFoldersEmptyHint => '写真やフォルダのハートをタップすると、ここに追加されます。';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'このサーバーは PhotoRack $version を実行しており、このアプリに必要な $min より古いバージョンです。一部の機能が動作しない可能性があります。サーバーのアップデートを管理者に依頼してください。';
  }

  @override
  String get serverApiNewerWarning =>
      'このサーバーは、このアプリが対応しているより新しい API を使用しています。アプリをアップデートしてください。';

  @override
  String get storageUnavailableWarning =>
      'サーバーは現在、写真ライブラリにアクセスできません。管理者が修正するまで、閲覧に失敗する場合があり、変更は一切できません。';

  @override
  String get serverBuildLabel => 'サーバーのビルド';

  @override
  String get folderCoverMenu => 'フォルダのカバーに設定';

  @override
  String get folderCoverTitle => 'フォルダのカバーに設定';

  @override
  String get folderCoverHint =>
      'この写真を代表画像にするフォルダを選択してください。スペースの最上位まで、同じ階層ルート上のすべてのフォルダで使用できます。';

  @override
  String get folderCoverCurrent => '現在';

  @override
  String get folderCoverNone => 'この階層ルート上のどのフォルダのカバーも変更できません。';

  @override
  String folderCoverSet(String name) {
    return 'この写真を「$name」のカバーに設定しました';
  }

  @override
  String get folderCoverReset => '自動カバーを使用';

  @override
  String folderCoverResetDone(String name) {
    return '「$name」は再び自動カバーを使用します';
  }

  @override
  String get findAlbum => 'アルバムを検索';

  @override
  String get backupCameraHint => 'カメラで撮影した写真と動画 (推奨)';

  @override
  String get backupAllPhotosHint =>
      'スマートフォン上のすべて: スクリーンショット、Viber や WhatsApp などのアプリの画像、ダウンロードしたファイルも含みます';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'アップロード: $uploaded · サーバーに既にあり: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return '$count 件のファイルをアップロードしますか？';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return 'このスマートフォンの写真と動画 $send 件はサーバーになく、アップロードされます。ほかの $placed 件は既にサーバーにあり、アップロードせずにバックアップフォルダーに配置されるだけです。\n\nこれらの写真を別の方法で既にサーバーにコピーしている場合は、キャンセルしてそのコピーがライブラリにあるか確認してください。';
  }

  @override
  String get backupLargeGo => 'アップロード';

  @override
  String get backupTargetPick => 'バックアップフォルダー';

  @override
  String get backupTargetHere => 'ここにバックアップ';

  @override
  String get backupTargetPersonalOnly => '個人用スペースのフォルダーを選んでください';

  @override
  String get backupLayout => 'サブフォルダー';

  @override
  String get backupLayoutYearMonth => '年と月（2024/05）';

  @override
  String get backupLayoutYear => '年（2024）';

  @override
  String get backupLayoutNone => 'なし（すべて 1 つのフォルダー）';

  @override
  String get backupLayoutHint => '新しいアップロードに適用されます。バックアップ済みのファイルはそのままです。';

  @override
  String get viewerShowTools => 'ツールを表示';

  @override
  String get viewerOpenRaw => 'RAW ファイルを開く';

  @override
  String get viewerBackFromRaw => '写真に戻る';

  @override
  String get viewerHideTools => 'ツールを隠す';

  @override
  String get accountsTitle => 'サーバーとアカウント';

  @override
  String get accountAdd => 'サーバーまたはアカウントを追加';

  @override
  String get accountSignedOut => 'サインアウト済み：タップしてサインイン';

  @override
  String get accountBackupHere => 'スマホのバックアップ先';

  @override
  String get accountRemove => 'このスマホから削除';

  @override
  String accountRemoveConfirm(String name, String url) {
    return '$name（$url）をこのスマホから削除しますか？サインアウトされ、このスマホがそこへバックアップした記録は消去されます。サーバー上のものは削除されません。';
  }

  @override
  String get accountSignInThere => 'そこにサインイン';

  @override
  String get changeAddress => 'アドレスを変更';

  @override
  String get changeAddressHint =>
      'このサーバーの新しいアドレス（ドメイン変更後など）。サインイン、バックアップ、設定はそのまま残ります。';

  @override
  String get addressChanged => 'アドレスを変更しました';

  @override
  String get addressUnreachable => 'このアドレスで応答する PhotoRack サーバーがありません。';

  @override
  String get addressOtherServer =>
      'このアドレスは別の PhotoRack サーバーです。別のアカウントとして追加できます。';

  @override
  String get addressCannotVerify =>
      '同じサーバーかどうか確認できません（PhotoRack 1.6.0 以降が必要で、古いアドレスがまだ応答している必要があります）。代わりに新しいアドレスでサインインできます。';

  @override
  String get backupServer => 'バックアップ先';

  @override
  String get backupServerPick => 'スマホのバックアップを受け取るサーバーは？';

  @override
  String backupTargetOtherAccount(String name) {
    return '$name で設定：変更するにはそのアカウントに切り替えてください';
  }

  @override
  String get personUsePhoto => 'この人の写真にする';

  @override
  String get personPhotoSet => '写真を設定しました';

  @override
  String get peopleMergeChoose => '残す人物を選択してください。他の人物はその人物に統合されます。';

  @override
  String get peopleMergeInto => '別の人物に統合';

  @override
  String get peopleMergeSelected => '選択した人物を統合';

  @override
  String get peopleSelect => '選択';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by はこの人を $name と呼んでいます';
  }

  @override
  String get personNameUse => 'この名前を使う';

  @override
  String get inboxTitle => '通知';

  @override
  String get inboxEmpty => '通知はありません。';

  @override
  String get inboxMarkAll => 'すべて既読にする';

  @override
  String get inboxClear => 'クリア';

  @override
  String inboxShare(String by, String name) {
    return '$by がフォルダー $name を共有しました';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by がアルバム $name を共有しました';
  }

  @override
  String get inboxNewPeople => '写真に新しい人物が見つかりました';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by が $name に写真を追加しました';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'リンク $name が開かれました';
  }

  @override
  String get twoStepChoose => 'コードの受け取り方法を選んでください。';

  @override
  String get twoStepApp => '認証アプリ';

  @override
  String get twoStepAppHint =>
      'Aegis や Google Authenticator などのアプリのコード。最も安全で、フルアクセスに必要です。';

  @override
  String get twoStepEmail => 'メール';

  @override
  String get twoStepEmailHint => 'サインインのたびにコードをメールで送ります。';

  @override
  String get twoStepEmailIntro => 'サインインのたびに、このアドレスに 6 桁のコードが送られます。';

  @override
  String get twoStepAddress => 'メールアドレス';

  @override
  String get twoStepSendCode => 'コードを送信';

  @override
  String twoStepSent(String addr) {
    return '$addr にコードを送信しました。';
  }

  @override
  String get twoStepSendAgain => '再送信';

  @override
  String twoStepLoginHint(String addr) {
    return '$addr に 6 桁のコードを送信しました。ここに入力するか、リカバリーコードを入力してください。';
  }

  @override
  String get twoStepMailWait => '少し前にコードを送信しました。メール（迷惑メールフォルダーも）を確認してください。';

  @override
  String get twoStepMailFailed =>
      'コードをメールで送信できませんでした。少ししてからやり直すか、リカバリーコードを使ってください。';

  @override
  String twoStepOnEmail(String addr) {
    return '2 段階認証はオンです。コードは $addr に送られます。';
  }

  @override
  String get twoStepFullNeedsApp =>
      'フルアクセスには認証アプリが必要です。メールのコードでは不十分です。2 段階認証をオフにして、アプリで設定し直してください。';

  @override
  String get vaultLockOnLeave => '離れるたび（毎回確認）';

  @override
  String get vaultLocksOnLeave => '離れると施錠';

  @override
  String get vaultPinTitle => 'PIN またはパターン';

  @override
  String get vaultPinOffHint => 'この端末で、このロックフォルダを専用の PIN またはパターンで開く';

  @override
  String get vaultPinOnPin => 'オン：この端末の PIN';

  @override
  String get vaultPinOnPattern => 'オン：この端末のパターン';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'パターン';

  @override
  String get vaultPinEnter => 'PIN を入力（4 桁以上）';

  @override
  String get vaultPinRepeat => 'もう一度 PIN を入力';

  @override
  String get vaultPatternDraw => 'パターンを描く（4 点以上）';

  @override
  String get vaultPatternRepeat => 'もう一度パターンを描く';

  @override
  String get vaultPinMismatch => '一致しません。もう一度お試しください。';

  @override
  String get vaultPatternTooShort => '4 点以上をつないでください。';

  @override
  String get vaultPinSetupHint =>
      'この端末のこのロックフォルダ専用です。5 回間違えると削除され、パスワードが必要になります。';

  @override
  String get vaultPinEnabled => 'PIN でのロック解除をオンにしました';

  @override
  String get vaultPinDisabled => 'PIN でのロック解除をオフにしました';

  @override
  String vaultPinWrong(int n) {
    return '違います。残り回数：$n';
  }

  @override
  String get vaultPinRemoved => '間違いが多すぎます。パスワードでロックを解除し、PIN を設定し直してください。';

  @override
  String get vaultUsePin => 'PIN を使う';

  @override
  String get vaultUsePattern => 'パターンを使う';

  @override
  String get vaultPinUnlockHint => 'PIN を入力';

  @override
  String get vaultPatternUnlockHint => 'パターンを描く';

  @override
  String get castToTv => 'テレビにキャスト';

  @override
  String get castChooseTv => 'テレビを選択';

  @override
  String get castSearching => 'テレビを検索中…';

  @override
  String get castNoneFound =>
      'テレビがまだ見つかりません。テレビの電源が入っていること、スマートフォンと同じ Wi-Fi に接続されていること、VPN がオフであることを確認してください。';

  @override
  String get castUnavailable =>
      'キャストを開始できませんでした。Google Play 開発者サービスがインストールされ、最新であることを確認してください。';

  @override
  String castShowingOn(String name) {
    return '$name に表示中';
  }

  @override
  String get castStop => 'キャストを停止';

  @override
  String get castPreparing => 'テレビ用に動画を準備中…';

  @override
  String get castUnsupported => 'このファイルはテレビに表示できません';

  @override
  String get castFailed => 'テレビに送信できませんでした';

  @override
  String get castConnectFailed => 'テレビに接続できませんでした';

  @override
  String get castPlay => '再生';

  @override
  String get castPause => '一時停止';

  @override
  String get castBack10 => '10 秒戻る';

  @override
  String get castForward10 => '10 秒進む';

  @override
  String inboxBackupFailed(String name) {
    return 'バックアップ $name に失敗しました';
  }

  @override
  String get themeColors => '色';

  @override
  String get themeHint =>
      '色はアカウントに保存され、どのブラウザーでもアプリでも同じになります。ほかの色は読みやすさが保たれるように自動で調整されます。写真の表示は暗いままです。';

  @override
  String get loginPicMenu => 'ログインページに使う';

  @override
  String get loginPicConfirm => 'アカウントがなくても、ログインページを開いたすべての人にこの写真が表示されます。';

  @override
  String get loginPicSet => '画像をログインページに設定しました';

  @override
  String get themeOwnAccent => '独自のメインカラー';

  @override
  String get themeOwnBgLight => 'ライトモードの背景';

  @override
  String get themeOwnBgDark => 'ダークモードの背景';

  @override
  String get themeNameGreen => 'グリーン';

  @override
  String get themeNameOcean => 'オーシャン';

  @override
  String get themeNameViolet => 'バイオレット';

  @override
  String get themeNameRose => 'ローズ';

  @override
  String get themeNameTerracotta => 'テラコッタ';

  @override
  String get themeNameGold => 'ゴールド';

  @override
  String get themeNameGraphite => 'グラファイト';

  @override
  String get colorHue => '色相';

  @override
  String get colorSaturation => '彩度';

  @override
  String get colorLightness => '明度';

  @override
  String get shareSaveIn => '新しい写真の保存先';

  @override
  String get shareSaveHere => 'ここに保存';

  @override
  String get shareSaveHint => 'すでにサーバーにあるものは再アップロードされません。';

  @override
  String get shareNoAlbum => 'アルバムに入れずに保存のみ';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件がサーバーにあります',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件はすでにアルバムにありました',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件は追加されませんでした',
    );
    return '$_temp0：すでにアルバムにあるか、保存先のフォルダーをアルバムの所有者が見られません。';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'このアルバムの所有者は $name さんです。$name さんが見られる写真だけが表示されるため、両方がアクセスできるフォルダーに保存してください。';
  }

  @override
  String get sharePickFolder => 'フォルダーを選択';

  @override
  String get shareOpenAlbum => 'アルバムを開く';

  @override
  String backupPhasePlaces(int done, int total) {
    return '写真の位置情報を復元しています $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return '位置情報を復元したサーバー上の写真: $count';
  }
}
