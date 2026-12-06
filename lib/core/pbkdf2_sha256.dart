import 'dart:isolate';
import 'dart:typed_data';

/// PBKDF2-HMAC-SHA256 (RFC 8018) en Dart puro, optimizado para plataformas
/// nativas (VM/AOT):
///  - SHA-256 propio sobre Uint32List, sin allocations dentro del bucle.
///  - Estados ipad/opad de HMAC precalculados una sola vez: cada iteración
///    cuesta 2 compresiones SHA-256 (no 4 como en una HMAC ingenua).
///  - Cada bloque de salida T_i es independiente → se calculan en paralelo,
///    uno por isolate ([pbkdf2HmacSha256Parallel]).
///
/// No usar en web: en dart2js los enteros son doubles y esto sería lentísimo;
/// allí se usa WebCrypto vía package:cryptography.

const int _mask = 0xFFFFFFFF;

final Uint32List _iv = Uint32List.fromList(const [
  0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
  0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
]);

final Uint32List _k = Uint32List.fromList(const [
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
]);

@pragma('vm:prefer-inline')
int _rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & _mask;

/// Comprime un bloque sobre el estado [h]. [w] trae los 16 primeros words
/// cargados; las posiciones 16..63 se sobrescriben (schedule).
void _compress(Uint32List h, Uint32List w) {
  for (var i = 16; i < 64; i++) {
    final x  = w[i - 15];
    final y  = w[i - 2];
    final s0 = _rotr(x, 7) ^ _rotr(x, 18) ^ (x >> 3);
    final s1 = _rotr(y, 17) ^ _rotr(y, 19) ^ (y >> 10);
    w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & _mask;
  }

  var a = h[0], b = h[1], c = h[2], d = h[3];
  var e = h[4], f = h[5], g = h[6], hh = h[7];

  for (var i = 0; i < 64; i++) {
    final s1  = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
    final ch  = (e & f) ^ ((~e) & g);
    final t1  = (hh + s1 + ch + _k[i] + w[i]) & _mask;
    final s0  = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
    final maj = (a & b) ^ (a & c) ^ (b & c);
    final t2  = (s0 + maj) & _mask;
    hh = g;
    g  = f;
    f  = e;
    e  = (d + t1) & _mask;
    d  = c;
    c  = b;
    b  = a;
    a  = (t1 + t2) & _mask;
  }

  h[0] = (h[0] + a)  & _mask;
  h[1] = (h[1] + b)  & _mask;
  h[2] = (h[2] + c)  & _mask;
  h[3] = (h[3] + d)  & _mask;
  h[4] = (h[4] + e)  & _mask;
  h[5] = (h[5] + f)  & _mask;
  h[6] = (h[6] + g)  & _mask;
  h[7] = (h[7] + hh) & _mask;
}

/// SHA-256 de [msg] continuando desde [state], que ya procesó [prefixLen]
/// bytes (0 o 64). Solo se usa en la preparación, no en el bucle caliente.
Uint32List _digest(Uint32List state, int prefixLen, List<int> msg) {
  final h      = Uint32List.fromList(state);
  final padLen = ((msg.length + 9 + 63) ~/ 64) * 64;
  final buf    = Uint8List(padLen)..setAll(0, msg);
  buf[msg.length] = 0x80;
  final bitLen = (prefixLen + msg.length) * 8;
  for (var i = 0; i < 8; i++) {
    buf[padLen - 1 - i] = (bitLen >> (8 * i)) & 0xFF;
  }
  final w = Uint32List(64);
  for (var off = 0; off < padLen; off += 64) {
    _loadBlock(w, buf, off);
    _compress(h, w);
  }
  return h;
}

void _loadBlock(Uint32List w, List<int> bytes, int off) {
  for (var i = 0; i < 16; i++) {
    final j = off + i * 4;
    w[i] = (bytes[j] << 24) | (bytes[j + 1] << 16) | (bytes[j + 2] << 8) | bytes[j + 3];
  }
}

Uint8List _wordsToBytes(Uint32List words) {
  final out = Uint8List(words.length * 4);
  for (var i = 0; i < words.length; i++) {
    out[i * 4]     = words[i] >> 24;
    out[i * 4 + 1] = (words[i] >> 16) & 0xFF;
    out[i * 4 + 2] = (words[i] >> 8) & 0xFF;
    out[i * 4 + 3] = words[i] & 0xFF;
  }
  return out;
}

/// Calcula el bloque T_[blockIndex] (1-based) de PBKDF2-HMAC-SHA256: 32 bytes.
Uint8List pbkdf2HmacSha256Block(
  List<int> password,
  List<int> salt,
  int iterations,
  int blockIndex,
) {
  // HMAC: claves > 64 bytes se reemplazan por su hash
  final key = password.length > 64 ? _wordsToBytes(_digest(_iv, 0, password)) : password;

  final w     = Uint32List(64);
  final ipad  = Uint8List(64)..setAll(0, key);
  final opad  = Uint8List(64)..setAll(0, key);
  for (var i = 0; i < 64; i++) {
    ipad[i] ^= 0x36;
    opad[i] ^= 0x5c;
  }
  final inner = Uint32List.fromList(_iv);
  final outer = Uint32List.fromList(_iv);
  _loadBlock(w, ipad, 0);
  _compress(inner, w);
  _loadBlock(w, opad, 0);
  _compress(outer, w);

  // U1 = HMAC(P, S || INT_32_BE(i))
  final saltBlock = Uint8List(salt.length + 4)..setAll(0, salt);
  saltBlock[salt.length]     = (blockIndex >> 24) & 0xFF;
  saltBlock[salt.length + 1] = (blockIndex >> 16) & 0xFF;
  saltBlock[salt.length + 2] = (blockIndex >> 8) & 0xFF;
  saltBlock[salt.length + 3] = blockIndex & 0xFF;
  final u = _digest(outer, 64, _wordsToBytes(_digest(inner, 64, saltBlock)));
  final t = Uint32List.fromList(u);

  // U_j = HMAC(P, U_{j-1}): mensaje de 32 bytes → un único bloque con
  // padding fijo (0x80, longitud total (64 + 32) * 8 = 768 bits).
  final st = Uint32List(8);
  for (var j = 1; j < iterations; j++) {
    st.setRange(0, 8, inner);
    for (var k = 0; k < 8; k++) {
      w[k] = u[k];
    }
    w[8] = 0x80000000;
    w[9] = 0; w[10] = 0; w[11] = 0; w[12] = 0; w[13] = 0; w[14] = 0;
    w[15] = 768;
    _compress(st, w);

    for (var k = 0; k < 8; k++) {
      w[k] = st[k];
    }
    w[8] = 0x80000000;
    w[9] = 0; w[10] = 0; w[11] = 0; w[12] = 0; w[13] = 0; w[14] = 0;
    w[15] = 768;
    st.setRange(0, 8, outer);
    _compress(st, w);

    for (var k = 0; k < 8; k++) {
      u[k] = st[k];
      t[k] ^= st[k];
    }
  }
  return _wordsToBytes(t);
}

/// PBKDF2-HMAC-SHA256 secuencial (mismo isolate).
Uint8List pbkdf2HmacSha256(List<int> password, List<int> salt, int iterations, int dkLen) {
  final blocks = (dkLen + 31) ~/ 32;
  final out    = BytesBuilder(copy: false);
  for (var i = 1; i <= blocks; i++) {
    out.add(pbkdf2HmacSha256Block(password, salt, iterations, i));
  }
  return Uint8List.sublistView(out.takeBytes(), 0, dkLen);
}

/// PBKDF2-HMAC-SHA256 con un isolate por bloque de salida (solo nativo).
Future<Uint8List> pbkdf2HmacSha256Parallel(
  List<int> password,
  List<int> salt,
  int iterations,
  int dkLen,
) async {
  final pw     = Uint8List.fromList(password);
  final s      = Uint8List.fromList(salt);
  final blocks = (dkLen + 31) ~/ 32;
  final parts  = await Future.wait([
    for (var i = 1; i <= blocks; i++)
      Isolate.run(() => pbkdf2HmacSha256Block(pw, s, iterations, i)),
  ]);
  final out = BytesBuilder(copy: false);
  parts.forEach(out.add);
  return Uint8List.sublistView(out.takeBytes(), 0, dkLen);
}
