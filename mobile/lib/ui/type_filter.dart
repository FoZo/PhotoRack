import 'package:material_ui/material_ui.dart';

import 'common.dart';

/// App bar menu that filters a listing by media type: all, photos or videos. With [subfolders]
/// set it also offers "Include subfolders". The icon is highlighted while anything is narrowed
/// or widened from the default.
class TypeFilterButton extends StatelessWidget {
  const TypeFilterButton({super.key, required this.type, required this.onType, this.subfolders, this.onSubfolders});

  /// null = all, 'image' or 'video'.
  final String? type;
  final ValueChanged<String?> onType;

  /// null when the listing has no subfolders option.
  final bool? subfolders;
  final ValueChanged<bool>? onSubfolders;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final sub = subfolders;
    final active = type != null || sub == true;
    return PopupMenuButton<String>(
      icon: Icon(
        type == 'image' ? Icons.photo_outlined : (type == 'video' ? Icons.videocam_outlined : Icons.perm_media_outlined),
        color: active ? context.cs.primary : null,
      ),
      tooltip: l.mediaTypeFilter,
      onSelected: (v) {
        if (v == 'sub') {
          onSubfolders?.call(!(sub ?? false));
        } else {
          onType(v.isEmpty ? null : v);
        }
      },
      itemBuilder: (_) => [
        CheckedPopupMenuItem(value: '', checked: type == null, child: Text(l.typeAll)),
        CheckedPopupMenuItem(value: 'image', checked: type == 'image', child: Text(l.typeImages)),
        CheckedPopupMenuItem(value: 'video', checked: type == 'video', child: Text(l.typeVideos)),
        if (sub != null) ...[
          const PopupMenuDivider(),
          CheckedPopupMenuItem(value: 'sub', checked: sub, child: Text(l.includeSubfolders)),
        ],
      ],
    );
  }
}
