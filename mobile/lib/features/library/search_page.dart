import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../ui/common.dart';
import '../../ui/scope_menu.dart';
import 'paged_media.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _q = TextEditingController();
  String _query = '';
  String? _type;
  bool _favOnly = false;
  DateTimeRange? _range;

  bool get _hasFilter => _query.isNotEmpty || _type != null || _favOnly || _range != null;

  String _d(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1990),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _range,
    );
    if (r != null) setState(() => _range = r);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(apiProvider);
    final scope = ref.watch(effectiveScopeProvider);
    return PagedMediaScaffold(
      title: l.search,
      appBarActions: const [ScopeMenuButton()],
      waiting: !_hasFilter,
      fetchKey: '$_query|$_type|$_favOnly|$_range|$scope',
      fetch: (o, n) => api!.search(
        q: _query,
        type: _type,
        favoriteOnly: _favOnly,
        scope: scope,
        from: _range == null ? null : _d(_range!.start),
        to: _range == null ? null : _d(_range!.end),
        offset: o,
        limit: n,
      ),
      emptyIcon: _hasFilter ? Icons.search_off : Icons.search,
      emptyTitle: _hasFilter ? l.searchNoResults : l.searchHint,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: Column(children: [
          TextField(
            controller: _q,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l.searchFieldHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _q.text.isEmpty ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() { _q.clear(); _query = ''; })),
              filled: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (v) => setState(() => _query = v.trim()),
          ),
          SizedBox(
            height: 48,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              Padding(padding: const EdgeInsets.only(right: 8), child: Center(child: FilterChip(label: Text(l.typeImages), selected: _type == 'image', onSelected: (v) => setState(() => _type = v ? 'image' : null)))),
              Padding(padding: const EdgeInsets.only(right: 8), child: Center(child: FilterChip(label: Text(l.typeVideos), selected: _type == 'video', onSelected: (v) => setState(() => _type = v ? 'video' : null)))),
              Padding(padding: const EdgeInsets.only(right: 8), child: Center(child: FilterChip(label: Text(l.favorites), selected: _favOnly, onSelected: (v) => setState(() => _favOnly = v)))),
              Center(
                child: InputChip(
                  avatar: const Icon(Icons.date_range, size: 18),
                  label: Text(_range == null ? l.dateRange : '${_d(_range!.start)} - ${_d(_range!.end)}'),
                  selected: _range != null,
                  onPressed: _pickRange,
                  onDeleted: _range == null ? null : () => setState(() => _range = null),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
