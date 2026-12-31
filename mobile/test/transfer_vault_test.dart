import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/core/providers.dart';
import 'package:photorack/core/storage.dart';
import 'package:photorack/l10n/app_localizations.dart';
import 'package:photorack/ui/actions.dart';
import 'package:photorack/ui/folder_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _all = {'read': true, 'create': true, 'edit': true, 'delete': true, 'move': true, 'share': true};

/// /personal with a normal folder and a locked one (7, with a folder inside).
class _Server implements HttpClientAdapter {
  _Server({required this.locked, this.failAt});
  final bool locked;

  /// The import request (from 1) that finds the vault locked.
  final int? failAt;
  final groups = <int>[];
  final sent = <String, Object?>{};

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    final path = o.queryParameters['path'];
    Object? out;
    if (o.path == '/browse') {
      out = {
        'path': path,
        'folders': path == '/personal'
            ? [
                {'path': '/personal/Trips', 'name': 'Trips', 'rights': _all},
                {'path': '/personal/Private', 'name': 'Private', 'rights': _all, 'vault': {'id': 7, 'locked': locked}},
              ]
            : path == '/'
                ? [{'path': '/personal', 'name': 'Personal', 'rights': _all}]
                : <Object>[],
        'media': <Object>[],
        'total': 0,
        'rights': _all,
      };
    } else if (o.path == '/vaults') {
      out = [{'id': 7, 'path': '/personal/Private', 'name': 'Private', 'locked': locked, 'autoLockMinutes': 5}];
    } else if (o.path == '/vaults/7/browse') {
      out = {
        'path': path,
        'name': 'Private',
        'folders': path == '/' ? [{'path': '/Inner', 'name': 'Inner', 'itemCount': 0}] : <Object>[],
        'media': <Object>[],
        'total': 0,
      };
    } else if (o.method == 'POST') {
      sent[o.path] = o.data;
      groups.add(((o.data as Map)['paths'] as List).length);
      if (groups.length == failAt) {
        return ResponseBody.fromString(jsonEncode({'error': {'code': 'vault_locked', 'message': 'locked'}}), 423,
            headers: {Headers.contentTypeHeader: ['application/json']});
      }
      out = {'results': [for (final p in (o.data as Map)['paths'] as List) {'path': p, 'newPath': '/x'}]};
    }
    return ResponseBody.fromString(jsonEncode(out ?? {'error': {'code': 'not_found', 'message': 'no'}}), out == null ? 404 : 200,
        headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<List<bool>> open(WidgetTester t, _Server s, {required bool copy, bool plain = false, List<String> paths = const ['/shared/a.jpg']}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = LocalPrefs(await SharedPreferences.getInstance());
    final results = <bool>[];
    final dio = Dio()
      ..httpClientAdapter = s
      ..transformer = SyncTransformer();
    await t.pumpWidget(ProviderScope(
      overrides: [
        localPrefsProvider.overrideWithValue(prefs),
        apiProvider.overrideWithValue(ApiClient(serverUrl: 'http://x', token: 't', dio: dio)),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (c, ref, _) => TextButton(
              onPressed: () async => plain ? await pickFolder(c, title: 't', confirmLabel: 'c') : results.add(await transferPaths(c, ref, paths, copy: copy)),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.text('go'));
    await settle(t);
    await t.tap(find.widgetWithIcon(ListTile, Icons.chevron_right).first);
    await settle(t);
    expect(find.text('Trips'), findsOneWidget);
    return results;
  }

  Future<void> end(WidgetTester t) async {
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  }

  for (final copy in [true, false]) {
    testWidgets('${copy ? 'copy' : 'move'} into a folder inside an unlocked vault', (t) async {
      final s = _Server(locked: false);
      final results = await open(t, s, copy: copy);
      await t.tap(find.text('Private'));
      await settle(t);
      await t.tap(find.text('Inner'));
      await settle(t);
      await t.tap(find.byType(FilledButton));
      await settle(t);
      expect(s.sent, {
        '/vaults/7/import': {'paths': ['/shared/a.jpg'], 'mode': copy ? 'copy' : 'move', 'into': '/Inner'},
      });
      expect(results, [true]);
      expect(find.byType(SnackBar), findsOneWidget);
      await end(t);
    });
  }

  for (final (failAt, groups, text) in [
    (null, [10, 10, 5], '25 items imported'),
    (2, [10, 10], '10 items imported. 15 failed: '),
  ]) {
    testWidgets('many photos go in small groups, ${failAt == null ? 'all done' : 'stopped by an error'}', (t) async {
      final s = _Server(locked: false, failAt: failAt);
      final results = await open(t, s, copy: true, paths: [for (var i = 0; i < 25; i++) '/shared/$i.jpg']);
      await t.tap(find.text('Private'));
      await settle(t);
      await t.tap(find.byType(FilledButton));
      await settle(t);
      expect(s.groups, groups);
      expect(find.textContaining(text), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(results, [true]);
      await end(t);
    });
  }

  testWidgets('a locked vault asks for its password first', (t) async {
    final s = _Server(locked: true);
    await open(t, s, copy: true);
    await t.tap(find.text('Private'));
    await settle(t);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Inner'), findsNothing);
    expect(s.sent, isEmpty);
    await end(t);
  });

  testWidgets('a normal folder is copied to as before', (t) async {
    final s = _Server(locked: true);
    final results = await open(t, s, copy: true);
    await t.tap(find.text('Trips'));
    await settle(t);
    await t.tap(find.byType(FilledButton));
    await settle(t);
    expect(s.sent.keys, ['/fs/copy']);
    expect(results, [true]);
    await end(t);
  });

  testWidgets('other folder choices do not offer vaults', (t) async {
    await open(t, _Server(locked: false), copy: true, plain: true);
    expect(find.text('Private'), findsNothing);
    await end(t);
  });
}
