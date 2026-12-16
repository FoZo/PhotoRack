import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../backup/backup_controller.dart';
import '../accounts/accounts.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';
import '../inbox/inbox_page.dart';
import '../people/people_page.dart';

class MorePage extends ConsumerWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final auth = ref.watch(authProvider);
    final faces = ref.watch(facesEnabledProvider).value ?? false;
    final backup = ref.watch(backupControllerProvider);
    final unread = ref.watch(inboxUnreadProvider).value ?? 0;
    Widget item(IconData icon, String title, String route, {String? subtitle, bool dot = false, int count = 0}) => ListTile(
          leading: Container(
            width: 40,
            height: 40,
            // Centred: with the dot shown, Badge no longer stretches the icon over the box.
            alignment: Alignment.center,
            decoration: BoxDecoration(color: context.cs.primaryContainer, borderRadius: BorderRadius.circular(12)),
            child: count > 0
                ? Badge(label: Text(count > 99 ? '99+' : '$count'), child: Icon(icon, color: context.cs.onPrimaryContainer))
                : Badge(isLabelVisible: dot, smallSize: 8, child: Icon(icon, color: context.cs.onPrimaryContainer)),
          ),
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(route),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.navMore)),
      body: ListView(children: [
        Card(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          // Tapping the account lists the servers and accounts of this phone (switch, add).
          child: ListTile(
            leading: CircleAvatar(child: Text((auth.user?.shownName ?? '?').characters.first.toUpperCase())),
            title: Text(auth.user?.shownName ?? ''),
            subtitle: Text(auth.serverUrl ?? ''),
            trailing: Icon(auth.accounts.length > 1 ? Icons.swap_horiz : Icons.unfold_more),
            onTap: () => showAccountsSheet(context, ref),
          ),
        ),
        item(Icons.notifications_outlined, l.inboxTitle, '/more/inbox', count: unread),
        item(
          Icons.cloud_upload_outlined,
          l.navBackup,
          '/more/backup',
          dot: backup.running,
        ),
        item(Icons.favorite_outline, l.favorites, '/more/favorites'),
        if (faces) item(Icons.face_outlined, l.people, '/more/people'),
        item(Icons.map_outlined, l.map, '/more/map'),
        item(Icons.place_outlined, l.places, '/more/places'),
        item(Icons.search, l.search, '/more/search'),
        item(Icons.auto_awesome_outlined, l.memories, '/more/memories'),
        item(Icons.people_outline, l.sharedWithMe, '/more/shared'),
        item(Icons.delete_outline, l.trash, '/more/trash'),
        item(Icons.settings_outlined, l.settings, '/more/settings'),
      ]),
    );
  }
}
