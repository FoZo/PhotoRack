import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/pow.dart';

void main() {
  // Same vector as server/internal/auth/pow_test.go.
  test('finds the numbers the server expects', () async {
    expect(powNonces('photorack-vector', 12, 3), [5216, 721, 678]);
    final a = await solveCaptcha({'salt': 'photorack-vector', 'bits': 12, 'count': 3, 'expires': 5, 'sig': 's'});
    expect(a!['nonces'], [5216, 721, 678]);
    expect(a['sig'], 's');
    expect(a['expires'], 5);
  });

  test('refuses a challenge that makes no sense', () async {
    expect(await solveCaptcha(null), isNull);
    expect(await solveCaptcha({'salt': 'x', 'bits': 40, 'count': 1}), isNull);
  });
}
