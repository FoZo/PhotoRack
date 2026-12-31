import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'models.dart';
import 'pow.dart';

/// Parsed error envelope `{"error":{"code","message"}}`.
typedef BackupCheck = ({Set<String> existing, Set<String> elsewhere});

class ApiException implements Exception {
  ApiException(this.code, this.message, {this.status, this.retryAfter, this.extra});
  final String code;
  final String message;
  final int? status;
  final int? retryAfter;
  final Map<String, dynamic>? extra;

  bool get isUnauthorized => status == 401 || code == 'unauthorized';
  bool get isNetwork => code == 'network';

  /// 403: the server refuses this network address; works again on an allowed one.
  bool get isAddressRefused => code == 'ip_not_allowed' || code == 'ip_blocked';
  bool get isNotFound => status == 404 || code == 'not_found';
  bool get isEnrollmentRequired => code == 'mfa_enrollment_required';

  /// 423 vault_locked: the vault must be unlocked first.
  bool get isVaultLocked => status == 423 || code == 'vault_locked';
  bool get isVaultBusy => code == 'vault_busy';
  bool get isBadSecret => code == 'vault_bad_secret';

  /// 507: the server is out of disk space; retrying makes no sense.
  bool get isInsufficientStorage => status == 507 || code == 'insufficient_storage';

  /// 409 use_vault_api: the path is inside an unlocked vault; `{"vaultId"}` says which.
  bool get isUseVaultApi => code == 'use_vault_api';
  int? get vaultId {
    final x = extra;
    if (x == null) return null;
    final v = x['vaultId'] ?? (x['error'] is Map ? (x['error'] as Map)['vaultId'] : null);
    return v is num ? v.toInt() : null;
  }

  @override
  String toString() => message.isEmpty ? code : message;

  /// Builds an exception from a Dio failure, parsing the API error envelope.
  static ApiException fromDio(DioException e) {
    final res = e.response;
    if (res == null) {
      final msg = e.error is SocketException ? (e.error as SocketException).message : (e.message ?? 'network error');
      return ApiException('network', msg);
    }
    final data = res.data;
    if (data is Map && data['error'] is Map) {
      final err = (data['error'] as Map).cast<String, dynamic>();
      return ApiException(
        '${err['code'] ?? 'internal'}',
        '${err['message'] ?? ''}',
        status: res.statusCode,
        retryAfter: int.tryParse(res.headers.value('retry-after') ?? ''),
        extra: data.cast<String, dynamic>(),
      );
    }
    return ApiException('http_${res.statusCode}', res.statusMessage ?? 'HTTP ${res.statusCode}',
        status: res.statusCode,
        extra: data is Map ? data.cast<String, dynamic>() : null);
  }
}

/// Typed client for docs/API.md. One instance per server + token.
class ApiClient {
  ApiClient({required String serverUrl, this.token, this.onUnauthorized, this.onVaultLocked, this.onVaultActivity, Dio? dio})
      : origin = normalizeServerUrl(serverUrl),
        _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = '${normalizeServerUrl(serverUrl)}/api/v1'
      ..connectTimeout = const Duration(seconds: 15)
      ..receiveTimeout = const Duration(minutes: 2)
      ..sendTimeout = const Duration(minutes: 2)
      ..validateStatus = (s) => s != null && s >= 200 && s < 300;
    _dio.interceptors.add(InterceptorsWrapper(onResponse: (r, h) {
      final id = RegExp(r'/vaults/(\d+)').firstMatch(r.requestOptions.path)?.group(1);
      if (id != null) onVaultActivity?.call(int.parse(id));
      h.next(r);
    }, onRequest: (o, h) {
      final t = token;
      if (t != null && t.isNotEmpty && !o.headers.containsKey('Authorization')) {
        o.headers['Authorization'] = 'Bearer $t';
      }
      h.next(o);
    }, onError: (e, h) {
      if (e.response?.statusCode == 423) onVaultLocked?.call(e.requestOptions.path);
      if (e.response?.statusCode == 401 && token != null) {
        final p = e.requestOptions.path;
        if (!p.startsWith('/auth/login')) onUnauthorized?.call();
      }
      h.next(e);
    }));
  }

  /// Server origin without trailing slash and without `/api/v1`.
  final String origin;
  String? token;
  void Function()? onUnauthorized;

  /// Called with the vault id after every successful vault request (idle clock).
  void Function(int vaultId)? onVaultActivity;

  /// Called with the request path whenever any request answers 423 vault_locked.
  void Function(String path)? onVaultLocked;
  final Dio _dio;

  Dio get dio => _dio;

  /// Trims whitespace and trailing slashes; adds https:// when no scheme is given.
  static String normalizeServerUrl(String input) {
    var s = input.trim();
    if (s.isEmpty) return s;
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(s)) s = 'https://$s';
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    if (s.endsWith('/api/v1')) s = s.substring(0, s.length - 7);
    return s;
  }

  static bool isInsecure(String url) => url.trim().toLowerCase().startsWith('http://');

  Map<String, String> get authHeaders => token == null ? const {} : {'Authorization': 'Bearer $token'};

  String absoluteUrl(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) return pathOrUrl;
    return '$origin$pathOrUrl';
  }

  String thumbUrl(int id, String version, {String size = 'sm'}) =>
      '$origin/api/v1/media/$id/thumb/$size${version.isEmpty ? '' : '?v=$version'}';
  String originalUrl(int id, {bool download = false}) =>
      '$origin/api/v1/media/$id/original${download ? '?download=1' : ''}';
  String trashThumbUrl(String id) => '$origin/api/v1/trash/${Uri.encodeComponent(id)}/thumb';

  Future<dynamic> _send(String method, String path,
      {Map<String, dynamic>? query, Object? data, Options? options, CancelToken? cancel}) async {
    try {
      final opts = (options ?? Options()).copyWith(method: method);
      final res = await _dio.request<dynamic>(path, queryParameters: query, data: data, options: opts, cancelToken: cancel);
      return res.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Map<String, dynamic> _map(dynamic d) => (d as Map).cast<String, dynamic>();
  List<dynamic> _arr(dynamic d) => d is List ? d : const [];

  // ---- meta -----------------------------------------------------------------
  Future<ServerInfo> info() async => ServerInfo.fromJson(_map(await _send('GET', '/meta/info')));

  Future<List<FormatCategory>> formats() async {
    final d = _map(await _send('GET', '/meta/formats'));
    return _arr(d['categories']).whereType<Map>().map((e) => FormatCategory.fromJson(e.cast<String, dynamic>())).toList();
  }

  /// GET /meta/app (no auth needed): Android APK and iOS link info.
  Future<AppInfo> appInfo() async => AppInfo.fromJson(_map(await _send('GET', '/meta/app')));

  // ---- auth -----------------------------------------------------------------
  /// Signs in; when the server asks for its captcha (428) it is solved and the request repeated once.
  Future<LoginResult> login(String username, String password, String deviceName, {String? knownDevice}) async {
    Future<LoginResult> go(Map<String, dynamic>? captcha) async => LoginResult.fromJson(_map(await _send('POST', '/auth/login', data: {
          'username': username,
          'password': password,
          'client': 'mobile',
          'deviceName': deviceName,
          if (knownDevice != null && knownDevice.isNotEmpty) 'knownDevice': knownDevice,
          'captcha': ?captcha,
        })));
    try {
      return await go(null);
    } on ApiException catch (e) {
      if (e.code != 'captcha_required') rethrow;
      final answer = await solveCaptcha(e.extra?['captcha']);
      if (answer == null) rethrow;
      return go(answer);
    }
  }

  Future<LoginResult> loginTotp(String mfaToken, String code, {String? knownDevice}) async =>
      LoginResult.fromJson(_map(await _send('POST', '/auth/login/totp', data: {
        'mfaToken': mfaToken,
        'code': code,
        if (knownDevice != null && knownDevice.isNotEmpty) 'knownDevice': knownDevice,
      })));

  /// Mails a new sign-in code during the second step; returns the (partly hidden) address.
  Future<String> loginEmailResend(String mfaToken) async =>
      '${_map(await _send('POST', '/auth/login/email', data: {'mfaToken': mfaToken}))['sentTo'] ?? ''}';

  /// Two-step verification by e-mail: mails a code to [email] to confirm it.
  Future<String> emailTwoStepSetup(String password, String email) async =>
      '${_map(await _send('POST', '/auth/email-2fa/setup', data: {'password': password, 'email': email}))['sentTo'] ?? ''}';

  /// Turns it on with the mailed code; returns the recovery codes.
  Future<List<String>> emailTwoStepEnable(String code) async {
    final d = _map(await _send('POST', '/auth/email-2fa/enable', data: {'code': code}));
    return _arr(d['recoveryCodes']).map((e) => '$e').toList();
  }

  /// Mails a code to confirm turning it off or new recovery codes.
  Future<String> emailTwoStepSend() async => '${_map(await _send('POST', '/auth/email-2fa/send'))['sentTo'] ?? ''}';

  Future<void> logout() => _send('POST', '/auth/logout');
  Future<MeResult> me() async => MeResult.fromJson(_map(await _send('GET', '/auth/me')));

  Future<void> changePassword(String current, String next) =>
      _send('POST', '/auth/password', data: {'currentPassword': current, 'newPassword': next});

  Future<TotpSetup> totpSetup(String password) async =>
      TotpSetup.fromJson(_map(await _send('POST', '/auth/totp/setup', data: {'password': password})));

  Future<List<String>> totpEnable(String code) async {
    final d = _map(await _send('POST', '/auth/totp/enable', data: {'code': code}));
    return _arr(d['recoveryCodes']).map((e) => '$e').toList();
  }

  Future<void> totpDisable(String password, String code) =>
      _send('POST', '/auth/totp/disable', data: {'password': password, 'code': code});

  Future<List<String>> regenerateRecoveryCodes(String password, String code) async {
    final d = _map(await _send('POST', '/auth/totp/recovery-codes', data: {'password': password, 'code': code}));
    return _arr(d['recoveryCodes']).map((e) => '$e').toList();
  }

  Future<List<SessionInfo>> sessions() async =>
      _arr(await _send('GET', '/auth/sessions')).whereType<Map>().map((e) => SessionInfo.fromJson(e.cast<String, dynamic>())).toList();

  Future<void> revokeSession(String id) => _send('DELETE', '/auth/sessions/${Uri.encodeComponent(id)}');

  /// Signs out every session of the caller except the current one; returns how many were revoked.
  Future<int> revokeOtherSessions() async =>
      (_map(await _send('POST', '/auth/sessions/revoke-others'))['revoked'] as num?)?.toInt() ?? 0;

  // ---- settings -------------------------------------------------------------
  Future<Settings> settings() async => Settings.fromJson(_map(await _send('GET', '/me/settings')));
  /// Public address of the server's sign-in picture ([version] from [ServerInfo.loginPicture]).
  static String loginPictureUrl(String serverUrl, String version) =>
      '${normalizeServerUrl(serverUrl)}/api/v1/meta/login-picture?v=${Uri.encodeQueryComponent(version)}';

  /// Administrators: shows a photo of the library on the sign-in page.
  Future<void> setLoginPicture(int mediaId) async => _send('PUT', '/admin/login-picture', data: {'mediaId': mediaId});

  Future<Settings> updateSettings(Settings s) async =>
      Settings.fromJson(_map(await _send('PUT', '/me/settings', data: s.toJson())));

  // ---- browsing -------------------------------------------------------------
  Future<BrowseResult> browse(String path,
      {String sort = 'date', String order = 'desc', int offset = 0, int limit = 200, String? type, bool recursive = false}) async {
    return BrowseResult.fromJson(_map(await _send('GET', '/browse', query: {
      'path': path,
      'sort': sort,
      'order': order,
      'offset': offset,
      'limit': limit,
      'type': ?type,
      // the media of the folder and of every subfolder the user may read
      if (recursive) 'recursive': 'true',
    })));
  }

  Future<List<TimelineBucket>> timelineBuckets({String scope = 'all', String? type}) async {
    final d = _map(await _send('GET', '/timeline/buckets', query: {'scope': scope, 'type': ?type}));
    return _arr(d['buckets']).whereType<Map>().map((e) => TimelineBucket.fromJson(e.cast<String, dynamic>())).toList();
  }

  /// Loads a whole month, following `nextOffset` while the server pages big months.
  Future<List<Media>> timelineMonth(String month, {String scope = 'all', String? type, int pageSize = 5000}) async {
    final out = <Media>[];
    int? offset = 0;
    var guard = 0;
    while (offset != null && guard++ < 1000) {
      final d = _map(await _send('GET', '/timeline', query: {'month': month, 'scope': scope, 'type': ?type, 'offset': offset, 'limit': pageSize}));
      out.addAll(_arr(d['media']).whereType<Map>().map((e) => Media.fromJson(e.cast<String, dynamic>())));
      final next = (d['nextOffset'] as num?)?.toInt();
      offset = next != null && next > offset ? next : null;
    }
    return out;
  }

  Future<MediaPage> search({
    String? q,
    String? from,
    String? to,
    String? type,
    bool favoriteOnly = false,
    String scope = 'all',
    int offset = 0,
    int limit = 200,
    String? countryCode,
    String? city,
    int? personId,
  }) async =>
      MediaPage.fromJson(_map(await _send('GET', '/search', query: {
        if (q != null && q.isNotEmpty) 'q': q,
        'countryCode': ?countryCode,
        'city': ?city,
        'personId': ?personId,
        'from': ?from,
        'to': ?to,
        'type': ?type,
        if (favoriteOnly) 'favorite': 'true',
        'scope': scope,
        'offset': offset,
        'limit': limit,
      })));

  Future<MediaPage> favorites({int offset = 0, int limit = 200}) async =>
      MediaPage.fromJson(_map(await _send('GET', '/favorites', query: {'offset': offset, 'limit': limit})));

  Future<List<Memory>> memories() async {
    final d = _map(await _send('GET', '/memories'));
    return _arr(d['memories']).whereType<Map>().map((e) => Memory.fromJson(e.cast<String, dynamic>())).toList();
  }

  Future<List<MapPoint>> mapPoints({String scope = 'all'}) async => (await mapResult(scope: scope)).points;

  /// Points plus the `truncated` flag (more geotagged items exist than the server returns).
  Future<({List<MapPoint> points, bool truncated})> mapResult({String scope = 'all'}) async {
    final d = _map(await _send('GET', '/map', query: {'scope': scope}));
    return (
      points: _arr(d['points']).whereType<Map>().map((e) => MapPoint.fromJson(e.cast<String, dynamic>())).toList(),
      truncated: d['truncated'] == true,
    );
  }

  // ---- media ----------------------------------------------------------------
  Future<MediaDetail> mediaDetail(int id) async => MediaDetail.fromJson(_map(await _send('GET', '/media/$id')));

  /// Codecs phones decode themselves: such a video is not converted first (servers from 1.16.0).
  static const _directCodecs = 'hevc,vp9,av1';

  Future<PlaybackInfo> playback(int id, {bool direct = false, String? quality}) async =>
      PlaybackInfo.fromJson(_map(await _send('GET', '/media/$id/playback', query: {if (direct) 'direct': _directCodecs, 'quality': ?quality})));

  /// A link the TV can open for one item (Chromecast, Google TV); see docs/API.md.
  Future<CastLink> castLink(int id, {bool convert = false}) async =>
      CastLink.fromJson(_map(await _send('POST', '/media/$id/cast', query: {if (convert) 'convert': '1'})), origin);

  Future<void> setFavorite(int id, bool fav) => _send(fav ? 'PUT' : 'DELETE', '/media/$id/favorite');

  Future<void> setFolderFavorite(String path, bool fav) => _send(fav ? 'PUT' : 'DELETE', '/folders/favorite', data: {'path': path});

  /// Folders on the item's branch (nearest first) whose cover the caller may set to it.
  Future<List<CoverFolder>> coverFolders(int mediaId) async =>
      _arr(_map(await _send('GET', '/media/$mediaId/cover-folders'))['folders']).map((e) => CoverFolder.fromJson((e as Map).cast<String, dynamic>())).toList();
  Future<void> setFolderCover(String path, int mediaId) => _send('PUT', '/folders/cover', data: {'path': path, 'mediaId': mediaId});
  Future<void> clearFolderCover(String path) => _send('DELETE', '/folders/cover', query: {'path': path});

  Future<Media> editMedia(int id, List<Map<String, dynamic>> ops, {required String saveMode}) async =>
      Media.fromJson(_map(await _send('POST', '/media/$id/edit',
          data: {'saveMode': saveMode, 'ops': ops},
          options: Options(receiveTimeout: const Duration(minutes: 35), sendTimeout: const Duration(minutes: 35)))));

  Future<Media> setTakenAt(int id, DateTime takenAt) async =>
      Media.fromJson(_map(await _send('PATCH', '/media/$id', data: {'takenAt': takenAt.toUtc().toIso8601String()})));

  /// Downloads the original into [savePath].
  Future<void> downloadOriginal(int id, String savePath, {void Function(int, int)? onProgress, CancelToken? cancel}) =>
      downloadUrl(originalUrl(id, download: true), savePath, onProgress: onProgress, cancel: cancel);

  /// Downloads through dio, so the Bearer header is attached (tokens minted by logged-in users
  /// are redeemable only by their creator's session).
  Future<void> downloadUrl(String url, String savePath, {void Function(int, int)? onProgress, CancelToken? cancel}) async {
    try {
      await _dio.download(url, savePath,
          onReceiveProgress: onProgress,
          cancelToken: cancel,
          options: Options(receiveTimeout: const Duration(minutes: 30)));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  // ---- filesystem -----------------------------------------------------------
  Future<Folder> mkdir(String path) async => Folder.fromJson(_map(await _send('POST', '/fs/mkdir', data: {'path': path})));

  /// Creates [path] and any missing parents (e.g. the backup folder, which the
  /// upload endpoint requires to exist). An already existing folder is fine.
  Future<void> ensureFolder(String path) async {
    var cur = '';
    for (final seg in path.split('/').where((s) => s.isNotEmpty)) {
      cur = '$cur/$seg';
      if (cur == '/personal' || cur == '/shared') continue;
      try {
        await mkdir(cur);
      } on ApiException catch (e) {
        if (e.status != 409 && e.code != 'conflict') rethrow;
      }
    }
  }

  Future<String> rename(String path, String newName) async {
    final d = _map(await _send('POST', '/fs/rename', data: {'path': path, 'newName': newName}));
    return '${d['path']}';
  }

  Future<List<Map<String, dynamic>>> move(List<String> paths, String destination, {String conflict = 'rename'}) async =>
      _transfer('/fs/move', paths, destination, conflict);

  Future<List<Map<String, dynamic>>> copy(List<String> paths, String destination, {String conflict = 'rename'}) async =>
      _transfer('/fs/copy', paths, destination, conflict);

  Future<List<Map<String, dynamic>>> _transfer(String ep, List<String> paths, String dest, String conflict) async {
    final d = _map(await _send('POST', ep, data: {'paths': paths, 'destination': dest, 'conflict': conflict}));
    return _arr(d['results']).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }

  Future<int> delete(List<String> paths) async {
    final d = _map(await _send('POST', '/fs/delete', data: {'paths': paths}));
    return (d['trashed'] as num?)?.toInt() ?? 0;
  }

  /// Returns the absolute URL of the single-use ZIP download.
  Future<String> prepareDownload(List<String> paths, {int? albumId}) async {
    final d = _map(await _send('POST', '/fs/download', data: albumId != null ? {'albumId': albumId} : {'paths': paths}));
    return absoluteUrl('${d['url']}');
  }

  // ---- trash ----------------------------------------------------------------
  Future<List<TrashItem>> trash() async {
    final d = _map(await _send('GET', '/trash'));
    return _arr(d['items']).whereType<Map>().map((e) => TrashItem.fromJson(e.cast<String, dynamic>())).toList();
  }

  Future<int> restoreTrash(List<String> ids) async =>
      ((_map(await _send('POST', '/trash/restore', data: {'ids': ids})))['restored'] as num?)?.toInt() ?? 0;

  Future<int> purgeTrash(List<String> ids) async =>
      ((_map(await _send('POST', '/trash/purge', data: {'ids': ids})))['purged'] as num?)?.toInt() ?? 0;

  // ---- uploads --------------------------------------------------------------
  Future<UploadInit> uploadInit({
    required String directory,
    required String filename,
    required int size,
    String? relativePath,
    String? sha1,
    DateTime? modifiedAt,
    String conflict = 'rename',
    bool dedupe = false,
    bool reuse = false,
  }) async =>
      UploadInit.fromJson(_map(await _send('POST', '/uploads', data: {
        'directory': directory,
        'filename': filename,
        'size': size,
        'relativePath': ?relativePath,
        'sha1': ?sha1,
        'modifiedAt': ?modifiedAt?.toUtc().toIso8601String(),
        'conflict': conflict,
        'dedupe': dedupe,
        if (reuse) 'reuse': true,
      })));

  /// Sends one chunk; returns the new offset reported by the server.
  Future<int> uploadChunk(String uploadId, Uint8List bytes, int start, int total, {void Function(int sent)? onProgress}) async {
    final end = start + bytes.length - 1;
    final d = _map(await _send('PUT', '/uploads/${Uri.encodeComponent(uploadId)}',
        data: Stream.fromIterable([bytes]),
        options: Options(headers: {
          'Content-Range': 'bytes $start-$end/$total',
          Headers.contentLengthHeader: bytes.length,
          Headers.contentTypeHeader: 'application/octet-stream',
        })));
    return (d['offset'] as num?)?.toInt() ?? (end + 1);
  }

  Future<int> uploadOffset(String uploadId) async =>
      ((_map(await _send('GET', '/uploads/${Uri.encodeComponent(uploadId)}')))['offset'] as num?)?.toInt() ?? 0;

  Future<Media?> uploadComplete(String uploadId) async {
    final d = _map(await _send('POST', '/uploads/${Uri.encodeComponent(uploadId)}/complete'));
    if (d['vaultItem'] is Map) return Media.fromVaultItem(_map(d['vaultItem']));
    return d['media'] is Map ? Media.fromJson(_map(d['media'])) : null;
  }

  Future<void> uploadAbort(String uploadId) => _send('DELETE', '/uploads/${Uri.encodeComponent(uploadId)}');

  // ---- backup ---------------------------------------------------------------
  /// Which of [sha1s] the server already has: inside [directory] (the backup folder) on servers
  /// that can place copies, anywhere in the personal space on older ones.
  /// [BackupCheck.elsewhere]: the others the server has somewhere else and will place there.
  Future<BackupCheck> backupCheck(List<String> sha1s, {String? directory}) async {
    final d = _map(await _send('POST', '/backup/check', data: {'sha1s': sha1s, 'directory': ?directory}));
    return (existing: _arr(d['existing']).map((e) => '$e').toSet(), elsewhere: _arr(d['elsewhere']).map((e) => '$e').toSet());
  }

  /// Which of these file sizes the server has a photo of that has no place (servers 1.17.1+; older
  /// ones answer 404). See PlaceRestorer.
  Future<Set<int>> placesCheck(List<int> sizes) async =>
      _arr(_map(await _send('POST', '/backup/places/check', data: {'sizes': sizes}))['sizes']).whereType<num>().map((e) => e.toInt()).toSet();

  /// Offers the original of a photo by the hashes of its blocks, then with the blocks asked for
  /// (base64). Status: need ([blocks]), done, none.
  Future<({String status, List<int> blocks})> placesRestore({
    required int size,
    required String sha1,
    required int blockSize,
    required List<String> blocks,
    Map<String, String>? data,
  }) async {
    final d = _map(await _send('POST', '/backup/places/restore', data: {'size': size, 'sha1': sha1, 'blockSize': blockSize, 'blocks': blocks, 'data': ?data}));
    return (status: '${d['status']}', blocks: _arr(d['blocks']).whereType<num>().map((e) => e.toInt()).toList());
  }

  /// Summary of a backup run for the admin (servers 1.5.0+; older ones answer 404).
  Future<void> backupReport(Map<String, Object?> report) => _send('POST', '/backup/report', data: report);

  // ---- shares ---------------------------------------------------------------
  Future<List<UserRef>> lookupUsers(String q) async =>
      _arr(await _send('GET', '/users/lookup', query: {'q': q})).whereType<Map>().map((e) => UserRef.fromJson(e.cast<String, dynamic>())).toList();

  Future<List<ShareInfo>> shares() async =>
      _arr(await _send('GET', '/shares')).whereType<Map>().map((e) => ShareInfo.fromJson(e.cast<String, dynamic>())).toList();

  Future<List<GroupRef>> lookupGroups(String q) async =>
      _arr(await _send('GET', '/groups/lookup', query: {'q': q})).whereType<Map>().map((e) => GroupRef.fromJson(e.cast<String, dynamic>())).toList();

  /// Exactly one of [username] / [groupId] must be given.
  Future<ShareInfo> createShare(String path, Rights rights, {String? username, int? groupId}) async =>
      ShareInfo.fromJson(_map(await _send('POST', '/shares', data: {
        'path': path,
        'username': ?username,
        'groupId': ?groupId,
        'rights': forPersonalShare(rights).normalized().toList(),
      })));

  Future<ShareInfo> updateShare(int id, Rights rights) async => ShareInfo.fromJson(
      _map(await _send('PATCH', '/shares/$id', data: {'rights': forPersonalShare(rights).normalized().toList()})));

  Future<void> deleteShare(int id) => _send('DELETE', '/shares/$id');

  Future<List<ReceivedShare>> receivedShares() async =>
      _arr(await _send('GET', '/shares/received')).whereType<Map>().map((e) => ReceivedShare.fromJson(e.cast<String, dynamic>())).toList();

  // ---- public links ---------------------------------------------------------
  Future<List<PublicLink>> links() async =>
      _arr(await _send('GET', '/links')).whereType<Map>().map((e) => PublicLink.fromJson(e.cast<String, dynamic>())).toList();

  Future<PublicLink> createLink(String? path, {int? albumId, DateTime? expiresAt, String? password, bool allowDownload = true}) async =>
      PublicLink.fromJson(_map(await _send('POST', '/links', data: {
        'path': ?path,
        'albumId': ?albumId,
        'expiresAt': ?expiresAt?.toUtc().toIso8601String(),
        if (password != null && password.isNotEmpty) 'password': password,
        'allowDownload': allowDownload,
      })));

  Future<void> deleteLink(int id) => _send('DELETE', '/links/$id');

  // ---- places ---------------------------------------------------------------
  Future<List<PlaceCountry>> places({String scope = 'all'}) async {
    final d = _map(await _send('GET', '/places', query: {'scope': scope}));
    return _arr(d['countries']).whereType<Map>().map((e) => PlaceCountry.fromJson(e.cast<String, dynamic>())).toList();
  }

  // ---- albums ---------------------------------------------------------------
  Future<List<Album>> albums({String scope = 'all'}) async =>
      _arr(await _send('GET', '/albums', query: {'scope': scope})).whereType<Map>().map((e) => Album.fromJson(e.cast<String, dynamic>())).toList();

  Future<Album> createAlbum(String name, {String? description, List<int>? mediaIds}) async => Album.fromJson(_map(await _send('POST', '/albums', data: {
        'name': name,
        if (description != null && description.isNotEmpty) 'description': description,
        if (mediaIds != null && mediaIds.isNotEmpty) 'mediaIds': mediaIds,
      })));

  Future<AlbumPage> album(int id, {int offset = 0, int limit = 200, String order = 'asc'}) async =>
      AlbumPage.fromJson(_map(await _send('GET', '/albums/$id', query: {'offset': offset, 'limit': limit, 'order': order})));

  Future<Album> updateAlbum(int id, {String? name, String? description, int? coverId}) async =>
      Album.fromJson(_map(await _send('PATCH', '/albums/$id', data: {'name': ?name, 'description': ?description, 'coverId': ?coverId})));

  Future<void> deleteAlbum(int id) => _send('DELETE', '/albums/$id');

  Future<int> addToAlbum(int id, List<int> mediaIds) async =>
      (_map(await _send('POST', '/albums/$id/items', data: {'mediaIds': mediaIds}))['added'] as num?)?.toInt() ?? 0;

  Future<AlbumFolder> addAlbumFolder(int id, String path, {bool recursive = false}) async =>
      AlbumFolder.fromJson(_map(await _send('POST', '/albums/$id/folders', data: {'path': path, 'recursive': recursive})));

  Future<void> removeAlbumFolder(int id, int sourceId) => _send('DELETE', '/albums/$id/folders/$sourceId');

  /// Snapshot: adds the media currently in [paths] as explicit items. Returns the number added.
  Future<int> addFolderItems(int id, List<String> paths, {bool recursive = false}) async =>
      (_map(await _send('POST', '/albums/$id/folder-items', data: {'paths': paths, 'recursive': recursive}))['added'] as num?)?.toInt() ?? 0;

  Future<int> removeFromAlbum(int id, List<int> mediaIds) async =>
      (_map(await _send('POST', '/albums/$id/items/remove', data: {'mediaIds': mediaIds}))['removed'] as num?)?.toInt() ?? 0;

  Future<List<AlbumShare>> albumShares(int id) async =>
      _arr(await _send('GET', '/albums/$id/shares')).whereType<Map>().map((e) => AlbumShare.fromJson(e.cast<String, dynamic>())).toList();

  Future<AlbumShare> createAlbumShare(int id, String permission, {String? username, int? groupId}) async =>
      AlbumShare.fromJson(_map(await _send('POST', '/albums/$id/shares', data: {'username': ?username, 'groupId': ?groupId, 'permission': permission})));

  Future<AlbumShare> updateAlbumShare(int id, int shareId, String permission) async =>
      AlbumShare.fromJson(_map(await _send('PATCH', '/albums/$id/shares/$shareId', data: {'permission': permission})));

  Future<void> deleteAlbumShare(int id, int shareId) => _send('DELETE', '/albums/$id/shares/$shareId');

  // ---- privacy --------------------------------------------------------------
  /// Accounts that can see every user's personal space (any authenticated user may ask).
  Future<List<FullAccessUser>> privacy() async {
    final d = _map(await _send('GET', '/meta/privacy'));
    return _arr(d['fullAccessUsers']).whereType<Map>().map((e) => FullAccessUser.fromJson(e.cast<String, dynamic>())).toList();
  }

  // ---- people ---------------------------------------------------------------
  Future<List<Person>> people({bool includeHidden = false, bool namedOnly = false, String? scope}) async {
    final d = _map(await _send('GET', '/people', query: {if (includeHidden) 'hidden': 'true', if (namedOnly) 'named': 'true', if (scope == 'library') 'scope': 'library'}));
    return _arr(d['people']).whereType<Map>().map((e) => Person.fromJson(e.cast<String, dynamic>())).toList();
  }

  /// [order] 'asc' lists the oldest first; [albums] adds the albums each photo is in.
  /// One page of the people list; [named] lists only the named people.
  Future<PeopleList> peoplePage({bool includeHidden = false, bool named = false, String? scope, int offset = 0, int limit = 60}) async => PeopleList.fromJson(_map(await _send('GET', '/people',
      query: {if (includeHidden) 'hidden': 'true', if (named) 'named': 'true', if (scope == 'library') 'scope': 'library', 'offset': offset, 'limit': limit})));

  Future<PersonPage> person(int id, {int offset = 0, int limit = 200, String? scope, String? order, bool albums = false}) async => PersonPage.fromJson(_map(await _send('GET', '/people/$id',
      query: {'offset': offset, 'limit': limit, if (scope == 'library') 'scope': 'library', 'order': ?order, if (albums) 'albums': '1'})));

  Future<Person> updatePerson(int id, {String? name, bool? hidden, int? coverFaceId}) async =>
      Person.fromJson(_map(await _send('PATCH', '/people/$id', data: {'name': ?name, 'hidden': ?hidden, 'coverFaceId': ?coverFaceId})));

  /// People who may be the same person as [id], most similar first.
  Future<List<Person>> similarPeople(int id, {String? scope}) async {
    final d = _map(await _send('GET', '/people/$id/similar', query: {if (scope == 'library') 'scope': 'library'}));
    return _arr(d['people']).whereType<Map>().map((e) => Person.fromJson(e.cast<String, dynamic>())).toList();
  }

  Future<List<InboxItem>> inbox({int limit = 100}) async =>
      [for (final j in ((_map(await _send('GET', '/inbox', query: {'limit': limit}))['items'] as List?) ?? const []).whereType<Map>()) InboxItem.fromJson(j.cast<String, dynamic>())];

  Future<int> inboxUnread() async => (_map(await _send('GET', '/inbox/unread'))['unread'] as num?)?.toInt() ?? 0;

  /// Marks the given notifications, or all of them, as read.
  Future<void> inboxRead({List<int>? ids, bool all = false}) async => _send('POST', '/inbox/read', data: all ? {'all': true} : {'ids': ids ?? const []});

  Future<void> inboxClear() async => _send('DELETE', '/inbox');

  /// Remembers that [id] and [other] are different persons.
  Future<void> notSamePerson(int id, int other) async => _send('POST', '/people/$id/not-same', data: {'personId': other});

  Future<Person> mergePeople(int id, List<int> sourceIds) async =>
      Person.fromJson(_map(await _send('POST', '/people/$id/merge', data: {'sourceIds': sourceIds})));

  Future<List<Face>> mediaFaces(int mediaId) async =>
      _arr(await _send('GET', '/media/$mediaId/faces')).whereType<Map>().map((e) => Face.fromJson(e.cast<String, dynamic>())).toList();

  /// Reassigns a face: exactly one of [personId], [newPersonName]; [unassign] clears it.
  Future<Face> assignFace(int faceId, {int? personId, String? newPersonName, bool unassign = false}) async =>
      Face.fromJson(_map(await _send('PATCH', '/faces/$faceId', data: unassign ? {'personId': null} : {'personId': ?personId, 'newPersonName': ?newPersonName})));

  // ---- vaults ---------------------------------------------------------------
  String _v(int id) => '/vaults/$id';

  Future<List<Vault>> vaults() async =>
      _arr(await _send('GET', '/vaults')).whereType<Map>().map((e) => Vault.fromJson(e.cast<String, dynamic>())).toList();

  Future<VaultCreated> createVault(String path, String password, {int autoLockMinutes = 5}) async => VaultCreated.fromJson(_map(
      await _send('POST', '/vaults', data: {'path': path, 'password': password, 'autoLockMinutes': autoLockMinutes})));

  /// Exactly one of [password], [recoveryKey] or ([deviceId] + [deviceKey]).
  Future<Vault> unlockVault(int id, {String? password, String? recoveryKey, String? deviceId, String? deviceKey, String? pin}) async =>
      Vault.fromJson(_map(await _send('POST', '${_v(id)}/unlock', data: {
        'password': ?password,
        'recoveryKey': ?recoveryKey,
        'deviceId': ?deviceId,
        'deviceKey': ?deviceKey,
        'pin': ?pin,
      })));

  Future<Vault> lockVault(int id) async => Vault.fromJson(_map(await _send('POST', '${_v(id)}/lock')));

  Future<Vault> updateVault(int id, {required int autoLockMinutes}) async =>
      Vault.fromJson(_map(await _send('PATCH', _v(id), data: {'autoLockMinutes': autoLockMinutes})));

  /// Exactly one of [currentPassword] / [recoveryKey].
  Future<void> changeVaultPassword(int id, String newPassword, {String? currentPassword, String? recoveryKey}) =>
      _send('POST', '${_v(id)}/password', data: {'currentPassword': ?currentPassword, 'recoveryKey': ?recoveryKey, 'newPassword': newPassword});

  Future<String> rotateVaultRecoveryKey(int id, String password) async =>
      '${_map(await _send('POST', '${_v(id)}/recovery-key', data: {'password': password}))['recoveryKey']}';

  /// The vault password is required to enroll a device (re-verified by the server).
  /// With [pin] the device also needs that PIN (or pattern secret) to unlock.
  Future<VaultDeviceKey> enrollVaultDevice(int id, String name, String password, {String? pin}) async =>
      VaultDeviceKey.fromJson(_map(await _send('POST', '${_v(id)}/devices', data: {'name': name, 'password': password, 'pin': ?pin})));

  /// Needs an unlocked session, or the vault [password] (423 vault_locked otherwise).
  Future<void> revokeVaultDevice(int id, String deviceId, {String? password}) =>
      _send('DELETE', '${_v(id)}/devices/${Uri.encodeComponent(deviceId)}', data: password == null ? null : {'password': password});

  Future<Vault> decryptVault(int id, String password) async =>
      Vault.fromJson(_map(await _send('POST', '${_v(id)}/decrypt', data: {'password': password})));

  Future<void> deleteVault(int id, String password) => _send('DELETE', _v(id), data: {'password': password});

  Future<Vault> encryptPlaintext(int id) async => Vault.fromJson(_map(await _send('POST', '${_v(id)}/encrypt-plaintext')));

  Future<VaultBrowse> vaultBrowse(int id, String path, {String sort = 'date', String order = 'desc', String? type, int offset = 0, int limit = 200}) async =>
      VaultBrowse.fromJson(
          _map(await _send('GET', '${_v(id)}/browse',
              query: {'path': path, 'sort': sort, 'order': order, 'type': ?type, 'offset': offset, 'limit': limit})),
          vaultId: id);

  String vaultItemUrl(Media m, String tail) => '$origin/api/v1/vaults/${m.vaultId}/items/${Uri.encodeComponent(m.itemId ?? '')}/$tail';

  Future<MediaDetail> vaultItemDetail(Media m) async {
    final j = _map(await _send('GET', '/vaults/${m.vaultId}/items/${Uri.encodeComponent(m.itemId ?? '')}'));
    return MediaDetail(Media.fromVaultItem(j, vaultId: m.vaultId), j['exif'] is Map ? (j['exif'] as Map).cast<String, dynamic>() : const {}, null);
  }

  Future<PlaybackInfo> vaultPlayback(Media m, {bool direct = false, String? quality}) async => PlaybackInfo.fromJson(_map(
      await _send('GET', '/vaults/${m.vaultId}/items/${Uri.encodeComponent(m.itemId ?? '')}/playback',
          query: {if (direct) 'direct': _directCodecs, 'quality': ?quality})));

  Future<Media> editVaultItem(Media m, List<Map<String, dynamic>> ops, {required String saveMode}) async => Media.fromVaultItem(
      _map(await _send('POST', '/vaults/${m.vaultId}/items/${Uri.encodeComponent(m.itemId ?? '')}/edit',
          data: {'saveMode': saveMode, 'ops': ops},
          options: Options(receiveTimeout: const Duration(minutes: 35), sendTimeout: const Duration(minutes: 35)))),
      vaultId: m.vaultId);

  Future<void> vaultMkdir(int id, String path) => _send('POST', '${_v(id)}/fs/mkdir', data: {'path': path});

  Future<String> vaultRename(int id, String path, String newName) async =>
      '${_map(await _send('POST', '${_v(id)}/fs/rename', data: {'path': path, 'newName': newName}))['path']}';

  Future<List<Map<String, dynamic>>> vaultMove(int id, List<String> paths, String destination, {String conflict = 'rename'}) async {
    final d = _map(await _send('POST', '${_v(id)}/fs/move', data: {'paths': paths, 'destination': destination, 'conflict': conflict}));
    return _arr(d['results']).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }

  /// Copy inside the vault (not in the documented contract yet; see docs/API.md note).
  Future<List<Map<String, dynamic>>> vaultCopy(int id, List<String> paths, String destination, {String conflict = 'rename'}) async {
    final d = _map(await _send('POST', '${_v(id)}/fs/copy', data: {'paths': paths, 'destination': destination, 'conflict': conflict}));
    return _arr(d['results']).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }

  /// Permanent: vault deletes bypass the trash.
  Future<void> vaultDelete(int id, List<String> paths) => _send('POST', '${_v(id)}/fs/delete', data: {'paths': paths});

  /// How many files one import request carries: encrypting takes long, and one request for a large
  /// selection runs into timeouts and says nothing until its end.
  static const vaultImportBatch = 10;

  /// Encrypts [paths] into the vault, a few per request. When a later request fails, the paths not
  /// done come back as errors with its code; [stop] ends it after the current request.
  Future<List<Map<String, dynamic>>> vaultImport(int id, List<String> paths,
      {required String mode, String? into, void Function(double done)? onProgress, bool Function()? stop}) async {
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < paths.length; i += vaultImportBatch) {
      if (stop?.call() ?? false) break;
      final end = i + vaultImportBatch < paths.length ? i + vaultImportBatch : paths.length;
      try {
        final d = _map(await _send('POST', '${_v(id)}/import',
            data: {'paths': paths.sublist(i, end), 'mode': mode, 'into': ?into},
            options: Options(receiveTimeout: const Duration(minutes: 35)))); // a large video
        out.addAll(_arr(d['results']).whereType<Map>().map((e) => e.cast<String, dynamic>()));
      } on ApiException catch (e) {
        if (i == 0) rethrow;
        out.addAll([for (final p in paths.skip(i)) {'path': p, 'error': e.message, 'errorCode': e.code}]);
        break;
      }
      onProgress?.call(end / paths.length);
    }
    return out;
  }

  Future<List<Map<String, dynamic>>> vaultExport(int id, List<String> items, String destination, {required String mode}) async {
    final d = _map(await _send('POST', '${_v(id)}/export', data: {'items': items, 'destination': destination, 'mode': mode}));
    return _arr(d['results']).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }

  Future<String> vaultPrepareDownload(int id, List<String> items) async =>
      absoluteUrl('${_map(await _send('POST', '${_v(id)}/download', data: {'items': items}))['url']}');

  // ---- media helpers that also work for vault items ---------------------------
  String thumbUrlFor(Media m, {String size = 'sm'}) => m.isVault
      ? '${vaultItemUrl(m, 'thumb/$size')}${m.thumbVersion.isEmpty ? '' : '?v=${m.thumbVersion}'}'
      : thumbUrl(m.id, m.thumbVersion, size: size);

  String originalUrlFor(Media m, {bool download = false}) =>
      m.isVault ? '${vaultItemUrl(m, 'original')}${download ? '?download=1' : ''}' : originalUrl(m.id, download: download);

  /// [direct]: the original is fine too when phones usually play it, see [PlaybackInfo.direct].
  /// [quality]: `1080` for the smaller copy of a large video, `auto` for it only when it is ready.
  Future<PlaybackInfo> playbackFor(Media m, {bool direct = false, String? quality}) =>
      m.isVault ? vaultPlayback(m, direct: direct, quality: quality) : playback(m.id, direct: direct, quality: quality);

  Future<MediaDetail> detailFor(Media m) => m.isVault ? vaultItemDetail(m) : mediaDetail(m.id);

  Future<Media> editFor(Media m, List<Map<String, dynamic>> ops, {required String saveMode}) =>
      m.isVault ? editVaultItem(m, ops, saveMode: saveMode) : editMedia(m.id, ops, saveMode: saveMode);

  String personThumbUrl(int id, String version) => '$origin/api/v1/people/$id/thumb${version.isEmpty ? '' : '?v=$version'}';
}
