import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api_client.dart';
import '../../api/models.dart';
import '../../core/providers.dart';
import '../../core/storage.dart';
import '../../ui/common.dart';
import 'login_scene.dart';

enum _Step { server, credentials, totp }

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.adding = false, this.initialUrl});

  /// Adds another server or account (the current one stays signed in); can be closed.
  final bool adding;

  /// Address to start with (signing in to a known, signed-out account).
  final String? initialUrl;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _url = TextEditingController();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _code = TextEditingController();
  _Step _step = _Step.server;
  ServerInfo? _info;
  String _serverUrl = '';

  /// Where the picture behind the form comes from: the server last asked.
  String _pictureServer = '';
  String? _mfaToken;

  /// With codes by e-mail: where the code went (null with the app) and a note when it did not go.
  String? _sentTo;
  String? _mailNote;
  bool _busy = false;
  bool _showPass = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _url.text = widget.initialUrl ?? (widget.adding ? '' : ref.read(authProvider).serverUrl ?? '');
    _url.addListener(() => setState(() {}));
    unawaited(_showPicture());
  }

  /// The picture of an already known server, before anything is entered (best effort).
  Future<void> _showPicture() async {
    final url = ApiClient.normalizeServerUrl(_url.text);
    if (url.isEmpty) return;
    try {
      final info = await ApiClient(serverUrl: url).info();
      if (mounted && _info == null) {
        setState(() {
          _info = info;
          _pictureServer = url;
        });
      }
    } catch (_) {}
  }

  Future<T?> _guard<T>(Future<T> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      return await f();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = errorText(context, e));
    } catch (e) {
      if (mounted) setState(() => _error = errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    return null;
  }

  Future<void> _checkServer() async {
    final url = ApiClient.normalizeServerUrl(_url.text);
    if (url.isEmpty || Uri.tryParse(url)?.host.isEmpty != false) {
      setState(() => _error = context.l.errInvalidUrl);
      return;
    }
    final info = await _guard(() => ApiClient(serverUrl: url).info());
    if (info != null && mounted) {
      setState(() {
        _info = info;
        _serverUrl = url;
        _pictureServer = url;
        _url.text = url;
        _step = _Step.credentials;
      });
    }
  }

  Future<void> _login() async {
    final res = await _guard(() async {
      final device = sanitizeFolderName(await deviceDisplayName());
      final known = await ref.read(secureStoreProvider).knownDevice(ApiClient.normalizeServerUrl(_serverUrl));
      return ApiClient(serverUrl: _serverUrl).login(_user.text.trim(), _pass.text, device, knownDevice: known);
    });
    if (res == null || !mounted) return;
    if (res.mfaRequired) {
      setState(() {
        _mfaToken = res.mfaToken;
        _step = _Step.totp;
        _code.clear();
        _sentTo = res.mfaMethod == 'email' ? res.sentTo : null;
        _mailNote = _noteFor(res.mailError);
      });
    } else {
      await _accept(res);
    }
  }

  String? _noteFor(String mailError) => mailError.isEmpty
      ? null
      : mailError == 'too_many_requests'
      ? context.l.twoStepMailWait
      : context.l.twoStepMailFailed;

  Future<void> _resend() async {
    try {
      final to = await ApiClient(serverUrl: _serverUrl).loginEmailResend(_mfaToken ?? '');
      if (mounted) {
        setState(() {
          _sentTo = to;
          _mailNote = null;
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => e.status == 401 ? _error = errorText(context, e) : _mailNote = _noteFor(e.status == 429 ? 'too_many_requests' : 'mail_failed'));
    } catch (e) {
      if (mounted) setState(() => _error = errorText(context, e));
    }
  }

  Future<void> _totp() async {
    final res = await _guard(() async {
      final known = await ref.read(secureStoreProvider).knownDevice(ApiClient.normalizeServerUrl(_serverUrl));
      return ApiClient(serverUrl: _serverUrl).loginTotp(_mfaToken ?? '', _code.text.trim(), knownDevice: known);
    });
    if (res != null && mounted) await _accept(res);
  }

  Future<void> _accept(LoginResult r) async {
    if (r.token == null || r.token!.isEmpty) {
      setState(() => _error = context.l.errNoToken);
      return;
    }
    if (r.knownDevice != null && r.knownDevice!.isNotEmpty) {
      await ref.read(secureStoreProvider).saveKnownDevice(ApiClient.normalizeServerUrl(_serverUrl), r.knownDevice!);
    }
    await ref.read(authProvider.notifier).acceptLogin(_serverUrl, r, info: _info);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final insecure = ApiClient.isInsecure(_step == _Step.server ? _url.text : _serverUrl);
    final picture = _info?.loginPicture ?? '';
    return Scaffold(
      // The scene stays where it is when the keyboard opens; only the form moves.
      resizeToAvoidBottomInset: false,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(fit: StackFit.expand, children: [
          LoginScene(pictureUrl: picture.isEmpty ? null : ApiClient.loginPictureUrl(_pictureServer, picture)),
          Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
            child: LayoutBuilder(builder: (context, box) {
              // A sheet at the bottom on a phone, a card in the middle on a tablet.
              final phone = box.maxWidth < 700;
              return SingleChildScrollView(
                reverse: true,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    _Brand(onClose: widget.adding ? () => Navigator.of(context).maybePop() : null),
                    Container(
                      constraints: BoxConstraints(maxWidth: phone ? double.infinity : 460),
                      margin: EdgeInsets.only(top: 24, bottom: phone ? 0 : 48),
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: phone ? const BorderRadius.vertical(top: Radius.circular(28)) : BorderRadius.circular(28),
                        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 32)],
                      ),
                      padding: EdgeInsets.fromLTRB(24, 28, 24, 20 + (phone ? MediaQuery.paddingOf(context).bottom : 0)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(switch (_step) { _Step.server => l.connectToServer, _Step.credentials => l.signIn, _Step.totp => l.twoFaTitle }, style: context.tt.headlineSmall),
                        const SizedBox(height: 6),
                        Text(
                          switch (_step) {
                            _Step.server => l.connectHint,
                            _Step.credentials => '${_info?.name ?? 'PhotoRack'} ${_info?.version ?? ''}\n$_serverUrl',
                            _Step.totp => _sentTo != null ? l.twoStepLoginHint(_sentTo!) : l.twoFaLoginHint,
                          },
                          style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 24),
                        if (_step == _Step.server) ...[
                          TextField(
                            controller: _url,
                            keyboardType: TextInputType.url,
                            autocorrect: false,
                            textInputAction: TextInputAction.go,
                            decoration: InputDecoration(labelText: l.serverUrl, hintText: 'https://photos.example.com', prefixIcon: const Icon(Icons.dns_outlined), border: const OutlineInputBorder()),
                            onSubmitted: (_) => _checkServer(),
                          ),
                          if (insecure) _HttpWarning(text: l.httpWarning),
                        ],
                        if (_step == _Step.credentials) ...[
                          if (ApiClient.isInsecure(_serverUrl)) _HttpWarning(text: l.httpWarning),
                          if (_info?.require2fa ?? false)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(l.server2faNote, style: context.tt.bodySmall),
                            ),
                          TextField(
                            controller: _user,
                            autocorrect: false,
                            autofillHints: const [AutofillHints.username],
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(labelText: l.username, prefixIcon: const Icon(Icons.person_outline), border: const OutlineInputBorder()),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _pass,
                            obscureText: !_showPass,
                            autofillHints: const [AutofillHints.password],
                            textInputAction: TextInputAction.go,
                            onSubmitted: (_) => _login(),
                            decoration: InputDecoration(
                              labelText: l.password,
                              prefixIcon: const Icon(Icons.lock_outline),
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                icon: Icon(_showPass ? Icons.visibility_off : Icons.visibility),
                                tooltip: _showPass ? l.hidePassword : l.showPassword,
                                onPressed: () => setState(() => _showPass = !_showPass),
                              ),
                            ),
                          ),
                        ],
                        if (_step == _Step.totp)
                          TextField(
                            controller: _code,
                            autofocus: true,
                            autocorrect: false,
                            textInputAction: TextInputAction.go,
                            onSubmitted: (_) => _totp(),
                            decoration: InputDecoration(labelText: l.twoFaCodeOrRecovery, prefixIcon: const Icon(Icons.shield_outlined), border: const OutlineInputBorder()),
                          ),
                        if (_step == _Step.totp && _mailNote != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(_mailNote!, style: TextStyle(color: context.cs.error), textAlign: TextAlign.center),
                          ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(_error!, style: TextStyle(color: context.cs.error), textAlign: TextAlign.center),
                          ),
                        const SizedBox(height: 20),
                        FilledButton(
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                          onPressed: _busy ? null : switch (_step) { _Step.server => _checkServer, _Step.credentials => _login, _Step.totp => _totp },
                          child: _busy
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                              : Text(switch (_step) { _Step.server => l.continueLabel, _Step.credentials => l.signIn, _Step.totp => l.verify }),
                        ),
                        if (_step == _Step.totp && _sentTo != null) TextButton(onPressed: _busy ? null : _resend, child: Text(l.twoStepSendAgain)),
                        if (_step != _Step.server)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                      _error = null;
                                      _step = _step == _Step.totp ? _Step.credentials : _Step.server;
                                    }),
                            child: Text(l.back),
                          ),
                      ]),
                    ),
                  ]),
                ),
              );
            }),
          ),
        ]),
      ),
    );
  }
}

/// Logo and name over the picture, with a close button when an account is being added.
class _Brand extends StatelessWidget {
  const _Brand({this.onClose});
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 8, 0),
          child: Row(children: [
            Image.asset('assets/logo.png', width: 44, height: 44, filterQuality: FilterQuality.medium, excludeFromSemantics: true),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'PhotoRack',
                style: context.tt.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontFamily: 'PhotoRackWordmark',
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  shadows: const [Shadow(color: Color(0x66000000), blurRadius: 8)],
                ),
              ),
            ),
            if (onClose != null) CloseButton(color: Colors.white, onPressed: onClose),
          ]),
        ),
      );
}

class _HttpWarning extends StatelessWidget {
  const _HttpWarning({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: context.cs.errorContainer, borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.warning_amber_rounded, color: context.cs.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(color: context.cs.onErrorContainer))),
        ]),
      );
}
