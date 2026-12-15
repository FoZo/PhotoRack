import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Bottom navigation labels must stay short: four tabs share the width of a phone.
void main() {
  test('tab labels are short in every language', () {
    for (final f in Directory('lib/l10n').listSync().whereType<File>().where((f) => f.path.endsWith('.arb'))) {
      final m = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final k in ['navTimeline', 'navFolders', 'albums', 'navMore']) {
        final v = m[k] as String?;
        if (v == null) continue;
        expect(v.runes.length, lessThanOrEqualTo(14), reason: '${f.path} $k "$v"');
      }
    }
  });
}
