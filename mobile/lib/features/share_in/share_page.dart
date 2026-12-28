import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../api/models.dart';
import '../../backup/backup_controller.dart';
import '../../backup/backup_db.dart';
import '../../backup/backup_engine.dart';
import '../../backup/backup_logic.dart';
import '../../core/gallery_access.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';
import '../../ui/folder_picker.dart';
import '../../vault/vault_logic.dart';
import 'share_inbox.dart';
import 'share_upload.dart';

/// Where shared photos go by default: next to the backup of this phone.
final shareTargetProvider = FutureProvider.autoDispose<ShareTarget>((ref) async {
  final auth = ref.read(authProvider);
  final cfg = ref.read(backupConfigProvider);
  final dir = backupDirectory(auth.settings.backupFolder);
  try {
    // A locked folder would encrypt them, and its content cannot be in an album.
    if (isInsideVault(dir, await ref.read(apiProvider)!.vaults())) return const ShareTarget('/personal');
  } catch (_) {
    // Servers without locked folders.
  }
  final acc = await ref.read(secureStoreProvider).backupAccount();
  final device = await backupDeviceName(cfg, await BackupDb.open(acc?.backupDb ?? 'backup_state.db'));
  return ShareTarget(dir, device: device, layout: cfg.layout);
});

/// Looks a shared file up in what the backup sent to the account shown.
final shareBackedUpProvider = FutureProvider.autoDispose<Future<String?> Function(SharedFile)?>((ref) async {
  final acc = ref.read(authProvider).account;
  if (acc == null) return null;
  final db = await BackupDb.open(acc.backupDb);
  return (f) async {
    final id = f.assetId;
    final rec = id == null ? null : await db.get(id);
    return isDone(rec, f.modified ?? 0) ? rec!.sha1 : null;
  };
});

/// The folder shared files are copied to while they are uploaded; replaced in tests.
final shareTempProvider = FutureProvider<Directory>((ref) async => Directory(p.join((await getTemporaryDirectory()).path, 'share_in')));

/// "Share" to PhotoRack from the phone's gallery: choose the album the photos go to, or only save
/// them on the server.
class SharePage extends ConsumerStatefulWidget {
  const SharePage({super.key, required this.files});
  final List<SharedFile> files;

  @override
  ConsumerState<SharePage> createState() => _SharePageState();
}

enum _Step { choose, working, finished }

class _SharePageState extends ConsumerState<SharePage> {
  late Future<List<Album>> _albums = _load();
  late final Map<int, Future<Uint8List?>> _thumbs = {};
  ShareTarget? _picked;
  String _filter = '';

  _Step _step = _Step.choose;
  ShareUploader? _up;
  Album? _album;
  String? _newName;
  ShareTarget? _target;
  int _index = 0;
  double _fraction = 0;
  int _added = 0;
  Object? _error;

  @override
  void initState() {
    super.initState();
    // Kept while the page is open: the upload needs them after the list of albums is gone.
    ref.listenManual(shareTargetProvider, (_, _) {});
    ref.listenManual(shareBackedUpProvider, (_, _) {});
  }

  Future<List<Album>> _load() async {
    final all = await ref.read(apiProvider)!.albums();
    // Most recently changed first: the album being filled now is usually on top.
    return all.where((a) => a.canWrite).toList()..sort((a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)));
  }

  /// Closes the page and returns to the app that shared.
  void _leave() {
    final source = ref.read(shareSourceProvider);
    Navigator.of(context).pop();
    unawaited(source.leave().catchError((_) {}));
  }

  Future<bool> _pickTarget({String? start}) async {
    final l = context.l;
    final dir = await pickFolder(context, title: l.shareSaveIn, confirmLabel: l.shareSaveHere, start: start ?? _picked?.directory ?? '/personal');
    if (dir == null || !mounted) return false;
    setState(() => _picked = ShareTarget(dir));
    return true;
  }

  Future<void> _toAlbum(Album a) async {
    // An album of another user shows only what its owner can see: the own backup folder is not.
    if (!a.isOwner && _picked == null) {
      final l = context.l;
      if (!await confirm(context, a.name, body: l.shareOtherAlbum(a.owner?.displayName ?? ''), action: l.sharePickFolder) || !mounted) return;
      if (!await _pickTarget(start: '/')) return;
    }
    await _start(album: a);
  }

  Future<void> _newAlbum() async {
    final l = context.l;
    final name = await promptText(context, l.newAlbum, hint: l.albumName, validator: (v) => v.isEmpty ? l.errInvalidName : null);
    if (name != null && name.isNotEmpty && mounted) await _start(name: name);
  }

  Future<void> _start({Album? album, String? name}) async {
    setState(() {
      _step = _Step.working;
      _album = album;
      _newName = name;
      _added = 0;
      _index = 0;
      _fraction = 0;
    });
    try {
      // Best effort: without it the photo goes up without its place.
      await requestMediaLocation();
      _target = _picked ?? await ref.read(shareTargetProvider.future);
      _up = ShareUploader(
        api: ref.read(apiProvider)!,
        source: ref.read(shareSourceProvider),
        tempDir: await ref.read(shareTempProvider.future),
        files: widget.files,
        backedUpAs: await ref.read(shareBackedUpProvider.future),
      );
    } catch (e) {
      if (mounted) _finish(e);
      return;
    }
    await _run();
  }

  Future<void> _run() async {
    final up = _up!;
    final api = ref.read(apiProvider)!;
    // Into an own album goes any copy that is on the server. For an album of another user, and
    // without an album, the photo must be in the folder chosen here.
    final reuse = _newName != null || (_album?.isOwner ?? false);
    setState(() {
      _step = _Step.working;
      _error = null;
    });
    try {
      await up.run(_target!, reuse: reuse, onProgress: (i, f) {
        if (mounted) {
          setState(() {
            _index = i;
            _fraction = f;
          });
        }
      });
      if (up.cancelled) {
        if (mounted) setState(() => _step = _Step.choose);
        return;
      }
      final ids = up.mediaIds;
      if (ids.isNotEmpty) {
        if (_album case final a?) {
          _added += await api.addToAlbum(a.id, ids);
        } else if (_newName case final name?) {
          final a = await api.createAlbum(name, mediaIds: ids);
          _album = a;
          _added = ids.length;
        }
      }
      if (mounted) _finish(null);
    } catch (e) {
      if (mounted) _finish(e);
    }
  }

  void _finish(Object? error) {
    ref.read(libraryRevisionProvider.notifier).bump();
    setState(() {
      _error = error;
      _step = _Step.finished;
    });
  }

  void _openAlbum(Album a) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go('/albums/${a.id}');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step != _Step.working) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.addToAlbum),
          leading: _step == _Step.working ? null : IconButton(icon: const Icon(Icons.close), tooltip: l.cancel, onPressed: _leave),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: switch (_step) {
            _Step.choose => _choose(context),
            _Step.working => _working(context),
            _Step.finished => _finished(context),
          },
        ),
      ),
    );
  }

  Widget _strip(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.files.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (c, i) => _Thumb(video: widget.files[i].isVideo, bytes: _thumbs[i] ??= ref.read(shareSourceProvider).thumb(widget.files[i]).catchError((_) => null)),
            ),
          ),
          const SizedBox(height: 6),
          Text(context.l.itemsCount(widget.files.length), style: context.tt.labelLarge),
        ]),
      );

  Widget _choose(BuildContext context) {
    final l = context.l;
    final api = ref.watch(apiProvider)!;
    final auth = ref.watch(authProvider);
    final target = _picked ?? ref.watch(shareTargetProvider).value;
    return FutureBuilder<List<Album>>(
      future: _albums,
      builder: (context, snap) {
        final albums = snap.data ?? const <Album>[];
        final needle = _filter.trim().toLowerCase();
        return ListView(children: [
          _strip(context),
          if (auth.accounts.length > 1 && auth.account != null)
            ListTile(leading: const Icon(Icons.person_outline), title: Text(auth.account!.displayName.isEmpty ? auth.account!.username : auth.account!.displayName), subtitle: Text(auth.account!.url)),
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(l.shareSaveIn),
            subtitle: Text([if (target != null) target.label, l.shareSaveHint].join('\n')),
            isThreeLine: true,
            trailing: const Icon(Icons.edit_outlined),
            onTap: _pickTarget,
          ),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.add_circle_outline), title: Text(l.newAlbum), onTap: _newAlbum),
          ListTile(leading: const Icon(Icons.cloud_upload_outlined), title: Text(l.shareNoAlbum), onTap: _start),
          if (albums.length > 6)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.findAlbum, isDense: true, border: const OutlineInputBorder()),
                onChanged: (v) => setState(() => _filter = v),
              ),
            ),
          if (snap.connectionState != ConnectionState.done)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
          else if (snap.hasError)
            ErrorView(error: snap.error!, onRetry: () => setState(() => _albums = _load()))
          else
            for (final a in albums.where((a) => a.name.toLowerCase().contains(needle)))
              ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox.square(
                    dimension: 44,
                    child: a.coverId == null
                        ? ColoredBox(color: context.cs.surfaceContainerHighest, child: const Icon(Icons.photo_album_outlined))
                        : PhotoThumb(api: api, id: a.coverId!, version: a.coverThumbVersion, cacheWidth: 132),
                  ),
                ),
                title: Text(a.name),
                subtitle: Text([l.itemsCount(a.itemCount), if (!a.isOwner && a.owner != null) l.albumOwnerLabel(a.owner!.displayName)].join('  -  ')),
                onTap: () => _toAlbum(a),
              ),
        ]);
      },
    );
  }

  Widget _working(BuildContext context) {
    final l = context.l;
    final n = widget.files.length;
    return ListView(children: [
      _strip(context),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.uploading, style: context.tt.titleMedium),
          const SizedBox(height: 4),
          Text(l.uploadingFile(_index + 1, n)),
          const SizedBox(height: 12),
          LinearProgressIndicator(value: _fraction == 0 ? null : _fraction),
          if (n > 1) ...[const SizedBox(height: 12), LinearProgressIndicator(value: ((_index + _fraction) / n).clamp(0.0, 1.0))],
          const SizedBox(height: 16),
          OutlinedButton(onPressed: () => _up?.cancel(), child: Text(l.cancel)),
        ]),
      ),
    ]);
  }

  Widget _finished(BuildContext context) {
    final l = context.l;
    final failed = _up?.failed ?? const <ShareItem>[];
    final ids = _up?.mediaIds ?? const <int>[];
    final album = _album;
    final ok = _error == null && failed.isEmpty;
    final rest = ids.length - _added;
    final error = TextStyle(color: context.cs.error);
    return ListView(children: [
      _strip(context),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (_error != null)
            Text(errorText(context, _error!), style: error)
          else if (ids.isNotEmpty && album == null)
            _line(Icons.check_circle_outline, l.shareSaved(ids.length))
          else if (ids.isNotEmpty && album != null) ...[
            if (_added > 0) _line(Icons.check_circle_outline, '${album.name}: ${l.addedToAlbum(_added)}'),
            if (rest > 0) _line(Icons.info_outline, album.isOwner ? l.shareAlreadyIn(rest) : l.shareNotAdded(rest)),
          ],
          if (failed.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(l.uploadErrors(failed.length), style: error),
            for (final i in failed.take(20)) Text('${i.name.isEmpty ? i.file.name ?? '' : i.name}: ${errorText(context, i.error!)}', style: context.tt.bodySmall),
          ],
          const SizedBox(height: 20),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (!ok) FilledButton(onPressed: _up == null ? () => _start(album: _album, name: _newName) : _run, child: Text(l.retry)),
            if (ok) FilledButton(onPressed: _leave, child: Text(l.done)) else OutlinedButton(onPressed: _leave, child: Text(l.done)),
            if (_error == null && rest > 0 && album != null && !album.isOwner)
              OutlinedButton(onPressed: () => setState(() => _step = _Step.choose), child: Text(l.chooseAlbum)),
            if (album != null && _added + rest > 0) OutlinedButton(onPressed: () => _openAlbum(album), child: Text(l.shareOpenAlbum)),
          ]),
        ]),
      ),
    ]);
  }

  Widget _line(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, size: 22), const SizedBox(width: 10), Expanded(child: Text(text))]),
      );
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.bytes, required this.video});
  final Future<Uint8List?> bytes;
  final bool video;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox.square(
          dimension: 88,
          child: FutureBuilder<Uint8List?>(
            future: bytes,
            builder: (c, snap) => Stack(fit: StackFit.expand, children: [
              if (snap.data case final b?)
                Image.memory(b, fit: BoxFit.cover, gaplessPlayback: true)
              else
                ColoredBox(color: c.cs.surfaceContainerHighest, child: Icon(video ? Icons.movie_outlined : Icons.image_outlined)),
              if (video) const Positioned(right: 4, bottom: 4, child: Icon(Icons.play_circle_fill, color: Colors.white, size: 18)),
            ]),
          ),
        ),
      );
}
