import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../../api/api_client.dart';
import '../../api/upload.dart';
import '../../backup/backup_logic.dart';
import '../../core/gallery_access.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';

/// Lets the user pick device media and uploads it into [directory].
Future<void> startUploadFlow(BuildContext context, WidgetRef ref, String directory) async {
  final perm = await requestGalleryAccess();
  if (!perm.hasAccess) {
    if (context.mounted) showSnack(context, context.l.errGalleryPermission, error: true);
    return;
  }
  if (!context.mounted) return;
  final picked = await Navigator.of(context, rootNavigator: true).push<List<AssetEntity>>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => const DevicePickerPage()),
  );
  if (picked == null || picked.isEmpty || !context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UploadDialog(assets: picked, directory: directory, api: ref.read(apiProvider)!),
  );
  ref.read(libraryRevisionProvider.notifier).bump();
}

class DevicePickerPage extends StatefulWidget {
  const DevicePickerPage({super.key});

  @override
  State<DevicePickerPage> createState() => _DevicePickerPageState();
}

class _DevicePickerPageState extends State<DevicePickerPage> {
  List<AssetPathEntity> _albums = const [];
  AssetPathEntity? _album;
  final List<AssetEntity> _assets = [];
  final Map<String, AssetEntity> _selected = {};
  bool _loading = true;
  bool _more = true;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 800) _loadMore();
    });
    _init();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final albums = await PhotoManager.getAssetPathList(type: RequestType.common, hasAll: true);
    if (!mounted) return;
    setState(() {
      _albums = albums;
      _album = albums.isEmpty ? null : albums.first;
    });
    await _reset();
  }

  Future<void> _reset() async {
    _assets.clear();
    _more = true;
    setState(() => _loading = true);
    await _loadMore();
    if (mounted) setState(() => _loading = false);
  }

  bool _busy = false;
  Future<void> _loadMore() async {
    final a = _album;
    if (a == null || _busy || !_more) return;
    _busy = true;
    try {
      final page = await a.getAssetListRange(start: _assets.length, end: _assets.length + 200);
      if (!mounted) return;
      setState(() {
        _assets.addAll(page);
        if (page.length < 200) _more = false;
      });
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Scaffold(
      appBar: AppBar(
        title: _albums.isEmpty
            ? Text(l.pickMedia)
            : DropdownButtonHideUnderline(
                child: DropdownButton<AssetPathEntity>(
                  value: _album,
                  items: [for (final a in _albums) DropdownMenuItem(value: a, child: Text(a.isAll ? l.allPhotos : a.name))],
                  onChanged: (v) {
                    _album = v;
                    _reset();
                  },
                ),
              ),
        actions: [
          TextButton(onPressed: _selected.isEmpty ? null : () => Navigator.pop(context, _selected.values.toList()), child: Text(l.uploadCount(_selected.length))),
        ],
      ),
      body: _loading
          ? const LoadingView()
          : _assets.isEmpty
              ? EmptyView(icon: Icons.photo_library_outlined, title: l.noDeviceMedia)
              : GridView.builder(
                  controller: _scroll,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 2, crossAxisSpacing: 2),
                  itemCount: _assets.length,
                  itemBuilder: (c, i) {
                    final a = _assets[i];
                    final sel = _selected.containsKey(a.id);
                    return GestureDetector(
                      onTap: () => setState(() => sel ? _selected.remove(a.id) : _selected[a.id] = a),
                      child: Stack(fit: StackFit.expand, children: [
                        Padding(
                          padding: EdgeInsets.all(sel ? 8 : 0),
                          child: AssetEntityImage(a, isOriginal: false, thumbnailSize: const ThumbnailSize.square(240), fit: BoxFit.cover),
                        ),
                        if (a.type == AssetType.video) const Positioned(right: 4, bottom: 4, child: Icon(Icons.play_circle_fill, color: Colors.white, size: 18)),
                        Positioned(
                          left: 6,
                          top: 6,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: sel ? c.cs.primary : Colors.black26, border: Border.all(color: Colors.white, width: 1.5)),
                            child: sel ? Icon(Icons.check, size: 15, color: c.cs.onPrimary) : null,
                          ),
                        ),
                      ]),
                    );
                  },
                ),
    );
  }
}

class _UploadDialog extends StatefulWidget {
  const _UploadDialog({required this.assets, required this.directory, required this.api});
  final List<AssetEntity> assets;
  final String directory;
  final ApiClient api;

  @override
  State<_UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<_UploadDialog> {
  int _index = 0;
  double _fileFraction = 0;
  bool _cancel = false;
  bool _done = false;
  final List<String> _errors = [];
  String _name = '';

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final up = ChunkedUploader(widget.api);
    for (var i = 0; i < widget.assets.length && !_cancel; i++) {
      final a = widget.assets[i];
      String name = a.title ?? a.id;
      try {
        name = ensureFilename(await a.titleAsync, a.id, mime: await a.mimeTypeAsync, isVideo: a.type == AssetType.video);
        if (mounted) {
          setState(() {
            _index = i;
            _name = name;
            _fileFraction = 0;
          });
        }
        final file = await a.originFile;
        if (file == null) throw 'original file unavailable';
        await up.upload(
          file: file,
          directory: widget.directory,
          filename: name,
          modifiedAt: a.createDateTime,
          conflict: 'rename',
          isCancelled: () => _cancel,
          onProgress: (s, t) {
            if (mounted) setState(() => _fileFraction = t == 0 ? 1 : s / t);
          },
        );
      } on ApiException catch (e) {
        if (e.code == 'cancelled') break;
        if (!mounted) break;
        _errors.add('$name: ${apiErrorMessage(context.l, e)}');
        if (e.isNetwork || e.isUnauthorized || e.isVaultLocked || e.isInsufficientStorage) break;
      } catch (e) {
        _errors.add('$name: $e');
      }
    }
    try {
      await PhotoManager.clearFileCache();
    } catch (_) {}
    if (mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final n = widget.assets.length;
    final overall = ((_index + (_done ? 1 : _fileFraction)) / n).clamp(0.0, 1.0);
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(_done ? l.uploadFinished : l.uploading),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!_done) ...[
            Text(l.uploadingFile(_index + 1, n), style: context.tt.labelLarge),
            const SizedBox(height: 4),
            Text(_name, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: _fileFraction),
          ],
          const SizedBox(height: 12),
          LinearProgressIndicator(value: overall),
          if (_errors.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(l.uploadErrors(_errors.length), style: TextStyle(color: context.cs.error)),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 120),
              child: SingleChildScrollView(child: Text(_errors.join('\n'), style: context.tt.bodySmall)),
            ),
          ],
        ]),
        actions: [
          if (_done)
            FilledButton(onPressed: () => Navigator.pop(context), child: Text(l.ok))
          else
            TextButton(onPressed: () => setState(() => _cancel = true), child: Text(l.cancel)),
        ],
      ),
    );
  }
}
