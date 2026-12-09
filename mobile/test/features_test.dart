import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/features/places/map_cluster.dart';
import 'package:photorack/features/timeline/timeline_layout.dart';
import 'package:photorack/features/update/update_logic.dart';
import 'package:photorack/features/viewer/viewer_logic.dart';
import 'package:photorack/l10n/app_localizations_bg.dart';
import 'package:photorack/l10n/app_localizations_en.dart';
import 'package:photorack/ui/actions.dart';
import 'package:photorack/ui/common.dart';

Media _m(int id, String takenAt, {String type = 'image', Map<String, dynamic>? extra}) => Media.fromJson({
      'id': id,
      'path': '/personal/$id.jpg',
      'name': '$id.jpg',
      'type': type,
      'takenAt': takenAt,
      ...?extra,
    });

void main() {
  group('rights', () {
    test('object, fallback and list forms', () {
      final r = Rights.fromJson({'read': true, 'create': true, 'edit': false, 'move': false, 'delete': false, 'share': false});
      expect(r.create, true);
      expect(r.delete, false);
      expect(Rights.fromJson(null, 'write'), Rights.all);
      expect(Rights.fromJson(null, 'read'), Rights.readOnly);
      expect(Rights.fromJson(null, 'none').isNone, true);
      expect(Rights.fromList(['read', 'edit']).toList(), ['read', 'edit']);
    });

    test('presets and normalization', () {
      expect(RightsPreset.contributor.rights.toList(), ['read', 'create']);
      expect(Rights.fromList(['create']).normalized().read, true);
      expect(Rights.none.normalized().read, false);
      expect(forPersonalShare(RightsPreset.manager.rights).share, false);
      expect(RightsPreset.editor.rights.presetKey, 'editor');
      expect(const Rights(read: true, delete: true).presetKey, 'custom');
    });

    test('Media/Folder derive rights and traverse-only', () {
      final f = Folder.fromJson({'path': '/shared/A', 'name': 'A', 'permission': 'none', 'rights': {'read': false}});
      expect(f.traverseOnly, true);
      final w = Folder.fromJson({'path': '/personal/A', 'name': 'A', 'permission': 'write'});
      expect(w.rights.delete, true);
      expect(w.traverseOnly, false);
      final b = BrowseResult.fromJson({'path': '/shared', 'permission': 'none', 'folders': [], 'media': []});
      expect(b.traverseOnly, true);
    });

    test('selection capabilities follow every item', () {
      final ro = _m(1, '2024-01-01T00:00:00Z', extra: {'rights': {'read': true}});
      final mv = _m(2, '2024-01-01T00:00:00Z', extra: {'rights': {'read': true, 'move': true, 'delete': true}});
      expect(SelectionCaps.of([mv]).delete, true);
      expect(SelectionCaps.of([mv, ro]).delete, false);
      expect(SelectionCaps.of([mv, ro]).copy, true);
      final albumOnly = Media.fromJson({'id': 3, 'path': null, 'name': 'x.jpg', 'type': 'image', 'permission': 'read'});
      expect(albumOnly.hasPath, false);
      expect(SelectionCaps.of([albumOnly]).copy, false);
    });
  });

  group('models', () {
    test('MediaDetail with place, albums, faces and null folderPath', () {
      final d = MediaDetail.fromJson({
        'id': 1,
        'path': null,
        'name': 'a.jpg',
        'type': 'image',
        'folderPath': null,
        'exif': {'latitude': 42.69, 'longitude': 23.32},
        'place': {'country': 'Bulgaria', 'countryCode': 'BG', 'region': 'Sofia-Capital', 'city': 'Sofia'},
        'albums': [
          {'id': 5, 'name': 'Best'}
        ],
        'faces': [
          {'faceId': 91, 'box': {'x': 0.4, 'y': 0.2, 'width': 0.1, 'height': 0.14}, 'personId': null, 'personName': null}
        ],
        'unknown': 1,
      });
      expect(d.folderPath, isNull);
      expect(d.media.path, '');
      expect(d.place!.label, 'Sofia, Bulgaria');
      expect(d.hasGps, true);
      expect(d.albums.single.name, 'Best');
      expect(d.faces.single.box.width, closeTo(0.1, 1e-9));
      expect(d.faces.single.personId, isNull);
      expect(MediaDetail.fromJson({'id': 2, 'name': 'b', 'type': 'image', 'place': null}).place, isNull);
    });

    test('shares with groups and received via group', () {
      final s = ShareInfo.fromJson({
        'id': 7,
        'path': '/personal/Trips',
        'rights': ['read', 'create'],
        'granteeType': 'group',
        'grantee': null,
        'granteeGroup': {'id': 2, 'name': 'Family'},
      });
      expect(s.isGroup, true);
      expect(s.granteeName, 'Family');
      expect(s.rights.create, true);
      final r = ReceivedShare.fromJson({
        'id': 3,
        'name': 'Trips (alice)',
        'owner': {'id': 1, 'username': 'alice', 'displayName': 'Alice'},
        'rights': {'read': true, 'create': true, 'edit': false, 'move': false, 'delete': false, 'share': false},
        'permission': 'write',
        'path': '/with-me/3',
        'viaGroup': {'id': 2, 'name': 'Family'},
      });
      expect(r.viaGroup!.name, 'Family');
      expect(r.rights.edit, false);
      expect(ReceivedShare.fromJson({'id': 1, 'name': 'x', 'permission': 'read', 'path': '/with-me/1'}).viaGroup, isNull);
    });

    test('Album, AlbumShare, Person, Places, AppInfo, ServerInfo', () {
      final a = Album.fromJson({'id': 5, 'name': 'A', 'permission': 'write', 'itemCount': 4, 'owner': {'id': 1, 'username': 'j'}, 'startDate': null});
      expect(a.canWrite, true);
      expect(a.isOwner, false);
      expect(AlbumShare.fromJson({'id': 1, 'permission': 'read', 'granteeGroup': {'id': 2, 'name': 'G'}}).granteeName, 'G');
      final p = Person.fromJson({'id': 12, 'name': 'Maria', 'faceCount': 87, 'hidden': false, 'coverFaceId': 91, 'thumbVersion': 'c0'});
      expect(p.named, true);
      expect(Person.fromJson({'id': 1}).named, false);
      final c = PlaceCountry.fromJson({
        'countryCode': 'BG',
        'country': 'Bulgaria',
        'count': 120,
        'cities': [
          {'city': 'Sofia', 'region': 'Sofia-Capital', 'count': 80, 'coverId': 7, 'lat': 42.69, 'lon': 23.32}
        ]
      });
      expect(c.cities.single.count, 80);
      final info = AppInfo.fromJson({
        'android': {'available': true, 'version': '1.2.0', 'versionCode': 12, 'size': 100, 'sha256': 'ab', 'url': '/download/photorack.apk'},
        'ios': {'url': null},
      });
      expect(info.versionCode, 12);
      expect(info.iosUrl, isNull);
      expect(AppInfo.fromJson({}).androidAvailable, false);
      expect(ServerInfo.fromJson({'name': 'PF', 'version': '1', 'features': {'faces': true}}).faces, true);
      expect(ServerInfo.fromJson({'name': 'PF'}).faces, false);
    });
  });

  group('error mapping', () {
    final bg = AppLocalizationsBg();
    final en = AppLocalizationsEn();
    test('known codes never show the raw English message', () {
      for (final code in ['bad_request', 'unauthorized', 'mfa_required', 'mfa_enrollment_required', 'forbidden', 'not_found', 'conflict', 'too_many_requests', 'payload_too_large', 'unsupported_type', 'quota_exceeded', 'internal', 'network']) {
        final e = ApiException(code, 'RAW ENGLISH MESSAGE', retryAfter: 5);
        expect(apiErrorMessage(bg, e), isNot(contains('RAW ENGLISH')), reason: code);
        expect(apiErrorMessage(bg, e), isNotEmpty);
        expect(apiErrorMessage(en, e), isNot(contains('RAW ENGLISH')));
      }
      expect(apiErrorMessage(bg, ApiException('forbidden', 'x')), bg.errForbidden);
      expect(apiErrorMessage(bg, ApiException('weird_code', 'x', status: 503)), bg.errInternal);
      expect(apiErrorMessage(bg, ApiException('weird_code', 'x')), bg.errGeneric);
    });
  });

  group('timeline zoom', () {
    test('zoom navigation clamps', () {
      expect(nextZoom(TimelineZoom.days, 1), TimelineZoom.months);
      expect(nextZoom(TimelineZoom.months, 1), TimelineZoom.years);
      expect(nextZoom(TimelineZoom.years, 1), TimelineZoom.years);
      expect(nextZoom(TimelineZoom.years, -1), TimelineZoom.months);
      expect(nextZoom(TimelineZoom.days, -1), TimelineZoom.days);
      expect(TimelineZoom.parse('bogus'), TimelineZoom.days);
    });

    final buckets = [const TimelineBucket('2024-07', 3), const TimelineBucket('2024-06', 2), const TimelineBucket('2023-12', 1)];
    final months = {
      '2024-07': [_m(1, '2024-07-02T10:00:00Z'), _m(2, '2024-07-02T09:00:00Z'), _m(3, '2024-07-01T09:00:00Z')],
      '2024-06': [_m(4, '2024-06-15T09:00:00Z'), _m(5, '2024-06-14T09:00:00Z')],
      '2023-12': [_m(6, '2023-12-31T12:00:00Z')],
    };

    test('counts by year', () {
      expect(countsByYear(buckets), {'2024': 5, '2023': 1});
      expect(yearOfMonth('2024-07'), '2024');
    });

    test('days layout has month and day headers', () {
      final l = buildLayout(buckets: buckets, months: months, columns: 4, cell: 100, zoom: TimelineZoom.days);
      expect(l.rows.whereType<MonthHeaderRow>().length, 3);
      expect(l.rows.whereType<DayHeaderRow>().length, greaterThanOrEqualTo(3));
      expect(l.rows.whereType<YearHeaderRow>(), isEmpty);
    });

    test('months layout has no day headers', () {
      final l = buildLayout(buckets: buckets, months: months, columns: 5, cell: 100, zoom: TimelineZoom.months);
      expect(l.rows.whereType<MonthHeaderRow>().length, 3);
      expect(l.rows.whereType<DayHeaderRow>(), isEmpty);
      expect(l.rows.whereType<MediaRowData>().length, 3);
    });

    test('years layout has one header per year', () {
      final l = buildLayout(buckets: buckets, months: months, columns: 7, cell: 50, zoom: TimelineZoom.years);
      final years = l.rows.whereType<YearHeaderRow>().toList();
      expect(years.map((e) => e.year), ['2024', '2023']);
      expect(years.first.count, 5);
      expect(l.rows.whereType<MonthHeaderRow>(), isEmpty);
      expect(l.rows.whereType<DayHeaderRow>(), isEmpty);
    });

    test('columns per zoom', () {
      expect(columnsForZoom(TimelineZoom.days, 4), 4);
      expect(columnsForZoom(TimelineZoom.years, 3), 7);
      expect(columnsForZoom(TimelineZoom.months, 4), 5);
    });
  });

  group('update comparison', () {
    test('only newer server versionCode offers an update', () {
      expect(isUpdateAvailable(serverAvailable: true, serverVersionCode: 12, installedVersionCode: 11), true);
      expect(isUpdateAvailable(serverAvailable: true, serverVersionCode: 11, installedVersionCode: 11), false);
      expect(isUpdateAvailable(serverAvailable: true, serverVersionCode: 10, installedVersionCode: 11), false);
      expect(isUpdateAvailable(serverAvailable: false, serverVersionCode: 99, installedVersionCode: 1), false);
      expect(parseBuildNumber('12'), 12);
      expect(parseBuildNumber(''), 0);
      expect(parseBuildNumber(null), 0);
    });
  });

  group('slideshow logic', () {
    test('images use the interval, videos wait for the end', () {
      expect(slideshowDelay(_m(1, '2024-01-01T00:00:00Z'), 3), const Duration(seconds: 3));
      expect(slideshowDelay(_m(1, '2024-01-01T00:00:00Z'), 10), const Duration(seconds: 10));
      expect(slideshowDelay(_m(1, '2024-01-01T00:00:00Z'), 7), const Duration(seconds: 5));
      expect(slideshowDelay(_m(2, '2024-01-01T00:00:00Z', type: 'video'), 5), isNull);
    });

    test('end of list stops only when exhausted', () {
      expect(slideshowStep(atEnd: false, exhausted: true), SlideStep.advance);
      expect(slideshowStep(atEnd: true, exhausted: false), SlideStep.advance);
      expect(slideshowStep(atEnd: true, exhausted: true), SlideStep.stop);
    });

    test('zoom factor and paging threshold', () {
      expect(nextZoomFactor(1, 1), 1.5);
      expect(nextZoomFactor(1, -1), 1.0);
      expect(nextZoomFactor(7, 1), 8.0);
      expect(shouldLoadMore(95, 100), true);
      expect(shouldLoadMore(10, 100), false);
    });
  });

  group('map clustering', () {
    test('nearby points merge at low zoom and split at high zoom', () {
      final pts = [const MapPoint(1, 42.6900, 23.3200, ''), const MapPoint(2, 42.6901, 23.3201, ''), const MapPoint(3, 48.85, 2.35, '')];
      final low = clusterPoints(pts, 4);
      expect(low.length, 2);
      expect(low.map((c) => c.count).reduce((a, b) => a > b ? a : b), 2);
      final high = clusterPoints(pts, 19);
      expect(high.length, 3);
    });
  });
}
