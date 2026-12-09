import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';

/// Which extensions are listed; stored on the server in Settings.visibleExtensions.
class VisibilityPage extends ConsumerStatefulWidget {
  const VisibilityPage({super.key});
  @override
  ConsumerState<VisibilityPage> createState() => _VisibilityPageState();
}

class _VisibilityPageState extends ConsumerState<VisibilityPage> {
  List<FormatCategory>? _cats;
  Object? _error;
  Set<String> _visible = {};
  bool _saving = false;

  List<String> get _all => [for (final c in _cats ?? <FormatCategory>[]) ...c.extensions];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final cats = await ref.read(apiProvider)!.formats();
      final cur = ref.read(authProvider).settings.visibleExtensions;
      if (!mounted) return;
      setState(() {
        _cats = cats;
        _visible = (cur ?? [for (final c in cats) ...c.extensions]).toSet();
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _apply(Set<String> v) async {
    setState(() {
      _visible = v;
      _saving = true;
    });
    try {
      final all = _all.toSet();
      final s = ref.read(authProvider).settings;
      final ext = v.length == all.length && v.containsAll(all) ? null : (v.toList()..sort());
      await ref.read(authProvider.notifier).updateSettings(ext == null ? s.copyWith(clearExtensions: true) : s.copyWith(visibleExtensions: ext));
      ref.read(libraryRevisionProvider.notifier).bump();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final cats = _cats;
    return Scaffold(
      appBar: AppBar(title: Text(l.visibilityFilter), bottom: _saving ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator()) : null),
      body: _error != null
          ? ErrorView(error: _error!, onRetry: () {
              setState(() => _error = null);
              _load();
            })
          : cats == null
              ? const LoadingView()
              : ListView(padding: const EdgeInsets.only(bottom: 32), children: [
                  Padding(padding: const EdgeInsets.all(16), child: Text(l.visibilityHint, style: context.tt.bodyMedium)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Wrap(spacing: 8, children: [
                      ActionChip(label: Text(l.presetAll), onPressed: () => _apply(_all.toSet())),
                      ActionChip(label: Text(l.presetOnlyJpeg), onPressed: () => _apply({'jpg', 'jpeg'})),
                      ActionChip(
                        label: Text(l.presetNoRaw),
                        onPressed: () => _apply({for (final c in cats.where((c) => c.key != 'raw')) ...c.extensions}),
                      ),
                    ]),
                  ),
                  for (final c in cats) ...[
                    SwitchListTile(
                      title: Text(switch (c.key) { 'image' => l.catImages, 'raw' => l.catRaw, 'video' => l.catVideos, _ => c.key }, style: context.tt.titleMedium),
                      subtitle: Text(l.extCount(c.extensions.where(_visible.contains).length, c.extensions.length)),
                      value: c.extensions.any(_visible.contains),
                      onChanged: (v) => _apply(v ? {..._visible, ...c.extensions} : _visible.difference(c.extensions.toSet())),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Wrap(spacing: 6, runSpacing: 0, children: [
                        for (final e in c.extensions)
                          FilterChip(
                            label: Text(e),
                            selected: _visible.contains(e),
                            onSelected: (v) => _apply(v ? {..._visible, e} : _visible.difference({e})),
                          ),
                      ]),
                    ),
                  ],
                ]),
    );
  }
}
