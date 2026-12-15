# Contributing to PhotoRack

Thank you for helping. Bug reports, ideas and questions go into
[issues](https://github.com/FoZo/PhotoRack/issues); changes come as pull requests against `main`.

- **Every text in every language.** The web interface and the app are translated into several languages.
  A change that adds or rewords a text visible to users updates every language file in the same pull request:
  `web/src/i18n/locales/*.json` and `mobile/lib/l10n/app_*.arb`. Use a machine translation for languages you do
  not speak and say so in the pull request, so that a speaker can check it. The tests fail when a language
  lacks a text. Details: [docs/TRANSLATING.md](docs/TRANSLATING.md).
- **Corrections to translations** are welcome from anyone: edit the language file on GitHub and open a pull
  request, or describe the problem in a [translation issue](https://github.com/FoZo/PhotoRack/issues/new?template=translation.yml).
- **Checks.** CI runs the server, web and app tests (`.github/workflows/ci.yml`); run the part you changed
  before you open the pull request. `CHANGELOG.md` gets a line under `[Unreleased]` for anything users notice.
- **Versions** follow the rule in [docs/UPGRADING.md](docs/UPGRADING.md) (section 8, "For maintainers: cutting a release").
