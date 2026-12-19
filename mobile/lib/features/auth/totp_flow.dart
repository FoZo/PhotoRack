import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../core/providers.dart';
import '../../ui/actions.dart';
import '../../ui/common.dart';

/// Password -> secret/QR -> verify code -> recovery codes. Used for forced
/// enrollment after login and for enabling 2FA from Settings.
class TotpEnrollmentFlow extends ConsumerStatefulWidget {
  const TotpEnrollmentFlow({super.key, required this.onFinished});
  final VoidCallback onFinished;

  @override
  ConsumerState<TotpEnrollmentFlow> createState() => _TotpEnrollmentFlowState();
}

class _TotpEnrollmentFlowState extends ConsumerState<TotpEnrollmentFlow> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  TotpSetup? _setup;
  List<String>? _recovery;
  bool _busy = false;
  String? _error;

  Future<void> _startSetup() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final s = await ref.read(apiProvider)!.totpSetup(_password.text);
      if (mounted) setState(() => _setup = s);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enable() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final codes = await ref.read(apiProvider)!.totpEnable(_code.text.trim());
      if (mounted) setState(() => _recovery = codes);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget? _qr() {
    final q = _setup?.qrPng ?? '';
    final i = q.indexOf('base64,');
    if (i < 0) return null;
    try {
      return Image.memory(base64Decode(q.substring(i + 7)), width: 200, height: 200, filterQuality: FilterQuality.none, gaplessPlayback: true);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    if (_recovery != null) return RecoveryCodesView(codes: _recovery!, onFinished: widget.onFinished);
    if (_setup == null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.twoFaSetupIntro),
        const SizedBox(height: 16),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: InputDecoration(labelText: l.currentPassword, border: const OutlineInputBorder()),
          onSubmitted: (_) => _startSetup(),
        ),
        if (_error != null) _ErrorLine(_error!),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _startSetup, child: _busy ? const _Spinner() : Text(l.continueLabel)),
      ]);
    }
    final qr = _qr();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l.twoFaScanInstructions),
      const SizedBox(height: 16),
      if (qr != null) Center(child: Container(color: Colors.white, padding: const EdgeInsets.all(8), child: qr)),
      const SizedBox(height: 12),
      Text(l.twoFaSecretLabel, style: context.tt.labelLarge),
      Row(children: [
        Expanded(child: SelectableText(_setup!.secret, style: const TextStyle(fontFamily: 'monospace', fontSize: 16))),
        IconButton(
          icon: const Icon(Icons.copy),
          tooltip: l.copy,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: _setup!.secret));
            if (context.mounted) showSnack(context, l.copied);
          },
        ),
      ]),
      const SizedBox(height: 16),
      TextField(
        controller: _code,
        keyboardType: TextInputType.number,
        maxLength: 6,
        decoration: InputDecoration(labelText: l.twoFaCode, border: const OutlineInputBorder()),
        onSubmitted: (_) => _enable(),
      ),
      if (_error != null) _ErrorLine(_error!),
      const SizedBox(height: 8),
      FilledButton(onPressed: _busy ? null : _enable, child: _busy ? const _Spinner() : Text(l.verifyAndEnable)),
    ]);
  }
}

/// The new recovery codes, with copy and share, and the button that finishes the setup.
class RecoveryCodesView extends StatelessWidget {
  const RecoveryCodesView({super.key, required this.codes, required this.onFinished});
  final List<String> codes;
  final VoidCallback onFinished;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.recoveryCodesTitle, style: context.tt.titleLarge),
        const SizedBox(height: 8),
        Text(l.recoveryCodesHint),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(codes.join('\n'), style: const TextStyle(fontFamily: 'monospace', fontSize: 16, height: 1.6)),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.copy),
            label: Text(l.copy),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: codes.join('\n')));
              if (context.mounted) showSnack(context, l.copied);
            },
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.ios_share),
            label: Text(l.share),
            onPressed: () => shareText(context, codes.join('\n')),
          ),
        ]),
        const SizedBox(height: 24),
        FilledButton(onPressed: onFinished, child: Text(l.recoverySaved)),
      ]);
  }
}

/// Two-step verification setup: when the server can send mail, first a choice between the
/// authenticator app and codes by e-mail (one of the two); otherwise the app.
class TwoStepEnrollmentFlow extends ConsumerStatefulWidget {
  const TwoStepEnrollmentFlow({super.key, required this.onFinished});
  final VoidCallback onFinished;

  @override
  ConsumerState<TwoStepEnrollmentFlow> createState() => _TwoStepEnrollmentFlowState();
}

class _TwoStepEnrollmentFlowState extends ConsumerState<TwoStepEnrollmentFlow> {
  late final Future<bool> _emailCodes = ref.read(apiProvider)!.info().then((i) => i.emailCodes).catchError((Object _) => false);
  String? _method;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return FutureBuilder<bool>(
      future: _emailCodes,
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
        final method = snap.data! ? _method : 'app';
        if (method == 'app') return TotpEnrollmentFlow(onFinished: widget.onFinished);
        if (method == 'email') return _EmailEnrollmentFlow(onFinished: widget.onFinished);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.twoStepChoose),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.phonelink_lock_outlined),
              title: Text(l.twoStepApp),
              subtitle: Text(l.twoStepAppHint),
              onTap: () => setState(() => _method = 'app'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.mail_outline),
              title: Text(l.twoStepEmail),
              subtitle: Text(l.twoStepEmailHint),
              onTap: () => setState(() => _method = 'email'),
            ),
          ),
        ]);
      },
    );
  }
}

/// E-mail setup: address and password, the mailed code, recovery codes.
class _EmailEnrollmentFlow extends ConsumerStatefulWidget {
  const _EmailEnrollmentFlow({required this.onFinished});
  final VoidCallback onFinished;

  @override
  ConsumerState<_EmailEnrollmentFlow> createState() => _EmailEnrollmentFlowState();
}

class _EmailEnrollmentFlowState extends ConsumerState<_EmailEnrollmentFlow> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  String? _sentTo;
  List<String>? _recovery;
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
    } catch (e) {
      if (mounted) setState(() => _error = errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() => _run(() async {
        final to = await ref.read(apiProvider)!.emailTwoStepSetup(_password.text, _email.text.trim());
        if (mounted) setState(() => _sentTo = to);
      });

  Future<void> _enable() => _run(() async {
        final codes = await ref.read(apiProvider)!.emailTwoStepEnable(_code.text.trim());
        if (mounted) setState(() => _recovery = codes);
      });

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    if (_recovery != null) return RecoveryCodesView(codes: _recovery!, onFinished: widget.onFinished);
    if (_sentTo == null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.twoStepEmailIntro),
        const SizedBox(height: 16),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: InputDecoration(labelText: l.twoStepAddress, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: InputDecoration(labelText: l.currentPassword, border: const OutlineInputBorder()),
          onSubmitted: (_) => _send(),
        ),
        if (_error != null) _ErrorLine(_error!),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _send, child: _busy ? const _Spinner() : Text(l.twoStepSendCode)),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l.twoStepSent(_sentTo!)),
      const SizedBox(height: 16),
      TextField(
        controller: _code,
        keyboardType: TextInputType.number,
        maxLength: 6,
        autofocus: true,
        decoration: InputDecoration(labelText: l.twoFaCode, border: const OutlineInputBorder()),
        onSubmitted: (_) => _enable(),
      ),
      if (_error != null) _ErrorLine(_error!),
      const SizedBox(height: 8),
      FilledButton(onPressed: _busy ? null : _enable, child: _busy ? const _Spinner() : Text(l.verifyAndEnable)),
      TextButton(onPressed: _busy ? null : _send, child: Text(l.twoStepSendAgain)),
    ]);
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(text, style: TextStyle(color: context.cs.error)),
      );
}

class _Spinner extends StatelessWidget {
  const _Spinner();
  @override
  Widget build(BuildContext context) => const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2));
}

/// Shown right after login when the server requires 2FA enrollment.
class EnrollmentPage extends ConsumerWidget {
  const EnrollmentPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.twoFaRequiredTitle),
        actions: [TextButton(onPressed: () => ref.read(authProvider.notifier).logout(), child: Text(l.logout))],
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Card(
            color: context.cs.secondaryContainer,
            child: Padding(padding: const EdgeInsets.all(16), child: Text(l.twoFaRequiredBody)),
          ),
          const SizedBox(height: 20),
          TwoStepEnrollmentFlow(onFinished: () => ref.read(authProvider.notifier).enrollmentDone()),
        ]),
      ),
    );
  }
}
