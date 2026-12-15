import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/l10n/languages.dart';

// Every language of the app must have every text of English (the template), with the same arguments.
// A new text is added to all lib/l10n/app_*.arb files in the same change; see docs/TRANSLATING.md.

Map<String, dynamic> _arb(File f) => jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;

// Argument names used by a message ({name}, {count, plural, ...}), counting only real arguments: those the
// English file declares, so that a one-word branch such as =0{Empty} is not taken for one.
Set<String> _args(String s, Set<String> known) => RegExp(r'\{(\w+)(?=[,}])').allMatches(s).map((m) => m[1]!).where(known.contains).toSet();

// The arguments of key: its "placeholders" in the English file, else every {word} of the English text.
Set<String> _declared(Map<String, dynamic> en, String key) {
  final meta = en['@$key'];
  if (meta is Map && meta['placeholders'] is Map) return (meta['placeholders'] as Map).keys.cast<String>().toSet();
  return RegExp(r'\{(\w+)\}').allMatches(en[key] as String).map((m) => m[1]!).toSet();
}

bool _sameArgs(Set<String> a, Set<String> b) => a.length == b.length && a.containsAll(b);

void main() {
  final dir = Directory('lib/l10n');
  final en = _arb(File('${dir.path}/app_en.arb'));
  final keys = en.keys.where((k) => !k.startsWith('@')).toSet();
  final files = dir.listSync().whereType<File>().where((f) => RegExp(r'app_\w+\.arb$').hasMatch(f.path) && !f.path.endsWith('app_en.arb')).toList();

  test('there are translations', () => expect(files, isNotEmpty));
  for (final f in files) {
    final name = f.uri.pathSegments.last;
    final d = _arb(f);
    test('$name has every text of English and no other', () {
      final have = d.keys.where((k) => !k.startsWith('@')).toSet();
      expect(keys.difference(have), isEmpty, reason: 'missing in $name');
      expect(have.difference(keys), isEmpty, reason: 'unknown in $name');
    });
    test('$name keeps the arguments of English', () {
      final wrong = [
        for (final k in keys)
          if (d[k] is! String || (d[k] as String).trim().isEmpty || !_sameArgs(_args(d[k] as String, _declared(en, k)), _args(en[k] as String, _declared(en, k)))) k,
      ];
      expect(wrong, isEmpty, reason: 'in $name');
    });
  }

  test('language tags', () {
    expect(appLanguages, containsAll(['bg', 'en']));
    expect(matchLanguage('en-US'), 'en');
    expect(matchLanguage('BG'), 'bg');
    expect(matchLanguage('xx'), isNull);
    expect(localeOfTag('pt-BR').countryCode, 'BR');
    expect(localeOfTag('zh-Hant').scriptCode, 'Hant');
    expect(stringsFor('xx').languageName, 'English');
  });
}
