import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/api/api_client.dart';
import 'package:photorack/l10n/app_localizations.dart';
import 'package:photorack/vault/pin_input.dart';
import 'package:photorack/vault/vault_pin.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemPinStore implements PinKeyStore {
  final Map<String, String> data = {};
  bool failWrite = false;
  @override
  Future<String?> read(String slot) async => data[slot];
  @override
  Future<void> write(String slot, String value) async {
    if (failWrite) throw StateError('write failed');
    data[slot] = value;
  }

  @override
  Future<void> delete(String slot) async => data.remove(slot);
}

/// Server fake for PIN devices: 5 wrong PINs remove the device.
class PinServer implements HttpClientAdapter {
  final Map<String, String> pins = {}; // device id -> PIN
  final Map<String, int> failures = {};
  int next = 1;

  ResponseBody _json(Object body, [int status = 200]) =>
      ResponseBody.fromString(jsonEncode(body), status, headers: {Headers.contentTypeHeader: ['application/json']});

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    final d = o.data is Map ? o.data as Map : const {};
    if (o.method == 'POST' && o.path == '/vaults/3/devices') {
      if (d['password'] != 'pw') return _json({'error': {'code': 'vault_bad_secret', 'message': 'bad'}}, 400);
      final id = 'd_${next++}';
      pins[id] = '${d['pin']}';
      return _json({'deviceId': id, 'deviceKey': 'S0VZ'});
    }
    if (o.method == 'DELETE' && o.path.startsWith('/vaults/3/devices/')) {
      pins.remove(o.path.split('/').last);
      return ResponseBody.fromString('', 204);
    }
    if (o.method == 'POST' && o.path == '/vaults/3/unlock') {
      final id = '${d['deviceId']}';
      if (!pins.containsKey(id)) return _json({'error': {'code': 'vault_bad_secret', 'message': 'bad'}}, 400);
      if (pins[id] != d['pin']) {
        final n = (failures[id] ?? 0) + 1;
        failures[id] = n;
        if (n >= 5) {
          pins.remove(id);
          return _json({'error': {'code': 'vault_pin_removed', 'message': 'gone'}}, 409);
        }
        return _json({'error': {'code': 'vault_bad_secret', 'message': 'bad'}, 'attemptsLeft': 5 - n}, 400);
      }
      failures[id] = 0;
      return _json({'id': 3, 'path': '/personal/P', 'name': 'P', 'locked': false, 'autoLockMinutes': 0});
    }
    return _json({'error': {'code': 'not_found', 'message': 'no'}}, 404);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('secrets', () {
    test('PIN and pattern rules', () {
      expect(validPin('1234'), isTrue);
      expect(validPin('123'), isFalse);
      expect(validPin('12a4'), isFalse);
      expect(validPattern([0, 1, 2, 5]), isTrue);
      expect(validPattern([0, 1, 2]), isFalse);
      expect(validPattern([0, 1, 1, 2]), isFalse);
      expect(patternSecret([6, 4, 2, 5]), 'P6425');
    });
  });

  group('VaultPins', () {
    late MemPinStore store;
    late PinServer server;
    late ApiClient api;
    late VaultPins pins;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = MemPinStore();
      server = PinServer();
      api = ApiClient(serverUrl: 'https://x.org', token: 't', dio: Dio()..httpClientAdapter = server);
      pins = VaultPins(store: store, prefs: await SharedPreferences.getInstance(), slotPrefix: 'u1');
    });

    test('enroll, unlock, wrong tries, removal after five', () async {
      await pins.enroll(api, 3, 'Phone', 'pw', 'P0125', PinKind.pattern);
      expect(pins.kind(3), PinKind.pattern);
      expect(server.pins, {'d_1': 'P0125'});
      expect((await pins.unlock(api, 3, 'P0125')).outcome, PinUnlockOutcome.unlocked);
      for (var left = 4; left >= 1; left--) {
        final r = await pins.unlock(api, 3, 'P9999');
        expect(r.outcome, PinUnlockOutcome.wrong);
        expect(r.attemptsLeft, left);
      }
      expect((await pins.unlock(api, 3, 'P9999')).outcome, PinUnlockOutcome.removed);
      expect(pins.isEnrolled(3), isFalse);
      expect(store.data, isEmpty);
    });

    test('a new PIN replaces the old one on the server', () async {
      await pins.enroll(api, 3, 'Phone', 'pw', '1234', PinKind.pin);
      await pins.enroll(api, 3, 'Phone', 'pw', '5678', PinKind.pin);
      expect(server.pins, {'d_2': '5678'});
      expect(pins.deviceId(3), 'd_2');
    });

    test('a local failure rolls the server back', () async {
      store.failWrite = true;
      await expectLater(pins.enroll(api, 3, 'Phone', 'pw', '1234', PinKind.pin), throwsStateError);
      expect(server.pins, isEmpty);
      expect(pins.isEnrolled(3), isFalse);
    });

    test('disable removes the device and the key', () async {
      await pins.enroll(api, 3, 'Phone', 'pw', '1234', PinKind.pin);
      await pins.disable(api, 3);
      expect(server.pins, isEmpty);
      expect(pins.isEnrolled(3), isFalse);
    });
  });

  group('pads', () {
    Widget app(Widget child) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: Center(child: child)),
        );

    testWidgets('PinPad sends the digits on OK, not before 4', (t) async {
      String? got;
      await t.pumpWidget(app(PinPad(onSubmit: (p) => got = p)));
      for (final d in ['1', '9', '7']) {
        await t.tap(find.text(d));
      }
      await t.tap(find.text('OK'));
      expect(got, isNull);
      await t.tap(find.text('3'));
      await t.tap(find.text('OK'));
      expect(got, '1973');
    });

    testWidgets('PatternPad reports the dots, with the one passed over', (t) async {
      List<int>? got;
      await t.pumpWidget(app(PatternPad(onComplete: (d) => got = d)));
      final box = t.getRect(find.byType(CustomPaint).last);
      const step = 260 / 3;
      Offset dot(int i) => box.topLeft + Offset(step * (i % 3) + step / 2, step * (i ~/ 3) + step / 2);
      final g = await t.startGesture(dot(0));
      await g.moveTo(dot(0) + const Offset(10, 0));
      await g.moveTo(dot(2)); // passes over 1
      await g.moveTo(dot(5));
      await g.moveTo(dot(8));
      await g.up();
      await t.pump();
      expect(got, [0, 1, 2, 5, 8]);
    });
  });
}
