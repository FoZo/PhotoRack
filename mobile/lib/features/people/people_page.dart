import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api_client.dart';
import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';
import '../../ui/scope_menu.dart';
import '../library/paged_media.dart';
import 'person_groups.dart';

/// True when the server reports face recognition as enabled.
final facesEnabledProvider = FutureProvider<bool>((ref) async {
  final api = ref.watch(apiProvider);
  if (api == null) return false;
  try {
    return (await api.info()).faces;
  } catch (_) {
    return false;
  }
});

/// Round face crop of a person.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.api, required this.person, this.size = 72});
  final ApiClient api;
  final Person person;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bg = context.cs.surfaceContainerHighest;
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: CachedNetworkImage(
          imageUrl: api.personThumbUrl(person.id, person.thumbVersion),
          cacheKey: 'p${person.id}-${person.thumbVersion}',
          httpHeaders: api.authHeaders,
          fit: BoxFit.cover,
          memCacheWidth: (size * 3).round(),
          placeholder: (_, _) => ColoredBox(color: bg),
          errorWidget: (_, _, _) => ColoredBox(
            color: bg,
            child: Icon(Icons.person, color: context.cs.outline),
          ),
        ),
      ),
    );
  }
}

/// Asks for a name and stores it.
Future<void> renamePerson(BuildContext context, WidgetRef ref, Person p) async {
  final l = context.l;
  final name = await promptText(context, l.renamePerson, initial: p.name, hint: l.personName);
  if (name == null || name == p.name || !context.mounted) return;
  try {
    await ref.read(apiProvider)!.updatePerson(p.id, name: name);
    ref.read(libraryRevisionProvider.notifier).bump();
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Hides or shows a person; true when it was hidden.
Future<bool> togglePersonHidden(BuildContext context, WidgetRef ref, Person p) async {
  try {
    await ref.read(apiProvider)!.updatePerson(p.id, hidden: !p.hidden);
    ref.read(libraryRevisionProvider.notifier).bump();
    return !p.hidden;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

/// Lets the user pick another person whose faces move into [target].
Future<void> mergeIntoPerson(BuildContext context, WidgetRef ref, Person target) async {
  final l = context.l;
  final api = ref.read(apiProvider)!;
  final others = (await api.people(includeHidden: true, scope: ref.read(effectiveScopeProvider))).where((x) => x.id != target.id).toList();
  if (!context.mounted) return;
  final src = await showModalBottomSheet<Person>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.7),
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(title: Text(l.mergeChoose, style: c.tt.titleMedium)),
            for (final p in others)
              ListTile(
                leading: PersonAvatar(api: api, person: p, size: 44),
                title: Text(p.named ? p.name : l.personUnnamed),
                subtitle: Text(l.facesCount(p.faceCount)),
                onTap: () => Navigator.pop(c, p),
              ),
          ],
        ),
      ),
    ),
  );
  if (src == null || !context.mounted) return;
  final tn = target.named ? target.name : l.personUnnamed;
  final sn = src.named ? src.name : l.personUnnamed;
  if (!await confirm(context, l.mergeConfirm(sn, tn), action: l.mergePerson) || !context.mounted) return;
  try {
    await api.mergePeople(target.id, [src.id]);
    ref.read(libraryRevisionProvider.notifier).bump();
    if (context.mounted) showSnack(context, l.mergeDone);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// The actions on a person, as a bottom sheet (long press in the grid).
Future<void> showPersonActions(BuildContext context, WidgetRef ref, Person p) async {
  final l = context.l;
  final api = ref.read(apiProvider);
  final v = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: api == null ? null : PersonAvatar(api: api, person: p, size: 40),
            title: Text(p.named ? p.name : l.personUnnamed, style: c.tt.titleMedium),
          ),
          ListTile(leading: const Icon(Icons.edit_outlined), title: Text(l.renamePerson), onTap: () => Navigator.pop(c, 'rename')),
          ListTile(leading: const Icon(Icons.call_merge), title: Text(l.mergePerson), onTap: () => Navigator.pop(c, 'merge')),
          ListTile(
            leading: Icon(p.hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            title: Text(p.hidden ? l.unhidePerson : l.hidePerson),
            onTap: () => Navigator.pop(c, 'hide'),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted) return;
  switch (v) {
    case 'rename':
      await renamePerson(context, ref, p);
    case 'merge':
      await mergeIntoPerson(context, ref, p);
    case 'hide':
      await togglePersonHidden(context, ref, p);
  }
}

class PeoplePage extends ConsumerStatefulWidget {
  const PeoplePage({super.key});

  @override
  ConsumerState<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends ConsumerState<PeoplePage> {
  static const _pageSize = 60;
  final _scroll = ScrollController();
  bool _hidden = false;
  late bool _unnamed;
  final List<Person> _items = [];
  int _total = 0;
  int _unnamedCount = 0;
  bool _loading = true;
  bool _busy = false;
  Object? _error;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _unnamed = ref.read(localPrefsProvider).peopleUnnamed;
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 800) _more();
    });
    ref.listenManual(libraryRevisionProvider, (_, _) => _reload());
    ref.listenManual(effectiveScopeProvider, (_, _) => _reload());
    ref.listenManual(apiProvider, (_, _) => _reload());
    _reload();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<PeopleList> _fetch(int offset) =>
      ref.read(apiProvider)!.peoplePage(includeHidden: _hidden, named: !_unnamed, scope: ref.read(effectiveScopeProvider), offset: offset, limit: _pageSize);

  Future<void> _reload() async {
    if (ref.read(apiProvider) == null) return;
    final gen = ++_gen;
    setState(() => _loading = _items.isEmpty);
    try {
      final p = await _fetch(0);
      if (!mounted || gen != _gen) return;
      setState(() {
        _items
          ..clear()
          ..addAll(p.people);
        _total = p.total;
        _unnamedCount = p.unnamed;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted && gen == _gen) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _more() async {
    if (_busy || _loading || _items.length >= _total) return;
    _busy = true;
    final gen = _gen;
    try {
      final p = await _fetch(_items.length);
      if (!mounted || gen != _gen) return;
      setState(() {
        _items.addAll(p.people);
        _total = p.people.isEmpty ? _items.length : p.total;
      });
    } catch (_) {
      // the next scroll tries again
    } finally {
      _busy = false;
    }
  }

  void _setUnnamed(bool v) {
    ref.read(localPrefsProvider).peopleUnnamed = v;
    setState(() {
      _unnamed = v;
      _items.clear();
    });
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(apiProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.people),
        actions: [
          const ScopeMenuButton(peopleOnly: true),
          IconButton(
            tooltip: l.peopleShowUnnamed,
            isSelected: _unnamed,
            icon: const Icon(Icons.person_search_outlined),
            selectedIcon: const Icon(Icons.person_search),
            onPressed: () => _setUnnamed(!_unnamed),
          ),
          IconButton(
            tooltip: l.showHiddenPeople,
            icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off_outlined),
            onPressed: () {
              setState(() {
                _hidden = !_hidden;
                _items.clear();
              });
              _reload();
            },
          ),
        ],
      ),
      body: api == null || _loading
          ? const LoadingView()
          : _error != null && _items.isEmpty
              ? ErrorView(error: _error!, onRetry: _reload)
              : _items.isEmpty && !_unnamed && _unnamedCount > 0
                  ? EmptyView(
                      icon: Icons.face_outlined,
                      title: l.peopleNoNamed,
                      subtitle: l.peopleNoNamedHint,
                      action: FilledButton(onPressed: () => _setUnnamed(true), child: Text('${l.peopleShowUnnamed} ($_unnamedCount)')),
                    )
                  : _items.isEmpty
                      ? EmptyView(icon: Icons.face_outlined, title: l.peopleEmpty, subtitle: l.peopleEmptyHint)
                      : RefreshIndicator(
                          onRefresh: _reload,
                          child: CustomScrollView(
                            controller: _scroll,
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                                  child: Text(l.peopleActionsHint, style: context.tt.bodySmall?.copyWith(color: context.cs.outline)),
                                ),
                              ),
                              SliverPadding(
                                padding: const EdgeInsets.all(12),
                                sliver: SliverGrid.builder(
                                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 130,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 8,
                                    childAspectRatio: 0.8,
                                  ),
                                  itemCount: _items.length,
                                  itemBuilder: (c, i) {
                                    final p = _items[i];
                                    return InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () => context.push('/more/people/${p.id}'),
                                      onLongPress: () => showPersonActions(context, ref, p),
                                      child: Opacity(
                                        opacity: p.hidden ? 0.5 : 1,
                                        child: Column(
                                          children: [
                                            LayoutBuilder(
                                              builder: (c, box) => PersonAvatar(api: api, person: p, size: box.maxWidth.clamp(0, 110)),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              p.named ? p.name : l.personUnnamed,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: p.named ? c.tt.labelLarge : c.tt.labelLarge?.copyWith(color: c.cs.primary),
                                            ),
                                            Text(l.facesCount(p.faceCount), style: c.tt.bodySmall?.copyWith(color: c.cs.outline)),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              if (_items.length < _total)
                                const SliverToBoxAdapter(
                                  child: Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
                                ),
                            ],
                          ),
                        ),
    );
  }
}

/// Photos of one person.
class PersonDetailPage extends ConsumerStatefulWidget {
  const PersonDetailPage({super.key, required this.personId});
  final int personId;

  @override
  ConsumerState<PersonDetailPage> createState() => _PersonDetailPageState();
}

class _PersonDetailPageState extends ConsumerState<PersonDetailPage> {
  Person? _person;
  late String _sort;
  late String _groupOrder;
  final Map<int, List<AlbumRef>> _albums = {};
  List<Person> _similar = const [];

  @override
  void initState() {
    super.initState();
    _loadSimilar();
    ref.listenManual(libraryRevisionProvider, (_, _) => _loadSimilar());
    final prefs = ref.read(localPrefsProvider);
    _sort = personSorts.contains(prefs.personSort) ? prefs.personSort : 'newest';
    _groupOrder = groupOrders.contains(prefs.personGroupOrder) ? prefs.personGroupOrder : 'name';
  }

  bool get _byDate => _sort == 'newest' || _sort == 'oldest';

  Future<void> _loadSimilar() async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    try {
      final s = await api.similarPeople(widget.personId, scope: ref.read(effectiveScopeProvider));
      if (mounted) setState(() => _similar = s);
    } catch (_) {
      // suggestions are optional
    }
  }

  /// Merges [other] with this person: the named one (else the larger one) keeps the photos.
  Future<void> _mergeSimilar(Person me, Person other) async {
    final l = context.l;
    final keepOther = (!me.named && other.named) || (me.named == other.named && other.faceCount > me.faceCount);
    final target = keepOther ? other : me;
    final src = keepOther ? me : other;
    final tn = target.named ? target.name : l.personUnnamed;
    final sn = src.named ? src.name : l.personUnnamed;
    if (!await confirm(context, l.mergeConfirm(sn, tn), action: l.mergePerson) || !mounted) return;
    try {
      await ref.read(apiProvider)!.mergePeople(target.id, [src.id]);
      ref.read(libraryRevisionProvider.notifier).bump();
      if (!mounted) return;
      showSnack(context, l.mergeDone);
      if (keepOther) context.pushReplacement('/more/people/${target.id}');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _notSame(Person other) async {
    try {
      await ref.read(apiProvider)!.notSamePerson(widget.personId, other.id);
      if (mounted) setState(() => _similar = [for (final p in _similar) if (p.id != other.id) p]);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Widget? _similarRow(ApiClient? api, Person? me) {
    if (api == null || me == null || _similar.isEmpty) return null;
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.personSimilarTitle, style: context.tt.labelLarge?.copyWith(color: context.cs.outline)),
        const SizedBox(height: 6),
        SizedBox(
          height: 178,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _similar.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (c, i) {
              final p = _similar[i];
              return SizedBox(
                width: 120,
                child: Column(children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(40),
                    onTap: () => context.push('/more/people/${p.id}'),
                    child: PersonAvatar(api: api, person: p, size: 72),
                  ),
                  const SizedBox(height: 4),
                  Text(p.named ? p.name : l.personUnnamed, maxLines: 1, overflow: TextOverflow.ellipsis, style: c.tt.labelLarge),
                  Text(l.facesCount(p.faceCount), style: c.tt.bodySmall?.copyWith(color: c.cs.outline)),
                  const Spacer(),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    IconButton.filledTonal(tooltip: l.personSimilarMerge, icon: const Icon(Icons.call_merge), onPressed: () => _mergeSimilar(me, p)),
                    IconButton(tooltip: l.personSimilarNot, icon: const Icon(Icons.close), onPressed: () => _notSame(p)),
                  ]),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }

  Future<MediaPage> _fetch(int offset, int limit) async {
    final sort = _sort;
    final p = await ref.read(apiProvider)!.person(
          widget.personId,
          offset: offset,
          limit: limit,
          scope: ref.read(effectiveScopeProvider),
          order: sort == 'oldest' ? 'asc' : null,
          albums: sort == 'album',
        );
    if (offset == 0) _albums.clear();
    _albums.addAll(p.albums);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _person = p.person);
    });
    return MediaPage(p.media, p.total);
  }

  void _setSort(String v) {
    ref.read(localPrefsProvider).personSort = v;
    setState(() => _sort = v);
  }

  void _setGroupOrder(String v) {
    ref.read(localPrefsProvider).personGroupOrder = v;
    setState(() => _groupOrder = v);
  }

  List<({String title, List<Media> items})> _groups(List<Media> items) {
    final l = context.l;
    final groups = _sort == 'album' ? groupByAlbum(items, _albums, _groupOrder) : groupByFolder(items, _groupOrder);
    return [for (final g in groups) (title: g.title.isNotEmpty ? g.title : (_sort == 'album' ? l.personNoAlbum : l.personNoFolder), items: g.items)];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final p = _person;
    return PagedMediaScaffold(
      title: p == null ? l.people : (p.named ? p.name : l.personUnnamed),
      fetch: _fetch,
      fetchKey: (widget.personId, _sort),
      groups: _byDate ? null : _groups,
      header: _similarRow(ref.watch(apiProvider), p),
      emptyIcon: Icons.face_outlined,
      emptyTitle: l.searchNoResults,
      appBarActions: [
        PopupMenuButton<String>(
          icon: const Icon(Icons.sort),
          tooltip: l.sort,
          onSelected: (v) => v.startsWith('g:') ? _setGroupOrder(v.substring(2)) : _setSort(v),
          itemBuilder: (_) => [
            for (final s in [('newest', l.personSortNewest), ('oldest', l.personSortOldest), ('album', l.personSortAlbum), ('folder', l.personSortFolder)])
              CheckedPopupMenuItem(value: s.$1, checked: _sort == s.$1, child: Text(s.$2)),
            if (!_byDate) ...[
              const PopupMenuDivider(),
              PopupMenuItem(enabled: false, child: Text(l.personGroupOrder)),
              for (final s in [('name', l.personGroupName), ('newest', l.personSortNewest), ('oldest', l.personSortOldest), ('count', l.personGroupCount)])
                CheckedPopupMenuItem(value: 'g:${s.$1}', checked: _groupOrder == s.$1, child: Text(s.$2)),
            ],
          ],
        ),
        if (p != null) ...[
          IconButton(tooltip: l.renamePerson, icon: const Icon(Icons.edit_outlined), onPressed: () => renamePerson(context, ref, p)),
          IconButton(tooltip: l.mergePerson, icon: const Icon(Icons.call_merge), onPressed: () => mergeIntoPerson(context, ref, p)),
          IconButton(
            tooltip: p.hidden ? l.unhidePerson : l.hidePerson,
            icon: Icon(p.hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () async {
              if (await togglePersonHidden(context, ref, p) && context.mounted) context.pop();
            },
          ),
        ],
      ],
    );
  }
}

/// Faces of one photo with reassignment, used by the viewer info sheet.
class FacesSection extends ConsumerStatefulWidget {
  const FacesSection({super.key, required this.mediaId, required this.faces});
  final int mediaId;
  final List<Face> faces;

  @override
  ConsumerState<FacesSection> createState() => _FacesSectionState();
}

class _FacesSectionState extends ConsumerState<FacesSection> {
  late List<Face> _faces = widget.faces;

  Future<void> _reassign(Face f) async {
    final l = context.l;
    final api = ref.read(apiProvider)!;
    List<Person> people;
    try {
      people = await api.people(namedOnly: true, scope: ref.read(fullAccessActiveProvider) ? Scopes.library : null);
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    if (!mounted) return;
    final choice = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.7),
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(title: Text(l.choosePerson, style: c.tt.titleMedium)),
              ListTile(leading: const Icon(Icons.person_add_alt_outlined), title: Text(l.assignFaceNew), onTap: () => Navigator.pop(c, 'new')),
              if (f.personId != null)
                ListTile(leading: const Icon(Icons.person_off_outlined), title: Text(l.unassignFace), onTap: () => Navigator.pop(c, 'none')),
              for (final p in people)
                ListTile(
                  leading: PersonAvatar(api: api, person: p, size: 40),
                  title: Text(p.name),
                  onTap: () => Navigator.pop(c, p),
                ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    try {
      Face updated;
      if (choice == 'new') {
        final name = await promptText(context, l.assignFaceNew, hint: l.personName, validator: (v) => v.isEmpty ? l.errInvalidName : null);
        if (name == null || !mounted) return;
        updated = await api.assignFace(f.faceId, newPersonName: name);
      } else if (choice == 'none') {
        updated = await api.assignFace(f.faceId, unassign: true);
      } else {
        updated = await api.assignFace(f.faceId, personId: (choice as Person).id);
      }
      ref.read(libraryRevisionProvider.notifier).bump();
      if (mounted) {
        setState(() => _faces = [for (final x in _faces) x.faceId == updated.faceId ? updated : x]);
        showSnack(context, l.faceUpdated);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    if (_faces.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Text(l.facesInPhoto, style: context.tt.labelLarge),
        ),
        for (final f in _faces)
          ListTile(
            dense: true,
            leading: const CircleAvatar(radius: 16, child: Icon(Icons.face, size: 18)),
            title: Text(f.personName ?? l.personUnnamed),
            trailing: TextButton(onPressed: () => _reassign(f), child: Text(l.assignFace)),
            onTap: () => _reassign(f),
          ),
      ],
    );
  }
}
