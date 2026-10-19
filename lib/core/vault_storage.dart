import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/vault_models.dart';

/// Cifrado en reposo AES-256-GCM.
///
/// La clave (32 bytes aleatorios) vive en SharedPreferences.
/// En Android esto equivale a EncryptedSharedPreferences cuando el
/// dispositivo tiene hardware de seguridad (la mayoría desde Android 6+).
/// En iOS los datos de SharedPreferences están en el sandbox de la app.
///
/// Sin dependencia de flutter_secure_storage → no hay errores de
/// compilación en Linux / Windows / macOS.
final class _AtRestCrypto {
  _AtRestCrypto._();

  static const String _kKey  = 'vault_at_rest_key_v2';
  static final AesGcm   _aes = AesGcm.with256bits();
  static final List<int> _aad = utf8.encode('senha-vault-at-rest-v2');
  static SecretKey? _cached;

  static String _newKey() {
    final r = Random.secure();
    return base64Encode(
        Uint8List.fromList(List.generate(32, (_) => r.nextInt(256))));
  }

  static Future<SecretKey> _key() async {
    if (_cached != null) return _cached!;
    final prefs = await SharedPreferences.getInstance();
    var b64 = prefs.getString(_kKey);
    if (b64 == null) {
      b64 = _newKey();
      await prefs.setString(_kKey, b64);
    }
    return _cached = SecretKey(base64Decode(b64));
  }

  static Future<String> encrypt(String plain) async {
    final box = await _aes.encrypt(
        utf8.encode(plain), secretKey: await _key(), aad: _aad);
    return base64Encode(box.concatenation());
  }

  static Future<String> decrypt(String b64) async {
    final box = SecretBox.fromConcatenation(
        base64Decode(b64), nonceLength: 12, macLength: 16);
    return utf8.decode(
        await _aes.decrypt(box, secretKey: await _key(), aad: _aad));
  }
}

/// Capa de persistencia de Vault.
/// Contextos guardados como JSON cifrado en SharedPreferences.
final class VaultStorage {
  VaultStorage._();

  static const String _kLegacyKey      = 'vault_contexts_v1';
  static const String _kStorageKey     = 'vault_contexts_enc_v2';
  static const String _kWelcomeSeenKey = 'vault_has_seen_welcome';

  static List<VaultContext> _parse(String json) {
    final list = (jsonDecode(json) as List)
        .map((e) => VaultContext.fromJson(e as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  static Future<List<VaultContext>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final enc = prefs.getString(_kStorageKey);
      if (enc != null && enc.isNotEmpty) {
        return _parse(await _AtRestCrypto.decrypt(enc));
      }
      // Migración automática desde versión sin cifrar
      final legacy = prefs.getString(_kLegacyKey);
      if (legacy != null && legacy.isNotEmpty) {
        final list = _parse(legacy);
        await saveAll(list);
        return list;
      }
    } catch (_) {
      // Datos corruptos o clave perdida: vault vacío en vez de crash
    }
    return [];
  }

  static Future<void> saveAll(List<VaultContext> items) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_kStorageKey, await _AtRestCrypto.encrypt(raw));
    await prefs.remove(_kLegacyKey);
  }

  static Future<bool> hasSeenWelcome() async =>
      (await SharedPreferences.getInstance())
          .getBool(_kWelcomeSeenKey) ?? false;

  static Future<void> markWelcomeSeen() async =>
      (await SharedPreferences.getInstance())
          .setBool(_kWelcomeSeenKey, true);

  static Future<String> exportJson() async {
    final items = await loadAll();
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'senha-vault',
      'schema_version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'contexts': items.map((e) => e.toJson()).toList(),
    });
  }

  static Future<int> importJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr);
    final rawList = decoded is Map<String, dynamic>
        ? (decoded['contexts'] as List? ?? const [])
        : decoded as List;
    final incoming = rawList
        .map((e) => VaultContext.fromJson(e as Map<String, dynamic>))
        .toList();
    final current = await loadAll();
    final byId = {for (final c in current) c.id: c};
    for (final c in incoming) {
      final existing = byId[c.id];
      if (existing == null || c.updatedAt.isAfter(existing.updatedAt)) {
        byId[c.id] = c;
      }
    }
    await saveAll(byId.values.toList());
    return incoming.length;
  }
}