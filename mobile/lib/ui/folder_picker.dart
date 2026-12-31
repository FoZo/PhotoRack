import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../core/providers.dart';
import '../vault/vault_actions.dart';
import '../vault/vault_session.dart';
import 'common.dart';
import 'folder_tile.dart';

/// Full-screen folder browser. Returns the chosen virtual path or null.
/// [start] is the folder it opens in.
Future<String?> pickFolder(BuildContext context, {required String title, required String confirmLabel, String start = '/'}) {
  return Navigator.of(context, rootNavigator: true).push<String>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => _FolderPickerPage(title: title, confirmLabel: confirmLabel, start: start)),
  );
}

/// Where files are moved or copied to: a folder, or with [vault] a folder inside that locked folder
/// ([path] is then relative to it).
typedef TransferTarget = ({String path, Vault? vault});

/// Like [pickFolder], but the user's locked folders are offered too: they are unlocked first.
Future<TransferTarget?> pickTransferTarget(BuildContext context, {required String title, required String confirmLabel}) async {
  final r = await Navigator.of(context, rootNavigator: true).push<Object>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => _FolderPickerPage(title: title, confirmLabel: confirmLabel, vaults: true)),
  );
  return switch (r) {
    final String path => (path: path, vault: null),
    final TransferTarget t => t,
    _ => null,
  };
}

/// Pops a path (String), or a [TransferTarget] for a place in a locked folder ([vaults] only).
class _FolderPickerPage extends ConsumerStatefulWidget {
  const _FolderPickerPage({required this.title, required this.confirmLabel, this.start = '/', this.vaults = false});
  final String title;
  final String confirmLabel;
  final String start;
  final bool vaults;

  @override
  ConsumerState<_FolderPickerPage> createState() => _FolderPickerPageState();
}

class _FolderPickerPageState extends ConsumerState<_FolderPickerPage> {
  late String _path = widget.start;
  late Future<BrowseResult> _future = _load();

  Future<BrowseResult> _load() => ref.read(apiProvider)!.browse(_path, limit: 1);

  void _go(String path) {
    setState(() {
      _path = path;
      _future = _load();
    });
  }

  String _parent(String p) {
    final i = p.lastIndexOf('/');
    return i <= 0 ? '/' : p.substring(0, i);
  }

  Future<void> _create() async {
    final name = await promptText(context, context.l.newFolder, hint: context.l.folderName, validator: (v) => validateName(context, v));
    if (name == null || name.isEmpty || !mounted) return;
    try {
      await ref.read(apiProvider)!.mkdir('${_path == '/' ? '' : _path}/$name');
      ref.read(libraryRevisionProvider.notifier).bump();
      setState(() => _future = _load());
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _openVault(Folder f) async {
    final sessions = ref.read(vaultSessionsProvider.notifier);
    try {
      final v = (await ref.read(apiProvider)!.vaults()).where((x) => x.id == f.vault!.id).firstOrNull;
      if (!mounted) return;
      if (v == null) return showSnack(context, context.l.vaultOwnerOnly);
      if (v.locked) {
        sessions.markLocked(v.id);
        if (!await showUnlockSheet(context, ref, vaultId: v.id, name: v.name) || !mounted) return;
      } else {
        sessions.markUnlocked(v);
      }
      final path = await pickVaultFolder(context, vaultId: v.id, title: widget.title, confirmLabel: widget.confirmLabel);
      if (path == null) {
        await sessions.lockIfLeft(v);
      } else if (mounted) {
        Navigator.pop<Object>(context, (path: path, vault: v));
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return PopScope(
      canPop: _path == '/',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(_parent(_path));
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          leading: IconButton(
            icon: Icon(_path == '/' ? Icons.close : Icons.arrow_back),
            onPressed: () => _path == '/' ? Navigator.pop(context) : _go(_parent(_path)),
          ),
        ),
        body: FutureBuilder<BrowseResult>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const LoadingView();
            if (snap.hasError) return ErrorView(error: snap.error!, onRetry: () => setState(() => _future = _load()));
            final r = snap.data!;
            final folders = r.folders.where((f) => !f.isVault || (widget.vaults && isOwnPersonalPath(f.path))).toList();
            return Column(children: [
              if (r.breadcrumbs.isNotEmpty)
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: [
                      ActionChip(avatar: const Icon(Icons.home_outlined, size: 18), label: Text(l.rootFolder), onPressed: () => _go('/')),
                      for (final b in r.breadcrumbs)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: ActionChip(label: Text(localFolderName(context, b.path, b.name)), onPressed: () => _go(b.path)),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: folders.isEmpty
                    ? EmptyView(icon: Icons.folder_open, title: l.noSubfolders)
                    : ListView.builder(
                        itemCount: folders.length,
                        itemBuilder: (c, i) {
                          final f = folders[i];
                          return ListTile(
                            leading: Icon(f.isVault ? Icons.lock_outline : f.shared ? Icons.folder_shared_outlined : Icons.folder_outlined),
                            title: Text(localFolderName(context, f.path, f.name)),
                            subtitle: Text(f.isVault ? l.vaultLocked : f.path == '/users' ? l.allUsersHint : folderContents(context, f)),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => f.isVault ? _openVault(f) : _go(f.path),
                          );
                        },
                      ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    OutlinedButton.icon(
                      onPressed: _path == '/' || !r.rights.create ? null : _create,
                      icon: const Icon(Icons.create_new_folder_outlined),
                      label: Text(l.newFolder),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: _path == '/' || !r.rights.create ? null : () => Navigator.pop(context, _path),
                      child: Text(widget.confirmLabel),
                    ),
                  ]),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
