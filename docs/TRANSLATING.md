# Translating PhotoRack

The web interface and the Android app use the same language codes (`en`, `bg`, `de`, `pt-BR`, `zh-Hant`, ...).
Everyone picks a language in Settings; it is remembered per account. A new account starts in the language of the
browser or phone if PhotoRack has it, otherwise in English.

| Part | Files | Reference |
|---|---|---|
| Web interface | `web/src/i18n/locales/<code>.json` | `en.json` |
| Android app | `mobile/lib/l10n/app_<code>.arb` (`pt-BR` is `app_pt_BR.arb`) | `app_en.arb` |

A new file is picked up by itself: no list to update, the language appears in Settings with its own name.

## Languages

| Code | Language | Status |
|---|---|---|
| `en` | English | source text |
| `bg` | Български | reviewed by a native speaker |
| `ar` | العربية | machine translation, review welcome |
| `de` | Deutsch | machine translation, review welcome |
| `el` | Ελληνικά | machine translation, review welcome |
| `es` | Español | machine translation, review welcome |
| `fr` | Français | machine translation, review welcome |
| `hi` | हिन्दी | machine translation, review welcome |
| `it` | Italiano | machine translation, review welcome |
| `ja` | 日本語 | machine translation, review welcome |
| `nl` | Nederlands | machine translation, review welcome |
| `pl` | Polski | machine translation, review welcome |
| `pt` | Português (Brasil) | machine translation, review welcome |
| `ro` | Română | machine translation, review welcome |
| `ru` | Русский | machine translation, review welcome |
| `tr` | Türkçe | machine translation, review welcome |
| `uk` | Українська | machine translation, review welcome |
| `zh` | 中文 (简体) | machine translation, review welcome |

The machine translations were made when the language support was added. They are complete but nobody who
speaks the language has read them yet: if you do, corrections are very welcome (see below). When you have
reviewed a language, change its status in this table in the same pull request.

## The rule: every text in every language

Each language must be complete; the tests fail otherwise. When you add a text, or change what an English text
says, update every language file in the same change. For languages you do not speak, use a machine translation
and mention it in the pull request so that a speaker can look at it later. Wording and tone:

- Address the user the way the language usually does in apps (Bulgarian uses "ти", German "du"; French
  "vous", Spanish "tú"). Keep it short: buttons are small, especially on phones.
- Keep `{placeholders}` exactly as they are: `{name}` stays `{name}`, it is replaced by the program.
- Keep product names (PhotoRack, WebDAV, TOTP, HEIC, ...) and technical values (`users/{name}`, file names).

## Corrections

Anyone can correct a translation:

1. Find the English text in `web/src/i18n/locales/en.json` (or `mobile/lib/l10n/app_en.arb`) and note its key,
   for example `"admin.deleteUser": "Delete {name}"`.
2. Open your language's file on GitHub, search for that key, click the pencil, fix the text and choose
   "Propose changes". GitHub creates the pull request for you.

Not comfortable with that? Open a [translation issue](https://github.com/FoZo/PhotoRack/issues/new?template=translation.yml)
with the wrong text, where you saw it and what it should say.

## A new language

Ask for it with a [translation issue](https://github.com/FoZo/PhotoRack/issues/new?template=translation.yml), or add it:

**Web.** Copy `en.json` to `<code>.json` and translate the values, never the keys. Then, in `web/`:

```sh
npm ci
npm run i18n:status -- <code>    # lists what is still missing, with the English text
npm test                         # checks keys, placeholders and plural forms
```

**App.** Copy `app_en.arb` to `app_<code>.arb`, set `"@@locale"` to the code, translate the values (also
`languageName`, the language's name in itself) and delete the `"@..."` entries: descriptions live only in the
English file. Check with `flutter test test/l10n_test.dart` in `mobile/`.

### Plural forms

Languages count differently. English has two forms (1 item, 2 items), Russian three in everyday use (1 файл,
2 файла, 5 файлов), Arabic six, Japanese one.

- **Web:** a counted text has one key per form: `"upload.files_one"`, `"upload.files_other"`, and in your
  language also `_zero`, `_two`, `_few` or `_many` where it has them. The forms of a language are its
  [CLDR plural categories](https://www.unicode.org/cldr/charts/latest/supplemental/language_plural_rules.html);
  `npm test` names any that are missing.
- **App:** counted texts use ICU syntax in one string: `"{count, plural, =1{1 item} other{{count} items}}"`. Add
  the branches your language needs (`one{...} few{...} many{...} other{...}`).

### Right-to-left languages

Arabic, Hebrew, Persian and Urdu switch the page to right-to-left by themselves (the web sets `dir="rtl"`,
Flutter does it from the language). Report anything that looks wrong in that direction.

## Not translated yet

- Notifications sent by the server (e-mail, ntfy, ...) exist in English and Bulgarian
  (`server/internal/notify/render.go`); other languages get English.
- Place names come from GeoNames in English and Bulgarian; other languages show the English names.
- Dates and numbers are formatted by the browser or phone for the chosen language.
