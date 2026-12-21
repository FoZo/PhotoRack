import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:share_plus/share_plus.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../core/providers.dart';
import '../core/storage.dart';
import '../ui/actions.dart';
import '../ui/common.dart';
import 'secure_scope.dart';
import 'pin_input.dart';
import 'vault_logic.dart';
import 'vault_pin.dart';
import 'vault_session.dart';

/// True for a path in the signed-in user's own personal space (the only place vaults can be opened).
bool isOwnPersonalPath(String path) => path.startsWith('/personal/');

const List<int> vaultAutoLockChoices = [0, 1, 2, 5, 10, 15, 30, 60];

/// The label of an auto-lock choice: 0 locks whenever the vault is left.
String autoLockLabel(BuildContext context, int minutes) => minutes <= 0 ? context.l.vaultLockOnLeave : context.l.minutesN(minutes);

// ---- entering a vault -------------------------------------------------------------

/// Tap on a vault root tile: owners open it, everyone else gets a hint.
Future<void> openVaultFromTile(BuildContext context, WidgetRef ref, Folder f) async {
  if (!isOwnPersonalPath(f.path)) {
    showSnack(context, context.l.vaultOwnerOnly);
    return;
  }
  context.push(Uri(path: '/folders/vault/${f.vault!.id}', queryParameters: {'name': f.name, 'path': '/'}).toString());
}

/// A normal browse of a path inside a vault answered 423 or 409 use_vault_api: jump into the vault view.
Future<bool> redirectIntoVault(BuildContext context, WidgetRef ref, String path, ApiException e) async {
  try {
    final list = await ref.read(apiProvider)!.vaults();
    Vault? v;
    if (e.vaultId != null) v = list.where((x) => x.id == e.vaultId).firstOrNull;
    v ??= list.where((x) => path == x.path || path.startsWith('${x.path}/')).firstOrNull;
    if (v == null || !context.mounted) return false;
    final rel = path == v.path ? '/' : path.substring(v.path.length);
    context.pushReplacement(Uri(path: '/folders/vault/${v.id}', queryParameters: {'name': v.name, 'path': rel}).toString());
    return true;
  } catch (_) {
    return false;
  }
}

// ---- lock a folder (create vault) -------------------------------------------------

/// "Lock this folder": explanation, password, recovery key, encrypt job.
Future<void> startLockFolder(BuildContext context, WidgetRef ref, String path, String name) async {
  final l = context.l;
  final go = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(l.lockFolderTitle(name)),
      content: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(l.lockFolderIntro),
          const SizedBox(height: 12),
          for (final t in [l.lockConseq1, l.lockConseq2, l.lockConseq3, l.lockConseq4, l.lockConseq5])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(padding: EdgeInsets.only(top: 3, right: 8), child: Icon(Icons.circle, size: 6)),
                Expanded(child: Text(t)),
              ]),
            ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.continueLabel)),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  final res = await Navigator.of(context, rootNavigator: true).push<_NewVaultInput>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => SecureScope(child: _NewVaultPage(name: name))),
  );
  if (res == null || !context.mounted) return;
  final api = ref.read(apiProvider)!;
  final created = await runWithProgress<VaultCreated>(
    context,
    l.vaultCreating,
    (_, _) => api.createVault(path, res.password, autoLockMinutes: res.autoLockMinutes),
  );
  if (created == null || !context.mounted) return;
  ref.read(libraryRevisionProvider.notifier).bump();
  if (!created.vault.locked) ref.read(vaultSessionsProvider.notifier).markUnlocked(created.vault);
  await Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => SecureScope(child: RecoveryKeyPage(recoveryKey: created.recoveryKey, vaultName: name))),
  );
  if (!context.mounted) return;
  if (created.vault.job != null) {
    await showVaultJobDialog(context, ref, created.vault.id, title: l.vaultEncrypting);
    ref.read(libraryRevisionProvider.notifier).bump();
  }
  if (context.mounted && !created.vault.locked) await offerBiometricEnrollment(context, ref, created.vault.id, name, password: res.password);
  ref.read(libraryRevisionProvider.notifier).bump();
}

class _NewVaultInput {
  const _NewVaultInput(this.password, this.autoLockMinutes);
  final String password;
  final int autoLockMinutes;
}

class _NewVaultPage extends StatefulWidget {
  const _NewVaultPage({required this.name});
  final String name;
  @override
  State<_NewVaultPage> createState() => _NewVaultPageState();
}

class _NewVaultPageState extends State<_NewVaultPage> {
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  int _minutes = 5;
  bool _show = false;

  @override
  void dispose() {
    _pw.dispose();
    _pw2.dispose();
    super.dispose();
  }

  bool get _valid => _pw.text.length >= vaultMinPasswordLength && _pw.text == _pw2.text;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Scaffold(
      appBar: AppBar(title: Text(l.vaultSetPassword)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(l.vaultPasswordHint(vaultMinPasswordLength), style: context.tt.bodyMedium),
        const SizedBox(height: 12),
        TextField(
          controller: _pw,
          obscureText: !_show,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: l.vaultPassword,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(icon: Icon(_show ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _show = !_show)),
          ),
        ),
        const SizedBox(height: 8),
        StrengthMeter(password: _pw.text),
        const SizedBox(height: 12),
        TextField(
          controller: _pw2,
          obscureText: !_show,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: l.vaultPasswordConfirm,
            border: const OutlineInputBorder(),
            errorText: _pw2.text.isNotEmpty && _pw2.text != _pw.text ? l.passwordsDontMatch : null,
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          initialValue: _minutes,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l.vaultAutoLock,
            helperText: l.vaultAutoLockHint,
            helperMaxLines: 4,
            prefixIcon: const Icon(Icons.timer_outlined),
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final m in vaultAutoLockChoices)
              DropdownMenuItem(value: m, child: Text(autoLockLabel(context, m), overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setState(() => _minutes = v ?? 5),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _valid ? () => Navigator.pop(context, _NewVaultInput(_pw.text, _minutes)) : null, child: Text(l.vaultLockFolderAction)),
      ]),
    );
  }
}

/// Colored 4-segment strength bar with a label.
class StrengthMeter extends StatelessWidget {
  const StrengthMeter({super.key, required this.password});
  final String password;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = passwordStrength(password);
    final colors = [context.cs.outlineVariant, Colors.red, Colors.orange, Colors.lightGreen, Colors.green];
    final label = [l.strengthEmpty, l.strengthWeak, l.strengthFair, l.strengthGood, l.strengthStrong][s];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        for (var i = 1; i <= 4; i++)
          Expanded(child: Container(height: 6, margin: const EdgeInsets.only(right: 4), decoration: BoxDecoration(color: i <= s ? colors[s] : context.cs.outlineVariant, borderRadius: BorderRadius.circular(3)))),
      ]),
      const SizedBox(height: 4),
      Text(label, style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant)),
    ]);
  }
}

/// Shows the recovery key once. Cannot be left before the user confirms having saved it.
class RecoveryKeyPage extends StatefulWidget {
  const RecoveryKeyPage({super.key, required this.recoveryKey, required this.vaultName});
  final String recoveryKey;
  final String vaultName;
  @override
  State<RecoveryKeyPage> createState() => _RecoveryKeyPageState();
}

class _RecoveryKeyPageState extends State<RecoveryKeyPage> {
  bool _saved = false;

  Future<void> _saveFile() async {
    final l = context.l;
    final dir = await getTemporaryDirectory();
    final f = File(p.join(dir.path, 'photorack-recovery-key-${sanitizeFolderName(widget.vaultName)}.txt'));
    await f.writeAsString('${l.recoveryKeyFileHeader(widget.vaultName)}\n\n${widget.recoveryKey}\n');
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    await ref0(context).withExternalUi(() => SharePlus.instance.share(ShareParams(
          files: [XFile(f.path, mimeType: 'text/plain')],
          sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
        )));
    try {
      await f.delete();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(title: Text(l.recoveryKeyTitle), automaticallyImplyLeading: false),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Icon(Icons.key_rounded, size: 48, color: context.cs.primary),
          const SizedBox(height: 12),
          Text(l.recoveryKeyExplain, style: context.tt.bodyLarge),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SelectableText(widget.recoveryKey, textAlign: TextAlign.center, style: context.tt.titleLarge?.copyWith(fontFamily: 'monospace', letterSpacing: 1.5)),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.copy),
              label: Text(l.copy),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: widget.recoveryKey));
                if (context.mounted) showSnack(context, l.copied);
              },
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.ios_share),
              label: Text(l.share),
              onPressed: () async {
                final box = context.findRenderObject() as RenderBox?;
                await ref0(context).withExternalUi(() => SharePlus.instance.share(ShareParams(
                      text: widget.recoveryKey,
                      sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
                    )));
              },
            ),
            OutlinedButton.icon(icon: const Icon(Icons.save_alt), label: Text(l.saveFile), onPressed: _saveFile),
          ]),
          const SizedBox(height: 16),
          CheckboxListTile(
            value: _saved,
            onChanged: (v) => setState(() => _saved = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: Text(l.recoveryKeySavedConfirm),
          ),
          const SizedBox(height: 8),
          FilledButton(onPressed: _saved ? () => Navigator.pop(context) : null, child: Text(l.continueLabel)),
        ]),
      ),
    );
  }
}

/// Access to the session notifier from places without a WidgetRef.
VaultSessions ref0(BuildContext context) => ProviderScope.containerOf(context).read(vaultSessionsProvider.notifier);

// ---- jobs ---------------------------------------------------------------------------

/// Polls the vault until its encrypt/decrypt job is finished (or the vault is gone after a decrypt).
/// Returns true when the job completed without error.
Future<bool> showVaultJobDialog(BuildContext context, WidgetRef ref, int vaultId, {required String title}) async {
  final api = ref.read(apiProvider)!;
  final progress = ValueNotifier<double?>(null);
  final failure = ValueNotifier<String?>(null);
  var open = true;
  final dialog = showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (c) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(title),
        content: ValueListenableBuilder<String?>(
          valueListenable: failure,
          builder: (_, err, _) => err != null
              ? Text(err)
              : ValueListenableBuilder<double?>(
                  valueListenable: progress,
                  builder: (_, v, _) => Column(mainAxisSize: MainAxisSize.min, children: [
                    LinearProgressIndicator(value: v),
                    const SizedBox(height: 8),
                    Text(v == null ? '...' : '${(v * 100).round()} %'),
                  ]),
                ),
        ),
        actions: [
          ValueListenableBuilder<String?>(
            valueListenable: failure,
            builder: (_, err, _) => err != null ? TextButton(onPressed: () => Navigator.pop(c), child: Text(c.l.ok)) : TextButton(onPressed: () => Navigator.pop(c), child: Text(c.l.runInBackground)),
          ),
        ],
      ),
    ),
  ).whenComplete(() => open = false);
  var ok = false;
  while (open) {
    try {
      final list = await api.vaults();
      final v = list.where((x) => x.id == vaultId).firstOrNull;
      if (v == null) {
        ok = true; // vault record gone: decrypt finished
        break;
      }
      final job = v.job;
      if (job == null) {
        ok = true;
        break;
      }
      if (job.failed) {
        failure.value = job.error;
        break;
      }
      progress.value = job.progress;
    } catch (_) {}
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  if (open && failure.value == null && context.mounted) Navigator.of(context, rootNavigator: true).pop();
  if (failure.value != null) await dialog;
  progress.dispose();
  failure.dispose();
  return ok;
}

// ---- unlock ---------------------------------------------------------------------------

/// Shows the unlock sheet. Returns true when the vault is unlocked afterwards.
Future<bool> showUnlockSheet(BuildContext context, WidgetRef ref, {required int vaultId, required String name, bool autoBiometric = true}) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useRootNavigator: true,
    builder: (c) => SecureScope(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: _UnlockSheet(vaultId: vaultId, name: name, autoBiometric: autoBiometric),
      ),
    ),
  );
  return r ?? false;
}

class _UnlockSheet extends ConsumerStatefulWidget {
  const _UnlockSheet({required this.vaultId, required this.name, required this.autoBiometric});
  final int vaultId;
  final String name;
  final bool autoBiometric;
  @override
  ConsumerState<_UnlockSheet> createState() => _UnlockSheetState();
}

class _UnlockSheetState extends ConsumerState<_UnlockSheet> {
  final _secret = TextEditingController();
  bool _recovery = false;
  bool _busy = false;
  bool _show = false;
  String? _error;
  String? _info;

  VaultBiometrics get _bio => ref.read(vaultBiometricsProvider);
  bool get _enrolled => _bio.isEnrolled(widget.vaultId);
  VaultPins get _pins => ref.read(vaultPinsProvider);
  PinKind? _pinKind;
  bool _usePin = false;
  bool _pinError = false;
  int _round = 0; // resets the PIN and pattern pads

  @override
  void initState() {
    super.initState();
    _pinKind = _pins.kind(widget.vaultId);
    _usePin = _pinKind != null;
    if (widget.autoBiometric && _enrolled) WidgetsBinding.instance.addPostFrameCallback((_) => _biometric());
  }

  @override
  void dispose() {
    _secret.dispose();
    super.dispose();
  }

  void _configurePrompt() {
    final l = context.l;
    final store = ref.read(biometricStoreProvider);
    store.promptTitle = l.biometricPromptTitle(widget.name);
    store.promptCancel = l.cancel;
  }

  Future<void> _biometric() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    _configurePrompt();
    final l = context.l;
    final res = await _bio.unlock(ref.read(apiProvider)!, widget.vaultId);
    if (!mounted) return;
    switch (res.outcome) {
      case BiometricUnlockOutcome.unlocked:
        ref.read(vaultSessionsProvider.notifier).markUnlocked(res.vault!);
        Navigator.pop(context, true);
        return;
      case BiometricUnlockOutcome.needsPassword:
        _info = res.reason == BiometricReadFailure.keyInvalidated ? l.biometricInvalidated : l.biometricRevoked;
      case BiometricUnlockOutcome.failed:
        _error = res.reason == BiometricReadFailure.lockedOut ? l.biometricLockedOut : l.biometricFailed;
      case BiometricUnlockOutcome.cancelled:
      case BiometricUnlockOutcome.notEnrolled:
        break;
    }
    setState(() => _busy = false);
  }

  Future<void> _pinTry(String secret) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final l = context.l;
    final res = await _pins.unlock(ref.read(apiProvider)!, widget.vaultId, secret);
    if (!mounted) return;
    switch (res.outcome) {
      case PinUnlockOutcome.unlocked:
        ref.read(vaultSessionsProvider.notifier).markUnlocked(res.vault!);
        Navigator.pop(context, true);
        return;
      case PinUnlockOutcome.wrong:
        _error = l.vaultPinWrong(res.attemptsLeft ?? 0);
        _pinError = true;
      case PinUnlockOutcome.removed:
        _info = l.vaultPinRemoved;
        _pinKind = null;
        _usePin = false;
      case PinUnlockOutcome.failed:
        _error = errorText(context, res.error!);
    }
    setState(() {
      _busy = false;
      _round++;
    });
  }

  Widget _pinBody(BuildContext context) {
    final l = context.l;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_pinKind == PinKind.pattern ? l.vaultPatternUnlockHint : l.vaultPinUnlockHint, textAlign: TextAlign.center, style: context.tt.titleMedium),
      const SizedBox(height: 4),
      SizedBox(
        height: 20,
        child: _error == null ? null : Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: context.cs.error)),
      ),
      const SizedBox(height: 8),
      Center(
        child: _pinKind == PinKind.pattern
            ? PatternPad(
                key: ValueKey('p$_round'),
                enabled: !_busy,
                error: _pinError,
                onComplete: (dots) {
                  if (!validPattern(dots)) {
                    setState(() => _error = l.vaultPatternTooShort);
                    return;
                  }
                  _pinTry(patternSecret(dots));
                },
              )
            : PinPad(key: ValueKey('n$_round'), enabled: !_busy, onSubmit: _pinTry, action: l.unlock),
      ),
      if (_busy) const Padding(padding: EdgeInsets.only(top: 8), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))),
      if (_enrolled)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton.icon(onPressed: _busy ? null : _biometric, icon: const Icon(Icons.fingerprint), label: Text(l.unlockWithBiometrics)),
        ),
      TextButton(
        onPressed: _busy
            ? null
            : () => setState(() {
                  _usePin = false;
                  _error = null;
                }),
        child: Text(l.usePassword),
      ),
    ]);
  }

  Future<void> _submit() async {
    final v = _secret.text;
    if (v.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final vault = await ref.read(apiProvider)!.unlockVault(widget.vaultId, password: _recovery ? null : v, recoveryKey: _recovery ? v.trim() : null);
      if (!mounted) return;
      ref.read(vaultSessionsProvider.notifier).markUnlocked(vault);
      final navigator = Navigator.of(context);
      final ctx = context;
      final viaPassword = !_recovery;
      final pw = v; // kept in memory only for the single enrollment request below
      navigator.pop(true);
      if (viaPassword && ctx.mounted) {
        // Offer fingerprint/face unlock once the password worked.
        await offerBiometricEnrollment(navigator.context, ref, widget.vaultId, widget.name, password: pw);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorText(context, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Icon(Icons.lock_rounded, size: 40, color: context.cs.primary),
          const SizedBox(height: 8),
          Text(l.unlockTitle(widget.name), style: context.tt.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          if (_info != null)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_info!, style: TextStyle(color: context.cs.tertiary))),
          if (_usePin && _pinKind != null) _pinBody(context) else ...[
          TextField(
            controller: _secret,
            obscureText: !_recovery && !_show,
            autofocus: !_enrolled,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: _recovery ? TextCapitalization.characters : TextCapitalization.none,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: _recovery ? l.recoveryKey : l.vaultPassword,
              border: const OutlineInputBorder(),
              errorText: _error,
              suffixIcon: _recovery ? null : IconButton(icon: Icon(_show ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _show = !_show)),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l.unlock)),
          if (_enrolled)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(onPressed: _busy ? null : _biometric, icon: const Icon(Icons.fingerprint), label: Text(l.unlockWithBiometrics)),
            ),
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _recovery = !_recovery;
                      _secret.clear();
                      _error = null;
                    }),
            child: Text(_recovery ? l.usePassword : l.useRecoveryKey),
          ),
          if (_pinKind != null)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _usePin = true;
                        _error = null;
                        _recovery = false;
                      }),
              child: Text(_pinKind == PinKind.pattern ? l.vaultUsePattern : l.vaultUsePin),
            ),
          ],
        ]),
      ),
    );
  }
}

// ---- biometric enrollment ------------------------------------------------------------

/// After a successful password unlock: offers to enable fingerprint/face unlock on this device.
Future<void> offerBiometricEnrollment(BuildContext context, WidgetRef ref, int vaultId, String name, {String? password}) async {
  // The caller's WidgetRef may already be disposed (the unlock sheet closes first): use the container.
  final c = ProviderScope.containerOf(context);
  final bio = c.read(vaultBiometricsProvider);
  final prefs = c.read(localPrefsProvider).p;
  final declinedKey = 'vbio_no_${bio.slot(vaultId)}';
  if (bio.isEnrolled(vaultId) || prefs.getBool(declinedKey) == true) return;
  if (!await bio.canEnroll() || !context.mounted) return;
  final l = context.l;
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.fingerprint, size: 40),
      title: Text(l.biometricEnableTitle),
      content: Text(l.biometricEnableBody),
      actions: [
        TextButton(
          onPressed: () async {
            await prefs.setBool(declinedKey, true);
            if (c.mounted) Navigator.pop(c, false);
          },
          child: Text(l.dontAskAgain),
        ),
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.notNow)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.enable)),
      ],
    ),
  );
  if (yes != true || !context.mounted) return;
  await enrollBiometrics(context, ref, vaultId, name, password: password);
}

/// Registers this device on the server and stores the key behind biometrics.
Future<bool> enrollBiometrics(BuildContext context, WidgetRef ref, int vaultId, String name, {String? password}) async {
  final c = ProviderScope.containerOf(context);
  final l = context.l;
  // The server re-verifies the vault password: reuse the one just typed, else ask.
  final pw = password ?? await promptText(context, l.biometricEnableTitle, obscure: true, hint: l.vaultPassword, validator: (v) => v.isEmpty ? l.required : null);
  if (pw == null || !context.mounted) return false;
  final store = c.read(biometricStoreProvider)
    ..promptTitle = l.biometricPromptTitle(name)
    ..promptCancel = l.cancel;
  try {
    final dev = await deviceDisplayName();
    await c.read(vaultBiometricsProvider).enroll(c.read(apiProvider)!, vaultId, dev, pw);
    c.read(localPrefsProvider).p.remove('vbio_no_${c.read(vaultBiometricsProvider).slot(vaultId)}');
    if (context.mounted) showSnack(context, l.biometricEnabled);
    return true;
  } catch (e) {
    if (context.mounted) showSnack(context, e is ApiException ? errorText(context, e) : l.biometricEnableFailed, error: true);
    return false;
  } finally {
    store.promptTitle = 'PhotoRack';
  }
}

// ---- app lifecycle ---------------------------------------------------------------------

/// Locks vaults when the app goes to the background (per setting) and hides the
/// UI in the app switcher snapshot while any vault is unlocked (iOS blur).
class VaultLifecycleGuard extends ConsumerStatefulWidget {
  const VaultLifecycleGuard({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<VaultLifecycleGuard> createState() => _VaultLifecycleGuardState();
}

class _VaultLifecycleGuardState extends ConsumerState<VaultLifecycleGuard> with WidgetsBindingObserver {
  AppLifecycleState _state = AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    final n = ref.read(vaultSessionsProvider.notifier);
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) {
      n.onBackgrounded();
    } else if (s == AppLifecycleState.resumed && _state != AppLifecycleState.resumed) {
      n.onResumed();
    }
    setState(() => _state = s);
  }

  @override
  Widget build(BuildContext context) {
    final anyUnlocked = ref.watch(vaultSessionsProvider.select((s) => s.unlocked.isNotEmpty));
    final hide = anyUnlocked && _state != AppLifecycleState.resumed;
    return Stack(fit: StackFit.expand, textDirection: TextDirection.ltr, children: [
      widget.child,
      if (hide)
        Positioned.fill(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: const ColoredBox(color: Color(0xE6000000), child: Center(child: Icon(Icons.lock_rounded, size: 64, color: Colors.white54))),
          ),
        ),
    ]);
  }
}

// ---- vault item actions ---------------------------------------------------------------------

/// "The photo leaves the vault" warning shared by save-to-device and share.
Future<bool> confirmLeavesVault(BuildContext context, {required String action, required int count}) =>
    confirm(context, context.l.leavesVaultTitle, body: context.l.leavesVaultBody(count), action: action, danger: true);

Future<List<String>?> _downloadVaultItems(BuildContext context, WidgetRef ref, List<Media> items) {
  final api = ref.read(apiProvider)!;
  return runWithProgress<List<String>>(context, context.l.downloading, (setProgress, cancel) async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'vault_out'));
    await dir.create(recursive: true);
    final out = <String>[];
    for (var i = 0; i < items.length; i++) {
      final m = items[i];
      final path = p.join(dir.path, '${i}_${sanitizeFolderName(m.name)}');
      await api.downloadUrl(api.originalUrlFor(m, download: true), path, cancel: cancel, onProgress: (r, t) {
        if (t > 0) setProgress((i + r / t) / items.length);
      });
      out.add(path);
    }
    return out;
  });
}

Future<void> _wipeTemp(List<String> files) async {
  for (final f in files) {
    try {
      await File(f).delete();
    } catch (_) {}
  }
}

/// Saves decrypted copies to the device gallery after an explicit warning.
Future<void> saveVaultItemsToDevice(BuildContext context, WidgetRef ref, List<Media> items) async {
  if (items.isEmpty) return;
  if (!await confirmLeavesVault(context, action: context.l.saveToDevice, count: items.length) || !context.mounted) return;
  final perm = await PhotoManager.requestPermissionExtend();
  if (!perm.hasAccess) {
    if (context.mounted) showSnack(context, context.l.errGalleryPermission, error: true);
    return;
  }
  if (!context.mounted) return;
  final files = await ref.read(vaultSessionsProvider.notifier).withExternalUi(() => _downloadVaultItems(context, ref, items));
  if (files == null || !context.mounted) return;
  var saved = 0;
  Object? lastError;
  for (var i = 0; i < files.length; i++) {
    try {
      final m = items[i];
      if (m.isVideo) {
        await PhotoManager.editor.saveVideo(File(files[i]), title: m.name);
      } else {
        await PhotoManager.editor.saveImageWithPath(files[i], title: m.name);
      }
      saved++;
    } catch (e) {
      lastError = e;
    }
  }
  await _wipeTemp(files);
  if (!context.mounted) return;
  if (saved > 0) showSnack(context, context.l.savedToDevice(saved));
  if (lastError != null && saved < files.length) showError(context, lastError);
}

/// Shares decrypted copies after an explicit warning; temp files are removed afterwards.
Future<void> shareVaultItems(BuildContext context, WidgetRef ref, List<Media> items) async {
  if (items.isEmpty) return;
  if (!await confirmLeavesVault(context, action: context.l.share, count: items.length) || !context.mounted) return;
  final notifier = ref.read(vaultSessionsProvider.notifier);
  final files = await notifier.withExternalUi(() => _downloadVaultItems(context, ref, items));
  if (files == null || files.isEmpty || !context.mounted) return;
  final box = context.findRenderObject() as RenderBox?;
  await notifier.withExternalUi(() => SharePlus.instance.share(ShareParams(
        files: [for (final f in files) XFile(f)],
        sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      )));
  await _wipeTemp(files);
}

/// Permanent delete of folders and items inside a vault (no trash) with a strong confirmation.
Future<bool> deleteVaultEntries(BuildContext context, WidgetRef ref, int vaultId, List<Folder> folders, List<Media> items) async {
  final l = context.l;
  final summary = selectionSummary(l, folders.length, items.length);
  final ok = await confirm(context, l.vaultDeleteConfirmTitle(summary), body: l.vaultDeleteConfirmBody, action: l.deletePermanently, danger: true);
  if (!ok || !context.mounted) return false;
  try {
    await ref.read(apiProvider)!.vaultDelete(vaultId, [...folders.map((f) => f.path), ...items.map((m) => m.path)]);
    ref.read(libraryRevisionProvider.notifier).bump();
    if (context.mounted) showSnack(context, l.vaultDeleted(summary));
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

// ---- vault folder picker ---------------------------------------------------------------------

/// Picks a folder inside the vault (vault-relative path). [exclude] hides folders being moved.
Future<String?> pickVaultFolder(BuildContext context, {required int vaultId, required String title, required String confirmLabel, Set<String> exclude = const {}}) {
  return Navigator.of(context, rootNavigator: true).push<String>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => SecureScope(child: _VaultFolderPicker(vaultId: vaultId, title: title, confirmLabel: confirmLabel, exclude: exclude))),
  );
}

class _VaultFolderPicker extends ConsumerStatefulWidget {
  const _VaultFolderPicker({required this.vaultId, required this.title, required this.confirmLabel, required this.exclude});
  final int vaultId;
  final String title;
  final String confirmLabel;
  final Set<String> exclude;
  @override
  ConsumerState<_VaultFolderPicker> createState() => _VaultFolderPickerState();
}

class _VaultFolderPickerState extends ConsumerState<_VaultFolderPicker> {
  String _path = '/';
  late Future<VaultBrowse> _future = _load();

  Future<VaultBrowse> _load() => ref.read(apiProvider)!.vaultBrowse(widget.vaultId, _path, limit: 1);

  void _go(String path) => setState(() {
        _path = path;
        _future = _load();
      });

  Future<void> _create() async {
    final name = await promptText(context, context.l.newFolder, hint: context.l.folderName, validator: (v) => validateName(context, v));
    if (name == null || name.isEmpty || !mounted) return;
    try {
      await ref.read(apiProvider)!.vaultMkdir(widget.vaultId, vaultJoin(_path, name));
      setState(() => _future = _load());
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return PopScope(
      canPop: _path == '/',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(vaultParent(_path));
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          leading: IconButton(icon: Icon(_path == '/' ? Icons.close : Icons.arrow_back), onPressed: () => _path == '/' ? Navigator.pop(context) : _go(vaultParent(_path))),
        ),
        body: FutureBuilder<VaultBrowse>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const LoadingView();
            if (snap.hasError) return ErrorView(error: snap.error!, onRetry: () => setState(() => _future = _load()));
            final folders = snap.data!.folders.where((f) => !widget.exclude.contains(f.path)).toList();
            return Column(children: [
              ListTile(dense: true, leading: const Icon(Icons.lock_outline), title: Text(_path == '/' ? l.vaultRootName : _path)),
              Expanded(
                child: folders.isEmpty
                    ? EmptyView(icon: Icons.folder_open, title: l.noSubfolders)
                    : ListView.builder(
                        itemCount: folders.length,
                        itemBuilder: (c, i) => ListTile(
                          leading: const Icon(Icons.folder_outlined),
                          title: Text(folders[i].name),
                          subtitle: Text(l.itemsCount(folders[i].itemCount)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _go(folders[i].path),
                        ),
                      ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    OutlinedButton.icon(onPressed: _create, icon: const Icon(Icons.create_new_folder_outlined), label: Text(l.newFolder)),
                    const Spacer(),
                    FilledButton(onPressed: () => Navigator.pop(context, _path), child: Text(widget.confirmLabel)),
                  ]),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
