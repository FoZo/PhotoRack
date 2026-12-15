import 'dart:ui';

import 'app_localizations.dart';

// Every lib/l10n/app_<code>.arb is a language of the app (code as in app_pt_BR.arb -> pt-BR); English is the
// template. The choice is kept as a language tag (en, bg, pt-BR), the same codes as the web app's files.

/// The Locale for a tag such as en, pt-BR or zh-Hant.
Locale localeOfTag(String tag) {
  final p = tag.split(RegExp('[-_]'));
  String? script, country;
  for (final s in p.skip(1)) {
    if (s.length == 4) {
      script = s;
    } else {
      country = s;
    }
  }
  return Locale.fromSubtags(languageCode: p.first, scriptCode: script, countryCode: country);
}

/// Tags of all languages the app has, sorted.
List<String> get appLanguages => [for (final l in AppLocalizations.supportedLocales) l.toLanguageTag()]..sort();

/// The app language closest to tag: the same tag, else the same base language. Null if there is none.
String? matchLanguage(String? tag) {
  if (tag == null || tag.isEmpty) return null;
  final want = localeOfTag(tag);
  final langs = AppLocalizations.supportedLocales;
  for (final l in langs) {
    if (l.toLanguageTag().toLowerCase() == want.toLanguageTag().toLowerCase()) return l.toLanguageTag();
  }
  for (final l in langs) {
    if (l.languageCode == want.languageCode) return l.toLanguageTag();
  }
  return null;
}

/// The phone's preferred language if the app has it, else English.
String deviceLanguage() {
  for (final l in PlatformDispatcher.instance.locales) {
    final m = matchLanguage(l.toLanguageTag());
    if (m != null) return m;
  }
  return 'en';
}

/// Strings in the given language (English if the app does not have it).
AppLocalizations stringsFor(String? tag) => lookupAppLocalizations(localeOfTag(matchLanguage(tag) ?? 'en'));
