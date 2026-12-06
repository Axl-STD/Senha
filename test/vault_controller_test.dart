import 'package:flutter_test/flutter_test.dart';
import 'package:senha/core/vault_models.dart';
import 'package:senha/core/vault_storage.dart';
import 'package:senha/features/vault/vault_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Almacén de clave en memoria que cuenta escrituras; `broken` lanza en todo.
class _Store implements VaultKeyStore {
  _Store({this.broken = false});
  final bool broken;
  final Map<String, String> data = {};
  int writes = 0;

  @override
  Future<String?> read(String key) async {
    if (broken) throw Exception('sin keyring');
    // Lee ya y responde tarde: así dos llamadas simultáneas ven el mismo estado
    final v = data[key];
    await Future<void>.delayed(Duration.zero);
    return v;
  }

  @override
  Future<void> write(String key, String value) async {
    if (broken) throw Exception('sin keyring');
    writes++;
    data[key] = value;
  }
}

VaultContext _ctx(String id) {
  final t = DateTime(2026, 1, 1);
  return VaultContext(id: id, site: 'site$id', email: 'a@b.c', version: 1,
      name: 'n$id', createdAt: t, updatedAt: t);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('dos usos simultáneos sin clave crean y guardan una sola clave', () async {
    final store = _Store();
    VaultStorage.debugKeyStore = store;
    await Future.wait([
      VaultStorage.saveAll([_ctx('1')]),
      VaultStorage.saveAll([_ctx('1')]),
    ]);
    expect(store.writes, 1);
    // Sin caché en memoria, la clave guardada descifra lo escrito
    VaultStorage.debugKeyStore = store;
    expect((await VaultStorage.loadAllStrict()).single.id, '1');
  });

  test('datos ilegibles: estado unreadable y lista vacía', () async {
    SharedPreferences.setMockInitialValues(
        {'vault_contexts_enc_v2': 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'});
    VaultStorage.debugKeyStore = _Store()..data['vault_at_rest_key_v2'] =
        'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=';
    final ctrl = VaultController();
    await ctrl.load();
    expect(ctrl.state, VaultLoadState.unreadable);
    expect(ctrl.items, isEmpty);
  });

  test('si saveAll falla, la lista no cambia', () async {
    final store = _Store();
    VaultStorage.debugKeyStore = store;
    final ctrl = VaultController();
    await ctrl.load();
    await ctrl.upsert(_ctx('1'));
    expect(ctrl.state, VaultLoadState.ready);

    // Clave perdida con datos cifrados guardados: guardar debe lanzar
    VaultStorage.debugKeyStore = _Store(broken: true);
    await expectLater(ctrl.upsert(_ctx('2')), throwsStateError);
    await expectLater(ctrl.delete('1'), throwsStateError);
    expect(ctrl.items.map((c) => c.id), ['1']);
  });
}
