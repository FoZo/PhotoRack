import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../core/providers.dart';
import '../ui/common.dart';
import '../core/storage.dart';
import 'pin_input.dart';
import 'secure_scope.dart';
import 'vault_actions.dart';
import 'vault_logic.dart';
import 'vault_pin.dart';
import 'vault_session.dart';

/// Settings of one (unlocked) vault: auto-lock, biometrics, password, recovery key, devices, decrypt, delete.
class VaultSettingsPage extends ConsumerStatefulWidget {
  const VaultSettingsPage({super.key, required this.vaultId});
  final int vaultId;
  @override
  ConsumerState<VaultSettingsPage> createState() => _VaultSettingsPageState();
}

class _VaultSettingsPageState extends ConsumerState<VaultSettingsPage> {
  Vault? _vault;
  Object? _error;
  bool _bioAvailable = false;

  VaultBiometrics get _bio => ref.read(vaultBiometricsProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await ref.read(apiProvider)!.vaults();
      final v = list.where((x) => x.id == widget.vaultId).firstOrNull;
      if (v == null) {
        if (mounted) Navigator.pop(context);
        return;
      }
      await _bio.reconcile(v.id, v.devices); // a device revoked elsewhere loses its local key
      final avail = await _bio.canEnroll();
      if (mounted) {
        setState(() {
          _vault = v;
          _bioAvailable = avail;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _run(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<String?> _askPassword(String title, {String? action}) =>
      promptText(context, title, obscure: true, hint: context.l.vaultPassword, action: action, validator: (v) => v.isEmpty ? context.l.required : null);

  Future<void> _autoLock() async {
    final v = _vault!;
    final l = context.l;
    final m = await showDialog<int>(
      context: context,
      builder: (c) => SimpleDialog(title: Text(l.vaultAutoLock), children: [
        for (final x in vaultAutoLockChoices)
          ListTile(title: Text(autoLockLabel(context, x)), trailing: x == v.autoLockMinutes ? const Icon(Icons.check) : null, onTap: () => Navigator.pop(c, x)),
      ]),
    );
    if (m == null || m == v.autoLockMinutes) return;
    await _run(() async {
      final nv = await ref.read(apiProvider)!.updateVault(v.id, autoLockMinutes: m);
      ref.read(vaultSessionsProvider.notifier).markUnlocked(nv);
      await _load();
    });
  }

  Future<void> _changePassword() async {
    final l = context.l;
    final res = await Navigator.of(context).push<_PwChange>(MaterialPageRoute(builder: (_) => const SecureScope(child: _ChangePasswordPage())));
    if (res == null || !mounted) return;
    await _run(() async {
      await ref.read(apiProvider)!.changeVaultPassword(widget.vaultId, res.newPassword, currentPassword: res.recovery ? null : res.current, recoveryKey: res.recovery ? res.current : null);
      if (mounted) showSnack(context, l.vaultPasswordChanged);
    });
  }

  Future<void> _rotateKey() async {
    final l = context.l;
    final pw = await _askPassword(l.vaultRotateKey, action: l.vaultRotateKeyAction);
    if (pw == null || !mounted) return;
    String key;
    try {
      key = await ref.read(apiProvider)!.rotateVaultRecoveryKey(widget.vaultId, pw);
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    if (!mounted) return;
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => SecureScope(child: RecoveryKeyPage(recoveryKey: key, vaultName: _vault?.name ?? ''))),
    );
  }

  /// Runs a device revoke; when the vault is locked (423) asks for the vault password and retries once.
  Future<bool> _withPassword(Future<void> Function(String? password) f) async {
    try {
      await f(null);
      return true;
    } on ApiException catch (e) {
      if (!e.isVaultLocked || !mounted) rethrow;
      final pw = await _askPassword(context.l.vaultPasswordNeededTitle);
      if (pw == null) return false;
      await f(pw);
      return true;
    }
  }

  Future<void> _toggleBiometrics(bool on) async {
    final v = _vault!;
    if (on) {
      if (await enrollBiometrics(context, ref, v.id, v.name)) await _load();
    } else {
      await _run(() async {
        if (!await _withPassword((pw) => _bio.disable(ref.read(apiProvider)!, v.id, password: pw))) return;
        await ref.read(localPrefsProvider).p.setBool('vbio_no_${_bio.slot(v.id)}', true);
        await _load();
        if (mounted) showSnack(context, context.l.biometricDisabled);
      });
    }
  }

  VaultPins get _pins => ref.read(vaultPinsProvider);

  Future<void> _togglePin(bool on) async {
    final v = _vault!;
    final l = context.l;
    if (on) {
      final choice = await Navigator.of(context).push<PinChoice>(MaterialPageRoute(builder: (_) => const SecureScope(child: PinSetupPage())));
      if (choice == null || !mounted) return;
      // The server re-verifies the vault password before it adds an unlock.
      final pw = await _askPassword(l.vaultPinTitle);
      if (pw == null || !mounted) return;
      await _run(() async {
        await _pins.enroll(ref.read(apiProvider)!, v.id, await deviceDisplayName(), pw, choice.secret, choice.kind);
        await _load();
        if (mounted) showSnack(context, l.vaultPinEnabled);
      });
    } else {
      await _run(() async {
        if (!await _withPassword((pw) => _pins.disable(ref.read(apiProvider)!, v.id, password: pw))) return;
        await _load();
        if (mounted) showSnack(context, l.vaultPinDisabled);
      });
    }
  }

  bool _mine(VaultDevice d) => d.id == _bio.deviceId(widget.vaultId) || d.id == _pins.deviceId(widget.vaultId);

  Future<void> _revokeDevice(VaultDevice d) async {
    final l = context.l;
    if (!await confirm(context, l.vaultRevokeDeviceTitle(d.name), body: l.vaultRevokeDeviceBody, action: l.revokeAccess, danger: true) || !mounted) return;
    await _run(() async {
      if (d.id == _pins.deviceId(widget.vaultId)) {
        if (!await _withPassword((pw) => _pins.disable(ref.read(apiProvider)!, widget.vaultId, password: pw))) return;
      } else if (d.id == _bio.deviceId(widget.vaultId)) {
        if (!await _withPassword((pw) => _bio.disable(ref.read(apiProvider)!, widget.vaultId, password: pw))) return;
      } else {
        if (!await _withPassword((pw) => ref.read(apiProvider)!.revokeVaultDevice(widget.vaultId, d.id, password: pw))) return;
      }
      await _load();
    });
  }

  Future<void> _decrypt() async {
    final l = context.l;
    final v = _vault!;
    if (!await confirm(context, l.vaultDecryptTitle, body: l.vaultDecryptBody, action: l.vaultDecryptAction) || !mounted) return;
    final pw = await _askPassword(l.vaultDecryptTitle, action: l.vaultDecryptAction);
    if (pw == null || !mounted) return;
    try {
      await ref.read(apiProvider)!.decryptVault(v.id, pw);
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    if (!mounted) return;
    final ok = await showVaultJobDialog(context, ref, v.id, title: l.vaultDecrypting);
    if (!mounted) return;
    if (ok) {
      await _bio.forget(v.id);
      ref.read(vaultSessionsProvider.notifier).markLocked(v.id);
      ref.read(libraryRevisionProvider.notifier).bump();
      if (!mounted) return;
      showSnack(context, l.vaultDecrypted);
      Navigator.of(context).pop();
    }
  }

  Future<void> _deleteVault() async {
    final l = context.l;
    final v = _vault!;
    final typed = await promptText(context, l.vaultDeleteTitle, hint: l.vaultDeleteTypeName(v.name), action: l.next);
    if (typed == null || !mounted) return;
    if (typed != v.name) {
      showSnack(context, l.vaultDeleteNameMismatch, error: true);
      return;
    }
    final pw = await _askPassword(l.vaultDeleteTitle, action: l.deletePermanently);
    if (pw == null || !mounted) return;
    if (!await confirm(context, l.vaultDeleteFinalTitle, body: l.vaultDeleteFinalBody(v.name), action: l.deletePermanently, danger: true) || !mounted) return;
    try {
      await ref.read(apiProvider)!.deleteVault(v.id, pw);
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    await _bio.forget(v.id);
    ref.read(vaultSessionsProvider.notifier).markLocked(v.id);
    ref.read(libraryRevisionProvider.notifier).bump();
    if (mounted) {
      showSnack(context, l.vaultDeletedForever);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final v = _vault;
    return SecureScope(
      child: Scaffold(
        appBar: AppBar(title: Text(l.vaultSettings)),
        body: v == null
            ? (_error != null ? ErrorView(error: _error!, onRetry: _load) : const LoadingView())
            : ListView(children: [
                ListTile(leading: const Icon(Icons.lock_outline), title: Text(v.name), subtitle: Text(v.path)),
                const Divider(),
                ListTile(leading: const Icon(Icons.timer_outlined), title: Text(l.vaultAutoLock), subtitle: Text(autoLockLabel(context, v.autoLockMinutes)), onTap: _autoLock),
                _backgroundPolicyTile(l),
                const Divider(),
                if (_bioAvailable || _bio.isEnrolled(v.id))
                  SwitchListTile(
                    secondary: const Icon(Icons.fingerprint),
                    title: Text(l.biometricUnlock),
                    subtitle: Text(_bio.isEnrolled(v.id) ? l.biometricEnabledOnDevice : l.biometricOffHint),
                    value: _bio.isEnrolled(v.id),
                    onChanged: _toggleBiometrics,
                  ),
                SwitchListTile(
                  secondary: const Icon(Icons.pin_outlined),
                  title: Text(l.vaultPinTitle),
                  subtitle: Text(switch (_pins.kind(v.id)) {
                    PinKind.pin => l.vaultPinOnPin,
                    PinKind.pattern => l.vaultPinOnPattern,
                    null => l.vaultPinOffHint,
                  }),
                  value: _pins.isEnrolled(v.id),
                  onChanged: _togglePin,
                ),
                ListTile(leading: const Icon(Icons.password), title: Text(l.vaultChangePassword), onTap: _changePassword),
                ListTile(leading: const Icon(Icons.key_outlined), title: Text(l.vaultRotateKey), subtitle: Text(l.vaultRotateKeyHint), onTap: _rotateKey),
                const Divider(),
                Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: Text(l.vaultDevices, style: context.tt.titleSmall)),
                if (v.devices.isEmpty) ListTile(title: Text(l.vaultNoDevices, style: TextStyle(color: context.cs.onSurfaceVariant))),
                for (final d in v.devices)
                  ListTile(
                    leading: Icon(d.pin ? Icons.pin_outlined : Icons.smartphone),
                    title: Text(d.name),
                    subtitle: Text('${l.lastUsed}: ${d.lastUsedAt == null ? l.never : formatDateTime(context, d.lastUsedAt)}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (_mine(d)) Chip(label: Text(l.thisDevice)),
                      IconButton(icon: const Icon(Icons.link_off), tooltip: l.revokeAccess, onPressed: () => _revokeDevice(d)),
                    ]),
                  ),
                const Divider(),
                ListTile(leading: const Icon(Icons.lock_open_outlined), title: Text(l.vaultDecryptTitle), subtitle: Text(l.vaultDecryptHint), onTap: v.busy ? null : _decrypt),
                ListTile(
                  leading: Icon(Icons.delete_forever_outlined, color: context.cs.error),
                  title: Text(l.vaultDeleteTitle, style: TextStyle(color: context.cs.error)),
                  subtitle: Text(l.vaultDeleteHint),
                  onTap: v.busy ? null : _deleteVault,
                ),
              ]),
      ),
    );
  }

  Widget _backgroundPolicyTile(dynamic l) {
    final cur = BackgroundLockPolicy.parse(ref.watch(vaultPolicyProvider));
    String label(BackgroundLockPolicy p) => switch (p) {
          BackgroundLockPolicy.immediately => l.lockBgImmediately,
          BackgroundLockPolicy.afterOneMinute => l.lockBgOneMinute,
          BackgroundLockPolicy.followServer => l.lockBgServer,
        };
    return ListTile(
      leading: const Icon(Icons.phonelink_lock_outlined),
      title: Text(l.lockOnBackground),
      subtitle: Text(label(cur)),
      onTap: () async {
        final r = await showDialog<BackgroundLockPolicy>(
          context: context,
          builder: (c) => SimpleDialog(title: Text(l.lockOnBackground), children: [
            for (final p in BackgroundLockPolicy.values) ListTile(title: Text(label(p)), trailing: p == cur ? const Icon(Icons.check) : null, onTap: () => Navigator.pop(c, p)),
          ]),
        );
        if (r != null) ref.read(vaultPolicyProvider.notifier).set(r.name);
      },
    );
  }
}

class _PwChange {
  const _PwChange(this.current, this.newPassword, this.recovery);
  final String current;
  final String newPassword;
  final bool recovery;
}

class _ChangePasswordPage extends StatefulWidget {
  const _ChangePasswordPage();
  @override
  State<_ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<_ChangePasswordPage> {
  final _cur = TextEditingController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  bool _recovery = false;

  @override
  void dispose() {
    _cur.dispose();
    _pw.dispose();
    _pw2.dispose();
    super.dispose();
  }

  bool get _valid => _cur.text.isNotEmpty && _pw.text.length >= vaultMinPasswordLength && _pw.text == _pw2.text;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    InputDecoration dec(String label, {String? err}) => InputDecoration(labelText: label, border: const OutlineInputBorder(), errorText: err);
    return Scaffold(
      appBar: AppBar(title: Text(l.vaultChangePassword)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _cur,
          obscureText: !_recovery,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
          decoration: dec(_recovery ? l.recoveryKey : l.vaultCurrentPassword),
        ),
        TextButton(onPressed: () => setState(() {
              _recovery = !_recovery;
              _cur.clear();
            }), child: Text(_recovery ? l.usePassword : l.useRecoveryKey)),
        const SizedBox(height: 8),
        TextField(controller: _pw, obscureText: true, autocorrect: false, enableSuggestions: false, onChanged: (_) => setState(() {}), decoration: dec(l.vaultNewPassword)),
        const SizedBox(height: 8),
        StrengthMeter(password: _pw.text),
        const SizedBox(height: 12),
        TextField(
          controller: _pw2,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
          decoration: dec(l.vaultPasswordConfirm, err: _pw2.text.isNotEmpty && _pw2.text != _pw.text ? l.passwordsDontMatch : null),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _valid ? () => Navigator.pop(context, _PwChange(_cur.text.trim(), _pw.text, _recovery)) : null, child: Text(l.save)),
      ]),
    );
  }
}
