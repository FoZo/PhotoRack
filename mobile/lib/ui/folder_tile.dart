import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import 'common.dart';

/// Square folder card with cover, name and count. Shows small badges for shared, vault,
/// favorite and (in an album) linked folders.
class FolderTile extends StatelessWidget {
  const FolderTile({super.key, required this.api, required this.folder, required this.onTap, this.onMenu, this.onLongPress, this.selecting = false, this.selected = false, this.linked = false});
  final ApiClient api;
  final Folder folder;
  final VoidCallback onTap;
  final VoidCallback? onMenu;
  final VoidCallback? onLongPress;
  final bool selecting;
  final bool selected;

  /// Linked into an album: shows a link badge.
  final bool linked;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Semantics(
      button: true,
      label: folder.name,
      child: KeyboardActivatable(
        onActivate: onTap,
        onLongPress: onLongPress ?? onMenu,
        radius: 18,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(fit: StackFit.expand, children: [
            ColoredBox(color: cs.surfaceContainerHighest),
            if (folder.isVault) Center(child: Icon(folder.vault!.locked ? Icons.lock_rounded : Icons.lock_open_rounded, size: 56, color: cs.primary.withValues(alpha: 0.7)))
            else if (folder.coverId != null && !folder.traverseOnly) PhotoThumb(api: api, id: folder.coverId!, version: folder.coverThumbVersion, cacheWidth: 400)
            else Center(child: Icon(folder.path == '/users' ? Icons.groups_rounded : (folder.traverseOnly ? Icons.folder_off_outlined : Icons.folder_rounded), size: 56, color: cs.primary.withValues(alpha: 0.6))),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
            Positioned(
              top: 8,
              left: 8,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final i in [
                  if (folder.shared) Icons.people_alt,
                  if (folder.traverseOnly) Icons.lock_outline,
                  if (folder.isVault) (folder.vault!.locked ? Icons.lock : Icons.lock_open),
                  if (linked) Icons.link,
                  if (folder.favorite) Icons.favorite,
                ])
                  Padding(padding: const EdgeInsets.only(right: 4), child: Icon(i, size: 18, color: i == Icons.favorite ? Colors.redAccent : Colors.white)),
              ]),
            ),
            if (selecting && !folder.isVault && !folder.traverseOnly)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? cs.primary : Colors.black26, border: Border.all(color: Colors.white, width: 1.5)),
                  child: selected ? Icon(Icons.check, size: 15, color: cs.onPrimary) : null,
                ),
              ),
            if (selected) Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: cs.primary, width: 3)))),
            if (onMenu != null)
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(icon: const Icon(Icons.more_vert, color: Colors.white), tooltip: context.l.more, onPressed: onMenu),
              ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(localFolderName(context, folder.path, folder.name), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                Text(folder.path == '/users' ? context.l.allUsersHint : (folder.isVault ? (folder.vault!.locked ? context.l.vaultLocked : context.l.vaultUnlocked) : (folder.traverseOnly ? context.l.traverseOnlyTitle : folderContents(context, folder))), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}


/// Placeholder for a linked folder that no longer exists: dashed outline and a "missing" label.
class MissingFolderTile extends StatelessWidget {
  const MissingFolderTile({super.key, required this.name, this.onMenu});
  final String name;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Semantics(
      label: '$name, ${context.l.folderMissing}',
      child: CustomPaint(
        foregroundPainter: _DashedBorderPainter(cs.outline),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(fit: StackFit.expand, children: [
            ColoredBox(color: cs.surfaceContainerLow),
            Center(child: Icon(Icons.folder_off_outlined, size: 44, color: cs.outline)),
            if (onMenu != null) Positioned(top: 0, right: 0, child: IconButton(icon: Icon(Icons.more_vert, color: cs.onSurfaceVariant), tooltip: context.l.more, onPressed: onMenu)),
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w700)),
                Text(context.l.folderMissing, style: TextStyle(color: cs.error, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 12) {
        canvas.drawPath(m.extractPath(d, (d + 7).clamp(0, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}

/// Titled horizontal row of folder tiles (favorites, linked folders). Honors the compact layout.
class FolderSection extends StatelessWidget {
  const FolderSection({super.key, required this.title, required this.tiles, required this.compact});
  final String title;
  final List<Widget> tiles;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final w = compact ? 120.0 : 150.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Padding(padding: EdgeInsets.fromLTRB(compact ? 8 : 16, compact ? 6 : 12, 16, 6), child: Text(title, style: context.tt.titleSmall)),
      SizedBox(
        height: w * 0.95,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 12),
          itemCount: tiles.length,
          separatorBuilder: (_, _) => SizedBox(width: compact ? 4 : 10),
          itemBuilder: (_, i) => SizedBox(width: w, child: tiles[i]),
        ),
      ),
      SizedBox(height: compact ? 4 : 8),
    ]);
  }
}

/// What a folder holds: its own items, or its subfolders when it has only those (a folder of
/// folders is not "Empty").
String folderContents(BuildContext context, Folder f) =>
    f.itemCount == 0 && f.folderCount > 0 ? context.l.foldersCount(f.folderCount) : context.l.itemsCount(f.itemCount);
