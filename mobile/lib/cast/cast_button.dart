import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/common.dart';
import 'cast.dart';

/// The cast button of the viewer. It is there also before a TV is found: the list it opens
/// searches harder and says what to check.
class TvCastButton extends ConsumerWidget {
  const TvCastButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(castProvider);
    if (!s.supported) return const SizedBox.shrink();
    final l = context.l;
    return IconButton(
      icon: s.connecting
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : Icon(s.active ? Icons.cast_connected : Icons.cast),
      tooltip: s.active ? l.castShowingOn(s.connectedTo!) : l.castToTv,
      onPressed: () => showCastSheet(context),
    );
  }
}

/// Picks a TV, or stops casting.
Future<void> showCastSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (_) => const _CastSheet(),
    );

class _CastSheet extends ConsumerStatefulWidget {
  const _CastSheet();

  @override
  ConsumerState<_CastSheet> createState() => _CastSheetState();
}

class _CastSheetState extends ConsumerState<_CastSheet> {
  /// Longer than a TV on the network needs to answer.
  static const _hintAfter = Duration(seconds: 8);
  late final CastController _ctl = ref.read(castProvider.notifier);
  Timer? _timer;
  bool _hint = false;
  String? _probe;

  @override
  void initState() {
    super.initState();
    if (ref.read(castProvider).active) return;
    // after the first frame: providers must not change while the sheet is being built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ctl.scan();
    });
    _timer = Timer(_hintAfter, () async {
      setState(() => _hint = true);
      if (ref.read(castProvider).devices.isNotEmpty) return;
      final p = await _ctl.probe();
      if (mounted) setState(() => _probe = p);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    final ctl = _ctl;
    Future.microtask(ctl.endScan);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = ref.watch(castProvider);
    final ctl = _ctl;
    return SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(s.active ? l.castShowingOn(s.connectedTo!) : l.castChooseTv, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (s.active)
          ListTile(
            leading: const Icon(Icons.cancel_presentation_outlined),
            title: Text(l.castStop),
            onTap: () {
              Navigator.pop(context);
              ctl.disconnect();
            },
          )
        else ...[
          for (final d in s.devices)
            ListTile(
              leading: const Icon(Icons.tv),
              title: Text(d.name),
              subtitle: d.model == null || d.model!.isEmpty ? null : Text(d.model!),
              onTap: () async {
                // The sheet is gone by the time the TV answers: the message goes to the page below.
                final nav = Navigator.of(context);
                nav.pop();
                final ok = await ctl.connect(d);
                if (!ok && nav.mounted) showSnack(nav.context, l.castConnectFailed, error: true);
              },
            ),
          if (s.devices.isEmpty && s.startFailed)
            ListTile(leading: const Icon(Icons.error_outline), title: Text(l.castUnavailable))
          else if (s.devices.isEmpty)
            ListTile(
              leading: const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
              title: Text(l.castSearching),
              subtitle: !_hint
                  ? null
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.castNoneFound),
                      if (_probe != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_probe!, style: Theme.of(context).textTheme.bodySmall)),
                    ]),
            ),
        ],
        const SizedBox(height: 8),
      ]),
    );
  }
}

/// Shown in place of the video player while the video plays on the TV.
class CastVideoPanel extends ConsumerStatefulWidget {
  const CastVideoPanel({super.key, required this.thumb, required this.onTap, this.durationMs});
  final Widget thumb;
  final VoidCallback onTap;

  /// The length of the video as the library knows it, until the TV reports its own.
  final int? durationMs;

  @override
  ConsumerState<CastVideoPanel> createState() => _CastVideoPanelState();
}

class _CastVideoPanelState extends ConsumerState<CastVideoPanel> {
  StreamSubscription<CastPlayback>? _sub;
  CastPlayback? _p;

  /// Where the seek bar is held while dragged (seconds); the TV's position shows otherwise.
  double? _drag;

  @override
  void initState() {
    super.initState();
    _sub = ref.read(castProvider.notifier).playback.listen((p) {
      if (mounted) setState(() => _p = p);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _seek(Duration to) {
    ref.read(castProvider.notifier).seek(to);
    // show the new place at once; the TV confirms it with its next position
    setState(() => _p = CastPlayback(to, _p?.duration, _p?.playing ?? true));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = ref.watch(castProvider);
    final ctl = ref.read(castProvider.notifier);
    final total = _p?.duration ?? (widget.durationMs != null ? Duration(milliseconds: widget.durationMs!) : null);
    final pos = _p?.position ?? Duration.zero;
    final playing = _p?.playing ?? true;
    final max = (total?.inMilliseconds ?? 0) / 1000;
    const white = TextStyle(color: Colors.white);
    return GestureDetector(
      onTap: widget.onTap,
      child: Stack(fit: StackFit.expand, children: [
        Opacity(opacity: 0.35, child: widget.thumb),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cast_connected, color: Colors.white, size: 48),
              const SizedBox(height: 12),
              Text(s.preparing ? l.castPreparing : l.castShowingOn(s.connectedTo ?? ''), textAlign: TextAlign.center, style: white),
              const SizedBox(height: 12),
              if (!s.preparing) ...[
                Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    iconSize: 32,
                    color: Colors.white,
                    icon: const Icon(Icons.replay_10),
                    tooltip: l.castBack10,
                    onPressed: () => _seek(pos - const Duration(seconds: 10) < Duration.zero ? Duration.zero : pos - const Duration(seconds: 10)),
                  ),
                  const SizedBox(width: 12),
                  IconButton.filledTonal(
                    iconSize: 32,
                    icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                    tooltip: playing ? l.castPause : l.castPlay,
                    onPressed: () {
                      playing ? ctl.pause() : ctl.play();
                      setState(() => _p = CastPlayback(pos, _p?.duration, !playing));
                    },
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    iconSize: 32,
                    color: Colors.white,
                    icon: const Icon(Icons.forward_10),
                    tooltip: l.castForward10,
                    onPressed: () => _seek(total != null && pos + const Duration(seconds: 10) > total ? total : pos + const Duration(seconds: 10)),
                  ),
                ]),
                if (max > 0)
                  Row(children: [
                    Text(formatDuration(((_drag ?? pos.inMilliseconds / 1000) * 1000).round()), style: white),
                    Expanded(
                      child: Slider(
                        value: (_drag ?? pos.inMilliseconds / 1000).clamp(0, max).toDouble(),
                        max: max,
                        onChanged: (v) => setState(() => _drag = v),
                        onChangeEnd: (v) {
                          _drag = null;
                          _seek(Duration(milliseconds: (v * 1000).round()));
                        },
                      ),
                    ),
                    Text(formatDuration(total!.inMilliseconds), style: white),
                  ]),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}
