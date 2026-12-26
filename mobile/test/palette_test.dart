import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/ui/palette.dart';

void main() {
  test('stays readable for any background and accent', () {
    const steps = ['00', '40', '6f', '77', '80', 'b0', 'ff'];
    for (final r in steps) {
      for (final g in steps) {
        for (final b in steps) {
          for (final accent in ['#3f6e66', '#ffff00', '#000000', '#ffffff', '#ff0000']) {
            final p = Palette.derive(colorOfHex('#$r$g$b'), colorOfHex(accent));
            for (final on in [p.bg, p.surface, p.surface2]) {
              for (final c in [p.text, p.muted, p.accent, p.danger]) {
                expect(contrastOf(c, on), greaterThanOrEqualTo(4.5), reason: '${hexOfColor(c)} on ${hexOfColor(on)}, page #$r$g$b, accent $accent');
              }
            }
            expect(contrastOf(p.accentText, p.accent), greaterThanOrEqualTo(4.5));
            expect(contrastOf(p.text, p.accentSoft), greaterThanOrEqualTo(4.5), reason: 'selected, page #$r$g$b, accent $accent');
          }
        }
      }
    }
  });

  test('a theme keeps its own colors, own colors win over it', () {
    for (final t in themePresets) {
      final light = Palette.of(ThemeColors(name: t.name), dark: false), dark = Palette.of(ThemeColors(name: t.name), dark: true);
      expect([light.dark, hexOfColor(light.bg), hexOfColor(light.accent)], [false, t.bgLight, t.accentLight]);
      expect([dark.dark, hexOfColor(dark.bg), hexOfColor(dark.accent)], [true, t.bgDark, t.accentDark]);
    }
    final own = Palette.of(const ThemeColors(name: 'ocean', accent: '#ffcc00', bgLight: '#101010'), dark: false);
    expect([own.dark, hexOfColor(own.bg), hexOfColor(own.accent)], [true, '#101010', '#ffcc00']);
    expect(own.scheme.brightness, Brightness.dark);
  });

  test('settings: colors of the account, none on older servers', () {
    final old = Settings.fromJson({'language': 'bg'});
    expect(old.theme, isNull);
    expect(old.toJson().containsKey('theme'), isFalse);
    final s = Settings.fromJson({'theme': {'name': 'rose', 'accent': 'red', 'bgLight': '#FFF000', 'bgDark': ''}});
    expect(s.theme, const ThemeColors(name: 'rose', bgLight: '#fff000'));
    // saving something else keeps the colors
    expect(s.copyWith(language: 'de').toJson()['theme'], {'name': 'rose', 'accent': '', 'bgLight': '#fff000', 'bgDark': ''});
    expect(ThemeColors.decode(s.theme!.encode()), s.theme);
    expect(ThemeColors.decode('{broken'), const ThemeColors());
    expect(ServerInfo.fromJson({'loginPicture': 'abc'}).loginPicture, 'abc');
    expect(ServerInfo.fromJson({}).loginPicture, '');
  });
}
