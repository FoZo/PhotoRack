import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Sign-in captcha of the server (server/internal/auth/pow.go): one number per puzzle whose
/// SHA-256("salt:index:number") starts with [bits] zero bits.
List<int> powNonces(String salt, int bits, int count) {
  final out = <int>[];
  for (var i = 0; i < count; i++) {
    var n = 0;
    while (_zeroBits(sha256.convert(ascii.encode('$salt:$i:$n')).bytes) < bits) {
      n++;
    }
    out.add(n);
  }
  return out;
}

int _zeroBits(List<int> h) {
  final v = (h[0] << 24) | (h[1] << 16) | (h[2] << 8) | h[3];
  return 32 - v.bitLength;
}

List<int> _run((String, int, int) a) => powNonces(a.$1, a.$2, a.$3);

/// Solves the challenge of a 428 answer off the UI thread; null when it makes no sense.
Future<Map<String, dynamic>?> solveCaptcha(Object? challenge) async {
  if (challenge is! Map) return null;
  final salt = challenge['salt'], bits = challenge['bits'], count = challenge['count'];
  if (salt is! String || bits is! int || count is! int || bits > 24 || count > 64) return null;
  final nonces = await compute(_run, (salt, bits, count));
  return {...challenge.cast<String, dynamic>(), 'nonces': nonces};
}
