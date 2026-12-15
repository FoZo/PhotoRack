import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../core/providers.dart';
import 'common.dart';
import 'folder_tile.dart';

/// Full-screen folder browser. Returns the chosen virtual path or null.
/// [start] is the folder it opens in.
Future<String?> pickFolder(BuildContext context, {required String title, required String confirmLabel, String start = '/'}) {
  return Navigator.of(context, rootNavigator: true).push<String>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => _FolderPickerPage(title: title, confirmLabel: confirmLabel, start: start)),
  );
}

class _FolderPickerPage extends ConsumerStatefulWidget {
  const _FolderPickerPage({required this.title, required this.confirmLabel, this.start = '/'});
  final String title;
  final String confirmLabel;
  final String start;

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
            final folders = r.folders.where((f) => !f.isVault).toList(); // vault roots are never valid targets here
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
                            leading: Icon(f.shared ? Icons.folder_shared_outlined : Icons.folder_outlined),
                            title: Text(localFolderName(context, f.path, f.name)),
                            subtitle: Text(f.path == '/users' ? l.allUsersHint : folderContents(context, f)),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _go(f.path),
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
