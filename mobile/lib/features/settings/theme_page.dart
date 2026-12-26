import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/common.dart';
import '../../ui/palette.dart';

String themeName(AppLocalizations l, String name) => switch (name) {
      'ocean' => l.themeNameOcean,
      'violet' => l.themeNameViolet,
      'rose' => l.themeNameRose,
      'terracotta' => l.themeNameTerracotta,
      'gold' => l.themeNameGold,
      'graphite' => l.themeNameGraphite,
      _ => l.themeNameGreen,
    };

/// Themes and own colors. They show at once and are saved to the account.
class ThemePage extends ConsumerWidget {
  const ThemePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final c = ref.watch(colorsProvider);
    final mode = ref.watch(themeProvider);
    // The mode, not the look: an own light background can be dark.
    final dark = mode == ThemeMode.dark || (mode == ThemeMode.system && MediaQuery.platformBrightnessOf(context) == Brightness.dark);
    final preset = c.preset;

    Future<void> save(ThemeColors v) async {
      try {
        await ref.read(colorsProvider.notifier).set(v);
      } catch (e) {
        if (context.mounted) showSnack(context, errorText(context, e));
      }
    }

    Widget own(String title, String value, String fallback, ThemeColors Function(String) change) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: _Dot(colorOfHex(value.isEmpty ? fallback : value)),
          title: Text(title),
          trailing: value.isEmpty ? null : TextButton(onPressed: () => save(change('')), child: Text(l.reset)),
          onTap: () async {
            final v = await pickColor(context, title, value.isEmpty ? fallback : value);
            if (v != null) await save(change(v));
          },
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.themeColors)),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom), children: [
        GridView.extent(
          maxCrossAxisExtent: 140,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.15,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final p in themePresets)
              _ThemeCard(
                name: themeName(l, p.name),
                palette: Palette.of(ThemeColors(name: p.name), dark: dark),
                selected: preset == p,
                onTap: () => save(ThemeColors(name: p.name)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        own(l.themeOwnAccent, c.accent, dark ? preset.accentDark : preset.accentLight, (v) => c.copyWith(accent: v)),
        own(l.themeOwnBgLight, c.bgLight, preset.bgLight, (v) => c.copyWith(bgLight: v)),
        own(l.themeOwnBgDark, c.bgDark, preset.bgDark, (v) => c.copyWith(bgDark: v)),
        const SizedBox(height: 8),
        Text(l.themeHint, style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant)),
      ]),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) =>
      Container(width: 36, height: 36, decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: context.cs.outline)));
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.name, required this.palette, required this.selected, required this.onTap});
  final String name;
  final Palette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget block(Color c) => Expanded(child: DecoratedBox(decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4))));
    const gap = SizedBox(width: 5, height: 5);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(width: 2, color: selected ? context.cs.primary : context.cs.outlineVariant),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(color: palette.bg, borderRadius: BorderRadius.circular(8)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [block(palette.accent), gap, block(palette.surface2)])),
                  gap,
                  Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [block(palette.surface2), gap, block(palette.accentSoft)])),
                ]),
              ),
            ),
            const SizedBox(height: 4),
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: context.tt.labelLarge),
          ]),
        ),
      ),
    );
  }
}

/// Asks for a color (hue, saturation, lightness or its code). Null = cancelled.
Future<String?> pickColor(BuildContext context, String title, String initial) =>
    showDialog<String>(context: context, builder: (_) => _ColorDialog(title: title, initial: initial));

class _ColorDialog extends StatefulWidget {
  const _ColorDialog({required this.title, required this.initial});
  final String title;
  final String initial;
  @override
  State<_ColorDialog> createState() => _ColorDialogState();
}

class _ColorDialogState extends State<_ColorDialog> {
  late HSLColor _c = HSLColor.fromColor(colorOfHex(widget.initial));
  late final _hex = TextEditingController(text: widget.initial);

  /// What OK returns: exactly the given color as long as nothing was moved.
  late String _value = widget.initial;

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _slide(HSLColor c) => setState(() {
        _c = c;
        _value = _hex.text = hexOfColor(c.toColor());
      });

  void _typed(String s) {
    final v = '#${s.replaceAll('#', '').trim().toLowerCase()}';
    if (!RegExp(r'^#[0-9a-f]{6}$').hasMatch(v)) return;
    setState(() {
      _value = v;
      _c = HSLColor.fromColor(colorOfHex(v));
    });
  }

  Widget _slider(String label, double value, double max, List<Color> track, ValueChanged<double> onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.tt.bodySmall),
          Stack(alignment: Alignment.center, children: [
            Container(height: 12, margin: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), gradient: LinearGradient(colors: track))),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 12,
                activeTrackColor: Colors.transparent,
                inactiveTrackColor: Colors.transparent,
                thumbColor: _c.toColor(),
                thumbShape: const _RingThumb(),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              ),
              child: Slider(value: value.clamp(0, max), max: max, onChanged: onChanged, semanticFormatterCallback: (v) => '$label ${v.toStringAsFixed(max > 1 ? 0 : 2)}'),
            ),
          ]),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          height: 64,
          decoration: BoxDecoration(color: colorOfHex(_value), borderRadius: BorderRadius.circular(12), border: Border.all(color: context.cs.outline)),
        ),
        const SizedBox(height: 16),
        _slider(l.colorHue, _c.hue, 360, [for (var h = 0.0; h <= 360; h += 60) HSLColor.fromAHSL(1, h, 0.7, 0.5).toColor()], (v) => _slide(_c.withHue(v))),
        _slider(l.colorSaturation, _c.saturation, 1, [_c.withSaturation(0).toColor(), _c.withSaturation(1).toColor()], (v) => _slide(_c.withSaturation(v))),
        _slider(l.colorLightness, _c.lightness, 1, [_c.withLightness(0).toColor(), _c.withLightness(0.5).toColor(), _c.withLightness(1).toColor()], (v) => _slide(_c.withLightness(v))),
        const SizedBox(height: 8),
        TextField(
          controller: _hex,
          autocorrect: false,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[#0-9a-fA-F]')), LengthLimitingTextInputFormatter(7)],
          decoration: const InputDecoration(border: OutlineInputBorder(), hintText: '#3f6e66', isDense: true),
          onChanged: _typed,
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, _value), child: Text(l.ok)),
      ],
    );
  }
}

/// A thumb with a white ring, to be seen on a track of any color.
class _RingThumb extends SliderComponentShape {
  const _RingThumb();
  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size.square(24);
  @override
  void paint(PaintingContext context, Offset center,
      {required Animation<double> activationAnimation,
      required Animation<double> enableAnimation,
      required bool isDiscrete,
      required TextPainter labelPainter,
      required RenderBox parentBox,
      required SliderThemeData sliderTheme,
      required TextDirection textDirection,
      required double value,
      required double textScaleFactor,
      required Size sizeWithOverflow}) {
    context.canvas
      ..drawCircle(center, 12, Paint()..color = const Color(0x55000000))
      ..drawCircle(center, 11, Paint()..color = Colors.white)
      ..drawCircle(center, 8, Paint()..color = sliderTheme.thumbColor ?? Colors.black);
  }
}
