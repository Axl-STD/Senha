import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/vault_models.dart';

/// Dónde vive la clave del Vault. Interfaz mínima para poder inyectar un
/// almacén falso en los tests de [resolveVaultKey].
abstract interface class VaultKeyStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// Almacén seguro del sistema: Keychain (iOS/macOS), Keystore (Android),
/// libsecret (Linux) y DPAPI (Windows).
final class _SystemKeyStore implements VaultKeyStore {
  const _SystemKeyStore();

  static const _storage = FlutterSecureStorage(
    // first_unlock: legible tras el primer desbloqueo y migra con la copia
    // cifrada a un iPhone/Mac nuevo (con *_this_device el Vault se perdería).
    // El plugin usa este valor también al LEER: no cambiarlo tras publicar,
    // o la clave guardada dejaría de encontrarse.
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
    mOptions: MacOsOptions(accessibility: KeychainAccessibility.first_unlock),
    // Por defecto el plugin BORRA todo ante un error de clave: aquí eso
    // dejaría el Vault ilegible, así que se prefiere que lance y caer a prefs
    aOptions: AndroidOptions(resetOnError: false),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
}

const String _kAtRestKey = 'vault_at_rest_key_v2';

String _newKey() {
  final r = Random.secure();
  return base64Encode(
      Uint8List.fromList(List.generate(32, (_) => r.nextInt(256))));
}

/// Devuelve la clave del Vault (base64) migrándola sin pérdida de datos
/// desde SharedPreferences al almacén seguro:
///
/// - Si prefs aún tiene clave, esa es la que cifró los datos: se copia al
///   almacén seguro, se relee para verificar y solo entonces se borra de prefs.
/// - Si el almacén seguro falla (Linux sin keyring, web…), se usa prefs
///   como antes y no se borra nada.
/// - Nunca se genera una clave nueva si ya hay datos cifrados guardados:
///   los volvería ilegibles. En ese caso lanza [StateError].
@visibleForTesting
Future<String> resolveVaultKey(
    VaultKeyStore secure, SharedPreferences prefs) async {
  final inPrefs = prefs.getString(_kAtRestKey);

  String? inSecure;
  try {
    inSecure = await secure.read(_kAtRestKey);
  } catch (_) {
    // Almacén seguro no disponible: comportamiento anterior
    return inPrefs ?? await _newPrefsKey(prefs);
  }

  if (inPrefs != null) {
    try {
      if (inSecure != inPrefs) await secure.write(_kAtRestKey, inPrefs);
      if (await secure.read(_kAtRestKey) == inPrefs) {
        await prefs.remove(_kAtRestKey);
      }
    } catch (_) {
      // Migración fallida: la clave sigue en prefs y se reintenta al abrir
    }
    return inPrefs;
  }

  if (inSecure != null) return inSecure;

  // Sin clave en ningún sitio: solo se crea si no hay datos que perder
  _assertNoEncryptedData(prefs);
  final fresh = _newKey();
  try {
    await secure.write(_kAtRestKey, fresh);
    if (await secure.read(_kAtRestKey) == fresh) return fresh;
  } catch (_) {
    // Cae a prefs abajo
  }
  await prefs.setString(_kAtRestKey, fresh);
  return fresh;
}

Future<String> _newPrefsKey(SharedPreferences prefs) async {
  _assertNoEncryptedData(prefs);
  final fresh = _newKey();
  await prefs.setString(_kAtRestKey, fresh);
  return fresh;
}

void _assertNoEncryptedData(SharedPreferences prefs) {
  final enc = prefs.getString(VaultStorage._kStorageKey);
  if (enc != null && enc.isNotEmpty) {
    throw StateError('Vault cifrado sin clave: no se genera una nueva');
  }
}

/// Cifrado en reposo AES-256-GCM.
///
/// La clave (32 bytes aleatorios) vive en el almacén seguro del sistema
/// (ver [resolveVaultKey]); los datos cifrados siguen en SharedPreferences.
/// Si el almacén seguro no está disponible la clave queda en
/// SharedPreferences sin cifrar, que solo protege frente a lecturas casuales.
final class _AtRestCrypto {
  _AtRestCrypto._();

  static final AesGcm   _aes = AesGcm.with256bits();
  static final List<int> _aad = utf8.encode('senha-vault-at-rest-v2');
  static VaultKeyStore _store = const _SystemKeyStore();

  // Future compartido: dos llamadas simultáneas sin clave generarían dos
  // claves distintas y la segunda pisaría a la primera. Si falla, se olvida
  // para reintentar en la siguiente llamada.
  static Future<SecretKey>? _pending;

  static Future<SecretKey> _key() =>
      _pending ??= _resolve().catchError((Object e, StackTrace st) {
        _pending = null;
        Error.throwWithStackTrace(e, st);
      });

  static Future<SecretKey> _resolve() async => SecretKey(base64Decode(
      await resolveVaultKey(_store, await SharedPreferences.getInstance())));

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

  /// Sustituye el almacén de la clave y olvida la clave en memoria.
  @visibleForTesting
  static set debugKeyStore(VaultKeyStore store) {
    _AtRestCrypto._store   = store;
    _AtRestCrypto._pending = null;
  }

  static List<VaultContext> _parse(String json) {
    final list = (jsonDecode(json) as List)
        .map((e) => VaultContext.fromJson(e as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  static Future<List<VaultContext>> loadAll() async {
    try {
      return await loadAllStrict();
    } catch (_) {
      // Datos corruptos o clave perdida: vault vacío en vez de crash
      return [];
    }
  }

  /// Igual que [loadAll] pero lanza si hay datos guardados que no se pueden
  /// leer. La importación lo usa para no sobrescribir un Vault que existe
  /// pero no se pudo descifrar.
  static Future<List<VaultContext>> loadAllStrict() async {
    final prefs = await SharedPreferences.getInstance();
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

  /// Contextos de un JSON exportado (formato con `contexts` o lista plana).
  static List<VaultContext> parseExport(String jsonStr) {
    final decoded = jsonDecode(jsonStr);
    final rawList = decoded is Map<String, dynamic>
        ? (decoded['contexts'] as List? ?? const [])
        : decoded as List;
    return rawList
        .map((e) => VaultContext.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Fusiona [incoming] sobre [current] (función pura).
  ///
  /// Dos contextos son el mismo si comparten id O clave natural
  /// (site + email normalizados + versión): así el mismo sitio guardado en
  /// el móvil y en el PC (ids distintos) no se duplica. En conflicto gana el
  /// `updatedAt` más reciente; se conservan el id del existente y el
  /// `createdAt` más antiguo.
  static VaultMergeResult mergeContexts(
    List<VaultContext> current,
    List<VaultContext> incoming,
  ) {
    final result = List<VaultContext>.of(current);
    final byId   = <String, int>{};
    final byKey  = <(String, String, int), int>{};
    for (var i = 0; i < result.length; i++) {
      byId[result[i].id] = i;
      byKey[_naturalKey(result[i])] ??= i;
    }

    var added = 0, updated = 0, unchanged = 0;
    for (final c in incoming) {
      final idx = byId[c.id] ?? byKey[_naturalKey(c)];
      if (idx == null) {
        byId[c.id] = result.length;
        byKey[_naturalKey(c)] ??= result.length;
        result.add(c);
        added++;
        continue;
      }
      final e       = result[idx];
      final created = c.createdAt.isBefore(e.createdAt) ? c.createdAt : e.createdAt;
      if (c.updatedAt.isAfter(e.updatedAt)) {
        // La actualización puede cambiar site/email/versión: el índice por
        // clave natural debe dejar de apuntar aquí con la clave vieja
        final oldKey = _naturalKey(e);
        if (byKey[oldKey] == idx) byKey.remove(oldKey);
        result[idx] = VaultContext(
          id:        e.id,
          site:      c.site,
          email:     c.email,
          version:   c.version,
          name:      c.name,
          createdAt: created,
          updatedAt: c.updatedAt,
        );
        byKey[_naturalKey(result[idx])] ??= idx;
        updated++;
      } else {
        if (created != e.createdAt) {
          result[idx] = VaultContext(
            id: e.id, site: e.site, email: e.email, version: e.version,
            name: e.name, createdAt: created, updatedAt: e.updatedAt,
          );
        }
        unchanged++;
      }
    }
    return VaultMergeResult(result, added: added, updated: updated, unchanged: unchanged);
  }

  static (String, String, int) _naturalKey(VaultContext c) =>
      (c.site.trim().toLowerCase(), c.email.trim().toLowerCase(), c.version);

  /// Sustituye todo el Vault local por [incoming].
  static Future<void> replaceAll(List<VaultContext> incoming) => saveAll(incoming);
}

/// Resultado de [VaultStorage.mergeContexts].
final class VaultMergeResult {
  const VaultMergeResult(
    this.contexts, {
    required this.added,
    required this.updated,
    required this.unchanged,
  });

  final List<VaultContext> contexts;
  final int added;
  final int updated;
  final int unchanged;
}
