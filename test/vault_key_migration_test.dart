import 'package:flutter_test/flutter_test.dart';
import 'package:senha/core/vault_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Almacén seguro falso: en memoria, o roto (lanza en todo).
class _FakeStore implements VaultKeyStore {
  _FakeStore({this.broken = false, this.dropWrites = false});
  final bool broken;
  final bool dropWrites; // simula escrituras que "funcionan" pero no persisten
  final Map<String, String> data = {};

  @override
  Future<String?> read(String key) async {
    if (broken) throw Exception('sin keyring');
    return data[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (broken) throw Exception('sin keyring');
    if (!dropWrites) data[key] = value;
  }
}

const _k = 'vault_at_rest_key_v2';
const _enc = 'vault_contexts_enc_v2';

Future<SharedPreferences> _prefs(Map<String, Object> v) async {
  SharedPreferences.setMockInitialValues(v);
  return SharedPreferences.getInstance();
}

void main() {
  test('migra la clave de prefs al almacén seguro y la borra de prefs', () async {
    final prefs = await _prefs({_k: 'OLD', _enc: 'datos'});
    final store = _FakeStore();
    expect(await resolveVaultKey(store, prefs), 'OLD');
    expect(store.data[_k], 'OLD');
    expect(prefs.getString(_k), isNull);
    // Siguiente arranque: se lee del almacén seguro
    expect(await resolveVaultKey(store, prefs), 'OLD');
  });

  test('si la verificación falla, no borra la clave de prefs', () async {
    final prefs = await _prefs({_k: 'OLD', _enc: 'datos'});
    expect(await resolveVaultKey(_FakeStore(dropWrites: true), prefs), 'OLD');
    expect(prefs.getString(_k), 'OLD');
  });

  test('almacén seguro roto: usa prefs y no borra nada', () async {
    final prefs = await _prefs({_k: 'OLD', _enc: 'datos'});
    expect(await resolveVaultKey(_FakeStore(broken: true), prefs), 'OLD');
    expect(prefs.getString(_k), 'OLD');
    expect(prefs.getString(_enc), 'datos');
  });

  test('la clave de prefs gana si el almacén tiene otra distinta', () async {
    final prefs = await _prefs({_k: 'OLD', _enc: 'datos'});
    final store = _FakeStore()..data[_k] = 'OTRA';
    expect(await resolveVaultKey(store, prefs), 'OLD');
    expect(store.data[_k], 'OLD');
  });

  test('nunca genera clave nueva si hay datos cifrados', () async {
    final prefs = await _prefs({_enc: 'datos'});
    expect(resolveVaultKey(_FakeStore(), prefs), throwsStateError);
    expect(resolveVaultKey(_FakeStore(broken: true), prefs), throwsStateError);
    expect(prefs.getString(_k), isNull);
  });

  test('instalación nueva: genera la clave en el almacén seguro', () async {
    final prefs = await _prefs({});
    final store = _FakeStore();
    final key = await resolveVaultKey(store, prefs);
    expect(store.data[_k], key);
    expect(prefs.getString(_k), isNull);
  });

  test('instalación nueva sin almacén seguro: genera la clave en prefs', () async {
    final prefs = await _prefs({});
    final key = await resolveVaultKey(_FakeStore(broken: true), prefs);
    expect(prefs.getString(_k), key);
  });
}
