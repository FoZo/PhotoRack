import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Colors of the interface. A theme is only an accent and a page background for light and for dark;
/// everything else is worked out from these two, so that any color somebody picks stays readable.
/// The web does the same (web/src/lib/palette.ts); keep the two and their tests in step.
class ThemeColors {
  const ThemeColors({this.name = '', this.accent = '', this.bgLight = '', this.bgDark = ''});

  /// One of [themePresets]; anything else means the first.
  final String name;

  /// Own colors, #rrggbb; empty = the ones of the theme.
  final String accent;
  final String bgLight;
  final String bgDark;

  static final _color = RegExp(r'^#[0-9a-f]{6}$');

  factory ThemeColors.fromJson(Object? j) {
    if (j is! Map) return const ThemeColors();
    String color(String k) {
      final v = j[k];
      return v is String && _color.hasMatch(v.toLowerCase()) ? v.toLowerCase() : '';
    }

    return ThemeColors(
      name: themePresets.any((p) => p.name == j['name']) ? j['name'] as String : '',
      accent: color('accent'),
      bgLight: color('bgLight'),
      bgDark: color('bgDark'),
    );
  }

  factory ThemeColors.decode(String? s) {
    if (s == null || s.isEmpty) return const ThemeColors();
    try {
      return ThemeColors.fromJson(jsonDecode(s));
    } catch (_) {
      return const ThemeColors();
    }
  }

  Map<String, dynamic> toJson() => {'name': name, 'accent': accent, 'bgLight': bgLight, 'bgDark': bgDark};
  String encode() => jsonEncode(toJson());

  ThemeColors copyWith({String? accent, String? bgLight, String? bgDark}) =>
      ThemeColors(name: name, accent: accent ?? this.accent, bgLight: bgLight ?? this.bgLight, bgDark: bgDark ?? this.bgDark);

  ThemePreset get preset => themePresets.firstWhere((p) => p.name == name, orElse: () => themePresets.first);

  bool get isDefault => preset == themePresets.first && accent.isEmpty && bgLight.isEmpty && bgDark.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is ThemeColors && other.name == name && other.accent == accent && other.bgLight == bgLight && other.bgDark == bgDark;
  @override
  int get hashCode => Object.hash(name, accent, bgLight, bgDark);
}

class ThemePreset {
  const ThemePreset(this.name, this.accentLight, this.accentDark, this.bgLight, this.bgDark);
  final String name;
  final String accentLight;
  final String accentDark;
  final String bgLight;
  final String bgDark;
}

const themePresets = [
  ThemePreset('green', '#3f6e66', '#7fb5a9', '#f5f3ee', '#121514'),
  ThemePreset('ocean', '#1f6391', '#7db8e0', '#eff4f8', '#0e151b'),
  ThemePreset('violet', '#6a4fa3', '#b7a2ea', '#f4f1fa', '#15121c'),
  ThemePreset('rose', '#a8415f', '#eb9db2', '#fbf1f3', '#1b1215'),
  ThemePreset('terracotta', '#a5512b', '#e7a27d', '#faf2ea', '#1a130f'),
  ThemePreset('gold', '#7d6212', '#dcbd62', '#f9f5e6', '#17150d'),
  ThemePreset('graphite', '#4a5560', '#b3bec9', '#f3f4f6', '#131517'),
];

const _white = Color(0xFFFFFFFF);
const _black = Color(0xFF000000);

Color colorOfHex(String hex) => Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
String hexOfColor(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// [a] with the share [t] of [b].
Color mixColors(Color a, Color b, double t) {
  int ch(double x, double y) => ((x + (y - x) * t) * 255).round().clamp(0, 255);
  return Color.fromARGB(255, ch(a.r, b.r), ch(a.g, b.g), ch(a.b, b.b));
}

/// WCAG contrast ratio, 1 to 21.
double contrastOf(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

/// Moves a color toward [to] until it can be read on every one of the backgrounds.
Color _readable(Color c, List<Color> on, double min, Color to) {
  for (var i = 0; i < 20; i++) {
    final x = mixColors(c, to, i * 0.05);
    if (on.every((b) => contrastOf(x, b) >= min)) return x;
  }
  return to;
}

class Palette {
  const Palette({
    required this.dark,
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.text,
    required this.muted,
    required this.border,
    required this.accent,
    required this.accentText,
    required this.accentSoft,
    required this.danger,
  });
  final bool dark;
  final Color bg;
  final Color surface;
  final Color surface2;
  final Color text;
  final Color muted;
  final Color border;
  final Color accent;
  final Color accentText;
  final Color accentSoft;
  final Color danger;

  /// The whole palette from a page background and an accent.
  factory Palette.derive(Color bg, Color accent) {
    // Whether the page is dark depends on its color, not on the mode it was picked for.
    final dark = contrastOf(bg, _white) > contrastOf(bg, _black);
    final ink = dark ? _white : _black;
    // On a medium dark page panels get darker, on a nearly black one lighter.
    final deep = bg.computeLuminance() < 0.03;
    final surface = dark ? (deep ? mixColors(bg, _white, 0.04) : mixColors(bg, _black, 0.18)) : mixColors(bg, _white, 0.8);
    final surface2 = dark ? (deep ? mixColors(bg, _white, 0.085) : mixColors(bg, _black, 0.3)) : mixColors(bg, _white, 0.4);
    final pages = [bg, surface, surface2];
    final acc = _readable(accent, pages, 4.5, ink);
    const night = Color(0xFF0E1213);
    final text = _readable(mixColors(bg, ink, 0.88), pages, 7, ink);
    // The tint behind something selected gets weaker until text can be read on it.
    var soft = mixColors(surface, acc, 0.16);
    for (var t = 0.14; t > 0 && contrastOf(text, soft) < 4.5; t -= 0.02) {
      soft = mixColors(surface, acc, t);
    }
    return Palette(
      dark: dark,
      bg: bg,
      surface: surface,
      surface2: surface2,
      text: text,
      muted: _readable(mixColors(bg, ink, 0.58), pages, 4.5, ink),
      border: mixColors(bg, ink, dark ? 0.15 : 0.12),
      accent: acc,
      accentText: contrastOf(acc, _white) >= contrastOf(acc, night) ? _white : night,
      accentSoft: soft,
      danger: _readable(dark ? const Color(0xFFE0715F) : const Color(0xFFB3402F), pages, 4.5, ink),
    );
  }

  /// What the chosen colors look like in light or dark mode.
  factory Palette.of(ThemeColors c, {required bool dark}) {
    final p = c.preset;
    final bg = dark ? c.bgDark : c.bgLight;
    return Palette.derive(
      colorOfHex(bg.isNotEmpty ? bg : (dark ? p.bgDark : p.bgLight)),
      colorOfHex(c.accent.isNotEmpty ? c.accent : (dark ? p.accentDark : p.accentLight)),
    );
  }

  ColorScheme get scheme {
    final base = ColorScheme.fromSeed(seedColor: accent, brightness: dark ? Brightness.dark : Brightness.light);
    return base.copyWith(
      primary: accent,
      onPrimary: accentText,
      primaryContainer: accentSoft,
      onPrimaryContainer: text,
      secondary: accent,
      onSecondary: accentText,
      secondaryContainer: accentSoft,
      onSecondaryContainer: text,
      surface: bg,
      onSurface: text,
      onSurfaceVariant: muted,
      surfaceContainerLowest: bg,
      surfaceContainerLow: surface,
      surfaceContainer: surface,
      surfaceContainerHigh: surface,
      surfaceContainerHighest: surface2,
      surfaceTint: Colors.transparent,
      outline: mixColors(bg, muted, 0.7),
      outlineVariant: border,
      error: danger,
      onError: contrastOf(danger, _white) >= contrastOf(danger, _black) ? _white : _black,
    );
  }
}

/// Colors of the drawing on the sign-in page: always deep, so that light text can sit on it.
({Color back, Color mist, Color photo}) artColors(ThemeColors c, {required bool dark}) {
  final base = colorOfHex(c.accent.isNotEmpty ? c.accent : c.preset.accentLight);
  return (
    back: _readable(mixColors(base, _black, dark ? 0.62 : 0.26), const [Color(0xFFF6F4F0)], 6, _black),
    mist: mixColors(base, _white, 0.62),
    photo: base,
  );
}
