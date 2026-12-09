import 'package:material_ui/material_ui.dart';

import 'vault_session.dart';

/// Keeps Android FLAG_SECURE on while mounted (screenshots blocked, content
/// hidden in the recent-apps switcher).
class SecureScope extends StatefulWidget {
  const SecureScope({super.key, this.enabled = true, required this.child});
  final bool enabled;
  final Widget child;

  @override
  State<SecureScope> createState() => _SecureScopeState();
}

class _SecureScopeState extends State<SecureScope> {
  bool _held = false;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant SecureScope old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.enabled && !_held) {
      _held = true;
      SecureScreen.acquire();
    } else if (!widget.enabled && _held) {
      _held = false;
      SecureScreen.release();
    }
  }

  @override
  void dispose() {
    if (_held) SecureScreen.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
