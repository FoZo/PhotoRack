import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/common.dart';
import 'cast.dart';

/// The cast button of the viewer: shown only when a TV is on the network.
class TvCastButton extends ConsumerWidget {
  const TvCastButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(castProvider);
    if (!s.visible) return const SizedBox.shrink();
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

class _CastSheet extends ConsumerWidget {
  const _CastSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final s = ref.watch(castProvider);
    final ctl = ref.read(castProvider.notifier);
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
                Navigator.pop(context);
                final ok = await ctl.connect(d);
                if (!ok && context.mounted) showSnack(context, l.castConnectFailed, error: true);
              },
            ),
          if (s.devices.isEmpty)
            ListTile(leading: const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)), title: Text(l.castSearching)),
        ],
        const SizedBox(height: 8),
      ]),
    );
  }
}

/// Shown in place of the video player while the video plays on the TV.
class CastVideoPanel extends ConsumerStatefulWidget {
  const CastVideoPanel({super.key, required this.thumb, required this.onTap});
  final Widget thumb;
  final VoidCallback onTap;

  @override
  ConsumerState<CastVideoPanel> createState() => _CastVideoPanelState();
}

class _CastVideoPanelState extends ConsumerState<CastVideoPanel> {
  bool _paused = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = ref.watch(castProvider);
    return GestureDetector(
      onTap: widget.onTap,
      child: Stack(fit: StackFit.expand, children: [
        Opacity(opacity: 0.35, child: widget.thumb),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cast_connected, color: Colors.white, size: 48),
            const SizedBox(height: 12),
            Text(s.preparing ? l.castPreparing : l.castShowingOn(s.connectedTo ?? ''),
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 12),
            if (!s.preparing)
              IconButton.filledTonal(
                iconSize: 32,
                icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
                tooltip: _paused ? l.castPlay : l.castPause,
                onPressed: () {
                  final ctl = ref.read(castProvider.notifier);
                  _paused ? ctl.play() : ctl.pause();
                  setState(() => _paused = !_paused);
                },
              ),
          ]),
        ),
      ]),
    );
  }
}
