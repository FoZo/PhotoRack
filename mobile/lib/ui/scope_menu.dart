import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../core/providers.dart';
import 'common.dart';

/// App bar menu that picks the listing scope shared by timeline, search, map, places and people.
/// "Whole library" is offered only to effective full-access users. With [peopleOnly] just the
/// scopes the people endpoints understand (own view and whole library) are listed.
class ScopeMenuButton extends ConsumerWidget {
  const ScopeMenuButton({super.key, this.peopleOnly = false});
  final bool peopleOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final full = ref.watch(fullAccessActiveProvider);
    final scope = ref.watch(effectiveScopeProvider);
    if (peopleOnly && !full) return const SizedBox.shrink();
    final shown = peopleOnly && scope != Scopes.library ? Scopes.all : scope;
    return PopupMenuButton<String>(
      icon: Icon(shown == Scopes.library ? Icons.public : Icons.filter_list),
      tooltip: l.scope,
      initialValue: shown,
      onSelected: ref.read(browseScopeProvider.notifier).set,
      itemBuilder: (_) => [
        PopupMenuItem(value: Scopes.all, child: Text(l.scopeAll)),
        if (!peopleOnly) PopupMenuItem(value: Scopes.personal, child: Text(l.scopePersonal)),
        if (!peopleOnly) PopupMenuItem(value: Scopes.shared, child: Text(l.scopeShared)),
        if (full) PopupMenuItem(value: Scopes.library, child: Text(l.scopeLibrary)),
      ],
    );
  }
}
