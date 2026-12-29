import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../core/providers.dart';
import 'google_cast.dart';

/// A TV on the network that can show photos and videos (Chromecast, Google TV).
class CastTarget {
  const CastTarget(this.id, this.name, [this.model]);
  final String id;
  final String name;
  final String? model;
}

/// What the app needs from the cast SDK; replaced by a fake in tests.
abstract class CastBackend {
  /// Whether this kind of device can cast at all (Android).
  bool get supported;

  /// False when casting could not start (no Google Play services, or they are being updated).
  /// May be called again after that.
  Future<bool> init();
  Stream<List<CastTarget>> get devices;

  /// The name of the TV in use, null when none.
  Stream<String?> get connected;

  /// Fires when a video ends on the TV.
  Stream<void> get finished;

  /// Fires when the TV could not play what it was sent.
  Stream<void> get failed;

  /// Where the video on the TV is, while one plays or is paused.
  Stream<CastPlayback> get playback;

  /// Looks for TVs. [active] asks the network again and again, which finds TVs that the quiet
  /// search misses but uses more battery: only while the list of TVs is open.
  Future<void> startDiscovery({bool active = false});
  Future<void> stopDiscovery();

  /// A technical line that helps to find out why there is no TV; null when there is none.
  Future<String?> probe();
  Future<bool> connect(CastTarget t);
  Future<void> disconnect();
  Future<void> load(CastLink link);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration to);
}

/// The position of the video on the TV. [duration] is null until the TV knows it.
class CastPlayback {
  const CastPlayback(this.position, this.duration, this.playing);
  final Duration position;
  final Duration? duration;
  final bool playing;
}

final castBackendProvider = Provider<CastBackend>((ref) => GoogleCastBackend());

class CastState {
  const CastState({this.supported = false, this.available = false, this.startFailed = false, this.devices = const [], this.connectedTo, this.connecting = false, this.preparing = false});

  /// This kind of device can cast: the cast button is shown, also before a TV is found, so that
  /// the list of TVs can say what is wrong.
  final bool supported;

  /// Casting has started and TVs are looked for.
  final bool available;

  /// Casting could not start.
  final bool startFailed;
  final List<CastTarget> devices;
  final String? connectedTo;
  final bool connecting;

  /// A video is being converted before the TV can play it.
  final bool preparing;

  bool get active => connectedTo != null;

  CastState copyWith({bool? available, bool? startFailed, List<CastTarget>? devices, String? connectedTo, bool clearConnected = false, bool? connecting, bool? preparing}) =>
      CastState(
        supported: supported,
        available: available ?? this.available,
        startFailed: startFailed ?? this.startFailed,
        devices: devices ?? this.devices,
        connectedTo: clearConnected ? null : (connectedTo ?? this.connectedTo),
        connecting: connecting ?? this.connecting,
        preparing: preparing ?? this.preparing,
      );
}

/// Why an item could not be shown on the TV.
enum CastFailure { unsupported, failed }

class CastController extends Notifier<CastState> {
  CastBackend get _b => ref.read(castBackendProvider);
  final _subs = <StreamSubscription<Object?>>[];
  final _finished = StreamController<void>.broadcast();
  Future<bool>? _init;
  int _users = 0;
  bool _scanning = false;

  /// The app is not on screen, and whether the search was stopped for that.
  bool _hidden = false, _asleep = false;
  int _seq = 0;

  /// The video sent as its original (see CastLink.direct) and the call that sent it: when the
  /// TV cannot play it, the converted copy follows.
  (Media, int)? _direct;

  /// How long to wait between checks while a video is being converted, and for how many checks.
  static Duration prepareDelay = const Duration(seconds: 3);
  static const prepareChecks = 400;

  @override
  CastState build() {
    ref.onDispose(() {
      for (final s in _subs) {
        s.cancel();
      }
      _finished.close();
    });
    return CastState(supported: ref.read(castBackendProvider).supported);
  }

  /// Fires when the video on the TV has played to its end.
  Stream<void> get finished => _finished.stream;

  Future<bool> _ready() => _init ??= () async {
        final ok = await _b.init().catchError((Object _) => false);
        if (!ok) {
          _init = null; // tried again the next time
          state = state.copyWith(startFailed: true);
          return false;
        }
        _subs
          ..add(_b.devices.listen((d) => state = state.copyWith(devices: d)))
          ..add(_b.connected.listen((name) {
            state = name == null ? state.copyWith(clearConnected: true, connecting: false, preparing: false) : state.copyWith(connectedTo: name, connecting: false);
            if (name == null && _users == 0) _b.stopDiscovery().ignore();
            if (name == null && _hidden) _sleep();
            if (name != null) _quiet();
          }))
          ..add(_b.finished.listen((_) => _finished.add(null)))
          ..add(_b.failed.listen((_) {
            final d = _direct;
            if (d != null && d.$2 == _seq) show(d.$1, convert: true).ignore();
          }));
        state = state.copyWith(available: true, startFailed: false);
        return true;
      }();

  /// A screen that can cast opened: look for TVs while it is open.
  Future<void> open() async {
    _users++;
    if (await _ready() && _users > 0) await _b.startDiscovery().catchError((Object _) {});
  }

  /// The screen closed. Discovery stops, unless something is being cast.
  void close() {
    if (_users > 0) _users--;
    if (_users == 0 && !state.active && state.available) _b.stopDiscovery().ignore();
  }

  /// The app left the screen: no search for TVs there, it keeps the Wi-Fi radio busy. A TV that is
  /// playing stays connected.
  void hidden() {
    _hidden = true;
    if (!state.active && !state.connecting) _sleep();
  }

  void shown() {
    _hidden = false;
    if (!_asleep) return;
    _asleep = false;
    if (state.available && _users > 0) _b.startDiscovery(active: _scanning).ignore();
  }

  void _sleep() {
    if (_asleep || _users == 0 || !state.available) return;
    _asleep = true;
    _b.stopDiscovery().ignore();
  }

  /// The list of TVs opened: search harder until [endScan].
  Future<void> scan() async {
    _scanning = true;
    if (await _ready() && _scanning) await _b.startDiscovery(active: true).catchError((Object _) {});
  }

  /// The list of TVs closed. While a TV is being connected the search is left alone; it calms
  /// down once the TV answers.
  void endScan() {
    if (ref.mounted && !state.connecting) _quiet();
  }

  Future<String?> probe() => _b.probe().catchError((Object _) => null);

  void _quiet() {
    if (!_scanning) return;
    _scanning = false;
    if (state.available && _users > 0) _b.startDiscovery().ignore();
  }

  Future<bool> connect(CastTarget t) async {
    state = state.copyWith(connecting: true);
    final ok = await _b.connect(t).catchError((Object _) => false);
    if (!ok) {
      state = state.copyWith(connecting: false);
      _quiet();
    }
    return ok;
  }

  Future<void> disconnect() async {
    _seq++;
    await _b.disconnect().catchError((Object _) {});
    state = state.copyWith(clearConnected: true, connecting: false, preparing: false);
  }

  Future<void> play() => _b.play().catchError((Object _) {});
  Future<void> pause() => _b.pause().catchError((Object _) {});
  Future<void> seek(Duration to) => _b.seek(to).catchError((Object _) {});

  /// Where the video on the TV is (for the seek bar).
  Stream<CastPlayback> get playback => _b.playback;

  /// Shows [m] on the TV. A newer call wins over an older one still waiting. Vault items are
  /// never sent. Returns null when shown (or skipped), else why it failed. A video may go as its
  /// original first; [convert] asks for the converted copy (after the TV refused the original).
  Future<CastFailure?> show(Media m, {bool convert = false}) async {
    if (!state.active || m.isVault) return null;
    final api = ref.read(apiProvider);
    if (api == null) return null;
    final seq = ++_seq;
    _direct = null;
    try {
      for (var i = 0; i < prepareChecks; i++) {
        final link = await api.castLink(m.id, convert: convert);
        if (seq != _seq || !state.active) return null;
        if (link.ready) {
          state = state.copyWith(preparing: false);
          if (link.direct) _direct = (m, seq);
          try {
            await _b.load(link);
          } catch (_) {
            if (!link.direct || seq != _seq) rethrow;
            return await show(m, convert: true); // refused at once
          }
          return null;
        }
        if (!link.processing) break;
        state = state.copyWith(preparing: true);
        await Future<void>.delayed(prepareDelay);
        if (seq != _seq || !state.active) return null;
      }
      state = state.copyWith(preparing: false);
      return CastFailure.unsupported;
    } on ApiException catch (e) {
      if (seq == _seq) state = state.copyWith(preparing: false);
      return e.code == 'unsupported_type' ? CastFailure.unsupported : CastFailure.failed;
    } catch (_) {
      if (seq == _seq) state = state.copyWith(preparing: false);
      return CastFailure.failed;
    }
  }
}

final castProvider = NotifierProvider<CastController, CastState>(CastController.new);
