import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';

class TrashPage extends ConsumerStatefulWidget {
  const TrashPage({super.key});

  @override
  ConsumerState<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends ConsumerState<TrashPage> {
  List<TrashItem> _items = const [];
  final Set<String> _sel = {};
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await ref.read(apiProvider)!.trash();
      items.sort((a, b) => (b.deletedAt ?? DateTime(0)).compareTo(a.deletedAt ?? DateTime(0)));
      if (mounted) {
        setState(() {
          _items = items;
          _sel.removeWhere((id) => !items.any((i) => i.id == id));
          _error = null;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _restore(List<String> ids) async {
    try {
      final n = await ref.read(apiProvider)!.restoreTrash(ids);
      ref.read(libraryRevisionProvider.notifier).bump();
      _sel.clear();
      if (mounted) showSnack(context, context.l.restoredItems(n));
      await _load();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _purge(List<String> ids, {bool all = false}) async {
    final l = context.l;
    if (!await confirm(context, all ? l.emptyTrashConfirm : l.purgeConfirm(ids.length), body: l.cannotUndo, action: l.deleteForever, danger: true)) return;
    try {
      await ref.read(apiProvider)!.purgeTrash(all ? const [] : ids);
      _sel.clear();
      await _load();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(apiProvider);
    final selecting = _sel.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        leading: selecting ? IconButton(icon: const Icon(Icons.close), onPressed: () => setState(_sel.clear)) : null,
        title: Text(selecting ? l.selectedCount(_sel.length) : l.trash),
        actions: selecting
            ? [
                IconButton(icon: const Icon(Icons.restore), tooltip: l.restore, onPressed: () => _restore(_sel.toList())),
                IconButton(icon: const Icon(Icons.delete_forever_outlined), tooltip: l.deleteForever, onPressed: () => _purge(_sel.toList())),
              ]
            : [if (_items.isNotEmpty) TextButton(onPressed: () => _purge(const [], all: true), child: Text(l.emptyTrash))],
      ),
      body: _loading || api == null
          ? const LoadingView()
          : _error != null
              ? ErrorView(error: _error!, onRetry: _load)
              : _items.isEmpty
                  ? EmptyView(icon: Icons.delete_outline, title: l.trashEmpty, subtitle: l.trashEmptyHint)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        itemCount: _items.length,
                        itemBuilder: (c, i) {
                          final t = _items[i];
                          final sel = _sel.contains(t.id);
                          return ListTile(
                            selected: sel,
                            leading: SizedBox(
                              width: 56,
                              height: 56,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: t.isDir || t.mediaType == null
                                    ? ColoredBox(color: c.cs.surfaceContainerHighest, child: Icon(t.isDir ? Icons.folder : Icons.insert_drive_file_outlined))
                                    : CachedNetworkImage(
                                        imageUrl: api.trashThumbUrl(t.id),
                                        cacheKey: 'trash-${t.id}',
                                        httpHeaders: api.authHeaders,
                                        fit: BoxFit.cover,
                                        memCacheWidth: 200,
                                        errorWidget: (_, _, _) => ColoredBox(color: c.cs.surfaceContainerHighest, child: const Icon(Icons.broken_image_outlined)),
                                      ),
                              ),
                            ),
                            title: Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text('${t.originalPath}\n${formatDateTime(context, t.deletedAt)}${t.isDir ? '' : '  -  ${formatBytes(t.size)}'}', maxLines: 2, overflow: TextOverflow.ellipsis),
                            isThreeLine: true,
                            trailing: selecting ? Icon(sel ? Icons.check_circle : Icons.radio_button_unchecked) : null,
                            onTap: () => setState(() {
                              if (selecting) {
                                sel ? _sel.remove(t.id) : _sel.add(t.id);
                              } else {
                                _sel.add(t.id);
                              }
                            }),
                            onLongPress: () => setState(() => sel ? _sel.remove(t.id) : _sel.add(t.id)),
                          );
                        },
                      ),
                    ),
    );
  }
}
