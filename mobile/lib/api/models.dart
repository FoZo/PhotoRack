// JSON models mirroring docs/API.md. All parsing is defensive: unknown or
// missing optional fields never throw.
import '../ui/palette.dart';
import 'rights.dart';

export 'rights.dart';

int? _int(Object? v) => v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);
double? _dbl(Object? v) => v is num ? v.toDouble() : null;
DateTime? _dt(Object? v) => v is String ? DateTime.tryParse(v) : null;
String _str(Object? v, [String d = '']) => v is String ? v : d;
bool _bool(Object? v) => v is bool ? v : false;
List<Map<String, dynamic>> _list(Object? v) =>
    v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : const [];

class User {
  const User({
    required this.id,
    required this.username,
    required this.displayName,
    required this.isAdmin,
    required this.totpEnabled,
    this.mfaEmail = '',
    this.quotaBytes,
    this.usedBytes = 0,
    this.groups = const [],
    this.fullAccess = false,
    this.fullAccessActive = false,
  });

  final int id;
  final String username;
  final String displayName;
  final bool isAdmin;
  final bool totpEnabled;

  /// Two-step verification by e-mail: where the codes go; empty when not used.
  final String mfaEmail;

  /// Two-step verification is on, by app or by e-mail.
  bool get hasTwoStep => totpEnabled || mfaEmail.isNotEmpty;

  /// Full-access (superuser) flag set by an administrator.
  final bool fullAccess;

  /// The flag is set AND two-factor authentication is on, i.e. actually effective.
  final bool fullAccessActive;
  final int? quotaBytes;
  final int usedBytes;
  final List<GroupRef> groups;

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: _int(j['id']) ?? 0,
        username: _str(j['username']),
        displayName: _str(j['displayName'], _str(j['username'])),
        isAdmin: _bool(j['isAdmin']),
        totpEnabled: _bool(j['totpEnabled']),
        mfaEmail: _str(j['mfaEmail']),
        quotaBytes: _int(j['quotaBytes']),
        usedBytes: _int(j['usedBytes']) ?? 0,
        groups: _list(j['groups']).map(GroupRef.fromJson).toList(),
        fullAccess: _bool(j['fullAccess']),
        fullAccessActive: _bool(j['fullAccessActive']),
      );

  /// True when the flag is set but dormant because 2FA is not enabled.
  bool get fullAccessDormant => fullAccess && !fullAccessActive;

  String get shownName => displayName.isEmpty ? username : displayName;
}

class Settings {
  const Settings({
    this.visibleExtensions,
    this.rawPairs = 'jpeg',
    this.language = '',
    this.backupFolder = 'MobileBackup',
    this.defaultView = 'timeline',
    this.theme,
  });

  /// null means "all supported extensions".
  final List<String>? visibleExtensions;
  /// Which file of a RAW + JPEG/HEIC/... pair is shown: 'jpeg', 'raw' or 'both'.
  final String rawPairs;
  final String language;
  final String backupFolder;
  final String defaultView;

  /// Colors of the interface; null on servers before 1.16.0, which cannot keep them.
  final ThemeColors? theme;

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        visibleExtensions: j['visibleExtensions'] is List
            ? (j['visibleExtensions'] as List).whereType<String>().toList()
            : null,
        rawPairs: const {'jpeg', 'raw', 'both'}.contains(j['rawPairs'])
            ? j['rawPairs'] as String
            : (j['hideRawDuplicates'] == false ? 'both' : 'jpeg'), // older servers
        language: _str(j['language'], ''),
        backupFolder: _str(j['backupFolder'], 'MobileBackup'),
        defaultView: _str(j['defaultView'], 'timeline'),
        theme: j['theme'] is Map ? ThemeColors.fromJson(j['theme']) : null,
      );

  Map<String, dynamic> toJson() => {
        'visibleExtensions': visibleExtensions,
        'hideRawDuplicates': rawPairs == 'jpeg', // read by older servers
        'rawPairs': rawPairs,
        'language': language,
        'backupFolder': backupFolder,
        'defaultView': defaultView,
        if (theme != null) 'theme': theme!.toJson(),
      };

  Settings copyWith({
    List<String>? visibleExtensions,
    bool clearExtensions = false,
    String? rawPairs,
    String? language,
    String? backupFolder,
    String? defaultView,
    ThemeColors? theme,
  }) =>
      Settings(
        visibleExtensions: clearExtensions ? null : (visibleExtensions ?? this.visibleExtensions),
        rawPairs: rawPairs ?? this.rawPairs,
        language: language ?? this.language,
        backupFolder: backupFolder ?? this.backupFolder,
        defaultView: defaultView ?? this.defaultView,
        theme: theme ?? this.theme,
      );
}

/// Result of /auth/login, /auth/login/totp.
class LoginResult {
  const LoginResult(
      {this.mfaRequired = false, this.mfaToken, this.mfaMethod = 'totp', this.sentTo = '', this.mailError = '', this.user, this.token, this.knownDevice, this.enrollmentRequired = false});

  /// Signed known-device marker (mobile only); kept across logouts and sent back on login.
  final String? knownDevice;

  final bool mfaRequired;
  final String? mfaToken;

  /// How the second step's code comes: 'totp' (the app) or 'email'.
  final String mfaMethod;

  /// With e-mail: the partly hidden address the code went to, and why it did not go (empty = sent).
  final String sentTo;
  final String mailError;
  final User? user;
  final String? token;
  final bool enrollmentRequired;

  factory LoginResult.fromJson(Map<String, dynamic> j) => LoginResult(
        mfaRequired: _bool(j['mfaRequired']),
        mfaToken: j['mfaToken'] as String?,
        mfaMethod: _str(j['mfaMethod'], 'totp'),
        sentTo: _str(j['sentTo']),
        mailError: _str(j['mailError']),
        user: j['user'] is Map ? User.fromJson((j['user'] as Map).cast<String, dynamic>()) : null,
        token: j['token'] as String?,
        knownDevice: j['knownDevice'] as String?,
        enrollmentRequired: _bool(j['enrollmentRequired']),
      );
}

class MeResult {
  const MeResult(this.user, this.enrollmentRequired, this.settings);
  final User user;
  final bool enrollmentRequired;
  final Settings settings;

  factory MeResult.fromJson(Map<String, dynamic> j) => MeResult(
        User.fromJson((j['user'] as Map).cast<String, dynamic>()),
        _bool(j['enrollmentRequired']),
        j['settings'] is Map ? Settings.fromJson((j['settings'] as Map).cast<String, dynamic>()) : const Settings(),
      );
}

class ServerInfo {
  const ServerInfo(this.name, this.version, this.require2fa,
      {this.faces = false,
      this.emailCodes = false,
      this.folderRecursive = false,
      this.commit = '',
      this.buildDate = '',
      this.apiMajor = 1,
      this.storageOk = true,
      this.serverId = '',
      this.loginPicture = ''});
  final String name;
  final String version;
  final bool require2fa;

  /// Build details and API major version (absent on servers older than 1.3.x: apiMajor 1).
  final String commit;
  final String buildDate;
  final int apiMajor;

  /// False while the server's photo library is unavailable (storage safe mode).
  final bool storageOk;

  /// `features.faces`: the ML service is configured on the server.
  final bool faces;

  /// `features.emailCodes`: two-step verification codes can be sent by e-mail (from 1.8.2).
  final bool emailCodes;

  /// `features.folderRecursive`: /browse can list a whole folder tree (from 1.11.0).
  final bool folderRecursive;

  /// The server's own id (from 1.6.0; empty before): the same at every address of the server.
  final String serverId;

  /// Version of the picture on the sign-in page (from 1.16.0), empty = none.
  final String loginPicture;

  factory ServerInfo.fromJson(Map<String, dynamic> j) {
    final f = j['features'];
    return ServerInfo(_str(j['name'], 'PhotoRack'), _str(j['version']), _bool(j['require2fa']),
        faces: f is Map && f['faces'] == true,
        emailCodes: f is Map && f['emailCodes'] == true,
        folderRecursive: f is Map && f['folderRecursive'] == true,
        commit: _str(j['commit']),
        buildDate: _str(j['buildDate']),
        apiMajor: j['apiMajor'] is int ? j['apiMajor'] as int : 1,
        storageOk: j['storageOk'] != false,
        serverId: _str(j['serverId']),
        loginPicture: _str(j['loginPicture']));
  }
}

class TotpSetup {
  const TotpSetup(this.secret, this.otpauthUrl, [this.qrPng = '']);
  final String secret;
  final String otpauthUrl;

  /// `data:image/png;base64,...` as documented in API.md (may be empty).
  final String qrPng;

  factory TotpSetup.fromJson(Map<String, dynamic> j) =>
      TotpSetup(_str(j['secret']), _str(j['otpauthUrl']), _str(j['qrPng']));
}

class SessionInfo {
  const SessionInfo({
    required this.id,
    required this.client,
    required this.deviceName,
    required this.ip,
    required this.createdAt,
    required this.lastSeenAt,
    required this.current,
    this.userAgent = '',
  });
  final String id;
  final String client;
  final String userAgent;
  final String deviceName;
  final String ip;
  final DateTime? createdAt;
  final DateTime? lastSeenAt;
  final bool current;

  factory SessionInfo.fromJson(Map<String, dynamic> j) => SessionInfo(
        id: '${j['id']}',
        client: _str(j['client']),
        deviceName: _str(j['deviceName']),
        userAgent: _str(j['userAgent']),
        ip: _str(j['ip']),
        createdAt: _dt(j['createdAt']),
        lastSeenAt: _dt(j['lastSeenAt']),
        current: _bool(j['current']),
      );
}

class Media {
  const Media({
    required this.id,
    required this.path,
    required this.name,
    required this.type,
    this.ext = '',
    this.category = 'image',
    this.mime = '',
    this.size = 0,
    this.width,
    this.height,
    this.durationMs,
    this.takenAt,
    this.modifiedAt,
    this.favorite = false,
    this.hasRaw = false,
    this.rawId,
    this.thumbVersion = '',
    this.permission = 'read',
    this.rights = Rights.readOnly,
    this.vaultId,
    this.itemId,
  });

  final int id;

  /// Set for items that live inside a vault (then [id] is a synthetic number
  /// derived from [itemId] and [itemId] is the real, string id).
  final int? vaultId;
  final String? itemId;
  bool get isVault => vaultId != null;

  /// Identity that is unique across normal media and vault items.
  String get key => isVault ? 'v$vaultId:$itemId' : '$id';

  /// Empty when the item is reachable only through an album (API: `path: null`).
  final String path;
  final String name;
  final String type;
  final String ext;
  final String category;
  final String mime;
  final int size;
  final int? width;
  final int? height;
  final int? durationMs;
  final DateTime? takenAt;
  final DateTime? modifiedAt;
  final bool favorite;
  final bool hasRaw;
  final int? rawId;
  final String thumbVersion;
  final String permission;
  final Rights rights;

  bool get isVideo => type == 'video';
  bool get hasPath => path.isNotEmpty;
  bool get isRaw => category == 'raw';
  double get aspect => (width != null && height != null && width! > 0 && height! > 0) ? width! / height! : 1.0;
  DateTime get displayDate => (takenAt ?? modifiedAt ?? DateTime.fromMillisecondsSinceEpoch(0)).toLocal();

  /// Virtual path of the containing folder ("/" for top level), empty without a path.
  String get parentPath {
    final i = path.lastIndexOf('/');
    if (path.isEmpty || i < 0) return '';
    return i == 0 ? '/' : path.substring(0, i);
  }

  factory Media.fromJson(Map<String, dynamic> j) {
    final perm = _str(j['permission'], 'read');
    return Media(
      id: _int(j['id']) ?? 0,
      path: _str(j['path']),
      name: _str(j['name']),
      type: _str(j['type'], 'image'),
      ext: _str(j['ext']),
      category: _str(j['category'], 'image'),
      mime: _str(j['mime']),
      size: _int(j['size']) ?? 0,
      width: _int(j['width']),
      height: _int(j['height']),
      durationMs: _int(j['durationMs']),
      takenAt: _dt(j['takenAt']),
      modifiedAt: _dt(j['modifiedAt']),
      favorite: _bool(j['favorite']),
      hasRaw: _bool(j['hasRaw']),
      rawId: _int(j['rawId']),
      thumbVersion: _str(j['thumbVersion']),
      permission: perm,
      rights: Rights.fromJson(j['rights'], perm),
    );
  }

  /// Builds a Media from a VaultItem (string id; paths are vault-relative or virtual).
  factory Media.fromVaultItem(Map<String, dynamic> j, {int? vaultId}) {
    final itemId = _str(j['id']);
    final vid = _int(j['vaultId']) ?? vaultId ?? 0;
    return Media(
      id: itemId.hashCode & 0x3fffffff,
      itemId: itemId,
      vaultId: vid,
      path: _str(j['path']),
      name: _str(j['name']),
      type: _str(j['type'], 'image'),
      ext: _str(j['ext']),
      category: _str(j['category'], 'image'),
      mime: _str(j['mime']),
      size: _int(j['size']) ?? 0,
      width: _int(j['width']),
      height: _int(j['height']),
      durationMs: _int(j['durationMs']),
      takenAt: _dt(j['takenAt']),
      modifiedAt: _dt(j['modifiedAt']),
      thumbVersion: _str(j['thumbVersion']),
      permission: 'write',
      rights: Rights.all,
    );
  }

  Media copyWith({bool? favorite, String? path, String? name, String? thumbVersion, DateTime? takenAt}) => Media(
        id: id,
        vaultId: vaultId,
        itemId: itemId,
        path: path ?? this.path,
        name: name ?? this.name,
        type: type,
        ext: ext,
        category: category,
        mime: mime,
        size: size,
        width: width,
        height: height,
        durationMs: durationMs,
        takenAt: takenAt ?? this.takenAt,
        modifiedAt: modifiedAt,
        favorite: favorite ?? this.favorite,
        hasRaw: hasRaw,
        rawId: rawId,
        thumbVersion: thumbVersion ?? this.thumbVersion,
        permission: permission,
        rights: rights,
      );
}

/// Reverse-geocoded place of a media item.
class Place {
  const Place({this.country = '', this.countryCode = '', this.region = '', this.city = ''});
  final String country;
  final String countryCode;
  final String region;
  final String city;

  bool get isEmpty => country.isEmpty && city.isEmpty;

  /// "Sofia, Bulgaria" style label.
  String get label => [city, country].where((e) => e.isNotEmpty).join(', ');

  factory Place.fromJson(Map<String, dynamic> j) => Place(
        country: _str(j['country']),
        countryCode: _str(j['countryCode']),
        region: _str(j['region']),
        city: _str(j['city']),
      );
}

class AlbumRef {
  const AlbumRef(this.id, this.name);
  final int id;
  final String name;
  factory AlbumRef.fromJson(Map<String, dynamic> j) => AlbumRef(_int(j['id']) ?? 0, _str(j['name']));
}

/// Normalized face box (fractions of the image).
class FaceBox {
  const FaceBox(this.x, this.y, this.width, this.height);
  final double x;
  final double y;
  final double width;
  final double height;
  factory FaceBox.fromJson(Map<String, dynamic> j) =>
      FaceBox(_dbl(j['x']) ?? 0, _dbl(j['y']) ?? 0, _dbl(j['width']) ?? 0, _dbl(j['height']) ?? 0);
}

class Face {
  const Face({required this.faceId, required this.box, this.personId, this.personName});
  final int faceId;
  final FaceBox box;
  final int? personId;
  final String? personName;
  factory Face.fromJson(Map<String, dynamic> j) => Face(
        faceId: _int(j['faceId']) ?? 0,
        box: FaceBox.fromJson(j['box'] is Map ? (j['box'] as Map).cast<String, dynamic>() : const {}),
        personId: _int(j['personId']),
        personName: j['personName'] is String && (j['personName'] as String).isNotEmpty ? j['personName'] as String : null,
      );
}

class MediaDetail {
  const MediaDetail(this.media, this.exif, this.folderPath, {this.place, this.albums = const [], this.faces = const []});
  final Media media;
  final Map<String, dynamic> exif;

  /// Null when the item is reachable only through an album.
  final String? folderPath;
  final Place? place;
  final List<AlbumRef> albums;
  final List<Face> faces;

  factory MediaDetail.fromJson(Map<String, dynamic> j) {
    final fp = j['folderPath'];
    final place = j['place'] is Map ? Place.fromJson((j['place'] as Map).cast<String, dynamic>()) : null;
    return MediaDetail(
      Media.fromJson(j),
      j['exif'] is Map ? (j['exif'] as Map).cast<String, dynamic>() : const {},
      fp is String && fp.isNotEmpty ? fp : null,
      place: place == null || place.isEmpty ? null : place,
      albums: _list(j['albums']).map(AlbumRef.fromJson).toList(),
      faces: _list(j['faces']).map(Face.fromJson).toList(),
    );
  }

  double? get latitude => _dbl(exif['latitude']);
  double? get longitude => _dbl(exif['longitude']);
  bool get hasGps => latitude != null && longitude != null;
}

class Folder {
  const Folder({
    required this.path,
    required this.name,
    this.itemCount = 0,
    this.folderCount = 0,
    this.coverId,
    this.coverThumbVersion = '',
    this.modifiedAt,
    this.permission = 'read',
    this.shared = false,
    this.rights = Rights.readOnly,
    this.vault,
    this.favorite = false,
    this.coverCustom = false,
  });
  final String path;
  final String name;

  /// The caller marked this folder as favorite.
  final bool favorite;

  /// The cover was chosen by hand (otherwise the server picks it).
  final bool coverCustom;

  /// Present for the root folder of a vault.
  final VaultRef? vault;
  bool get isVault => vault != null;
  final int itemCount;
  final int folderCount;
  final int? coverId;
  final String coverThumbVersion;
  final DateTime? modifiedAt;
  final String permission;
  final bool shared;
  final Rights rights;

  /// Traverse-only folder: no rights here, only a way down to something accessible.
  bool get traverseOnly => permission == 'none' || rights.isNone;

  factory Folder.fromJson(Map<String, dynamic> j) {
    final perm = _str(j['permission'], 'read');
    return Folder(
      path: _str(j['path']),
      name: _str(j['name']),
      itemCount: _int(j['itemCount']) ?? 0,
      folderCount: _int(j['folderCount']) ?? 0,
      coverId: _int(j['coverId']),
      coverThumbVersion: _str(j['coverThumbVersion']),
      modifiedAt: _dt(j['modifiedAt']),
      permission: perm,
      shared: _bool(j['shared']),
      rights: Rights.fromJson(j['rights'], perm),
      vault: j['vault'] is Map ? VaultRef.fromJson((j['vault'] as Map).cast<String, dynamic>()) : null,
      favorite: _bool(j['favorite']),
      coverCustom: _bool(j['coverCustom']),
    );
  }

  Folder copyWith({bool? favorite}) => Folder(
        path: path,
        name: name,
        itemCount: itemCount,
        folderCount: folderCount,
        coverId: coverId,
        coverThumbVersion: coverThumbVersion,
        modifiedAt: modifiedAt,
        permission: permission,
        shared: shared,
        rights: rights,
        vault: vault,
        favorite: favorite ?? this.favorite,
        coverCustom: coverCustom,
      );
}

/// A folder on a photo's branch whose cover the caller may set to that photo.
class CoverFolder {
  const CoverFolder({required this.path, required this.name, this.isCover = false});
  final String path;
  final String name;
  final bool isCover;
  factory CoverFolder.fromJson(Map<String, dynamic> j) => CoverFolder(path: _str(j['path']), name: _str(j['name']), isCover: _bool(j['isCover']));
}

class Breadcrumb {
  const Breadcrumb(this.name, this.path);
  final String name;
  final String path;
  factory Breadcrumb.fromJson(Map<String, dynamic> j) => Breadcrumb(_str(j['name']), _str(j['path']));
}

class BrowseResult {
  const BrowseResult({
    required this.path,
    required this.name,
    required this.permission,
    required this.breadcrumbs,
    required this.folders,
    required this.media,
    required this.total,
    this.rights = Rights.readOnly,
  });
  final String path;
  final String name;
  final String permission;
  final Rights rights;
  final List<Breadcrumb> breadcrumbs;
  final List<Folder> folders;
  final List<Media> media;
  final int total;

  bool get traverseOnly => permission == 'none';

  factory BrowseResult.fromJson(Map<String, dynamic> j) {
    final perm = _str(j['permission'], 'read');
    return BrowseResult(
      path: _str(j['path'], '/'),
      name: _str(j['name']),
      permission: perm,
      rights: Rights.fromJson(j['rights'], perm),
      breadcrumbs: _list(j['breadcrumbs']).map(Breadcrumb.fromJson).toList(),
      folders: _list(j['folders']).map(Folder.fromJson).toList(),
      media: _list(j['media']).map(Media.fromJson).toList(),
      total: _int(j['total']) ?? 0,
    );
  }
}

class TimelineBucket {
  const TimelineBucket(this.month, this.count);
  final String month;
  final int count;
  factory TimelineBucket.fromJson(Map<String, dynamic> j) => TimelineBucket(_str(j['month']), _int(j['count']) ?? 0);
}

class MediaPage {
  const MediaPage(this.media, this.total, [this.folders = const []]);
  final List<Media> media;
  final int total;

  /// Favorite folders (only filled by GET /favorites).
  final List<Folder> folders;
  factory MediaPage.fromJson(Map<String, dynamic> j) {
    final m = _list(j['media']).map(Media.fromJson).toList();
    return MediaPage(m, _int(j['total']) ?? m.length, _list(j['folders']).map(Folder.fromJson).toList());
  }
}

class Memory {
  const Memory(this.yearsAgo, this.date, this.media);
  final int yearsAgo;
  final String date;
  final List<Media> media;
  factory Memory.fromJson(Map<String, dynamic> j) =>
      Memory(_int(j['yearsAgo']) ?? 0, _str(j['date']), _list(j['media']).map(Media.fromJson).toList());
}

class TrashItem {
  const TrashItem({
    required this.id,
    required this.name,
    required this.originalPath,
    required this.isDir,
    required this.size,
    required this.deletedAt,
    this.mediaType,
  });
  final String id;
  final String name;
  final String originalPath;
  final bool isDir;
  final int size;
  final DateTime? deletedAt;
  final String? mediaType;

  factory TrashItem.fromJson(Map<String, dynamic> j) => TrashItem(
        id: _str(j['id']),
        name: _str(j['name']),
        originalPath: _str(j['originalPath']),
        isDir: _bool(j['isDir']),
        size: _int(j['size']) ?? 0,
        deletedAt: _dt(j['deletedAt']),
        mediaType: j['mediaType'] as String?,
      );
}

class PlaybackInfo {
  const PlaybackInfo(this.status, this.url, this.mime, this.progress, {this.direct = false, this.quality});
  final String status; // ready | processing | failed
  final String? url;
  final String? mime;
  final double progress;

  /// The original of a video that not every device plays: when it does not, ask for the converted copy.
  final bool direct;

  /// Which one this is (original | 1080) of a large video that can be had both as its original
  /// and as a smaller copy; null otherwise and from servers before 1.18.0.
  final String? quality;

  bool get ready => status == 'ready' && url != null;
  bool get processing => status == 'processing';

  factory PlaybackInfo.fromJson(Map<String, dynamic> j) =>
      PlaybackInfo(_str(j['status'], 'failed'), j['url'] as String?, j['mime'] as String?, _dbl(j['progress']) ?? 0,
          direct: j['direct'] == true, quality: j['quality'] as String?);
}

/// What the TV is sent for one item: a photo preview or a video, or a video still converting.
class CastLink {
  const CastLink(this.status, {this.url, this.mime, this.title = '', this.image = false, this.progress = 0, this.direct = false});
  final String status; // ready | processing
  final String? url;
  final String? mime;
  final String title;
  final bool image;
  final double progress;

  /// The original of a video browsers may not play (HEVC): the TV may still play it. When it
  /// cannot, the converted copy is asked for (castLink with convert).
  final bool direct;

  bool get ready => status == 'ready' && url != null;
  bool get processing => status == 'processing';

  /// [origin] is the address this app uses for the server: the TV is on the same network, so
  /// it is preferred over the server's own base URL.
  factory CastLink.fromJson(Map<String, dynamic> j, String origin) {
    final path = j['path'] as String?;
    return CastLink(_str(j['status'], 'failed'),
        url: path != null && path.startsWith('/') ? '$origin$path' : j['url'] as String?,
        mime: j['mime'] as String?,
        title: _str(j['title']),
        image: j['image'] == true,
        progress: _dbl(j['progress']) ?? 0,
        direct: j['direct'] == true);
  }
}

class UserRef {
  const UserRef(this.id, this.username, this.displayName);
  final int id;
  final String username;
  final String displayName;
  factory UserRef.fromJson(Map<String, dynamic> j) =>
      UserRef(_int(j['id']) ?? 0, _str(j['username']), _str(j['displayName'], _str(j['username'])));
}

class GroupRef {
  const GroupRef(this.id, this.name);
  final int id;
  final String name;
  factory GroupRef.fromJson(Map<String, dynamic> j) => GroupRef(_int(j['id']) ?? 0, _str(j['name']));
}

/// A share I created (user or group grantee, rights set).
class ShareInfo {
  const ShareInfo(this.id, this.path, this.grantee, this.rights, {this.granteeGroup});
  final int id;
  final String path;
  final UserRef? grantee;
  final GroupRef? granteeGroup;
  final Rights rights;

  bool get isGroup => granteeGroup != null;
  String get granteeName => granteeGroup?.name ?? grantee?.displayName ?? '';

  factory ShareInfo.fromJson(Map<String, dynamic> j) => ShareInfo(
        _int(j['id']) ?? 0,
        _str(j['path']),
        j['grantee'] is Map ? UserRef.fromJson((j['grantee'] as Map).cast<String, dynamic>()) : null,
        Rights.fromList(j['rights']),
        granteeGroup: j['granteeGroup'] is Map ? GroupRef.fromJson((j['granteeGroup'] as Map).cast<String, dynamic>()) : null,
      );
}

class ReceivedShare {
  const ReceivedShare(this.id, this.name, this.owner, this.permission, this.path, {this.rights = Rights.readOnly, this.viaGroup});
  final int id;
  final String name;
  final UserRef? owner;
  final String permission;
  final String path;
  final Rights rights;

  /// Set when the share reaches me through a group.
  final GroupRef? viaGroup;

  factory ReceivedShare.fromJson(Map<String, dynamic> j) {
    final perm = _str(j['permission'], 'read');
    return ReceivedShare(
      _int(j['id']) ?? 0,
      _str(j['name']),
      j['owner'] is Map ? UserRef.fromJson((j['owner'] as Map).cast<String, dynamic>()) : null,
      perm,
      _str(j['path']),
      rights: Rights.fromJson(j['rights'], perm),
      viaGroup: j['viaGroup'] is Map ? GroupRef.fromJson((j['viaGroup'] as Map).cast<String, dynamic>()) : null,
    );
  }
}

class PublicLink {
  const PublicLink(this.id, this.path, this.token, this.url, this.expiresAt, this.hasPassword, this.allowDownload, {this.albumId});
  final int id;
  final String path;
  final int? albumId;
  final String token;
  final String url;
  final DateTime? expiresAt;
  final bool hasPassword;
  final bool allowDownload;
  factory PublicLink.fromJson(Map<String, dynamic> j) => PublicLink(
        _int(j['id']) ?? 0,
        _str(j['path']),
        _str(j['token']),
        _str(j['url']),
        _dt(j['expiresAt']),
        _bool(j['hasPassword']),
        _bool(j['allowDownload']),
        albumId: _int(j['albumId']),
      );
}

class FormatCategory {
  const FormatCategory(this.key, this.extensions);
  final String key;
  final List<String> extensions;
  factory FormatCategory.fromJson(Map<String, dynamic> j) =>
      FormatCategory(_str(j['key']), (j['extensions'] is List ? (j['extensions'] as List).whereType<String>().toList() : <String>[]));
}

/// Response of POST /uploads.
class UploadInit {
  const UploadInit({required this.status, this.uploadId, this.chunkSize = 8388608, this.offset = 0, this.media, this.placed});
  final String status; // created | exists | skipped

  /// With status exists: how the server put an existing copy into the target folder
  /// (reflink | hardlink | copy); null when it was already there or not placed.
  final String? placed;
  final String? uploadId;
  final int chunkSize;
  final int offset;
  final Media? media;

  factory UploadInit.fromJson(Map<String, dynamic> j) => UploadInit(
        status: _str(j['status'], 'created'),
        uploadId: j['uploadId'] as String?,
        chunkSize: _int(j['chunkSize']) ?? 8388608,
        offset: _int(j['offset']) ?? 0,
        media: j['media'] is Map ? Media.fromJson((j['media'] as Map).cast<String, dynamic>()) : null,
        placed: j['placed'] as String?,
      );
}

/// One geotagged item from GET /map.
class MapPoint {
  const MapPoint(this.id, this.lat, this.lon, this.thumbVersion);
  final int id;
  final double lat;
  final double lon;
  final String thumbVersion;
  factory MapPoint.fromJson(Map<String, dynamic> j) =>
      MapPoint(_int(j['id']) ?? 0, _dbl(j['lat']) ?? 0, _dbl(j['lon']) ?? 0, _str(j['thumbVersion']));
}

/// City inside a [PlaceCountry] (GET /places).
class PlaceCity {
  const PlaceCity({required this.city, this.region = '', this.count = 0, this.coverId, this.coverThumbVersion = '', this.lat, this.lon});
  final String city;
  final String region;
  final int count;
  final int? coverId;
  final String coverThumbVersion;
  final double? lat;
  final double? lon;
  factory PlaceCity.fromJson(Map<String, dynamic> j) => PlaceCity(
        city: _str(j['city']),
        region: _str(j['region']),
        count: _int(j['count']) ?? 0,
        coverId: _int(j['coverId']),
        coverThumbVersion: _str(j['coverThumbVersion']),
        lat: _dbl(j['lat']),
        lon: _dbl(j['lon']),
      );
}

class PlaceCountry {
  const PlaceCountry({required this.countryCode, required this.country, this.count = 0, this.coverId, this.coverThumbVersion = '', this.lat, this.lon, this.cities = const []});
  final String countryCode;
  final String country;
  final int count;
  final int? coverId;
  final String coverThumbVersion;
  final double? lat;
  final double? lon;
  final List<PlaceCity> cities;
  factory PlaceCountry.fromJson(Map<String, dynamic> j) => PlaceCountry(
        countryCode: _str(j['countryCode']),
        country: _str(j['country']),
        count: _int(j['count']) ?? 0,
        coverId: _int(j['coverId']),
        coverThumbVersion: _str(j['coverThumbVersion']),
        lat: _dbl(j['lat']),
        lon: _dbl(j['lon']),
        cities: _list(j['cities']).map(PlaceCity.fromJson).toList(),
      );
}

class Album {
  const Album({
    required this.id,
    required this.name,
    this.description = '',
    this.owner,
    this.coverId,
    this.coverThumbVersion = '',
    this.itemCount = 0,
    this.startDate,
    this.endDate,
    this.updatedAt,
    this.permission = 'read',
    this.shared = false,
    this.folders = const [],
  });
  final int id;
  final String name;
  final String description;

  /// Linked folder sources visible to the caller.
  final List<AlbumFolder> folders;
  final UserRef? owner;
  final int? coverId;
  final String coverThumbVersion;
  final int itemCount;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? updatedAt;

  /// "owner" | "write" | "read"
  final String permission;
  final bool shared;

  bool get isOwner => permission == 'owner';
  bool get canWrite => permission == 'owner' || permission == 'write';

  factory Album.fromJson(Map<String, dynamic> j) => Album(
        id: _int(j['id']) ?? 0,
        name: _str(j['name']),
        description: _str(j['description']),
        owner: j['owner'] is Map ? UserRef.fromJson((j['owner'] as Map).cast<String, dynamic>()) : null,
        coverId: _int(j['coverId']),
        coverThumbVersion: _str(j['coverThumbVersion']),
        itemCount: _int(j['itemCount']) ?? 0,
        startDate: _dt(j['startDate']),
        endDate: _dt(j['endDate']),
        updatedAt: _dt(j['updatedAt']),
        permission: _str(j['permission'], 'read'),
        shared: _bool(j['shared']),
        folders: _list(j['folders']).map(AlbumFolder.fromJson).toList(),
      );
}

/// A folder linked to an album. [folder] is only filled by GET /albums/{id} and when not missing.
class AlbumFolder {
  const AlbumFolder({required this.id, required this.name, required this.path, this.recursive = false, this.missing = false, this.folder});
  final int id;
  final String name;
  final String path;
  final bool recursive;
  final bool missing;
  final Folder? folder;
  factory AlbumFolder.fromJson(Map<String, dynamic> j) => AlbumFolder(
        id: _int(j['id']) ?? 0,
        name: _str(j['name']),
        path: _str(j['path']),
        recursive: _bool(j['recursive']),
        missing: _bool(j['missing']),
        folder: j['folder'] is Map ? Folder.fromJson((j['folder'] as Map).cast<String, dynamic>()) : null,
      );
}

class AlbumShare {
  const AlbumShare({required this.id, this.permission = 'read', this.grantee, this.granteeGroup});
  final int id;
  final String permission;
  final UserRef? grantee;
  final GroupRef? granteeGroup;
  String get granteeName => granteeGroup?.name ?? grantee?.displayName ?? '';
  factory AlbumShare.fromJson(Map<String, dynamic> j) => AlbumShare(
        id: _int(j['id']) ?? 0,
        permission: _str(j['permission'], 'read'),
        grantee: j['grantee'] is Map ? UserRef.fromJson((j['grantee'] as Map).cast<String, dynamic>()) : null,
        granteeGroup: j['granteeGroup'] is Map ? GroupRef.fromJson((j['granteeGroup'] as Map).cast<String, dynamic>()) : null,
      );
}

/// GET /albums/{id}
class AlbumPage {
  const AlbumPage(this.album, this.media, this.total);
  final Album album;
  final List<Media> media;
  final int total;
  factory AlbumPage.fromJson(Map<String, dynamic> j) {
    final m = _list(j['media']).map(Media.fromJson).toList();
    return AlbumPage(Album.fromJson(j['album'] is Map ? (j['album'] as Map).cast<String, dynamic>() : const {}), m, _int(j['total']) ?? m.length);
  }
}

class Person {
  const Person({required this.id, this.name = '', this.faceCount = 0, this.hidden = false, this.coverFaceId, this.thumbVersion = ''});
  final int id;
  final String name;
  final int faceCount;
  final bool hidden;
  final int? coverFaceId;
  final String thumbVersion;
  bool get named => name.isNotEmpty;
  factory Person.fromJson(Map<String, dynamic> j) => Person(
        id: _int(j['id']) ?? 0,
        name: _str(j['name']),
        faceCount: _int(j['faceCount']) ?? 0,
        hidden: _bool(j['hidden']),
        coverFaceId: _int(j['coverFaceId']),
        thumbVersion: _str(j['thumbVersion']),
      );
}

/// GET /people/{id}
/// A page of GET /people: [total] people match, [unnamed] of all (named or not) have no name.
class PeopleList {
  const PeopleList(this.people, this.total, this.unnamed);
  final List<Person> people;
  final int total;
  final int unnamed;
  factory PeopleList.fromJson(Map<String, dynamic> j) {
    final p = _list(j['people']).map(Person.fromJson).toList();
    return PeopleList(p, _int(j['total']) ?? p.length, _int(j['unnamed']) ?? 0);
  }
}

/// A name another member of the user's groups gave to the same person (same faces).
class NameSuggestion {
  const NameSuggestion(this.name, this.by);
  final String name;
  final String by;
  factory NameSuggestion.fromJson(Map<String, dynamic> j) => NameSuggestion('${j['name'] ?? ''}', '${j['by'] ?? ''}');
}

class PersonPage {
  const PersonPage(this.person, this.media, this.total, [this.albums = const {}, this.nameSuggestions = const []]);
  final Person person;
  final List<Media> media;
  final int total;

  /// Only for an unnamed person, on the first page.
  final List<NameSuggestion> nameSuggestions;

  /// The albums each photo is in, by media id (only when asked for).
  final Map<int, List<AlbumRef>> albums;
  factory PersonPage.fromJson(Map<String, dynamic> j) {
    final m = _list(j['media']).map(Media.fromJson).toList();
    final albums = <int, List<AlbumRef>>{};
    if (j['albums'] is Map) {
      (j['albums'] as Map).forEach((k, v) {
        final id = int.tryParse('$k');
        if (id != null && v is List) albums[id] = [for (final a in v.whereType<Map>()) AlbumRef.fromJson(a.cast<String, dynamic>())];
      });
    }
    final names = [for (final n in _list(j['nameSuggestions'])) NameSuggestion.fromJson(n)];
    return PersonPage(Person.fromJson(j['person'] is Map ? (j['person'] as Map).cast<String, dynamic>() : const {}), m, _int(j['total']) ?? m.length, albums, names);
  }
}

/// Android part of GET /meta/app.
class AppInfo {
  const AppInfo({this.androidAvailable = false, this.version = '', this.versionCode = 0, this.size = 0, this.sha256 = '', this.url = '', this.iosUrl});
  final bool androidAvailable;
  final String version;
  final int versionCode;
  final int size;
  final String sha256;
  final String url;
  final String? iosUrl;

  factory AppInfo.fromJson(Map<String, dynamic> j) {
    final a = j['android'] is Map ? (j['android'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    final i = j['ios'] is Map ? (j['ios'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    final iosUrl = i['url'];
    return AppInfo(
      androidAvailable: _bool(a['available']),
      version: _str(a['version']),
      versionCode: _int(a['versionCode']) ?? 0,
      size: _int(a['size']) ?? 0,
      sha256: _str(a['sha256']),
      url: _str(a['url']),
      iosUrl: iosUrl is String && iosUrl.isNotEmpty ? iosUrl : null,
    );
  }
}


/// An account that can see every user's personal space (`/meta/privacy`).
class FullAccessUser {
  const FullAccessUser({required this.id, required this.username, this.displayName = '', this.active = false});
  final int id;
  final String username;
  final String displayName;

  /// False while the account has no 2FA (the flag is dormant).
  final bool active;

  factory FullAccessUser.fromJson(Map<String, dynamic> j) => FullAccessUser(
        id: _int(j['id']) ?? 0,
        username: _str(j['username']),
        displayName: _str(j['displayName']),
        active: _bool(j['active']),
      );

  String get shownName => displayName.isEmpty ? username : displayName;
}

/// Listing scopes understood by the server. `library` is reserved for effective full-access users.
class Scopes {
  static const all = 'all';
  static const personal = 'personal';
  static const shared = 'shared';
  static const library = 'library';

  /// Scope to actually send: `library` falls back to `all` unless [fullAccessActive].
  static String effective(String scope, {required bool fullAccessActive}) =>
      scope == library && !fullAccessActive ? all : scope;
}


// ---- vaults -----------------------------------------------------------------

/// `Folder.vault`: {"id":3,"locked":true}.
class VaultRef {
  const VaultRef(this.id, this.locked);
  final int id;
  final bool locked;
  factory VaultRef.fromJson(Map<String, dynamic> j) => VaultRef(_int(j['id']) ?? 0, j['locked'] is bool ? j['locked'] as bool : true);
}

class VaultJob {
  const VaultJob({required this.type, this.progress = 0, this.error});
  final String type; // encrypt | decrypt
  final double progress;
  final String? error;
  bool get failed => error != null && error!.isNotEmpty;
  factory VaultJob.fromJson(Map<String, dynamic> j) =>
      VaultJob(type: _str(j['type'], 'encrypt'), progress: _dbl(j['progress']) ?? 0, error: j['error'] is String ? j['error'] as String : null);
}

class VaultDevice {
  const VaultDevice({required this.id, required this.name, this.createdAt, this.lastUsedAt, this.pin = false});
  final String id;
  final String name;
  final DateTime? createdAt;
  final DateTime? lastUsedAt;

  /// Unlocks with a PIN or pattern on that device.
  final bool pin;
  factory VaultDevice.fromJson(Map<String, dynamic> j) =>
      VaultDevice(id: _str(j['id']), name: _str(j['name']), createdAt: _dt(j['createdAt']), lastUsedAt: _dt(j['lastUsedAt']), pin: j['pin'] == true);
}

class Vault {
  const Vault({
    required this.id,
    required this.path,
    required this.name,
    this.locked = true,
    this.autoLockMinutes = 5,
    this.createdAt,
    this.itemCount,
    this.job,
    this.plaintextFound = 0,
    this.devices = const [],
  });
  final int id;
  final String path;
  final String name;
  final bool locked;
  final int autoLockMinutes;
  final DateTime? createdAt;
  final int? itemCount;
  final VaultJob? job;
  final int plaintextFound;
  final List<VaultDevice> devices;

  bool get busy => job != null && !job!.failed;

  factory Vault.fromJson(Map<String, dynamic> j) => Vault(
        id: _int(j['id']) ?? 0,
        path: _str(j['path']),
        name: _str(j['name']),
        locked: j['locked'] is bool ? j['locked'] as bool : true,
        autoLockMinutes: _int(j['autoLockMinutes']) ?? 5,
        createdAt: _dt(j['createdAt']),
        itemCount: _int(j['itemCount']),
        job: j['job'] is Map ? VaultJob.fromJson((j['job'] as Map).cast<String, dynamic>()) : null,
        plaintextFound: _int(j['plaintextFound']) ?? 0,
        devices: _list(j['devices']).map(VaultDevice.fromJson).toList(),
      );
}

/// Response of POST /vaults.
class VaultCreated {
  const VaultCreated(this.vault, this.recoveryKey);
  final Vault vault;
  final String recoveryKey;
  factory VaultCreated.fromJson(Map<String, dynamic> j) =>
      VaultCreated(Vault.fromJson((j['vault'] as Map).cast<String, dynamic>()), _str(j['recoveryKey']));
}

/// Response of POST /vaults/{id}/devices.
class VaultDeviceKey {
  const VaultDeviceKey(this.deviceId, this.deviceKey);
  final String deviceId;
  final String deviceKey;
  factory VaultDeviceKey.fromJson(Map<String, dynamic> j) => VaultDeviceKey(_str(j['deviceId']), _str(j['deviceKey']));
}

class VaultFolder {
  const VaultFolder({required this.path, required this.name, this.itemCount = 0, this.coverId, this.coverThumbVersion = ''});
  final String path;
  final String name;
  final int itemCount;
  final String? coverId;
  final String coverThumbVersion;
  factory VaultFolder.fromJson(Map<String, dynamic> j) => VaultFolder(
        path: _str(j['path']),
        name: _str(j['name']),
        itemCount: _int(j['itemCount']) ?? 0,
        coverId: j['coverId'] == null ? null : '${j['coverId']}',
        coverThumbVersion: _str(j['coverThumbVersion']),
      );
}

class VaultBrowse {
  const VaultBrowse({required this.path, required this.name, required this.breadcrumbs, required this.folders, required this.media, required this.total});
  final String path;
  final String name;
  final List<Breadcrumb> breadcrumbs;
  final List<VaultFolder> folders;
  final List<Media> media;
  final int total;

  factory VaultBrowse.fromJson(Map<String, dynamic> j, {required int vaultId}) => VaultBrowse(
        path: _str(j['path'], '/'),
        name: _str(j['name']),
        breadcrumbs: _list(j['breadcrumbs']).map(Breadcrumb.fromJson).toList(),
        folders: _list(j['folders']).map(VaultFolder.fromJson).toList(),
        // VaultItem.path is a virtual path, but the vault fs endpoints take vault-relative paths:
        // rebuild it from the browsed folder and the file name.
        media: _list(j['media'])
            .map((e) => Media.fromVaultItem(e, vaultId: vaultId).copyWith(path: _joinRel(_str(j['path'], '/'), _str(e['name']))))
            .toList(),
        total: _int(j['total']) ?? 0,
      );

  static String _joinRel(String dir, String name) => dir == '/' || dir.isEmpty ? '/$name' : '$dir/$name';
}

/// One of the account's notifications (GET /inbox). Events of the same kind join while unread.
class InboxItem {
  const InboxItem({required this.id, required this.kind, this.data = const {}, this.count = 1, this.updatedAt, this.read = false});
  final int id;
  final String kind;
  final Map<String, dynamic> data;
  final int count;
  final DateTime? updatedAt;
  final bool read;
  factory InboxItem.fromJson(Map<String, dynamic> j) => InboxItem(
        id: _int(j['id']) ?? 0,
        kind: '${j['kind'] ?? ''}',
        data: j['data'] is Map ? (j['data'] as Map).cast<String, dynamic>() : const {},
        count: _int(j['count']) ?? 1,
        updatedAt: _dt(j['updatedAt']),
        read: j['read'] == true,
      );
}
