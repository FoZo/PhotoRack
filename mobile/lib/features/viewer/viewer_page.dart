import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:chewie/chewie.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart' show HttpExceptionWithStatus;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../api/api_client.dart';
import '../../api/models.dart';
import '../../cast/cast.dart';
import '../../cast/cast_button.dart';
import '../../core/providers.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';
import '../../vault/secure_scope.dart';
import '../../vault/vault_actions.dart';
import '../../vault/vault_image.dart';
import '../../vault/vault_session.dart';
import '../albums/album_actions.dart';
import '../editor/editor_page.dart';
import '../people/people_page.dart';
import '../places/map_page.dart';
import 'video_open.dart';
import 'viewer_logic.dart';

/// Opens the full-screen viewer above the bottom navigation. [total] is the
/// real number of items when only part of the list is loaded (for the counter).
/// Returns the [Media.key] of the item open last, so that the list can show it.
Future<String?> openViewer(
  BuildContext context, {
  required List<Media> items,
  required int index,
  Future<List<Media>> Function()? loadMore,
  int? total,
}) async {
  String? last;
  await Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, _, _) => ViewerPage(items: items, index: index, loadMore: loadMore, total: total, onShown: (m) => last = m.key),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ),
  );
  return last;
}

class ViewerPage extends ConsumerStatefulWidget {
  const ViewerPage({super.key, required this.items, required this.index, this.loadMore, this.total, this.onShown});
  final List<Media> items;
  final int index;
  final Future<List<Media>> Function()? loadMore;
  final int? total;

  /// Called with every item that becomes the open one.
  final void Function(Media media)? onShown;

  @override
  ConsumerState<ViewerPage> createState() => _ViewerPageState();
}

class _ViewerPageState extends ConsumerState<ViewerPage> with SingleTickerProviderStateMixin {
  late final List<Media> _items = List.of(widget.items);
  late final PageController _page = PageController(initialPage: widget.index.clamp(0, widget.items.isEmpty ? 0 : widget.items.length - 1));
  late int _index = widget.index.clamp(0, widget.items.isEmpty ? 0 : widget.items.length - 1);
  final _focus = FocusNode(debugLabel: 'viewer');
  final _strip = ScrollController();
  PhotoViewController _pvc = PhotoViewController();
  PhotoViewScaleStateController _pvs = PhotoViewScaleStateController();
  GlobalKey<_VideoPageState> _videoKey = GlobalKey<_VideoPageState>();
  double _fitScale = 0;
  bool _zoomed = false;

  // Double tap: zoom in at the tapped spot, or back to the fit when zoomed.
  final _taps = DoubleTapSpotter();
  late final AnimationController _zoomAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
    ..addListener(_onZoomAnim);
  double _zoomFrom = 1, _zoomTo = 1;
  Offset _posFrom = Offset.zero, _posTo = Offset.zero;
  bool _chrome = true;
  bool _loadingMore = false;
  bool _moreDone = false;
  bool _playing = false;
  Timer? _slideTimer;
  late final CastController _cast = ref.read(castProvider.notifier);
  AppLifecycleListener? _life;
  StreamSubscription<void>? _castEnded;

  /// Pictures that failed to load, by media id: retried twice (a busy server answers later), then
  /// the smaller preview stays with a Retry button.
  final Map<int, int> _failures = {};
  final Set<int> _retrying = {};
  late int _interval = clampSlideshowInterval(ref.read(localPrefsProvider).slideshowSeconds);
  late bool _showStrip = ref.read(localPrefsProvider).viewerStrip;
  late bool _tools = ref.read(localPrefsProvider).viewerTools;

  Media get _cur => _items[_index];
  int get _total => (widget.total ?? 0) > _items.length ? widget.total! : _items.length;

  @override
  void initState() {
    super.initState();
    if (_items.isNotEmpty) widget.onShown?.call(_cur);
    if (widget.items.isNotEmpty && widget.items.first.isVault) {
      final vid = widget.items.first.vaultId!;
      // Close the viewer as soon as its vault locks (content must disappear).
      ref.listenManual(vaultSessionsProvider.select((s) => s.isUnlocked(vid)), (_, unlocked) {
        if (!unlocked && mounted) Navigator.of(context).maybePop();
      });
    }
    _pvc.outputStateStream.listen(_onPvState);
    if (widget.items.isNotEmpty && !widget.items.first.isVault) {
      _cast.open();
      _life = AppLifecycleListener(onHide: _cast.hidden, onShow: _cast.shown);
      // A TV was chosen: show what is open now; afterwards every page change follows.
      ref.listenManual(castProvider.select((s) => s.connectedTo), (prev, now) {
        if (prev == null && now != null) _castCurrent();
      });
      _castEnded = _cast.finished.listen((_) {
        if (mounted && _items.isNotEmpty && _cur.isVideo) _onVideoEnded(_cur.id);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeLoadMore();
      _scrollStrip(jump: true);
      // Already casting (from another folder or album): the TV shows the item opened now.
      _castCurrent();
    });
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    if (_playing) WakelockPlus.disable();
    _castEnded?.cancel();
    _life?.dispose();
    if (widget.items.isNotEmpty && !widget.items.first.isVault) _cast.close();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _page.dispose();
    _focus.dispose();
    _strip.dispose();
    _zoomAnim.dispose();
    for (final p in _large) {
      p.evict();
    }
    _pvc.dispose();
    _pvs.dispose();
    super.dispose();
  }

  // ---- zoom -----------------------------------------------------------------

  void _onPvState(PhotoViewControllerValue v) {
    final sc = v.scale;
    if (sc == null) return;
    if (_fitScale == 0) _fitScale = sc;
    final z = _fitScale > 0 && sc > _fitScale * 1.05;
    if (z != _zoomed && mounted) setState(() => _zoomed = z);
  }

  void _zoomBy(int dir) {
    if (_cur.isVideo || _fitScale <= 0) return;
    final cur = (_pvc.scale ?? _fitScale) / _fitScale;
    _pvc.scale = nextZoomFactor(cur, dir) * _fitScale;
  }

  void _zoomFit() {
    _pvs.scaleState = PhotoViewScaleState.initial;
  }

  void _onDoubleTap(Offset at, Size viewport) {
    if (_cur.isVideo || _fitScale <= 0) return;
    if (_zoomed) return _zoomFit(); // the photo view animates back itself
    final m = _cur;
    _zoomFrom = _pvc.scale ?? _fitScale;
    _zoomTo = _fitScale * doubleTapZoomFactor;
    _posFrom = _pvc.position;
    _posTo = doubleTapZoomPosition(
      viewport: viewport,
      image: m.width != null && m.height != null ? Size(m.width!.toDouble(), m.height!.toDouble()) : null,
      tap: at,
    );
    _zoomAnim.forward(from: 0);
  }

  void _onZoomAnim() {
    final t = Curves.easeOut.transform(_zoomAnim.value);
    _pvc.updateMultiple(scale: _zoomFrom + (_zoomTo - _zoomFrom) * t, position: Offset.lerp(_posFrom, _posTo, t));
  }

  /// The photo view with double-tap zoom: raw pointer events, so its own gestures stay as they are.
  Widget _doubleTapZoom(Widget child) => LayoutBuilder(
        builder: (context, box) => Listener(
          onPointerDown: (e) => _taps.down(e.localPosition, DateTime.now()),
          onPointerUp: (e) {
            final at = _taps.up(e.localPosition, DateTime.now());
            if (at != null) _onDoubleTap(at, box.biggest);
          },
          onPointerCancel: (_) => _taps.cancel(),
          child: child,
        ),
      );

  void _resetZoomControllers() {
    _zoomAnim.stop();
    // The photo view on screen still holds the old ones until the next frame. Disposed earlier, they
    // make its own dispose fail, and then the picture it shows is never freed.
    final pvc = _pvc, pvs = _pvs;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      pvc.dispose();
      pvs.dispose();
    });
    _pvc = PhotoViewController()..outputStateStream.listen(_onPvState);
    _pvs = PhotoViewScaleStateController();
    _fitScale = 0;
    _zoomed = false;
    _videoKey = GlobalKey<_VideoPageState>();
  }

  // ---- paging ---------------------------------------------------------------

  Future<void> _maybeLoadMore() async {
    if (widget.loadMore == null || _loadingMore || _moreDone || !shouldLoadMore(_index, _items.length)) return;
    _loadingMore = true;
    try {
      final more = await widget.loadMore!();
      if (more.isEmpty) {
        _moreDone = true;
      } else if (mounted) {
        final have = _items.map((e) => e.id).toSet();
        setState(() => _items.addAll(more.where((m) => !have.contains(m.id))));
      }
    } catch (_) {
      _moreDone = true;
    } finally {
      _loadingMore = false;
    }
    if (mounted && !_moreDone && shouldLoadMore(_index, _items.length)) unawaited(_maybeLoadMore());
  }

  void _go(int delta) {
    final t = (_index + delta).clamp(0, _items.length - 1);
    if (t == _index) return;
    _page.animateToPage(t, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
  }

  void _jump(int i) {
    _page.jumpToPage(i.clamp(0, _items.length - 1));
  }

  void _onPageChanged(int i) {
    setState(() {
      _index = i;
      _resetZoomControllers();
    });
    widget.onShown?.call(_cur);
    _precache(i + 1);
    _precache(i - 1);
    _freeFar();
    _maybeLoadMore();
    _scrollStrip();
    _scheduleSlide();
    if (_playing) _syncWake();
    _castCurrent();
  }

  /// Sends the open item to the TV, when casting.
  Future<void> _castCurrent() async {
    if (_items.isEmpty || _cur.isVault || !ref.read(castProvider).active) return;
    final err = await _cast.show(_cur);
    if (err == null || !mounted) return;
    final l = context.l;
    showSnack(context, err == CastFailure.unsupported ? l.castUnsupported : l.castFailed, error: true);
  }

  void _scrollStrip({bool jump = false}) {
    if (!_showStrip || !_strip.hasClients) return;
    final w = MediaQuery.sizeOf(context).width;
    final target = (_index * _stripItem - (w - _stripItem) / 2).clamp(0.0, _strip.position.maxScrollExtent);
    if (jump) {
      _strip.jumpTo(target);
    } else {
      _strip.animateTo(target, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  static const double _stripItem = 60;

  /// Height of the buttons at the bottom; messages are shown above them.
  double get _barHeight => !_chrome ? 0 : MediaQuery.paddingOf(context).bottom + 40 + (_tools ? 40 + (_showStrip ? 64 : 0) : 0);

  void _precache(int i) {
    final api = ref.read(apiProvider);
    if (api == null || i < 0 || i >= _items.length || _items[i].isVideo) return;
    precacheImage(_imageProvider(api, _items[i]), context);
  }

  void _retryImage(ApiClient api, Media m, {bool manual = false}) {
    _retrying.remove(m.id);
    if (!mounted) return;
    _imageProvider(api, m).evict();
    setState(() => _failures[m.id] = manual ? 0 : (_failures[m.id] ?? 0) + 1);
  }

  Widget _imageFailed(ApiClient api, Media m, Object error) {
    // 415: the server cannot make the large preview of this file; trying again does not help.
    final permanent = error is HttpExceptionWithStatus && error.statusCode == 415;
    final n = permanent ? 2 : (_failures[m.id] ?? 0);
    if (n < 2 && _retrying.add(m.id)) {
      Timer(Duration(seconds: 2 * (n + 1)), () => _retryImage(api, m));
    }
    return Stack(fit: StackFit.expand, children: [
      // the small preview (already shown while loading) stays under the medium one: no blank flash
      PhotoThumb.media(api: api, media: m, fit: BoxFit.contain),
      PhotoThumb.media(api: api, media: m, size: 'md', fit: BoxFit.contain, overlay: true),
      if (permanent)
        const SizedBox.shrink()
      else if (n >= 2)
        Align(
          alignment: const Alignment(0, 0.8),
          child: FilledButton.tonalIcon(
            icon: const Icon(Icons.refresh),
            label: Text(context.l.retry),
            onPressed: () => _retryImage(api, m, manual: true),
          ),
        )
      else
        const Center(child: CircularProgressIndicator()),
    ]);
  }

  /// The large pictures asked for so far. One takes about 20 MB decoded, so only those around the
  /// open item stay in memory; the files stay in the cache on the phone.
  final Set<ImageProvider> _large = {};

  void _freeFar() {
    final api = ref.read(apiProvider);
    if (api == null) return;
    final near = {
      for (var i = _index - 2; i <= _index + 2; i++)
        if (i >= 0 && i < _items.length && !_items[i].isVideo) _provider(api, _items[i]),
    };
    _large.removeWhere((p) {
      if (near.contains(p)) return false;
      p.evict();
      return true;
    });
  }

  ImageProvider _imageProvider(ApiClient api, Media m) {
    final p = _provider(api, m);
    _large.add(p);
    return p;
  }

  ImageProvider _provider(ApiClient api, Media m) => m.isVault
      ? VaultImage(api, api.thumbUrlFor(m, size: 'lg'))
      : CachedNetworkImageProvider(api.thumbUrl(m.id, m.thumbVersion, size: 'lg'), cacheKey: 'm${m.id}-${m.thumbVersion}-lg', headers: api.authHeaders);

  // ---- slideshow ------------------------------------------------------------

  void _toggleSlideshow() {
    setState(() => _playing = !_playing);
    if (_playing) {
      _setChrome(false);
    }
    _scheduleSlide();
    _syncWake();
  }

  /// The screen stays on while the slideshow runs, so it does not stop when the phone would lock.
  /// Asked again on every slide: the video player's full screen turns it off when it closes.
  void _syncWake() => WakelockPlus.toggle(enable: _playing);

  void _scheduleSlide() {
    _slideTimer?.cancel();
    if (!_playing || _items.isEmpty) return;
    final delay = slideshowDelay(_cur, _interval);
    if (delay == null) return; // video: advance on end
    _slideTimer = Timer(delay, () => _advanceFrom(afterTimer: true));
  }

  void _advanceFrom({required bool afterTimer}) {
    if (!afterTimer || !mounted || !_playing) return;
    final atEnd = _index >= _items.length - 1;
    if (atEnd && !_moreDone && widget.loadMore != null) {
      // Wait for more items, then retry shortly.
      _maybeLoadMore();
      _slideTimer = Timer(const Duration(seconds: 1), () => _advanceFrom(afterTimer: true));
      return;
    }
    switch (slideshowStep(atEnd: atEnd, exhausted: _moreDone || widget.loadMore == null)) {
      case SlideStep.advance:
        _go(1);
      case SlideStep.stop:
        setState(() => _playing = false);
        _syncWake();
        _setChrome(true);
    }
  }

  void _onVideoEnded(int mediaId) {
    if (_playing && _cur.id == mediaId) _advanceFrom(afterTimer: true);
  }

  void _setInterval(int s) {
    ref.read(localPrefsProvider).slideshowSeconds = s;
    setState(() => _interval = s);
    _scheduleSlide();
  }

  // ---- chrome ---------------------------------------------------------------

  void _setChrome(bool v) {
    if (_chrome == v) return;
    setState(() => _chrome = v);
    SystemChrome.setEnabledSystemUIMode(v ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky);
  }

  void _toggleTools() {
    final v = !_tools;
    ref.read(localPrefsProvider).viewerTools = v;
    setState(() => _tools = v);
    if (v && _showStrip) WidgetsBinding.instance.addPostFrameCallback((_) => _scrollStrip(jump: true));
  }

  void _toggleStrip() {
    final v = !_showStrip;
    ref.read(localPrefsProvider).viewerStrip = v;
    setState(() => _showStrip = v);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollStrip(jump: true));
  }

  // ---- item actions ---------------------------------------------------------

  void _replace(Media m) => setState(() => _items[_index] = m);

  /// Shows the result of an edit: the changed photo in place of the old one, a copy as the next item.
  /// An overwritten file can come back under another id (its name changed, or an older server).
  void _showEdited(Media old, Media now, {required bool copy}) {
    ref.read(libraryRevisionProvider.notifier).bump();
    final i = _items.indexWhere((x) => x.key == old.key);
    if (i < 0) return;
    if (copy) {
      setState(() => _items.insert(i + 1, now));
      if (i == _index) _go(1);
      return;
    }
    setState(() {
      _items[i] = now;
      if (i == _index) _resetZoomControllers(); // the picture has another shape now
    });
    if (i == _index) {
      widget.onShown?.call(now);
      _castCurrent();
    }
  }

  // A photo shown in place of its RAW file can be swapped for that RAW (and back): RAW id -> the photo.
  final Map<int, Media> _rawOf = {};

  Future<void> _openRaw() async {
    final m = _cur;
    final rawId = m.rawId;
    if (rawId == null || m.isVault) return;
    try {
      final raw = (await ref.read(apiProvider)!.mediaDetail(rawId)).media;
      if (!mounted) return;
      _rawOf[raw.id] = m;
      final i = _items.indexWhere((x) => x.id == m.id);
      if (i >= 0) setState(() => _items[i] = raw);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void _backFromRaw() {
    final photo = _rawOf.remove(_cur.id);
    if (photo != null) _replace(photo);
  }

  Future<void> _toggleFav() async {
    final m = _cur;
    if (m.isVault) return;
    final nv = !m.favorite;
    _replace(m.copyWith(favorite: nv));
    try {
      await ref.read(apiProvider)!.setFavorite(m.id, nv);
      ref.read(libraryRevisionProvider.notifier).bump();
    } catch (e) {
      _replace(m);
      if (mounted) showError(context, e);
    }
  }

  void _dropCurrent() {
    setState(() {
      _items.removeAt(_index);
      if (_items.isNotEmpty && _index >= _items.length) _index = _items.length - 1;
    });
    if (_items.isEmpty) {
      Navigator.pop(context);
    } else {
      _resetZoomControllers();
      _page.jumpToPage(_index);
      widget.onShown?.call(_cur);
    }
  }

  Future<void> _delete() async {
    final m = _cur;
    if (m.isVault) {
      if (await deleteVaultEntries(context, ref, m.vaultId!, const [], [m])) _dropCurrent();
      return;
    }
    if (!await deletePaths(context, ref, [m.path], what: context.l.confirmDeleteOne(m.name))) return;
    if (mounted) _dropCurrent();
  }

  Future<void> _rename() async {
    final m = _cur;
    final name = await promptText(context, context.l.rename, initial: m.name, validator: (v) => validateName(context, v));
    if (name == null || name == m.name || !mounted) return;
    try {
      final api = ref.read(apiProvider)!;
      final np = m.isVault ? await api.vaultRename(m.vaultId!, m.path, name) : await api.rename(m.path, name);
      if (m.isVault) {
        // The item id may change with the name; reload the vault list on return.
        _replace(m.copyWith(name: name, path: np));
        if (mounted) showSnack(context, context.l.renamedOk);
        return;
      }
      _replace(m.copyWith(name: name, path: np));
      ref.read(libraryRevisionProvider.notifier).bump();
      if (mounted) showSnack(context, context.l.renamedOk);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  /// Lets the user pick the folder on the photo's branch whose cover the photo becomes.
  Future<void> _loginPicture() async {
    final m = _cur;
    if (!await confirm(context, context.l.loginPicMenu, body: context.l.loginPicConfirm)) return;
    try {
      await ref.read(apiProvider)!.setLoginPicture(m.id);
      if (mounted) showSnack(context, context.l.loginPicSet);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _folderCover() async {
    final m = _cur;
    final api = ref.read(apiProvider)!;
    final List<CoverFolder> folders;
    try {
      folders = (await api.coverFolders(m.id)).reversed.toList();
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    if (!mounted) return;
    final picked = await showModalBottomSheet<CoverFolder>(
      context: context,
      showDragHandle: true,
      builder: (c) {
        final l = c.l;
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ListTile(title: Text(l.folderCoverTitle, style: c.tt.titleMedium), subtitle: Text(l.folderCoverHint)),
              if (folders.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(l.folderCoverNone)),
              for (final (i, f) in folders.indexed)
                ListTile(
                  contentPadding: EdgeInsets.only(left: 16.0 + i * 16, right: 16),
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(f.name),
                  trailing: f.isCover ? Chip(label: Text(l.folderCoverCurrent), visualDensity: VisualDensity.compact) : null,
                  enabled: !f.isCover,
                  onTap: () => Navigator.pop(c, f),
                ),
            ]),
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    try {
      await api.setFolderCover(picked.path, m.id);
      ref.read(libraryRevisionProvider.notifier).bump();
      if (mounted) showSnack(context, context.l.folderCoverSet(picked.name));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _editDate() async {
    final m = _cur;
    final initial = m.displayDate;
    final d = await showDatePicker(context: context, initialDate: initial, firstDate: DateTime(1900), lastDate: DateTime.now().add(const Duration(days: 1)));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
    if (t == null || !mounted) return;
    final nd = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    try {
      final updated = await ref.read(apiProvider)!.setTakenAt(m.id, nd);
      _replace(updated);
      ref.read(libraryRevisionProvider.notifier).bump();
      if (mounted) showSnack(context, context.l.dateChanged);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _transfer({required bool copy}) async {
    final ok = await transferPaths(context, ref, [_cur.path], copy: copy);
    if (ok && !copy && mounted) _dropCurrent();
  }

  Future<void> _quickRotate(int degrees) async {
    final m = _cur;
    if (m.isVideo) return;
    final mode = (m.isRaw || !m.rights.edit || !m.rights.delete) ? 'copy' : 'overwrite';
    try {
      final res = await runWithProgress<Media>(context, context.l.saving, (_, _) => ref.read(apiProvider)!.editFor(m, [{'op': 'rotate', 'degrees': degrees}], saveMode: mode));
      if (res == null || !mounted) return;
      _showEdited(m, res, copy: mode == 'copy');
      showSnack(context, context.l.rotated);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _edit() async {
    final m = _cur;
    final res = await Navigator.of(context, rootNavigator: true).push<EditResult>(MaterialPageRoute(builder: (_) => EditorPage(media: m)));
    if (res == null || !mounted) return;
    _showEdited(m, res.media, copy: res.copy);
  }

  Future<void> _showInfo() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _InfoSheet(media: _cur),
    );
  }

  void _showInFolder() {
    final folder = _cur.parentPath;
    if (folder.isEmpty) return;
    final router = GoRouter.of(context);
    _setChrome(true);
    Navigator.of(context).pop();
    router.go('/folders');
    router.push(Uri(path: '/folders/browse', queryParameters: {'path': folder}).toString());
  }

  // ---- keyboard / D-pad -----------------------------------------------------

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowRight) {
      if (_zoomed) {
        final dx = k == LogicalKeyboardKey.arrowLeft ? 80.0 : -80.0;
        _pvc.position = _pvc.position + Offset(dx, 0);
      } else {
        _go(k == LogicalKeyboardKey.arrowLeft ? -1 : 1);
      }
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.arrowDown) {
      if (_zoomed) {
        final dy = k == LogicalKeyboardKey.arrowUp ? 80.0 : -80.0;
        _pvc.position = _pvc.position + Offset(0, dy);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (k == LogicalKeyboardKey.escape) {
      if (_zoomed) {
        _zoomFit();
      } else {
        Navigator.of(context).maybePop();
      }
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.mediaPlayPause) {
      final v = _videoKey.currentState;
      if (_cur.isVideo && v != null && v.ready) {
        v.togglePlay();
      } else {
        _toggleSlideshow();
      }
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.home) {
      _jump(0);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.end) {
      _jump(_items.length - 1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.add || k == LogicalKeyboardKey.equal || k == LogicalKeyboardKey.numpadAdd) {
      _zoomBy(1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.minus || k == LogicalKeyboardKey.numpadSubtract) {
      _zoomBy(-1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.digit0) {
      _zoomFit();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.keyI) {
      _showInfo();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.keyF) {
      _toggleFav();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.select || k == LogicalKeyboardKey.numpadEnter) {
      _setChrome(!_chrome);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ---- build ----------------------------------------------------------------

  /// A menu item that is on or off: its text in line with the other items, the mark at the end.
  PopupMenuItem<String> _switchItem(String value, String text, {required bool on}) => PopupMenuItem(
        value: value,
        child: Semantics(
          checked: on,
          child: Row(children: [
            Expanded(child: Text(text)),
            if (on) const Padding(padding: EdgeInsetsDirectional.only(start: 12), child: Icon(Icons.check, size: 20)),
          ]),
        ),
      );

  Widget _navButton({required IconData icon, required String tooltip, required VoidCallback onTap}) => Material(
        color: Colors.black45,
        shape: const CircleBorder(),
        child: IconButton(icon: Icon(icon, color: Colors.white), tooltip: tooltip, onPressed: onTap),
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(apiProvider);
    if (api == null || _items.isEmpty) return const Scaffold(backgroundColor: Colors.black);
    final m = _cur;
    final compact = VisualDensity.compact;
    final canEditImage = !m.isVideo && (m.rights.edit || m.rights.create) && m.hasPath;
    final casting = ref.watch(castProvider.select((s) => s.active));
    // Not enough room for every button beside the name: the filmstrip switch goes to the menu.
    final narrow = MediaQuery.sizeOf(context).width < 400;
    return SecureScope(
      enabled: m.isVault,
      child: Theme(
      data: Theme.of(context).copyWith(
        brightness: Brightness.dark,
        iconTheme: const IconThemeData(color: Colors.white),
        snackBarTheme: Theme.of(context).snackBarTheme.copyWith(insetPadding: EdgeInsets.fromLTRB(15, 5, 15, 10 + _barHeight)),
      ),
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(children: [
            PageView.builder(
              controller: _page,
              itemCount: _items.length,
              physics: _zoomed ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
              onPageChanged: _onPageChanged,
              itemBuilder: (context, i) {
                final it = _items[i];
                final active = i == _index;
                if (it.isVideo && casting && !it.isVault) {
                  return CastVideoPanel(
                    key: ValueKey('c${it.id}'),
                    thumb: PhotoThumb.media(api: api, media: it, fit: BoxFit.contain),
                    onTap: () => _setChrome(!_chrome),
                    durationMs: it.durationMs,
                  );
                }
                if (it.isVideo) {
                  return _VideoPage(
                    key: active ? _videoKey : ValueKey('v${it.id}-${it.thumbVersion}'),
                    api: api,
                    media: it,
                    active: active,
                    onTap: () => _setChrome(!_chrome),
                    onEnded: () => _onVideoEnded(it.id),
                    onPlaying: _scheduleSlide,
                  );
                }
                final photo = PhotoView(
                  key: ValueKey('p${it.id}-${it.thumbVersion}-${_failures[it.id] ?? 0}'),
                  imageProvider: _imageProvider(api, it),
                  controller: active ? _pvc : null,
                  scaleStateController: active ? _pvs : null,
                  minScale: PhotoViewComputedScale.contained,
                  maxScale: PhotoViewComputedScale.covered * 4,
                  // its own double tap does nothing: ours zooms at the tapped spot
                  scaleStateCycle: (s) => s,
                  heroAttributes: null,
                  backgroundDecoration: const BoxDecoration(color: Colors.black),
                  onTapUp: (_, _, _) => _setChrome(!_chrome),
                  loadingBuilder: (c, ev) => Stack(fit: StackFit.expand, children: [
                    PhotoThumb.media(api: api, media: it, fit: BoxFit.contain),
                    const Center(child: CircularProgressIndicator()),
                  ]),
                  errorBuilder: (c, e, s) => _imageFailed(api, it, e),
                );
                return active ? _doubleTapZoom(photo) : photo;
              },
            ),
            // Side navigation buttons (in addition to swiping).
            if (_chrome && _tools && !_zoomed) ...[
              if (_index > 0)
                Positioned(left: 8, top: 0, bottom: 0, child: Center(child: _navButton(icon: Icons.chevron_left, tooltip: l.previous, onTap: () => _go(-1)))),
              if (_index < _items.length - 1)
                Positioned(right: 8, top: 0, bottom: 0, child: Center(child: _navButton(icon: Icons.chevron_right, tooltip: l.next, onTap: () => _go(1)))),
            ],
            AnimatedOpacity(
              opacity: _chrome ? 1 : 0,
              duration: const Duration(milliseconds: 150),
              child: IgnorePointer(
                ignoring: !_chrome,
                child: Column(children: [
                  Container(
                    decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black87, Colors.transparent])),
                    child: SafeArea(
                      bottom: false,
                      child: Row(children: [
                        IconButton(icon: const Icon(Icons.arrow_back), tooltip: l.back, onPressed: () => Navigator.pop(context)),
                        if (!_tools) const Spacer(),
                        if (!_tools && !m.isVault) const TvCastButton(),
                        if (_tools) ...[
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                              Text('${l.viewerCounter(_index + 1, _total)}  -  ${formatDateTime(context, m.displayDate)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            ]),
                          ),
                          if (!m.isRaw && m.rawId != null && !m.isVault)
                            _RawChip(label: '+RAW', tooltip: l.viewerOpenRaw, onTap: _openRaw)
                          else if (m.isRaw && _rawOf.containsKey(m.id))
                            _RawChip(label: 'RAW ✕', tooltip: l.viewerBackFromRaw, onTap: _backFromRaw),
                          if (!m.isVault) const TvCastButton(),
                          IconButton(
                            icon: Icon(_playing ? Icons.pause_circle_outline : Icons.slideshow),
                            tooltip: _playing ? l.slideshowPause : l.slideshowPlay,
                            onPressed: _toggleSlideshow,
                          ),
                          PopupMenuButton<int>(
                            icon: const Icon(Icons.timer_outlined),
                            tooltip: l.slideshowInterval,
                            initialValue: _interval,
                            onSelected: _setInterval,
                            itemBuilder: (_) => [for (final s in slideshowIntervals) CheckedPopupMenuItem(value: s, checked: s == _interval, child: Text(l.secondsN(s)))],
                          ),
                          if (!narrow) IconButton(icon: Icon(_showStrip ? Icons.view_carousel : Icons.view_carousel_outlined), tooltip: l.filmstrip, onPressed: _toggleStrip),
                          PopupMenuButton<String>(
                            iconColor: Colors.white,
                            tooltip: l.more,
                            onSelected: (v) {
                              switch (v) {
                                case 'save':
                                  if (m.isVault) {
                                    saveVaultItemsToDevice(context, ref, [m]);
                                  } else {
                                    saveToDevice(context, api, [m]);
                                  }
                                case 'album':
                                  addMediaToAlbum(context, ref, [m.id]);
                                case 'rename':
                                  _rename();
                                case 'folder':
                                  _showInFolder();
                                case 'date':
                                  _editDate();
                                case 'move':
                                  _transfer(copy: false);
                                case 'copy':
                                  _transfer(copy: true);
                                case 'cover':
                                  _folderCover();
                                case 'login':
                                  _loginPicture();
                                case 'quality':
                                  final v = _videoKey.currentState;
                                  v?.setSmall(!v.small);
                                case 'strip':
                                  _toggleStrip();
                              }
                            },
                            itemBuilder: (_) => [
                              if (m.isVideo && _videoKey.currentState?.hasQualities == true)
                                _switchItem('quality', l.videoWatch1080, on: _videoKey.currentState!.small),
                              if (!m.isVault && m.hasPath && m.rights.move) PopupMenuItem(value: 'move', child: Text(l.moveTo)),
                              if (!m.isVault && m.hasPath && m.rights.read) PopupMenuItem(value: 'copy', child: Text(l.copyTo)),
                              if (m.hasPath && m.rights.move) PopupMenuItem(value: 'rename', child: Text(l.rename)),
                              if (!m.isVault && m.hasPath && m.rights.edit) PopupMenuItem(value: 'date', child: Text(l.editDate)),
                              if (!m.isVault) PopupMenuItem(value: 'album', child: Text(l.addToAlbum)),
                              PopupMenuItem(value: 'save', child: Text(m.isVault ? l.vaultExportToDevice : l.saveToDevice)),
                              if (!m.isVault && m.hasPath) PopupMenuItem(value: 'cover', child: Text(l.folderCoverMenu)),
                              // The server's picture for everybody: administrators, from 1.16.0.
                              if (!m.isVault && !m.isVideo && m.hasPath && m.rights.share && ref.read(authProvider).user?.isAdmin == true && ref.read(authProvider).settings.theme != null)
                                PopupMenuItem(value: 'login', child: Text(l.loginPicMenu)),
                              if (!m.isVault && m.hasPath) PopupMenuItem(value: 'folder', child: Text(l.showInFolder)),
                              if (narrow) _switchItem('strip', l.filmstrip, on: _showStrip),
                            ],
                          ),
                        ],
                      ]),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black87, Colors.transparent])),
                    child: SafeArea(
                      top: false,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          visualDensity: compact,
                          icon: Icon(_tools ? Icons.expand_more : Icons.expand_less),
                          tooltip: _tools ? l.viewerHideTools : l.viewerShowTools,
                          onPressed: _toggleTools,
                        ),
                        if (_tools && _showStrip) _filmstrip(api),
                        if (_tools)
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(minWidth: MediaQuery.sizeOf(context).width),
                              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                                if (!m.isVault)
                                  IconButton(
                                    visualDensity: compact,
                                    icon: Icon(m.favorite ? Icons.favorite : Icons.favorite_border, color: m.favorite ? Colors.redAccent : Colors.white),
                                    tooltip: l.favorite,
                                    onPressed: _toggleFav,
                                  ),
                                IconButton(
                                    visualDensity: compact,
                                    icon: const Icon(Icons.ios_share),
                                    tooltip: l.share,
                                    onPressed: () => m.isVault ? shareVaultItems(context, ref, [m]) : shareMedia(context, api, [m])),
                                if (!m.isVideo) ...[
                                  IconButton(visualDensity: compact, icon: const Icon(Icons.zoom_out), tooltip: l.zoomOut, onPressed: () => _zoomBy(-1)),
                                  IconButton(visualDensity: compact, icon: const Icon(Icons.zoom_in), tooltip: l.zoomIn, onPressed: () => _zoomBy(1)),
                                  IconButton(visualDensity: compact, icon: const Icon(Icons.fit_screen_outlined), tooltip: l.zoomFit, onPressed: _zoomFit),
                                ],
                                if (canEditImage) ...[
                                  IconButton(visualDensity: compact, icon: const Icon(Icons.rotate_left), tooltip: l.rotateLeft, onPressed: () => _quickRotate(270)),
                                  IconButton(visualDensity: compact, icon: const Icon(Icons.rotate_right), tooltip: l.rotateRight, onPressed: () => _quickRotate(90)),
                                ],
                                IconButton(visualDensity: compact, icon: const Icon(Icons.info_outline), tooltip: l.info, onPressed: _showInfo),
                                if (m.hasPath && (m.rights.edit || m.rights.create)) IconButton(visualDensity: compact, icon: const Icon(Icons.tune), tooltip: l.edit, onPressed: _edit),
                                if (m.hasPath && m.rights.delete) IconButton(visualDensity: compact, icon: const Icon(Icons.delete_outline), tooltip: l.delete, onPressed: _delete),
                              ]),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    ));
  }

  Widget _filmstrip(ApiClient api) => SizedBox(
        height: 64,
        child: ListView.builder(
          controller: _strip,
          scrollDirection: Axis.horizontal,
          itemCount: _items.length,
          itemExtent: _stripItem,
          itemBuilder: (c, i) {
            final it = _items[i];
            return GestureDetector(
              onTap: () => _jump(i),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: DecoratedBox(
                  decoration: BoxDecoration(border: Border.all(color: i == _index ? Colors.white : Colors.transparent, width: 2), borderRadius: BorderRadius.circular(6)),
                  child: ClipRRect(borderRadius: BorderRadius.circular(4), child: PhotoThumb.media(api: api, media: it, cacheWidth: 140)),
                ),
              ),
            );
          },
        ),
      );
}

class _VideoPage extends StatefulWidget {
  const _VideoPage({super.key, required this.api, required this.media, required this.active, required this.onTap, this.onEnded, this.onPlaying});
  final ApiClient api;
  final Media media;
  final bool active;
  final VoidCallback onTap;

  /// Called once when playback reaches the end (slideshow advance).
  final VoidCallback? onEnded;
  final VoidCallback? onPlaying;

  @override
  State<_VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<_VideoPage> {
  VideoPlayerController? _vc;
  ChewieController? _cc;
  double _progress = 0;
  String? _error;
  bool _disposed = false;
  bool _endedFired = false;
  bool _converted = false;

  /// Chosen by hand for this video; null = the original, on mobile data the smaller copy when ready.
  bool? _small;

  /// What plays, when the video can be had in more than one quality.
  String? _quality;

  /// Counts the openings, so that an older one still waiting gives up.
  int _opening = 0;
  Duration _resumeAt = Duration.zero;

  bool get hasQualities => _quality != null || _small != null;
  bool get small => _small ?? _quality == '1080';

  /// Goes on from the same place in the other quality.
  Future<void> setSmall(bool v) async {
    if (v == small) return;
    _small = v;
    await _reopen();
  }

  bool get ready => _vc != null;

  void togglePlay() {
    final vc = _vc;
    if (vc == null) return;
    vc.value.isPlaying ? vc.pause() : vc.play();
  }

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  void _onValue() {
    final vc = _vc;
    if (vc == null || _disposed) return;
    final v = vc.value;
    if (v.hasError) {
      _retryConverted();
      return;
    }
    final dur = v.duration.inMilliseconds;
    if (dur > 0 && v.position.inMilliseconds >= dur - 250 && !v.isPlaying) {
      if (!_endedFired && widget.active) {
        _endedFired = true;
        widget.onEnded?.call();
      }
    } else if (v.isPlaying) {
      _endedFired = false;
    }
  }

  /// The player gave up while playing (some phones notice only then that they cannot decode the
  /// original): once more, with the converted copy.
  Future<void> _retryConverted() async {
    if (_converted) return;
    _converted = true;
    await _reopen();
  }

  Future<void> _reopen() async {
    final n = ++_opening;
    final vc = _vc, cc = _cc;
    vc?.removeListener(_onValue);
    if (vc != null) _resumeAt = vc.value.position;
    setState(() {
      _vc = null;
      _cc = null;
      _progress = 0;
      _error = null;
    });
    // The widget that shows it goes first.
    await Future<void>.delayed(Duration.zero);
    cc?.dispose();
    await vc?.dispose();
    if (!_disposed && n == _opening) await _prepare();
  }

  Future<void> _prepare() async {
    final n = _opening;
    bool gone() => _disposed || n != _opening;
    try {
      final quality = _small == null ? (await onMobileData() ? 'auto' : null) : (_small! ? '1080' : null);
      if (gone()) return;
      String? opened;
      final vc = await openVideo(
        widget.api,
        widget.media,
        convert: _converted,
        quality: quality,
        cancelled: gone,
        onProgress: (p) => setState(() => _progress = p),
        onReady: (info) => opened = info.quality,
      );
      if (vc == null) return;
      if (_resumeAt > Duration.zero) await vc.seekTo(_resumeAt);
      if (gone()) {
        await vc.dispose();
        return;
      }
      vc.addListener(_onValue);
      final cc = ChewieController(
        videoPlayerController: vc,
        autoPlay: widget.active,
        looping: false,
        aspectRatio: vc.value.aspectRatio == 0 ? 16 / 9 : vc.value.aspectRatio,
        allowFullScreen: false,
        // one bar: play, jumps, time and the progress bar on a single line (the material
        // controls put the time and the progress bar on two lines)
        customControls: const CupertinoControls(backgroundColor: Color(0xAA000000), iconColor: Colors.white),
      );
      setState(() {
        _vc = vc;
        _cc = cc;
        _quality = opened;
      });
    } on VideoFailed {
      if (mounted && !gone()) setState(() => _error = 'failed');
    } catch (e) {
      if (mounted && !gone()) setState(() => _error = errorText(context, e));
    }
  }

  @override
  void didUpdateWidget(covariant _VideoPage old) {
    super.didUpdateWidget(old);
    if (!widget.active && old.active) _vc?.pause();
    if (widget.active && !old.active) {
      _endedFired = false;
      _vc?.seekTo(Duration.zero);
      _vc?.play();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _vc?.removeListener(_onValue);
    _cc?.dispose();
    _vc?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    if (_cc != null) return Center(child: Chewie(controller: _cc!));
    return GestureDetector(
      onTap: widget.onTap,
      child: Stack(fit: StackFit.expand, children: [
        PhotoThumb.media(api: widget.api, media: widget.media, fit: BoxFit.contain),
        Container(color: Colors.black38),
        Center(
          child: _error != null
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.error_outline, color: Colors.white, size: 48),
                  const SizedBox(height: 8),
                  Text(_error == 'failed' ? l.videoFailed : _error!, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center),
                ])
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  CircularProgressIndicator(value: _progress > 0 ? _progress : null),
                  if (_progress > 0) ...[
                    const SizedBox(height: 12),
                    Text(l.videoProcessing((_progress * 100).round()), style: const TextStyle(color: Colors.white)),
                  ],
                ]),
        ),
      ]),
    );
  }
}

class _InfoSheet extends ConsumerWidget {
  const _InfoSheet({required this.media});
  final Media media;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return FutureBuilder<MediaDetail>(
      future: ref.read(apiProvider)!.detailFor(media),
      builder: (context, snap) {
        final d = snap.data;
        final m = d?.media ?? media;
        final ex = d?.exif ?? const <String, dynamic>{};
        Widget row(IconData icon, String title, String? sub) => sub == null || sub.isEmpty
            ? const SizedBox.shrink()
            : ListTile(leading: Icon(icon), title: Text(title), subtitle: Text(sub), dense: true);
        final camera = [ex['make'], ex['model']].where((e) => e != null && '$e'.isNotEmpty).join(' ');
        final tech = [
          if (ex['fNumber'] != null) 'f/${ex['fNumber']}',
          if (ex['exposureTime'] != null) '${ex['exposureTime']} s',
          if (ex['focalLength'] != null) '${ex['focalLength']} mm',
          if (ex['iso'] != null) 'ISO ${ex['iso']}',
        ].join('  ');
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
            child: ListView(shrinkWrap: true, children: [
              ListTile(
                title: Text(l.info, style: context.tt.titleMedium),
                trailing: IconButton(icon: const Icon(Icons.close), tooltip: l.closeInfo, onPressed: () => Navigator.pop(context)),
              ),
              ListTile(leading: const Icon(Icons.image_outlined), title: Text(m.name), dense: true),
              row(Icons.calendar_today_outlined, l.date, formatDateTime(context, m.displayDate)),
              row(Icons.straighten, l.dimensions,
                  m.width != null ? '${m.width} x ${m.height}  -  ${formatBytes(m.size)}${m.durationMs != null ? '  -  ${formatDuration(m.durationMs)}' : ''}' : formatBytes(m.size)),
              row(Icons.folder_outlined, l.folder, d == null ? (m.path.isEmpty ? null : m.path) : d.folderPath),
              row(Icons.photo_camera_outlined, camera, [if ('${ex['lens'] ?? ''}'.isNotEmpty) '${ex['lens']}', tech].where((s) => s.isNotEmpty).join('\n')),
              if (d?.place != null) row(Icons.place_outlined, l.placeLabel, d!.place!.label),
              if (d != null && d.hasGps) ...[
                if (d.place == null) row(Icons.place_outlined, l.location, '${d.latitude!.toStringAsFixed(5)}, ${d.longitude!.toStringAsFixed(5)}'),
                Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: MiniMap(lat: d.latitude!, lon: d.longitude!)),
              ],
              if (d != null && d.albums.isNotEmpty) row(Icons.photo_album_outlined, l.inAlbums, d.albums.map((a) => a.name).join(', ')),
              if (d != null && d.faces.isNotEmpty) FacesSection(mediaId: m.id, faces: d.faces),
              if (snap.connectionState != ConnectionState.done) const LinearProgressIndicator(),
              if (snap.hasError) Padding(padding: const EdgeInsets.all(16), child: Text(errorText(context, snap.error!))),
            ]),
          ),
        );
      },
    );
  }
}

/// The yellow RAW label of the top bar, as a button: opens the RAW file of a photo or goes back.
class _RawChip extends StatelessWidget {
  const _RawChip({required this.label, required this.tooltip, required this.onTap});
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Material(
            color: const Color(0xFFE9B949),
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(label, style: const TextStyle(color: Color(0xFF2A2100), fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ),
      );
}
