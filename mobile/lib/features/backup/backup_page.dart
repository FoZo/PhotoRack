import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../backup/backup_controller.dart';
import '../../backup/backup_db.dart';
import '../../backup/backup_engine.dart';
import '../../backup/backup_logic.dart';
import '../../core/power.dart';
import '../../core/gallery_access.dart';
import '../../core/providers.dart';
import '../accounts/accounts.dart';
import '../../core/storage.dart';
import '../../ui/common.dart';
import '../../ui/folder_picker.dart';

class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> with AutomaticKeepAliveClientMixin {
  String _device = '';
  bool _showErrors = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      ref.read(backupControllerProvider.notifier).refreshCounts();
      final acc = await ref.read(secureStoreProvider).backupAccount();
      final d = await backupDeviceName(ref.read(backupConfigProvider), await BackupDb.open(acc?.backupDb ?? 'backup_state.db'));
      if (mounted) setState(() => _device = d);
    });
  }

  Future<void> _pickAlbums() async {
    final perm = ref.read(backupConfigProvider).albumIds.isEmpty ? await requestAllPhotos() : await requestGalleryAccess();
    final found = perm.hasAccess ? await PhotoManager.getAssetPathList(type: RequestType.common, hasAll: true) : const <AssetPathEntity>[];
    if (!perm.hasAccess || (found.isEmpty && perm.isLimited)) {
      // Android does not ask again after a refusal: only its settings are left.
      if (!mounted) return;
      final l = context.l;
      if (await confirm(context, l.galleryLimitedTitle, body: l.galleryLimitedText, action: l.backupBatterySettings)) await Power.openAppSettings();
      return;
    }
    final counts = <String, int>{for (final a in found) a.id: await a.assetCountAsync};
    final albums = orderBackupAlbums(found, name: (a) => a.name, isAll: (a) => a.isAll, count: (a) => counts[a.id] ?? 0);
    if (!mounted) return;
    final cfg = ref.read(backupConfigProvider);
    final selected = cfg.albumIds.toSet();
    // First setup: suggest the camera, not everything on the phone.
    if (selected.isEmpty) selected.addAll(albums.where((a) => !a.isAll && isCameraAlbumName(a.name)).map((a) => a.id));
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(c.l.chooseAlbums, style: c.tt.titleLarge),
                  subtitle: Text(c.l.chooseAlbumsHint),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final a in albums)
                        CheckboxListTile(
                          value: selected.contains(a.id),
                          title: Text(a.isAll ? c.l.allPhotos : a.name),
                          subtitle: Text(
                            [
                              c.l.itemsCount(counts[a.id] ?? 0),
                              if (a.isAll) c.l.backupAllPhotosHint else if (isCameraAlbumName(a.name)) c.l.backupCameraHint,
                            ].join('\n'),
                          ),
                          isThreeLine: a.isAll || isCameraAlbumName(a.name),
                          secondary: Icon(
                            a.isAll ? Icons.warning_amber_outlined : (isCameraAlbumName(a.name) ? Icons.photo_camera_outlined : Icons.photo_album_outlined),
                          ),
                          onChanged: (v) => setState(() => v == true ? selected.add(a.id) : selected.remove(a.id)),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => Navigator.pop(c, selected),
                    child: Text(c.l.ok),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (result == null) return;
    await ref.read(backupConfigProvider.notifier).update(cfg.copyWith(albumIds: result.toList()));
    ref.read(backupControllerProvider.notifier).refreshCounts();
  }

  Future<void> _start() async {
    final cfg = ref.read(backupConfigProvider);
    final c = await checkConstraints(cfg);
    if (!c.ok && mounted) {
      final l = context.l;
      final go = await confirm(
        context,
        l.constraintsNotMet,
        body: '${!c.wifiOk ? '${l.notOnWifi}\n' : ''}${!c.chargingOk ? l.notCharging : ''}',
        action: l.runAnyway,
      );
      if (!go) return;
    }
    await ref.read(backupControllerProvider.notifier).start(confirmUpload: _confirmUpload);
  }

  Future<bool> _confirmUpload(int send, int placed) async {
    if (!mounted) return false;
    final l = context.l;
    return confirm(context, l.backupLargeTitle(send), body: l.backupLargeBody(send, placed), action: l.backupLargeGo);
  }

  Future<void> _pickTarget() async {
    final l = context.l;
    final v = await pickFolder(context, title: l.backupTargetPick, confirmLabel: l.backupTargetHere, start: '/personal');
    if (v == null || !mounted) return;
    if (v != '/personal' && !v.startsWith('/personal/')) {
      showSnack(context, l.backupTargetPersonalOnly, error: true);
      return;
    }
    final folder = v == '/personal' ? '' : v.substring('/personal/'.length);
    final s = ref.read(authProvider).settings;
    if (folder == s.backupFolder) return;
    try {
      await ref.read(authProvider.notifier).updateSettings(s.copyWith(backupFolder: folder));
      ref.read(backupControllerProvider.notifier).refreshCounts();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _pickLayout() async {
    final l = context.l;
    final cfg = ref.read(backupConfigProvider);
    final labels = {BackupLayout.yearMonth: l.backupLayoutYearMonth, BackupLayout.year: l.backupLayoutYear, BackupLayout.none: l.backupLayoutNone};
    final v = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(l.backupLayout),
        children: [
          RadioGroup<String>(
            groupValue: cfg.layout,
            onChanged: (v) => Navigator.pop(c, v),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [for (final e in labels.entries) RadioListTile<String>(value: e.key, title: Text(e.value))],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Text(l.backupLayoutHint, style: c.tt.bodySmall),
          ),
        ],
      ),
    );
    if (v == null || v == cfg.layout) return;
    await ref.read(backupConfigProvider.notifier).update(cfg.copyWith(layout: v));
  }

  String _layoutText(String layout) => switch (layout) {
    BackupLayout.year => context.l.backupLayoutYear,
    BackupLayout.none => context.l.backupLayoutNone,
    _ => context.l.backupLayoutYearMonth,
  };

  Future<void> _toggleEnabled(bool v) async {
    final cfg = ref.read(backupConfigProvider);
    if (v && cfg.albumIds.isEmpty) {
      await _pickAlbums();
      if (ref.read(backupConfigProvider).albumIds.isEmpty) return;
    }
    await ref.read(backupConfigProvider.notifier).update(ref.read(backupConfigProvider).copyWith(enabled: v));
    // Without the battery exemption Android stops the backup in the background: ask right away
    // (the card below keeps asking while it is missing).
    if (v && !await Power.isUnrestricted()) await Power.requestUnrestricted();
    if (v) _start();
  }

  Future<void> _editDevice() async {
    final v = await promptText(context, context.l.deviceName, initial: _device);
    if (v == null || v.isEmpty) return;
    final name = sanitizeFolderName(v);
    await ref.read(backupConfigProvider.notifier).update(ref.read(backupConfigProvider).copyWith(deviceName: name));
    setState(() => _device = name);
  }

  String _phaseText(BackupProgress p) {
    final l = context.l;
    return switch (p.phase) {
      BackupPhase.scanning => l.backupPhaseScanning,
      BackupPhase.hashing => l.backupPhaseHashing(p.step, p.stepTotal),
      BackupPhase.checking => l.backupPhaseChecking,
      BackupPhase.uploading => l.backupPhaseUploading(p.step, p.stepTotal),
      BackupPhase.restoring => l.backupPhasePlaces(p.step, p.stepTotal),
      BackupPhase.finished => p.errors.isEmpty ? l.backupFinished : l.backupFinishedErrors(p.errors.length),
      BackupPhase.failed =>
        p.message == 'permission'
            ? l.errGalleryPermission
            : p.message == 'vault_backup'
            ? l.backupVaultBlocked
            : p.message == 'locked'
            ? l.backupAlreadyRunning
            : l.backupFailed(errorCodeText(l, p.message ?? '')),
      BackupPhase.idle => p.message == 'cancelled' ? l.backupCancelled : l.backupIdle,
    };
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = context.l;
    final cfg = ref.watch(backupConfigProvider);
    final p = ref.watch(backupControllerProvider);
    final ctrl = ref.read(backupControllerProvider.notifier);
    final auth = ref.watch(authProvider);
    final cn = ref.read(backupConfigProvider.notifier);
    final api = ref.watch(apiProvider);
    if (api == null) return const LoadingView();
    // The backup may go to another account of this phone than the one shown.
    final backupAcc = ref.watch(backupAccountProvider).value;
    final elsewhere = backupAcc != null && backupAcc.id != auth.account?.id;
    final signedIn = auth.accounts.where((a) => a.signedIn).length;
    final fraction = p.total == 0 ? 0.0 : p.backedUp / p.total;

    return Scaffold(
      appBar: AppBar(title: Text(l.navBackup)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: SwitchListTile(
              title: Text(l.backupEnable, style: context.tt.titleMedium),
              subtitle: Text(cfg.albumIds.isEmpty ? l.backupNoAlbums : l.backupAlbumsSelected(cfg.albumIds.length)),
              value: cfg.enabled,
              onChanged: p.running ? null : _toggleEnabled,
            ),
          ),
          GalleryAccessCard(wanted: cfg.enabled || cfg.albumIds.isNotEmpty, onAllowed: ctrl.refreshCounts),
          if (cfg.enabled) const _BatteryCard(),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _Stat(label: l.backupTotal, value: '${p.total}'),
                      _Stat(label: l.backupDone, value: '${p.backedUp}'),
                      _Stat(label: l.backupRemaining, value: '${p.remaining}'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: fraction, minHeight: 8),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (p.running)
                        const Padding(
                          padding: EdgeInsets.only(right: 10),
                          child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                      Expanded(
                        child: Text(
                          _phaseText(p),
                          style: context.tt.bodyMedium?.copyWith(color: p.phase == BackupPhase.failed ? context.cs.error : context.cs.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                  if (p.alreadyThisRun > 0 || (p.phase == BackupPhase.finished && p.uploadedThisRun > 0)) ...[
                    const SizedBox(height: 4),
                    Text(l.backupRunSummary(p.uploadedThisRun, p.alreadyThisRun), style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant)),
                  ],
                  if (p.placesThisRun > 0) ...[
                    const SizedBox(height: 4),
                    Text(l.backupPlacesDone(p.placesThisRun), style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant)),
                  ],
                  if (p.phase == BackupPhase.uploading && p.currentName != null) ...[
                    const SizedBox(height: 10),
                    Text(p.currentName!, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.labelLarge),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(value: p.currentFraction),
                    Text('${formatBytes(p.currentSent)} / ${formatBytes(p.currentSize)}', style: context.tt.bodySmall),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: p.running
                            ? OutlinedButton.icon(onPressed: ctrl.cancel, icon: const Icon(Icons.stop), label: Text(l.cancel))
                            : FilledButton.icon(
                                onPressed: cfg.albumIds.isEmpty ? null : _start,
                                icon: const Icon(Icons.cloud_upload_outlined),
                                label: Text(l.backupNow),
                              ),
                      ),
                    ],
                  ),
                  if (p.errors.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.error_outline, color: context.cs.error),
                      title: Text(l.backupErrors(p.errors.length)),
                      trailing: Wrap(
                        children: [
                          if (!p.running) TextButton(onPressed: _start, child: Text(l.retry)),
                          IconButton(
                            icon: Icon(_showErrors ? Icons.expand_less : Icons.expand_more),
                            onPressed: () => setState(() => _showErrors = !_showErrors),
                          ),
                        ],
                      ),
                    ),
                    if (_showErrors)
                      for (final e in p.errors.take(50))
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(errorCodeText(l, e.message), maxLines: 2, overflow: TextOverflow.ellipsis),
                        ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(l.backupSettings, style: context.tt.titleSmall?.copyWith(color: context.cs.primary)),
          if (signedIn > 1 || elsewhere)
            ListTile(
              leading: const Icon(Icons.dns_outlined),
              title: Text(l.backupServer),
              subtitle: Text(backupAcc == null ? '' : '${backupAcc.label}\n${backupAcc.url}'),
              isThreeLine: backupAcc != null,
              trailing: const Icon(Icons.chevron_right),
              onTap: p.running ? null : () => pickBackupAccount(context, ref),
            ),
          ListTile(
            leading: const Icon(Icons.photo_album_outlined),
            title: Text(l.chooseAlbums),
            subtitle: Text(l.backupAlbumsSelected(cfg.albumIds.length)),
            trailing: const Icon(Icons.chevron_right),
            onTap: p.running ? null : _pickAlbums,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.wifi),
            title: Text(l.backupWifiOnly),
            value: cfg.wifiOnly,
            onChanged: (v) => cn.update(cfg.copyWith(wifiOnly: v)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.battery_charging_full),
            title: Text(l.backupChargingOnly),
            value: cfg.chargingOnly,
            onChanged: (v) => cn.update(cfg.copyWith(chargingOnly: v)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.videocam_outlined),
            title: Text(l.backupIncludeVideos),
            value: cfg.includeVideos,
            onChanged: (v) async {
              await cn.update(cfg.copyWith(includeVideos: v));
              ctrl.refreshCounts();
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.schedule),
            title: Text(l.backupBackground),
            subtitle: Text(l.backupBackgroundHint),
            value: cfg.background,
            onChanged: (v) => cn.update(cfg.copyWith(background: v)),
          ),
          ListTile(
            leading: const Icon(Icons.smartphone),
            title: Text(l.deviceName),
            subtitle: Text(_device),
            trailing: const Icon(Icons.edit_outlined),
            onTap: _editDevice,
          ),
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(l.backupTarget),
            // The folder is a setting of the backup account on its server: changed while it is shown.
            subtitle: Text(
              elsewhere
                  ? l.backupTargetOtherAccount(backupAcc.label)
                  : [
                      '${backupDirectory(auth.settings.backupFolder)}/$_device',
                      if (cfg.layout != BackupLayout.none) 'YYYY',
                      if (cfg.layout == BackupLayout.yearMonth) 'MM',
                    ].join('/'),
            ),
            trailing: elsewhere ? null : const Icon(Icons.edit_outlined),
            onTap: p.running || elsewhere ? null : _pickTarget,
          ),
          ListTile(
            leading: const Icon(Icons.account_tree_outlined),
            title: Text(l.backupLayout),
            subtitle: Text(_layoutText(cfg.layout)),
            trailing: const Icon(Icons.chevron_right),
            onTap: p.running ? null : _pickLayout,
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(value, style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        Text(label, style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant)),
      ],
    ),
  );
}

/// Shown while Android gives the app only some photos of the phone, or none although a backup is
/// set up ([wanted]). Checked again whenever the app comes back from a system dialog or the settings.
class GalleryAccessCard extends StatefulWidget {
  const GalleryAccessCard({super.key, required this.wanted, required this.onAllowed});
  final bool wanted;
  final VoidCallback onAllowed;

  @override
  State<GalleryAccessCard> createState() => _GalleryAccessCardState();
}

class _GalleryAccessCardState extends State<GalleryAccessCard> {
  PermissionState? _access;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _check);
    _check();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    try {
      final now = await galleryAccess();
      if (!mounted || now == _access) return;
      final before = _access;
      setState(() => _access = now);
      if (before != null && now.isAuth) widget.onAllowed();
    } catch (_) {}
  }

  Future<void> _allow() async {
    final perm = await requestAllPhotos();
    if (!perm.isAuth) await Power.openAppSettings();
    await _check();
  }

  @override
  Widget build(BuildContext context) {
    final access = _access;
    if (access == null || access.isAuth || !(access.isLimited || widget.wanted)) return const SizedBox.shrink();
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        color: context.cs.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.no_photography_outlined, color: context.cs.onErrorContainer),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(l.galleryLimitedTitle, style: context.tt.titleSmall?.copyWith(color: context.cs.onErrorContainer)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(l.galleryLimitedText, style: context.tt.bodyMedium?.copyWith(color: context.cs.onErrorContainer)),
              const SizedBox(height: 12),
              FilledButton(onPressed: _allow, child: Text(l.backupBatteryAllow)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown while Android may stop the backup: the app is not exempted from battery optimization.
/// Checked again whenever the app comes back (after the system dialog or the settings).
class _BatteryCard extends StatefulWidget {
  const _BatteryCard();

  @override
  State<_BatteryCard> createState() => _BatteryCardState();
}

class _BatteryCardState extends State<_BatteryCard> {
  bool _restricted = false;
  bool _samsung = false;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _check);
    _check();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final ok = await Power.isUnrestricted();
    final samsung = await Power.isSamsung();
    if (!mounted) return;
    setState(() {
      _restricted = !ok;
      _samsung = samsung;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_restricted) return const SizedBox.shrink();
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        color: context.cs.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.battery_alert, color: context.cs.onErrorContainer),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(l.backupBatteryTitle, style: context.tt.titleSmall?.copyWith(color: context.cs.onErrorContainer)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(l.backupBatteryText, style: context.tt.bodyMedium?.copyWith(color: context.cs.onErrorContainer)),
              if (_samsung) ...[
                const SizedBox(height: 8),
                Text(l.backupBatterySamsung, style: context.tt.bodySmall?.copyWith(color: context.cs.onErrorContainer)),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: () async {
                      if (!await Power.requestUnrestricted()) await Power.openAppSettings();
                    },
                    child: Text(l.backupBatteryAllow),
                  ),
                  OutlinedButton(onPressed: Power.openAppSettings, child: Text(l.backupBatterySettings)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
