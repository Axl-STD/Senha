// Golden tests del motor criptográfico: las contraseñas generadas NO pueden
// cambiar nunca (los usuarios las regeneran a partir de los mismos datos).
// Valores grabados con la implementación original (package:cryptography
// Pbkdf2 600k iteraciones) antes de optimizar PBKDF2.
import 'package:flutter_test/flutter_test.dart';
import 'package:senha/core/crypto_engine.dart';

class _Case {
  const _Case(this.master, this.pin, this.site, this.email, this.profile, this.version);
  final String master, pin, site, email;
  final OutputProfile profile;
  final int version;
}

const _cases = <_Case>[
  _Case('correct horse battery', '1234', 'github.com', 'me@example.com', OutputProfile.standard, 1),
  _Case('correct horse battery', '1234', 'github.com', 'me@example.com', OutputProfile.complex, 3),
  _Case('correct horse battery', '1234', 'github.com', 'me@example.com', OutputProfile.legacy, 1),
  _Case('contraseña Ñandú café 🔐🦊', '9876', 'banco.es', 'josé@correo.es', OutputProfile.standard, 3),
  // Secreto codificado > 64 bytes: HMAC debe hashear la clave antes de usarla
  _Case('this-is-a-very-long-master-password-that-exceeds-the-sha256-block-size-for-sure!!', '12345678901234567890', 'example.org', 'a@b.c', OutputProfile.complex, 1),
  _Case('Mixed Case Master', '0000', '  GitHub.COM  ', '  Me@Example.COM ', OutputProfile.standard, 1),
];

const _expected = <String>[
  r'L,sXS_ZIC5^Z?#eJ%3%c' '\u0000[50159C]',
  r'eR[LCWhr)ohhm0KLM_-RdP^R{v4:bu&z{2D)up)Eg,<q-12bS_l&iKg6S,^Kx,4b' '\u0000[85C2DF]',
  r'hnbpuVBg' '\u0000[50159C]',
  r'&A&5!ZMe4$c2U2Q8tq>4' '\u0000[9EB11B]',
  r'?ep_URNf>vB@J^yZIP&os5pFb2.v2b,mjY.}-@X9-9rD3X8HYkjMH=8zMhsAFETy' '\u0000[41B844]',
  r'4]d12kN0[=L7g>jH>&<*' '\u0000[50159C]',
];

const _expectedWitness = <String>[
  '[50159C]', '[5246AD]', '[------]', '[9EB11B]',
];

void main() {
  test('derive produce exactamente las contraseñas grabadas', () async {
    final out = <String>[];
    for (final c in _cases) {
      final d = await CryptoEngine.derive(
        masterPassword: c.master,
        pin:            c.pin,
        site:           c.site,
        email:          c.email,
        profile:        c.profile,
        version:        c.version,
      );
      out.add('${d.password}\u0000${d.witnessId}');
    }
    expect(out, _expected);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('computeWitnessId produce los IDs grabados', () async {
    final out = [
      await CryptoEngine.computeWitnessId('github.com', 'me@example.com'),
      await CryptoEngine.computeWitnessId('GitHub.com ', ' me@example.com', 2),
      await CryptoEngine.computeWitnessId('', ''),
      await CryptoEngine.computeWitnessId('banco.es', 'josé@correo.es', 3),
    ];
    expect(out, _expectedWitness);
  });
}
