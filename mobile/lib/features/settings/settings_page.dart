import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../api/models.dart';
import '../../backup/backup_controller.dart';
import '../accounts/accounts.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/languages.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';
import '../auth/totp_flow.dart';
import '../update/update_logic.dart';
import '../update/update_service.dart';
import 'session_names.dart';
import 'theme_page.dart';
import 'visibility_page.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  ServerInfo? _info;
  int? _cacheBytes;
  String? _appVersion;
  List<FullAccessUser>? _privacy;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await ref.read(apiProvider)!.info();
      if (mounted) setState(() => _info = info);
    } catch (_) {}
    try {
      final pkg = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _appVersion = '${pkg.version} (${pkg.buildNumber})');
    } catch (_) {}
    try {
      final pr = await ref.read(apiProvider)!.privacy();
      if (mounted) setState(() => _privacy = pr);
    } catch (_) {}
    final size = await _cacheSize();
    if (mounted) setState(() => _cacheBytes = size);
    ref.read(authProvider.notifier).refreshMe();
  }

  Future<int> _cacheSize() async {
    try {
      final dir = Directory(p.join((await getTemporaryDirectory()).path, 'libCachedImageData'));
      if (!await dir.exists()) return 0;
      var total = 0;
      await for (final f in dir.list(recursive: true)) {
        if (f is File) total += await f.length();
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _clearCache() async {
    await DefaultCacheManager().emptyCache();
    PaintingBinding.instance.imageCache.clear();
    try {
      final tmp = Directory(p.join((await getTemporaryDirectory()).path));
      for (final sub in ['dl', 'zip', 'share']) {
        final d = Directory(p.join(tmp.path, sub));
        if (await d.exists()) await d.delete(recursive: true);
      }
    } catch (_) {}
    final s = await _cacheSize();
    if (mounted) {
      setState(() => _cacheBytes = s);
      showSnack(context, context.l.cacheCleared);
    }
  }

  Future<void> _changePassword() async {
    final l = context.l;
    final cur = TextEditingController();
    final nw = TextEditingController();
    final nw2 = TextEditingController();
    String? err;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) => AlertDialog(
          title: Text(l.changePassword),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: cur, obscureText: true, decoration: InputDecoration(labelText: l.currentPassword)),
            TextField(controller: nw, obscureText: true, decoration: InputDecoration(labelText: l.newPassword, helperText: l.passwordMin)),
            TextField(controller: nw2, obscureText: true, decoration: InputDecoration(labelText: l.repeatPassword, errorText: err)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
            FilledButton(
              onPressed: () {
                if (nw.text.length < 10) {
                  setState(() => err = l.passwordMin);
                } else if (nw.text != nw2.text) {
                  setState(() => err = l.passwordsDiffer);
                } else {
                  Navigator.pop(c, true);
                }
              },
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(apiProvider)!.changePassword(cur.text, nw.text);
      if (mounted) showSnack(context, l.passwordChanged);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<List<String>?> _askPasswordAndCode(String title) async {
    final l = context.l;
    final pw = TextEditingController();
    final code = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: pw, obscureText: true, decoration: InputDecoration(labelText: l.currentPassword)),
          TextField(controller: code, decoration: InputDecoration(labelText: l.twoFaCode)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.ok)),
        ],
      ),
    );
    return ok == true ? [pw.text, code.text.trim()] : null;
  }

  Future<void> _twoFa() async {
    final l = context.l;
    final user = ref.read(authProvider).user;
    final api = ref.read(apiProvider)!;
    if (user?.hasTwoStep != true) {
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (c) => Scaffold(
          appBar: AppBar(title: Text(l.twoFaEnable)),
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(20), children: [
              TwoStepEnrollmentFlow(onFinished: () {
                Navigator.pop(c);
                ref.read(authProvider.notifier).refreshMe();
              }),
            ]),
          ),
        ),
      ));
      return;
    }
    final v = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.refresh), title: Text(l.regenerateRecovery), onTap: () => Navigator.pop(c, 'regen')),
          ListTile(leading: Icon(Icons.shield_outlined, color: c.cs.error), title: Text(l.twoFaDisable), onTap: () => Navigator.pop(c, 'disable')),
        ]),
      ),
    );
    if (v == null || !mounted) return;
    // With e-mail verification the code to confirm with is mailed first.
    if (user!.mfaEmail.isNotEmpty) {
      try {
        final to = await api.emailTwoStepSend();
        if (mounted) showSnack(context, l.twoStepSent(to));
      } catch (e) {
        if (mounted) showError(context, e);
        return;
      }
      if (!mounted) return;
    }
    final creds = await _askPasswordAndCode(v == 'regen' ? l.regenerateRecovery : l.twoFaDisable);
    if (creds == null || !mounted) return;
    try {
      if (v == 'disable') {
        await api.totpDisable(creds[0], creds[1]);
        await ref.read(authProvider.notifier).refreshMe();
        if (mounted) showSnack(context, l.twoFaDisabled);
      } else {
        final codes = await api.regenerateRecoveryCodes(creds[0], creds[1]);
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(l.recoveryCodesTitle),
            content: SelectableText(codes.join('\n'), style: const TextStyle(fontFamily: 'monospace', height: 1.6)),
            actions: [
              TextButton(onPressed: () => shareText(c, codes.join('\n')), child: Text(l.share)),
              FilledButton(onPressed: () => Navigator.pop(c), child: Text(l.ok)),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _backupFolder() async {
    final s = ref.read(authProvider).settings;
    final v = await promptText(context, context.l.backupFolderName, initial: s.backupFolder, validator: (v) => v.isEmpty || v.startsWith('/') || v.contains('..') ? context.l.errInvalidName : null);
    if (v == null || v == s.backupFolder || !mounted) return;
    try {
      await ref.read(authProvider.notifier).updateSettings(s.copyWith(backupFolder: v));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final auth = ref.watch(authProvider);
    final user = auth.user;
    final theme = ref.watch(themeProvider);
    final lang = ref.watch(languageProvider);
    Widget header(String t) => Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 4), child: Text(t, style: context.tt.titleSmall?.copyWith(color: context.cs.primary)));
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(children: [
        header(l.settingsServer),
        ListTile(leading: const Icon(Icons.dns_outlined), title: Text(_info?.name ?? 'PhotoRack'), subtitle: Text('${auth.serverUrl ?? ''}\n${l.version}: ${_info?.version ?? '-'}${(_info?.commit ?? '').isEmpty ? '' : ' (${_info!.commit})'}'), isThreeLine: true),
        if (_info != null && checkServerCompat(_info!.version, _info!.apiMajor) != ServerCompat.ok)
          ListTile(
            leading: Icon(Icons.warning_amber_rounded, color: context.cs.error),
            title: Text(checkServerCompat(_info!.version, _info!.apiMajor) == ServerCompat.apiNewer
                ? l.serverApiNewerWarning
                : l.serverTooOldWarning(_info!.version, kMinServerVersion)),
          ),
        if (_info != null && !_info!.storageOk)
          ListTile(leading: Icon(Icons.warning_amber_rounded, color: context.cs.error), title: Text(l.storageUnavailableWarning)),
        ListTile(
          leading: const Icon(Icons.edit_location_alt_outlined),
          title: Text(l.changeAddress),
          subtitle: Text(l.changeAddressHint),
          onTap: () => showChangeAddressDialog(context, ref),
        ),
        ListTile(
          leading: const Icon(Icons.system_update_outlined),
          title: Text(l.checkUpdates),
          subtitle: Text('${l.appVersionLabel}: ${_appVersion ?? '-'}'),
          onTap: () => manualUpdateCheck(context, ref),
        ),
        header(l.settingsAccount),
        ListTile(
          leading: const Icon(Icons.person_outline),
          title: Text(user?.shownName ?? ''),
          subtitle: Text('${user?.username ?? ''}${user?.isAdmin == true ? '  -  ${l.admin}' : ''}\n${user?.quotaBytes != null ? '${formatBytes(user!.usedBytes)} / ${formatBytes(user.quotaBytes!)}' : formatBytes(user?.usedBytes ?? 0)}'),
          isThreeLine: true,
        ),
        ListTile(leading: const Icon(Icons.password), title: Text(l.changePassword), onTap: _changePassword),
        ListTile(
          leading: const Icon(Icons.shield_outlined),
          title: Text(l.twoFaTitle),
          subtitle: Text(user?.mfaEmail.isNotEmpty == true ? l.twoStepOnEmail(user!.mfaEmail) : user?.totpEnabled == true ? l.twoFaOn : l.twoFaOff),
          trailing: const Icon(Icons.chevron_right),
          onTap: _twoFa,
        ),
        ListTile(leading: const Icon(Icons.devices), title: Text(l.sessions), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SessionsPage()))),
        header(l.settingsPrivacy),
        if (user?.fullAccessDormant == true)
          ListTile(
            leading: Icon(Icons.warning_amber_rounded, color: context.cs.error),
            title: Text(l.fullAccessInactiveTitle),
            subtitle: Text(user?.mfaEmail.isNotEmpty == true ? l.twoStepFullNeedsApp : l.fullAccessInactiveHint),
            isThreeLine: true,
            onTap: _twoFa,
          ),
        if (user?.fullAccessActive == true)
          ListTile(leading: const Icon(Icons.admin_panel_settings_outlined), title: Text(l.fullAccessYouHave), subtitle: Text(l.fullAccessYouHaveHint), isThreeLine: true),
        ListTile(
          leading: const Icon(Icons.visibility_outlined),
          title: Text(l.privacyWhoCanSee),
          subtitle: Text(l.privacyWhoCanSeeHint),
          isThreeLine: true,
        ),
        if (_privacy == null)
          const ListTile(leading: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)), title: Text('...'))
        else if (_privacy!.isEmpty)
          ListTile(leading: const Icon(Icons.person_off_outlined), title: Text(l.privacyNobody))
        else
          for (final u in _privacy!)
            ListTile(
              leading: Icon(u.active ? Icons.verified_user_outlined : Icons.gpp_maybe_outlined),
              title: Text(u.shownName),
              subtitle: Text('${u.username}  -  ${u.active ? l.privacyActive : l.privacyDormant}'),
            ),
        header(l.settingsLibrary),
        ListTile(leading: const Icon(Icons.visibility_outlined), title: Text(l.visibilityFilter), subtitle: Text(auth.settings.visibleExtensions == null ? l.presetAll : l.visibilityCustom(auth.settings.visibleExtensions!.length)), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const VisibilityPage()))),
        ListTile(
          leading: const Icon(Icons.filter_none),
          title: Text(l.rawPairs),
          subtitle: Text(_rawPairsLabel(l, auth.settings.rawPairs)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final v = await showDialog<String>(
              context: context,
              builder: (ctx) => SimpleDialog(
                title: Text(l.rawPairs),
                children: [
                  Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 8), child: Text(l.rawPairsHint)),
                  for (final o in const ['jpeg', 'raw', 'both'])
                    SimpleDialogOption(
                      onPressed: () => Navigator.of(ctx).pop(o),
                      child: Row(children: [
                        Icon(o == auth.settings.rawPairs ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                        const SizedBox(width: 12),
                        Expanded(child: Text(_rawPairsLabel(l, o))),
                      ]),
                    ),
                ],
              ),
            );
            if (v == null || v == auth.settings.rawPairs) return;
            try {
              await ref.read(authProvider.notifier).updateSettings(auth.settings.copyWith(rawPairs: v));
              ref.read(libraryRevisionProvider.notifier).bump();
            } catch (e) {
              if (context.mounted) showError(context, e);
            }
          },
        ),
        ListTile(leading: const Icon(Icons.cloud_upload_outlined), title: Text(l.backupFolderName), subtitle: Text(auth.settings.backupFolder), onTap: _backupFolder),
        ListTile(
          leading: const Icon(Icons.home_outlined),
          title: Text(l.defaultView),
          trailing: DropdownButton<String>(
            value: auth.settings.defaultView == 'folders' ? 'folders' : 'timeline',
            underline: const SizedBox.shrink(),
            items: [DropdownMenuItem(value: 'timeline', child: Text(l.navTimeline)), DropdownMenuItem(value: 'folders', child: Text(l.navFolders))],
            onChanged: (v) async {
              if (v != null) await ref.read(authProvider.notifier).updateSettings(auth.settings.copyWith(defaultView: v));
            },
          ),
        ),
        header(l.settingsAppearance),
        ListTile(
          leading: const Icon(Icons.language),
          title: Text(l.language),
          trailing: DropdownButton<String>(
            value: lang,
            underline: const SizedBox.shrink(),
            items: [for (final code in appLanguages) DropdownMenuItem(value: code, child: Text(stringsFor(code).languageName))],
            onChanged: (v) {
              if (v != null) ref.read(languageProvider.notifier).set(v);
            },
          ),
        ),
        ListTile(
          leading: const Icon(Icons.brightness_6_outlined),
          title: Text(l.theme),
          trailing: DropdownButton<ThemeMode>(
            value: theme,
            underline: const SizedBox.shrink(),
            items: [
              DropdownMenuItem(value: ThemeMode.system, child: Text(l.themeSystem)),
              DropdownMenuItem(value: ThemeMode.light, child: Text(l.themeLight)),
              DropdownMenuItem(value: ThemeMode.dark, child: Text(l.themeDark)),
            ],
            onChanged: (v) {
              if (v != null) ref.read(themeProvider.notifier).set(v);
            },
          ),
        ),
        ListTile(
          leading: const Icon(Icons.palette_outlined),
          title: Text(l.themeColors),
          subtitle: Text(themeName(l, ref.watch(colorsProvider).name)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ThemePage())),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.density_small),
          title: Text(l.compactLayout),
          subtitle: Text(l.compactLayoutHint),
          value: ref.watch(compactProvider),
          onChanged: (v) => ref.read(compactProvider.notifier).set(v),
        ),
        header(l.settingsStorage),
        ListTile(
          leading: const Icon(Icons.cleaning_services_outlined),
          title: Text(l.clearCache),
          subtitle: Text(_cacheBytes == null ? '...' : formatBytes(_cacheBytes!)),
          onTap: _clearCache,
        ),
        ListTile(
          leading: const Icon(Icons.restart_alt),
          title: Text(l.resetBackupState),
          subtitle: Text(l.resetBackupStateHint),
          onTap: () async {
            if (await confirm(context, l.resetBackupState, body: l.resetBackupStateHint)) {
              await ref.read(backupControllerProvider.notifier).resetState();
              if (context.mounted) showSnack(context, l.done);
            }
          },
        ),
        const Divider(),
        ListTile(
          leading: Icon(Icons.logout, color: context.cs.error),
          title: Text(l.logout, style: TextStyle(color: context.cs.error)),
          onTap: () async {
            if (await confirm(context, l.logoutConfirm, action: l.logout, danger: true)) {
              await ref.read(authProvider.notifier).logout();
            }
          },
        ),
        const SizedBox(height: 24),
      ]),
    );
  }
}

class SessionsPage extends ConsumerStatefulWidget {
  const SessionsPage({super.key});
  @override
  ConsumerState<SessionsPage> createState() => _SessionsPageState();
}

class _SessionsPageState extends ConsumerState<SessionsPage> {
  late Future<List<SessionInfo>> _f = _fetch();

  Future<List<SessionInfo>> _fetch() async {
    final list = await ref.read(apiProvider)!.sessions();
    // Current session first, then most recently seen.
    final sorted = [...list]..sort((a, b) {
        if (a.current != b.current) return a.current ? -1 : 1;
        return (b.lastSeenAt ?? DateTime(0)).compareTo(a.lastSeenAt ?? DateTime(0));
      });
    return sorted;
  }

  void _reload() => setState(() => _f = _fetch());

  Future<void> _revokeOthers() async {
    final l = context.l;
    if (!await confirm(context, l.revokeOthersTitle, body: l.revokeOthersBody, action: l.revokeOthersAction, danger: true) || !mounted) return;
    try {
      final n = await ref.read(apiProvider)!.revokeOtherSessions();
      if (mounted) showSnack(context, l.revokedOthers(n));
      _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Scaffold(
      appBar: AppBar(title: Text(l.sessions)),
      body: FutureBuilder<List<SessionInfo>>(
        future: _f,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const LoadingView();
          if (snap.hasError) return ErrorView(error: snap.error!, onRetry: _reload);
          final list = snap.data!;
          final now = DateTime.now();
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _f;
            },
            child: ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
              for (final s in list)
                ListTile(
                  leading: Icon(s.client == 'web' || (s.client != 'mobile' && parseUserAgent(s.userAgent).browser.isNotEmpty) ? Icons.language : (s.client == 'mobile' ? Icons.smartphone : Icons.terminal)),
                  title: Text(sessionTitle(l, s)),
                  subtitle: Text('${s.ip.isEmpty ? '-' : s.ip}\n${l.lastSeen}: ${relativeTime(l, s.lastSeenAt, now, (d) => formatDateTime(context, d))}'),
                  isThreeLine: true,
                  trailing: s.current
                      ? Chip(label: Text(l.thisDevice))
                      : IconButton(
                          icon: const Icon(Icons.logout),
                          tooltip: l.revoke,
                          onPressed: () async {
                            try {
                              await ref.read(apiProvider)!.revokeSession(s.id);
                              _reload();
                            } catch (e) {
                              if (context.mounted) showError(context, e);
                            }
                          },
                        ),
                ),
              if (list.any((s) => !s.current))
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: OutlinedButton.icon(onPressed: _revokeOthers, icon: const Icon(Icons.logout), label: Text(l.revokeOthersAction)),
                ),
            ]),
          );
        },
      ),
    );
  }
}

String _rawPairsLabel(AppLocalizations l, String v) => switch (v) {
      'raw' => l.rawPairsRaw,
      'both' => l.rawPairsBoth,
      _ => l.rawPairsJpeg,
    };
