import 'dart:convert';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'pbkdf2_sha256.dart';

/// Output profile for password generation.
enum OutputProfile {
  standard,   // 20 chars — símbolos + alfanumérico (perfil principal)
  complex,    // 64 chars — conjunto completo, máxima entropía
  legacy,     // 8 chars  — alfanumérico solo, para sitios viejos
}

/// Result of a password derivation operation.
final class DerivedPassword {
  const DerivedPassword({
    required this.password,
    required this.witnessId,
    required this.profile,
  });

  final String password;
  final String witnessId; // e.g. "[a1b2]"
  final OutputProfile profile;
}

/// The core cryptographic engine.
///
/// Formula: Hash = PBKDF2(Secret: master + pin, Salt: site + email)
///
/// All operations are pure / stateless. No data is ever persisted.
final class CryptoEngine {
  CryptoEngine._();

  // PBKDF2 iterations — OWASP 2024 recommendation for SHA-256
  static const int _kIterations = 600000;
  static const int _kKeyLength  = 64; // bytes → gives ~86 Base64 chars

  // Character pools for profile output
  static const String _kPoolSymbols    = r'!@#$%^&*()-_=+[]{}|;:,.<>?';
  static const String _kPoolUppercase  = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String _kPoolLowercase  = 'abcdefghijklmnopqrstuvwxyz';
  static const String _kPoolDigits     = '0123456789';
  static const String _kPoolAlphaNum   = _kPoolUppercase + _kPoolLowercase + _kPoolDigits;
  static const String _kPoolFull       = _kPoolUppercase + _kPoolLowercase + _kPoolDigits + _kPoolSymbols;

  // ─── Public API ──────────────────────────────────────────────────────────

  /// Derives a password asynchronously.
  ///
  /// [masterPassword] and [pin] are the secret inputs.
  /// [site] and [email] form the public salt (context).
  static Future<DerivedPassword> derive({
    required String masterPassword,
    required String pin,
    required String site,
    required String email,
    required OutputProfile profile,
    int version = 1,
  }) async {
    // Normalize context (public salt)
    final normalizedSite  = site.trim().toLowerCase();
    final normalizedEmail = email.trim().toLowerCase();

    // Secret y salt con separación por longitud para evitar colisiones de
    // concatenación (ej: master="ab"+pin="c" vs master="a"+pin="bc").
    final secretStr = _encodeFields([masterPassword, pin]);
    final saltStr    = _encodeFields([normalizedSite, normalizedEmail, 'v$version']);

    // PBKDF2 fuera del hilo de UI (isolates en nativo, WebCrypto en web)
    final rawHash = await _pbkdf2(
      secret: secretStr,
      salt: saltStr,
    );

    // Encode to Base64 (URL-safe, no padding) → ~86 chars
    final encoded = base64UrlEncode(rawHash).replaceAll('=', '');

    // Build the witness ID independently (SHA-256 of site+email only)
    final witnessId = await _computeWitnessId(saltStr);

    // Apply profile transformation
    final password = _applyProfile(rawHash, encoded, profile);

    return DerivedPassword(
      password: password,
      witnessId: witnessId,
      profile: profile,
    );
  }

  /// Computes only the witness ID (fast, no heavy KDF).
  /// Used to update the UI reactively as the user types site/email.
  static Future<String> computeWitnessId(String site, String email, [int version = 1]) async {
    final normalizedSite  = site.trim().toLowerCase();
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedSite.isEmpty && normalizedEmail.isEmpty) return '[------]';
    final saltStr = _encodeFields([normalizedSite, normalizedEmail, 'v$version']);
    return _computeWitnessId(saltStr);
  }

  // ─── Private helpers ─────────────────────────────────────────────────────

  /// Codifica una lista de campos con prefijo de longitud (uint32 + '|') para
  /// que la concatenación resultante sea inyectiva: dos listas de campos
  /// distintas nunca producen la misma cadena codificada, incluso si algún
  /// campo contiene el separador. Esto evita colisiones tipo
  /// ("ab","c") == ("a","bc") en el secreto o en la sal.
  static String _encodeFields(List<String> fields) {
    final buf = StringBuffer();
    for (final f in fields) {
      buf.write(f.length);
      buf.write('|');
      buf.write(f);
      buf.write(';');
    }
    return buf.toString();
  }

  static Future<Uint8List> _pbkdf2({
    required String secret,
    required String salt,
  }) async {
    // Nativo: implementación propia optimizada, un isolate por bloque de
    // salida. Produce exactamente los mismos bytes (ver crypto_golden_test).
    if (!kIsWeb) {
      return pbkdf2HmacSha256Parallel(
        utf8.encode(secret),
        utf8.encode(salt),
        _kIterations,
        _kKeyLength,
      );
    }

    // Web: package:cryptography usa WebCrypto (nativo del navegador)
    final algorithm = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: _kIterations,
      bits: _kKeyLength * 8,
    );

    final secretKey = await algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(secret)),
      nonce: utf8.encode(salt),
    );

    return Uint8List.fromList(await secretKey.extractBytes());
  }

  static Future<String> _computeWitnessId(String saltStr) async {
    if (saltStr.isEmpty) return '[------]';

    final sha256    = Sha256();
    final hash      = await sha256.hash(utf8.encode(saltStr));
    // 3 bytes (24 bits, ~16.7M valores) en lugar de 2 (16 bits, 65536
    // valores) para reducir drásticamente la probabilidad de colisión
    // entre sitios/emails distintos (paradoja del cumpleaños: con 2 bytes
    // ya hay >50% de choque a partir de ~300 combinaciones).
    final hexBytes  = hash.bytes.take(3).map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    return '[${hexBytes.toUpperCase()}]';
  }

  static String _applyProfile(
    Uint8List rawHash,
    String encoded,
    OutputProfile profile,
  ) {
    switch (profile) {
      case OutputProfile.legacy:
        // 8 chars, alfanumérico solo — sitios con restricciones antiguas
        return _mapToCharset(rawHash, _kPoolAlphaNum, 8);

      case OutputProfile.standard:
        // 20 chars, con símbolos — perfil principal, compatible con la mayoría de sitios
        return _mapToCharsetWithRequirements(rawHash, 20);

      case OutputProfile.complex:
        // 64 chars, conjunto completo — máxima entropía
        return _mapToCharsetWithRequirements(rawHash, 64);
    }
  }

  /// Maps raw hash bytes to a charset, ensuring uniform distribution.
  static String _mapToCharset(Uint8List bytes, String charset, int length) {
    final result = StringBuffer();
    for (int i = 0; i < length; i++) {
      // Use modulo bias reduction via two-byte window
      final idx = ((bytes[i % bytes.length] << 8) | bytes[(i + 1) % bytes.length]) % charset.length;
      result.write(charset[idx]);
    }
    return result.toString();
  }

  /// Maps to full charset and guarantees at least one of each required type.
  static String _mapToCharsetWithRequirements(Uint8List bytes, int length) {
    final chars = List<String>.generate(length, (i) {
      final idx = ((bytes[i % bytes.length] << 8) | bytes[(i + 1) % bytes.length]) % _kPoolFull.length;
      return _kPoolFull[idx];
    });

    // Guarantee at least one of each required category using deterministic positions
    // (positions derived from the hash itself to maintain determinism)
    final posUpper  = bytes[4]  % length;
    final posLower  = bytes[5]  % length;
    final posDigit  = bytes[6]  % length;
    final posSymbol = bytes[7]  % length;

    chars[posUpper]  = _kPoolUppercase[bytes[8]  % _kPoolUppercase.length];
    chars[posLower]  = _kPoolLowercase[bytes[9]  % _kPoolLowercase.length];
    chars[posDigit]  = _kPoolDigits[bytes[10]    % _kPoolDigits.length];
    chars[posSymbol] = _kPoolSymbols[bytes[11]   % _kPoolSymbols.length];

    return chars.join();
  }
}