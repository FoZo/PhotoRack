import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../api/models.dart';
import '../../vault/secure_scope.dart';
import '../../core/providers.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';
import 'crop_math.dart';

/// Server-side editor. Pops with the resulting [Media] when saved.
class EditorPage extends ConsumerStatefulWidget {
  const EditorPage({super.key, required this.media});
  final Media media;

  @override
  ConsumerState<EditorPage> createState() => _EditorPageState();
}

enum _Tool { rotate, crop, adjust }

class _EditorPageState extends ConsumerState<EditorPage> {
  int _rotation = 0;
  bool _flipH = false;
  bool _flipV = false;
  Rect _crop = const Rect.fromLTWH(0, 0, 1, 1);
  double? _ratio;
  double _brightness = 0, _contrast = 0, _saturation = 0;
  _Tool _tool = _Tool.rotate;

  // video
  bool _mute = false;
  VideoPlayerController? _vc;
  RangeValues _trim = const RangeValues(0, 1);
  int _durationMs = 0;
  String? _videoError;

  Media get m => widget.media;
  bool get _raw => m.category == 'raw';

  double get _baseAspect => m.aspect;
  double get _viewAspect => rotatedAspect(_baseAspect, _rotation);

  @override
  void initState() {
    super.initState();
    if (m.isVideo) _initVideo();
  }

  @override
  void dispose() {
    _vc?.dispose();
    super.dispose();
  }

  Future<void> _initVideo() async {
    try {
      final api = ref.read(apiProvider)!;
      PlaybackInfo info;
      do {
        info = await api.playbackFor(m);
        if (info.processing) await Future<void>.delayed(const Duration(seconds: 2));
        if (!mounted) return;
      } while (info.processing);
      if (!info.ready) throw 'failed';
      final vc = VideoPlayerController.networkUrl(Uri.parse(api.absoluteUrl(info.url!)), httpHeaders: api.authHeaders);
      await vc.initialize();
      if (!mounted) {
        await vc.dispose();
        return;
      }
      vc.addListener(_videoTick);
      setState(() {
        _vc = vc;
        _durationMs = vc.value.duration.inMilliseconds;
        _trim = RangeValues(0, _durationMs.toDouble());
      });
    } catch (e) {
      if (mounted) setState(() => _videoError = e == 'failed' ? context.l.videoFailed : errorText(context, e));
    }
  }

  void _videoTick() {
    final vc = _vc;
    if (vc == null) return;
    if (vc.value.isPlaying && vc.value.position.inMilliseconds >= _trim.end) {
      vc.pause();
      vc.seekTo(Duration(milliseconds: _trim.start.round()));
    }
  }

  void _setRatio(double? r) {
    setState(() {
      _ratio = r;
      _crop = initialCrop(r, _viewAspect);
    });
  }

  void _rotate(int delta) {
    setState(() {
      _rotation = (_rotation + delta) % 360;
      _crop = initialCrop(_ratio, _viewAspect);
    });
  }

  bool get _dirty => m.isVideo
      ? (_rotation != 0 || _mute || _trim.start > 0 || _trim.end < _durationMs)
      : _rotation != 0 || _flipH || _flipV || !isFullCrop(_crop) || _brightness != 0 || _contrast != 0 || _saturation != 0;

  List<Map<String, dynamic>> _ops() {
    if (!m.isVideo) {
      return buildImageOps(rotation: _rotation, flipH: _flipH, flipV: _flipV, crop: _crop, brightness: _brightness, contrast: _contrast, saturation: _saturation);
    }
    return [
      if (_rotation != 0) {'op': 'rotate', 'degrees': _rotation},
      if (_trim.start > 0 || _trim.end < _durationMs) {'op': 'trim', 'startMs': _trim.start.round(), 'endMs': _trim.end.round()},
      if (_mute) {'op': 'mute'},
    ];
  }

  Future<void> _save() async {
    final l = context.l;
    final canOverwrite = m.rights.edit && m.rights.delete && !_raw; // overwrite trashes the original
    final canCopy = m.rights.create;
    String? mode = _raw || !canOverwrite ? 'copy' : (!canCopy ? 'overwrite' : null);
    mode ??= await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: Text(l.saveChanges, style: c.tt.titleMedium)),
            ListTile(leading: const Icon(Icons.save_outlined), title: Text(l.saveOverwrite), subtitle: Text(l.saveOverwriteHint), onTap: () => Navigator.pop(c, 'overwrite')),
            ListTile(leading: const Icon(Icons.file_copy_outlined), title: Text(l.saveCopy), subtitle: Text(l.saveCopyHint), onTap: () => Navigator.pop(c, 'copy')),
          ]),
        ),
    );
    if (mode == null || !mounted) return;
    final api = ref.read(apiProvider)!;
    final ops = _ops();
    final res = await runWithProgress<Media>(context, l.saving, (_, _) => api.editFor(m, ops, saveMode: mode!));
    if (res != null && mounted) Navigator.pop(context, res);
  }

  Future<bool> _confirmDiscard() async => !_dirty || await confirm(context, context.l.discardChanges, action: context.l.discard, danger: true);

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SecureScope(
      enabled: m.isVault,
      child: PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(l.edit),
          actions: [
            TextButton(onPressed: _dirty ? _save : null, child: Text(l.save)),
          ],
        ),
        body: Column(children: [
          Expanded(child: m.isVideo ? _videoPreview() : _imagePreview()),
          Container(color: context.cs.surface, child: SafeArea(top: false, child: m.isVideo ? _videoTools() : _imageTools())),
        ]),
      ),
    ));
  }

  // ---- image -----------------------------------------------------------------
  Widget _imagePreview() {
    final api = ref.watch(apiProvider)!;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Center(
        child: AspectRatio(
          aspectRatio: _viewAspect,
          child: LayoutBuilder(builder: (context, box) {
            final img = ColorFiltered(
              colorFilter: ColorFilter.matrix(adjustMatrix(_brightness, _contrast, _saturation)),
              child: Transform.flip(
                flipX: _flipH,
                flipY: _flipV,
                child: RotatedBox(
                  quarterTurns: _rotation ~/ 90,
                  child: SizedBox.expand(child: PhotoThumb.media(api: api, media: m, size: 'md', fit: BoxFit.fill)),
                ),
              ),
            );
            return Stack(children: [
              Positioned.fill(child: img),
              if (_tool == _Tool.crop) Positioned.fill(child: _CropOverlay(rect: _crop, ratio: _ratio, aspect: _viewAspect, size: box.biggest, onChanged: (r) => setState(() => _crop = r))),
            ]);
          }),
        ),
      ),
    );
  }

  Widget _imageTools() {
    final l = context.l;
    Widget panel;
    switch (_tool) {
      case _Tool.rotate:
        panel = Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          IconButton.filledTonal(icon: const Icon(Icons.rotate_left), tooltip: l.rotateLeft, onPressed: () => _rotate(270)),
          IconButton.filledTonal(icon: const Icon(Icons.rotate_right), tooltip: l.rotateRight, onPressed: () => _rotate(90)),
          IconButton.filledTonal(icon: const Icon(Icons.flip), tooltip: l.flipHorizontal, onPressed: () => setState(() => _flipH = !_flipH)),
          IconButton.filledTonal(icon: const RotatedBox(quarterTurns: 1, child: Icon(Icons.flip)), tooltip: l.flipVertical, onPressed: () => setState(() => _flipV = !_flipV)),
        ]);
      case _Tool.crop:
        final presets = <(String, double?)>[(l.cropFree, null), ('1:1', 1), ('4:3', 4 / 3), ('3:4', 3 / 4), ('16:9', 16 / 9), ('9:16', 9 / 16), ('3:2', 3 / 2)];
        panel = SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            for (final p in presets)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(p.$1), selected: _ratio == p.$2, onSelected: (_) => _setRatio(p.$2)),
              ),
          ]),
        );
      case _Tool.adjust:
        Widget slider(String label, double v, ValueChanged<double> cb) => Row(children: [
              SizedBox(width: 96, child: Padding(padding: const EdgeInsets.only(left: 16), child: Text(label))),
              Expanded(child: Slider(value: v, min: -100, max: 100, divisions: 200, label: v.round().toString(), onChanged: cb)),
              SizedBox(width: 40, child: Text(v.round().toString())),
            ]);
        panel = Column(mainAxisSize: MainAxisSize.min, children: [
          slider(l.brightness, _brightness, (v) => setState(() => _brightness = v)),
          slider(l.contrast, _contrast, (v) => setState(() => _contrast = v)),
          slider(l.saturation, _saturation, (v) => setState(() => _saturation = v)),
          TextButton(onPressed: () => setState(() => _brightness = _contrast = _saturation = 0), child: Text(l.reset)),
        ]);
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      const SizedBox(height: 8),
      panel,
      const SizedBox(height: 4),
      SegmentedButton<_Tool>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: _Tool.rotate, icon: const Icon(Icons.rotate_right), label: Text(l.toolRotate)),
          ButtonSegment(value: _Tool.crop, icon: const Icon(Icons.crop), label: Text(l.toolCrop)),
          ButtonSegment(value: _Tool.adjust, icon: const Icon(Icons.tune), label: Text(l.toolAdjust)),
        ],
        selected: {_tool},
        onSelectionChanged: (s) => setState(() {
          _tool = s.first;
          if (_tool == _Tool.crop && isFullCrop(_crop)) _crop = initialCrop(_ratio, _viewAspect);
        }),
      ),
      const SizedBox(height: 8),
    ]);
  }

  // ---- video -----------------------------------------------------------------
  Widget _videoPreview() {
    if (_videoError != null) return Center(child: Text(_videoError!, style: const TextStyle(color: Colors.white)));
    final vc = _vc;
    if (vc == null) return const LoadingView();
    return Center(
      child: GestureDetector(
        onTap: () {
          if (vc.value.isPlaying) {
            vc.pause();
          } else {
            if (vc.value.position.inMilliseconds >= _trim.end - 50) vc.seekTo(Duration(milliseconds: _trim.start.round()));
            vc.play();
          }
          setState(() {});
        },
        child: Stack(alignment: Alignment.center, children: [
          RotatedBox(quarterTurns: _rotation ~/ 90, child: AspectRatio(aspectRatio: vc.value.aspectRatio, child: VideoPlayer(vc))),
          if (!vc.value.isPlaying) const Icon(Icons.play_circle_fill, size: 64, color: Colors.white70),
        ]),
      ),
    );
  }

  Widget _videoTools() {
    final l = context.l;
    final vc = _vc;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (vc != null && _durationMs > 0) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(formatDuration(_trim.start.round())),
            Text(l.trimLength(formatDuration((_trim.end - _trim.start).round()))),
            Text(formatDuration(_trim.end.round())),
          ]),
        ),
        RangeSlider(
          values: _trim,
          min: 0,
          max: _durationMs.toDouble(),
          onChanged: (v) {
            final startMoved = v.start != _trim.start;
            setState(() => _trim = v);
            vc.seekTo(Duration(milliseconds: (startMoved ? v.start : v.end - 500).clamp(0, _durationMs).round()));
          },
        ),
      ],
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        IconButton.filledTonal(icon: const Icon(Icons.rotate_left), tooltip: l.rotateLeft, onPressed: () => setState(() => _rotation = (_rotation + 270) % 360)),
        IconButton.filledTonal(icon: const Icon(Icons.rotate_right), tooltip: l.rotateRight, onPressed: () => setState(() => _rotation = (_rotation + 90) % 360)),
        FilterChip(avatar: Icon(_mute ? Icons.volume_off : Icons.volume_up), label: Text(l.mute), selected: _mute, onSelected: (v) => setState(() => _mute = v)),
      ]),
      const SizedBox(height: 12),
    ]);
  }
}

class _CropOverlay extends StatelessWidget {
  const _CropOverlay({required this.rect, required this.ratio, required this.aspect, required this.size, required this.onChanged});
  final Rect rect;
  final double? ratio;
  final double aspect;
  final Size size;
  final ValueChanged<Rect> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = Rect.fromLTWH(rect.left * size.width, rect.top * size.height, rect.width * size.width, rect.height * size.height);
    Offset toFrac(Offset p) => Offset(p.dx / size.width, p.dy / size.height);
    Widget handle(CropCorner c, Offset pos) => Positioned(
          left: pos.dx - 22,
          top: pos.dy - 22,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanUpdate: (d) {
              final parentBox = context.findRenderObject() as RenderBox;
              final local = parentBox.globalToLocal(d.globalPosition);
              onChanged(resizeCrop(rect, c, toFrac(local), ratio: ratio, imageAspect: aspect));
            },
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(child: Container(width: 16, height: 16, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(3), boxShadow: const [BoxShadow(blurRadius: 3, color: Colors.black54)]))),
            ),
          ),
        );
    return Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _ScrimPainter(r))),
      Positioned.fromRect(
        rect: r,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanUpdate: (d) => onChanged(moveCrop(rect, Offset(d.delta.dx / size.width, d.delta.dy / size.height))),
          child: Container(decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 1.5))),
        ),
      ),
      handle(CropCorner.topLeft, r.topLeft),
      handle(CropCorner.topRight, r.topRight),
      handle(CropCorner.bottomLeft, r.bottomLeft),
      handle(CropCorner.bottomRight, r.bottomRight),
    ]);
  }
}

class _ScrimPainter extends CustomPainter {
  _ScrimPainter(this.hole);
  final Rect hole;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addRect(hole)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, Paint()..color = Colors.black54);
    final grid = Paint()
      ..color = Colors.white38
      ..strokeWidth = 0.8;
    for (var i = 1; i < 3; i++) {
      canvas.drawLine(Offset(hole.left + hole.width * i / 3, hole.top), Offset(hole.left + hole.width * i / 3, hole.bottom), grid);
      canvas.drawLine(Offset(hole.left, hole.top + hole.height * i / 3), Offset(hole.right, hole.top + hole.height * i / 3), grid);
    }
  }

  @override
  bool shouldRepaint(_ScrimPainter old) => old.hole != hole;
}
