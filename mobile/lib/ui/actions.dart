import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:share_plus/share_plus.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../core/providers.dart';
import '../features/albums/album_actions.dart';
import '../features/timeline/timeline_controller.dart';
import '../l10n/app_localizations.dart';
import '../vault/vault_session.dart';
import 'common.dart';
import 'folder_picker.dart';

/// Runs [task] behind a modal progress dialog with cancel support.
Future<T?> runWithProgress<T>(
  BuildContext context,
  String title,
  Future<T> Function(void Function(double? fraction) setProgress, CancelToken cancel) task,
) async {
  final progress = ValueNotifier<double?>(null);
  final cancel = CancelToken();
  var open = true;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (c) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(title),
        content: ValueListenableBuilder<double?>(
          valueListenable: progress,
          builder: (_, v, _) => LinearProgressIndicator(value: v),
        ),
        actions: [TextButton(onPressed: () => cancel.cancel(), child: Text(c.l.cancel))],
      ),
    ),
  ).whenComplete(() => open = false);
  try {
    return await task((f) => progress.value = f, cancel);
  } on ApiException catch (e) {
    if (context.mounted && !cancel.isCancelled && e.code != 'cancelled') showError(context, e);
    return null;
  } on DioException catch (e) {
    if (context.mounted && !CancelToken.isCancel(e)) showError(context, ApiException.fromDio(e));
    return null;
  } catch (e) {
    if (context.mounted && !cancel.isCancelled) showError(context, e);
    return null;
  } finally {
    if (open && context.mounted) Navigator.of(context, rootNavigator: true).pop();
    progress.dispose();
  }
}

Future<String> _tempPath(String sub, String name) async {
  final dir = Directory(p.join((await getTemporaryDirectory()).path, sub));
  await dir.create(recursive: true);
  return p.join(dir.path, name);
}

/// Downloads originals of [items] into the temp dir; returns the local paths.
Future<List<String>?> downloadMedia(BuildContext context, ApiClient api, List<Media> items) {
  return runWithProgress<List<String>>(context, context.l.downloading, (setProgress, cancel) async {
    final out = <String>[];
    for (var i = 0; i < items.length; i++) {
      final m = items[i];
      final path = await _tempPath('dl', '${m.id}_${m.name}');
      await api.downloadUrl(api.originalUrl(m.id, download: true), path, cancel: cancel, onProgress: (r, t) {
        if (t > 0) setProgress((i + r / t) / items.length);
      });
      out.add(path);
    }
    return out;
  });
}

Future<void> shareMedia(BuildContext context, ApiClient api, List<Media> items) async {
  final files = await downloadMedia(context, api, items);
  if (files == null || files.isEmpty || !context.mounted) return;
  final box = context.findRenderObject() as RenderBox?;
  await SharePlus.instance.share(ShareParams(
    files: [for (final f in files) XFile(f)],
    sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  ));
}

Future<void> shareText(BuildContext context, String text) async {
  final box = context.findRenderObject() as RenderBox?;
  await SharePlus.instance.share(ShareParams(text: text, sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size));
}

Future<void> saveToDevice(BuildContext context, ApiClient api, List<Media> items) async {
  final perm = await PhotoManager.requestPermissionExtend();
  if (!perm.hasAccess) {
    if (context.mounted) showSnack(context, context.l.errGalleryPermission, error: true);
    return;
  }
  if (!context.mounted) return;
  final files = await downloadMedia(context, api, items);
  if (files == null || !context.mounted) return;
  var saved = 0;
  Object? lastError;
  for (var i = 0; i < files.length; i++) {
    try {
      final m = items[i];
      if (m.isVideo) {
        await PhotoManager.editor.saveVideo(File(files[i]), title: m.name);
      } else {
        await PhotoManager.editor.saveImageWithPath(files[i], title: m.name);
      }
      saved++;
    } catch (e) {
      lastError = e;
    }
  }
  if (!context.mounted) return;
  if (saved > 0) showSnack(context, context.l.savedToDevice(saved));
  if (lastError != null && saved < files.length) showError(context, lastError);
}

/// Folders that can be favorites: real readable folders, never vaults or virtual roots.
bool folderCanFavorite(Folder f) => !f.isVault && !isVirtualRoot(f.path) && !f.traverseOnly && f.rights.read;

/// Favorite state of a mixed selection: whether the action is offered and whether
/// everything eligible is already favorite (then the action removes the favorite).
class FavoriteState {
  const FavoriteState({required this.can, required this.all});
  final bool can;
  final bool all;

  factory FavoriteState.of(List<Media> items, List<Folder> folders) {
    final fs = folders.where(folderCanFavorite).toList();
    final can = items.isNotEmpty || fs.isNotEmpty;
    return FavoriteState(can: can, all: can && items.every((m) => m.favorite) && fs.every((f) => f.favorite));
  }
}

/// Sets favorite for all [items] and eligible [folders]. Returns true when the call succeeded.
Future<bool> setFavorites(BuildContext context, WidgetRef ref, List<Media> items, bool value, {List<Folder> folders = const []}) async {
  final api = ref.read(apiProvider)!;
  try {
    await Future.wait([
      ...items.where((m) => m.favorite != value).map((m) => api.setFavorite(m.id, value)),
      ...folders.where((f) => folderCanFavorite(f) && f.favorite != value).map((f) => api.setFolderFavorite(f.path, value)),
    ]);
    ref.read(libraryRevisionProvider.notifier).bump();
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

/// Confirms and moves [paths] to the trash. Returns true on success.
Future<bool> deletePaths(BuildContext context, WidgetRef ref, List<String> paths, {String? what}) async {
  final l = context.l;
  final ok = await confirm(context, what ?? l.confirmDeleteItems(paths.length), body: l.deleteGoesToTrash, action: l.delete, danger: true);
  if (!ok || !context.mounted) return false;
  try {
    await ref.read(apiProvider)!.delete(paths);
    ref.read(timelineProvider.notifier).removePaths(paths);
    ref.read(libraryRevisionProvider.notifier).bump();
    if (context.mounted) showSnack(context, l.movedToTrash(paths.length));
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

/// Folder picker then move/copy. Returns true on success.
Future<bool> transferPaths(BuildContext context, WidgetRef ref, List<String> paths, {required bool copy}) async {
  final l = context.l;
  final target = await pickTransferTarget(context, title: copy ? l.copyTo : l.moveTo, confirmLabel: copy ? l.copyHere : l.moveHere);
  if (target == null || !context.mounted) return false;
  final api = ref.read(apiProvider)!;
  final vault = target.vault;
  if (vault != null) return _transferIntoVault(context, ref, paths, vault, target.path, copy: copy);
  final dest = target.path;
  try {
    final res = copy ? await api.copy(paths, dest) : await api.move(paths, dest);
    final failed = res.where((r) => r['error'] != null).toList();
    ref.read(libraryRevisionProvider.notifier).bump();
    if (!context.mounted) return true;
    if (failed.isNotEmpty) {
      showSnack(context, '${l.someFailed(failed.length)}: ${failed.first['error']}', error: true);
    } else {
      showSnack(context, copy ? l.copiedItems(paths.length) : l.movedItems(paths.length));
    }
    return failed.length < paths.length;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

/// Encrypts [paths] into the unlocked [vault], below its folder [into].
Future<bool> _transferIntoVault(BuildContext context, WidgetRef ref, List<String> paths, Vault vault, String into, {required bool copy}) async {
  final sessions = ref.read(vaultSessionsProvider.notifier);
  final revision = ref.read(libraryRevisionProvider.notifier);
  final timeline = ref.read(timelineProvider.notifier);
  final res = await importIntoVault(context, ref, vault.id, paths, mode: copy ? 'copy' : 'move', into: into == '/' ? null : into);
  await sessions.lockIfLeft(vault);
  if (res == null) return false;
  final done = [for (final r in res) if (r['error'] == null) '${r['path']}'];
  if (!copy) timeline.removePaths(done);
  revision.bump();
  if (context.mounted) showImported(context, res);
  return done.isNotEmpty;
}

/// Encrypts [paths] into the unlocked vault [id] behind a progress dialog, a few at a time.
/// Null when nothing was done (the error was shown).
Future<List<Map<String, dynamic>>?> importIntoVault(BuildContext context, WidgetRef ref, int id, List<String> paths, {required String mode, String? into}) {
  final api = ref.read(apiProvider)!;
  final sessions = ref.read(vaultSessionsProvider.notifier);
  return runWithProgress<List<Map<String, dynamic>>>(
    context,
    context.l.vaultImporting,
    (setProgress, cancel) => sessions.whileWorking(
      id,
      () => api.vaultImport(id, paths, mode: mode, into: into, onProgress: setProgress, stop: () => cancel.isCancelled),
    ),
  );
}

/// Says how many files went into the vault, how many did not and why.
void showImported(BuildContext context, List<Map<String, dynamic>> results) {
  final l = context.l;
  final failed = [for (final r in results) if (r['error'] != null) r];
  final done = results.length - failed.length;
  if (failed.isEmpty) {
    if (done > 0) showSnack(context, l.vaultImported(done));
    return;
  }
  final why = errorCodeText(l, '${failed.first['errorCode'] ?? 'internal'}');
  showSnack(context, '${done > 0 ? '${l.vaultImported(done)}. ' : ''}${l.someFailed(failed.length)}: $why', error: true);
}

/// Downloads a folder (or any paths) as ZIP and hands it to the share sheet.
Future<void> downloadZip(BuildContext context, WidgetRef ref, List<String> paths, String name, {int? albumId}) async {
  final api = ref.read(apiProvider)!;
  final file = await runWithProgress<String>(context, context.l.preparingZip, (setProgress, cancel) async {
    final url = await api.prepareDownload(paths, albumId: albumId);
    final dest = await _tempPath('zip', '${name.isEmpty ? 'download' : name}.zip');
    await api.downloadUrl(url, dest, cancel: cancel, onProgress: (r, t) {
      setProgress(t > 0 ? r / t : null);
    });
    return dest;
  });
  if (file == null || !context.mounted) return;
  final box = context.findRenderObject() as RenderBox?;
  await SharePlus.instance.share(ShareParams(
    files: [XFile(file, mimeType: 'application/zip')],
    sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  ));
}

/// Localized "2 folders and 3 items" for a mixed selection.
String selectionSummary(AppLocalizations l, int folders, int items) {
  if (folders > 0 && items > 0) return l.foldersAndItems(l.foldersN(folders), l.itemsN(items));
  if (folders > 0) return l.foldersN(folders);
  return l.itemsN(items);
}

/// Confirms and trashes folders and media together; the dialog states the counts.
Future<bool> deleteSelection(BuildContext context, WidgetRef ref, List<Folder> folders, List<Media> items) async {
  final l = context.l;
  final paths = [...folders.map((f) => f.path), ...items.map((m) => m.path)];
  return deletePaths(context, ref, paths, what: l.confirmDeleteSelection(selectionSummary(l, folders.length, items.length)));
}

/// Renames the single selected folder or media item. Returns true on success.
Future<bool> renameOne(BuildContext context, WidgetRef ref, {Folder? folder, Media? media}) async {
  final path = folder?.path ?? media!.path;
  final old = folder?.name ?? media!.name;
  final name = await promptText(context, context.l.rename, initial: old, validator: (v) => validateName(context, v));
  if (name == null || name == old || !context.mounted) return false;
  try {
    await ref.read(apiProvider)!.rename(path, name);
    ref.read(libraryRevisionProvider.notifier).bump();
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

/// Bar shown while items and/or folders are selected. Only actions allowed by
/// the rights of every selected entry are offered.
class SelectionBar extends ConsumerWidget implements PreferredSizeWidget {
  const SelectionBar({super.key, required this.selection, this.onDone, this.albumId, this.albumCanWrite = false});
  final SelectionController selection;
  final VoidCallback? onDone;

  /// Set on an album screen: offers "remove from album" when [albumCanWrite].
  final int? albumId;
  final bool albumCanWrite;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) {
        final items = selection.items;
        final folders = selection.folders;
        final caps = SelectionCaps.ofSelection(items, folders);
        final fav = FavoriteState.of(items, folders);
        final allFav = fav.all;
        final api = ref.read(apiProvider);
        final ids = items.map((m) => m.id).toList();
        final hasMedia = items.isNotEmpty;
        return AppBar(
          leading: IconButton(icon: const Icon(Icons.close), tooltip: l.cancel, onPressed: selection.clear),
          title: Text(l.selectedCount(selection.count)),
          actions: [
            if (fav.can)
              IconButton(
                icon: Icon(allFav ? Icons.favorite : Icons.favorite_border),
                tooltip: allFav ? l.removeFromFavorites : l.addToFavorites,
                onPressed: () async {
                  if (await setFavorites(context, ref, items, !allFav, folders: folders)) selection.clear();
                },
              ),
            if (hasMedia && folders.isEmpty)
              IconButton(
                icon: const Icon(Icons.ios_share),
                tooltip: l.share,
                onPressed: api == null ? null : () => shareMedia(context, api, items),
              ),
            if (caps.copy) IconButton(icon: const Icon(Icons.copy_outlined), tooltip: l.copyTo, onPressed: () async {
              if (await transferPaths(context, ref, caps.paths(items, folders), copy: true)) selection.clear();
            }),
            if (caps.move) IconButton(icon: const Icon(Icons.drive_file_move_outline), tooltip: l.moveTo, onPressed: () async {
              if (await transferPaths(context, ref, caps.paths(items, folders), copy: false)) selection.clear();
            }),
            if (caps.delete) IconButton(icon: const Icon(Icons.delete_outline), tooltip: l.delete, onPressed: () async {
              if (await deleteSelection(context, ref, folders, items)) selection.clear();
            }),
            PopupMenuButton<String>(
              onSelected: (v) async {
                switch (v) {
                  case 'rename':
                    if (await renameOne(context, ref, folder: folders.firstOrNull, media: items.firstOrNull)) selection.clear();
                  case 'save':
                    await saveToDevice(context, api!, items);
                  case 'album':
                    await addToAlbum(context, ref, mediaIds: ids, folders: folders);
                    selection.clear();
                  case 'unalbum':
                    if (await removeFromAlbum(context, ref, albumId!, ids)) selection.clear();
                }
              },
              itemBuilder: (c) => [
                if (caps.rename) PopupMenuItem(value: 'rename', child: Text(l.rename)),
                if (hasMedia) PopupMenuItem(value: 'save', child: Text(l.saveToDevice)),
                if (caps.album) PopupMenuItem(value: 'album', child: Text(l.addToAlbum)),
                if (albumId != null && albumCanWrite && hasMedia) PopupMenuItem(value: 'unalbum', child: Text(l.removeFromAlbum)),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Which bulk actions are allowed for a selection (every entry must allow it;
/// media must have a folder path, album-only items cannot be moved/copied/deleted;
/// vault roots and virtual roots are never offered for any action).
class SelectionCaps {
  const SelectionCaps({required this.copy, required this.move, required this.delete, this.rename = false, this.album = false});
  final bool copy;
  final bool move;
  final bool delete;

  /// Exactly one entry selected and it may be renamed.
  final bool rename;

  /// "Add to album" is offered: media always, folders only when they are readable non-vault folders.
  final bool album;

  List<String> paths(List<Media> items, List<Folder> folders) => [...folders.map((f) => f.path), ...items.map((m) => m.path)];

  factory SelectionCaps.of(List<Media> items) => SelectionCaps.ofSelection(items, const []);

  factory SelectionCaps.ofSelection(List<Media> items, List<Folder> folders) {
    final any = items.isNotEmpty || folders.isNotEmpty;
    final pathed = any && items.every((m) => m.hasPath);
    final folderOk = folders.every((f) => !f.isVault && !isVirtualRoot(f.path));
    final base = pathed && folderOk;
    final move = base && items.every((m) => m.rights.move) && folders.every((f) => f.rights.move);
    return SelectionCaps(
      copy: base && items.every((m) => m.rights.read) && folders.every((f) => f.rights.read),
      move: move,
      delete: base && items.every((m) => m.rights.delete) && folders.every((f) => f.rights.delete),
      rename: move && items.length + folders.length == 1,
      album: any && folders.every(folderCanAlbum),
    );
  }
}

/// Folders whose media may be added to an album: readable real folders, no vaults.
bool folderCanAlbum(Folder f) => !f.isVault && !isVirtualRoot(f.path) && !f.traverseOnly && f.rights.read;

/// True for virtual roots that cannot be renamed, moved or deleted (`/personal`, `/shared`,
/// `/users`, a user's space below it, a received share root).
bool isVirtualRoot(String path) =>
    path == '/' ||
    path == '/personal' ||
    path == '/shared' ||
    path == '/with-me' ||
    path == '/users' ||
    RegExp(r'^/with-me/[^/]+$').hasMatch(path) ||
    RegExp(r'^/users/[^/]+$').hasMatch(path);
