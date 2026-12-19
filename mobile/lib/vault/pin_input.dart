import 'package:material_ui/material_ui.dart';

import '../ui/common.dart';
import 'vault_pin.dart';

/// Numeric keypad with dots for the digits typed so far.
class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.onSubmit, this.enabled = true, this.action});
  final ValueChanged<String> onSubmit;
  final bool enabled;

  /// Text of the confirm key (default OK).
  final String? action;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';

  void _add(String d) {
    if (!widget.enabled || _pin.length >= 16) return;
    setState(() => _pin += d);
  }

  void _back() {
    if (!widget.enabled || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _ok() {
    if (!widget.enabled || _pin.length < vaultMinPinDigits) return;
    final p = _pin;
    setState(() => _pin = '');
    widget.onSubmit(p);
  }

  Widget _key(Widget child, VoidCallback? onTap, {String? label}) => Padding(
        padding: const EdgeInsets.all(6),
        child: SizedBox(
          width: 72,
          height: 64,
          child: Semantics(
            button: true,
            label: label,
            child: InkWell(
              borderRadius: BorderRadius.circular(32),
              onTap: widget.enabled ? onTap : null,
              child: Center(child: child),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final digit = context.tt.headlineSmall;
    Widget d(String n) => _key(Text(n, style: digit), () => _add(n), label: n);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        height: 24,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < (_pin.length < 4 ? 4 : _pin.length); i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 5),
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < _pin.length ? context.cs.primary : null,
                border: Border.all(color: context.cs.outline),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      for (final row in const [
        ['1', '2', '3'],
        ['4', '5', '6'],
        ['7', '8', '9'],
      ])
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final n in row) d(n)]),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _key(const Icon(Icons.backspace_outlined), _back, label: MaterialLocalizations.of(context).deleteButtonTooltip),
        d('0'),
        _key(
          Text(widget.action ?? context.l.ok, style: context.tt.titleMedium?.copyWith(color: _pin.length >= vaultMinPinDigits ? context.cs.primary : context.cs.outline)),
          _ok,
        ),
      ]),
    ]);
  }
}

/// 3x3 dots joined by dragging a finger; reports the dots (0..8, row by row) when lifted.
class PatternPad extends StatefulWidget {
  const PatternPad({super.key, required this.onComplete, this.enabled = true, this.error = false});
  final ValueChanged<List<int>> onComplete;
  final bool enabled;

  /// Shows the last pattern in the error colour.
  final bool error;

  @override
  State<PatternPad> createState() => _PatternPadState();
}

class _PatternPadState extends State<PatternPad> {
  final List<int> _dots = [];
  Offset? _finger;
  static const _size = 260.0;

  Offset _center(int i) {
    const step = _size / 3;
    return Offset(step * (i % 3) + step / 2, step * (i ~/ 3) + step / 2);
  }

  void _hit(Offset p) {
    for (var i = 0; i < 9; i++) {
      if (_dots.contains(i)) continue;
      if ((p - _center(i)).distance < 30) {
        // A dot passed over in a straight line between two others joins too (as on phones).
        if (_dots.isNotEmpty) {
          final a = _dots.last;
          final mid = (a + i) ~/ 2;
          final aligned = (a + i) % 2 == 0 && (a % 3 + i % 3) % 2 == 0 && (a ~/ 3 + i ~/ 3) % 2 == 0;
          if (aligned && !_dots.contains(mid) && mid != a && mid != i) _dots.add(mid);
        }
        _dots.add(i);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.error ? context.cs.error : context.cs.primary;
    return Semantics(
      label: context.l.vaultPatternDraw,
      child: GestureDetector(
        onPanStart: widget.enabled
            ? (e) => setState(() {
                  _dots.clear();
                  _finger = e.localPosition;
                  _hit(e.localPosition);
                })
            : null,
        onPanUpdate: widget.enabled
            ? (e) => setState(() {
                  _finger = e.localPosition;
                  _hit(e.localPosition);
                })
            : null,
        onPanEnd: widget.enabled
            ? (_) {
                final dots = List<int>.of(_dots);
                setState(() {
                  _finger = null;
                  _dots.clear();
                });
                if (dots.isNotEmpty) widget.onComplete(dots);
              }
            : null,
        child: CustomPaint(
          size: const Size(_size, _size),
          painter: _PatternPainter(dots: List.of(_dots), finger: _finger, center: _center, color: color, idle: context.cs.outline),
        ),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  _PatternPainter({required this.dots, required this.finger, required this.center, required this.color, required this.idle});
  final List<int> dots;
  final Offset? finger;
  final Offset Function(int) center;
  final Color color;
  final Color idle;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < dots.length; i++) {
      canvas.drawLine(center(dots[i - 1]), center(dots[i]), line);
    }
    if (dots.isNotEmpty && finger != null) canvas.drawLine(center(dots.last), finger!, line);
    for (var i = 0; i < 9; i++) {
      final on = dots.contains(i);
      canvas.drawCircle(center(i), on ? 12 : 8, Paint()..color = on ? color : idle);
    }
  }

  @override
  bool shouldRepaint(_PatternPainter old) => true;
}

/// The chosen PIN or pattern, ready to be sent ([secret]).
class PinChoice {
  const PinChoice(this.kind, this.secret);
  final PinKind kind;
  final String secret;
}

/// Setting a PIN or pattern: choose the kind, enter it, enter it again.
class PinSetupPage extends StatefulWidget {
  const PinSetupPage({super.key});
  @override
  State<PinSetupPage> createState() => _PinSetupPageState();
}

class _PinSetupPageState extends State<PinSetupPage> {
  PinKind _kind = PinKind.pin;
  String? _first;
  String? _error;
  int _round = 0; // resets the pads

  void _entered(String secret) {
    final l = context.l;
    if (_first == null) {
      setState(() {
        _first = secret;
        _error = null;
        _round++;
      });
      return;
    }
    if (_first != secret) {
      setState(() {
        _first = null;
        _error = l.vaultPinMismatch;
        _round++;
      });
      return;
    }
    Navigator.pop(context, PinChoice(_kind, secret));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final again = _first != null;
    final prompt = switch ((_kind, again)) {
      (PinKind.pin, false) => l.vaultPinEnter,
      (PinKind.pin, true) => l.vaultPinRepeat,
      (PinKind.pattern, false) => l.vaultPatternDraw,
      (PinKind.pattern, true) => l.vaultPatternRepeat,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.vaultPinTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            SegmentedButton<PinKind>(
              segments: [
                ButtonSegment(value: PinKind.pin, icon: const Icon(Icons.pin_outlined), label: Text(l.vaultPinKindPin)),
                ButtonSegment(value: PinKind.pattern, icon: const Icon(Icons.pattern), label: Text(l.vaultPinKindPattern)),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() {
                _kind = s.first;
                _first = null;
                _error = null;
                _round++;
              }),
            ),
            const SizedBox(height: 20),
            Text(prompt, style: context.tt.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(_error ?? l.vaultPinSetupHint, textAlign: TextAlign.center, style: TextStyle(color: _error != null ? context.cs.error : context.cs.onSurfaceVariant)),
            const SizedBox(height: 20),
            if (_kind == PinKind.pin)
              PinPad(key: ValueKey('pin$_round'), onSubmit: _entered, action: l.next)
            else
              PatternPad(
                key: ValueKey('pattern$_round'),
                onComplete: (dots) {
                  if (!validPattern(dots)) {
                    setState(() {
                      _error = l.vaultPatternTooShort;
                      _round++;
                    });
                    return;
                  }
                  _entered(patternSecret(dots));
                },
              ),
          ]),
        ),
      ),
    );
  }
}
