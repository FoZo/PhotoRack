import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/models.dart';

void main() {
  test('Media parses per API.md', () {
    final m = Media.fromJson({
      'id': 123,
      'path': '/personal/Trips/2024/IMG_1.jpg',
      'name': 'IMG_1.jpg',
      'type': 'image',
      'ext': 'jpg',
      'category': 'image',
      'mime': 'image/jpeg',
      'size': 2345678,
      'width': 4032,
      'height': 3024,
      'durationMs': null,
      'takenAt': '2024-07-01T10:22:03Z',
      'modifiedAt': '2024-07-01T10:22:03Z',
      'favorite': true,
      'hasRaw': true,
      'rawId': 124,
      'thumbVersion': 'a1b2c3d4',
      'permission': 'write',
    });
    expect(m.id, 123);
    expect(m.isVideo, false);
    expect(m.favorite, true);
    expect(m.rawId, 124);
    expect(m.rights.edit, true);
    expect(m.takenAt!.toUtc().hour, 10);
    expect(m.aspect, closeTo(4 / 3, 0.001));
    expect(m.copyWith(favorite: false).favorite, false);
  });

  test('Media tolerates missing optional fields', () {
    final m = Media.fromJson({'id': 1, 'path': '/personal/a.mp4', 'name': 'a.mp4', 'type': 'video'});
    expect(m.isVideo, true);
    expect(m.width, isNull);
    expect(m.aspect, 1.0);
    expect(m.thumbVersion, '');
  });

  test('BrowseResult and Folder', () {
    final r = BrowseResult.fromJson({
      'path': '/personal',
      'name': 'Personal',
      'permission': 'write',
      'breadcrumbs': [
        {'name': 'Personal', 'path': '/personal'}
      ],
      'folders': [
        {'path': '/personal/Trips', 'name': 'Trips', 'itemCount': 42, 'folderCount': 3, 'coverId': 5, 'coverThumbVersion': 'x', 'permission': 'write', 'shared': true}
      ],
      'media': [],
      'total': 0,
    });
    expect(r.rights.create, true);
    expect(r.breadcrumbs.single.name, 'Personal');
    expect(r.folders.single.coverId, 5);
    expect(r.folders.single.shared, true);
  });

  test('MediaDetail exif', () {
    final d = MediaDetail.fromJson({
      'id': 1,
      'path': '/personal/a.jpg',
      'name': 'a.jpg',
      'type': 'image',
      'exif': {'make': 'Apple', 'latitude': 42.69, 'longitude': 23.32, 'iso': 50},
      'folderPath': '/personal',
    });
    expect(d.latitude, 42.69);
    expect(d.folderPath, '/personal');
    expect(d.exif['make'], 'Apple');
  });

  test('Login results', () {
    final mfa = LoginResult.fromJson({'mfaRequired': true, 'mfaToken': 'abc'});
    expect(mfa.mfaRequired, true);
    expect(mfa.token, isNull);
    final ok = LoginResult.fromJson({
      'user': {'id': 1, 'username': 'alice', 'displayName': 'Alice', 'isAdmin': true, 'totpEnabled': false},
      'token': 'tok',
      'enrollmentRequired': true,
    });
    expect(ok.token, 'tok');
    expect(ok.enrollmentRequired, true);
    expect(ok.user!.isAdmin, true);
  });

  test('Settings round trip', () {
    final s = Settings.fromJson({'visibleExtensions': ['jpg', 'mp4'], 'hideRawDuplicates': false, 'language': 'en', 'backupFolder': 'Phone', 'defaultView': 'folders'});
    expect(s.visibleExtensions, ['jpg', 'mp4']);
    expect(s.rawPairs, 'both'); // an older server's "show RAW duplicates"
    expect(s.toJson()['hideRawDuplicates'], false);
    expect(Settings.fromJson({}).rawPairs, 'jpeg');
    final raw = Settings.fromJson({'rawPairs': 'raw', 'hideRawDuplicates': false});
    expect(raw.rawPairs, 'raw');
    expect(raw.toJson()['rawPairs'], 'raw');
    expect(raw.copyWith(rawPairs: 'jpeg').toJson()['hideRawDuplicates'], true);
    expect(s.copyWith(clearExtensions: true).visibleExtensions, isNull);
    expect(Settings.fromJson({'visibleExtensions': null}).visibleExtensions, isNull);
  });

  test('Playback, memories, trash, upload init', () {
    expect(PlaybackInfo.fromJson({'status': 'processing', 'progress': 0.42}).processing, true);
    expect(PlaybackInfo.fromJson({'status': 'ready', 'url': '/api/v1/media/1/video', 'mime': 'video/mp4'}).ready, true);
    final mem = Memory.fromJson({'yearsAgo': 3, 'date': '2021-12-08', 'media': [{'id': 1, 'path': '/p/a.jpg', 'name': 'a.jpg', 'type': 'image'}]});
    expect(mem.media.length, 1);
    final t = TrashItem.fromJson({'id': 't_abc', 'name': 'a.jpg', 'originalPath': '/personal/a.jpg', 'isDir': false, 'size': 5, 'deletedAt': '2024-01-01T00:00:00Z', 'mediaType': 'image'});
    expect(t.mediaType, 'image');
    final u = UploadInit.fromJson({'status': 'created', 'uploadId': 'u_1', 'chunkSize': 8388608, 'offset': 0});
    expect(u.uploadId, 'u_1');
    expect(UploadInit.fromJson({'status': 'exists', 'media': {'id': 9, 'path': '/p/x.jpg', 'name': 'x.jpg', 'type': 'image'}}).media!.id, 9);
  });

  test('Timeline buckets and pages', () {
    expect(TimelineBucket.fromJson({'month': '2024-07', 'count': 120}).count, 120);
    final p = MediaPage.fromJson({'media': [], 'total': 7});
    expect(p.total, 7);
  });

  test('ApiClient URL helpers', () {
    expect(ApiClient.normalizeServerUrl(' photos.example.com/ '), 'https://photos.example.com');
    expect(ApiClient.normalizeServerUrl('http://192.168.1.2:8080//'), 'http://192.168.1.2:8080');
    expect(ApiClient.normalizeServerUrl('https://x.org/api/v1'), 'https://x.org');
    expect(ApiClient.isInsecure('http://nas.local'), true);
    expect(ApiClient.isInsecure('https://nas.local'), false);
    final api = ApiClient(serverUrl: 'https://x.org', token: 't');
    expect(api.thumbUrl(5, 'v1'), 'https://x.org/api/v1/media/5/thumb/sm?v=v1');
    expect(api.authHeaders, {'Authorization': 'Bearer t'});
    expect(api.absoluteUrl('/api/v1/media/1/original'), 'https://x.org/api/v1/media/1/original');
  });
}
