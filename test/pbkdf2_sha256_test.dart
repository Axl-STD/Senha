import 'dart:convert';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senha/core/pbkdf2_sha256.dart';

String _hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

Future<List<int>> _reference(List<int> pw, List<int> salt, int it, int dkLen) async {
  final k = await Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: it, bits: dkLen * 8)
      .deriveKey(secretKey: SecretKey(pw), nonce: salt);
  return k.extractBytes();
}

void main() {
  // Vectores de RFC 7914 §11 (PBKDF2-HMAC-SHA256)
  test('RFC 7914: passwd / salt / c=1', () {
    final out = pbkdf2HmacSha256(utf8.encode('passwd'), utf8.encode('salt'), 1, 64);
    expect(_hex(out),
        '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc'
        '49ca9cccf179b645991664b39d77ef317c71b845b1e30bd509112041d3a19783');
  });

  test('RFC 7914: Password / NaCl / c=80000 (paralelo)', () async {
    final out = await pbkdf2HmacSha256Parallel(utf8.encode('Password'), utf8.encode('NaCl'), 80000, 64);
    expect(_hex(out),
        '4ddcd8f60b98be21830cee5ef22701f9641a4418d04c0414aeff08876b34ab56'
        'a1d425a1225833549adb841b51c9b3176a272bdebba1d078478f62b397f33c8d');
  });

  test('coincide con package:cryptography (claves cortas, 64 y >64 bytes)', () async {
    for (final pwLen in [0, 1, 32, 63, 64, 65, 200]) {
      final pw   = Uint8List.fromList(List.generate(pwLen, (i) => (i * 31 + 7) & 0xFF));
      final salt = Uint8List.fromList(List.generate(pwLen % 90 + 3, (i) => (i * 17 + 1) & 0xFF));
      for (final dk in [20, 32, 64, 100]) {
        final expected = await _reference(pw, salt, 1000, dk);
        expect(pbkdf2HmacSha256(pw, salt, 1000, dk), expected, reason: 'pw=$pwLen dk=$dk');
        expect(await pbkdf2HmacSha256Parallel(pw, salt, 1000, dk), expected, reason: 'par pw=$pwLen dk=$dk');
      }
    }
  });
}
