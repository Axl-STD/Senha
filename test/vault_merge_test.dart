import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:senha/core/vault_models.dart';
import 'package:senha/core/vault_storage.dart';

VaultContext _c(String id, String site, String email, int version, String name, int created, int updated) =>
    VaultContext(
      id: id, site: site, email: email, version: version, name: name,
      createdAt: DateTime.utc(2025, 1, created),
      updatedAt: DateTime.utc(2025, 1, updated),
    );

void main() {
  test('mismo id: gana el más nuevo y conserva el createdAt más antiguo', () {
    final current = [_c('a', 'github.com', 'me@x.com', 1, 'GitHub', 5, 10)];
    final r = VaultStorage.mergeContexts(current, [_c('a', 'github.com', 'me@x.com', 1, 'GitHub nuevo', 2, 12)]);
    expect(r.contexts, hasLength(1));
    expect(r.contexts.single.name, 'GitHub nuevo');
    expect(r.contexts.single.createdAt, DateTime.utc(2025, 1, 2));
    expect((r.added, r.updated, r.unchanged), (0, 1, 0));
  });

  test('mismo id: el entrante más viejo no pisa al existente', () {
    final current = [_c('a', 'github.com', 'me@x.com', 1, 'GitHub', 5, 10)];
    final r = VaultStorage.mergeContexts(current, [_c('a', 'github.com', 'me@x.com', 1, 'Viejo', 6, 8)]);
    expect(r.contexts.single.name, 'GitHub');
    expect((r.added, r.updated, r.unchanged), (0, 0, 1));
  });

  test('mismo site+email+versión con distinto id: se fusiona y conserva el id local', () {
    final current = [_c('movil', 'github.com', 'me@x.com', 2, 'GitHub', 5, 10)];
    final r = VaultStorage.mergeContexts(current, [_c('pc', ' GitHub.com ', 'ME@x.com', 2, 'GH (PC)', 3, 11)]);
    expect(r.contexts, hasLength(1));
    expect(r.contexts.single.id, 'movil');
    expect(r.contexts.single.name, 'GH (PC)');
    expect(r.contexts.single.createdAt, DateTime.utc(2025, 1, 3));
    expect((r.added, r.updated, r.unchanged), (0, 1, 0));
  });

  test('mismo site con distinta versión: NO se fusiona', () {
    final current = [_c('a', 'github.com', 'me@x.com', 1, 'v1', 5, 10)];
    final r = VaultStorage.mergeContexts(current, [_c('b', 'github.com', 'me@x.com', 2, 'v2', 5, 11)]);
    expect(r.contexts, hasLength(2));
    expect((r.added, r.updated, r.unchanged), (1, 0, 0));
  });

  test('si una actualización cambia el site, la clave natural vieja deja de coincidir', () {
    final current = [_c('a', 'old.com', 'me@x.com', 1, 'Old', 1, 5)];
    final r = VaultStorage.mergeContexts(current, [
      _c('a', 'new.com', 'me@x.com', 1, 'Renombrado', 1, 10), // mismo id, otro site
      _c('b', 'old.com', 'me@x.com', 1, 'Otro', 2, 12),       // reutiliza el site viejo
      _c('c', 'new.com', 'me@x.com', 1, 'Nuevo PC', 3, 15),   // misma clave que el renombrado
    ]);
    expect(r.contexts, hasLength(2));
    expect(r.contexts.firstWhere((c) => c.site == 'old.com').id, 'b');
    expect(r.contexts.firstWhere((c) => c.site == 'new.com').name, 'Nuevo PC');
    expect((r.added, r.updated, r.unchanged), (1, 2, 0));
  });

  test('varios archivos que se solapan', () {
    final file1 = [
      _c('m1', 'github.com', 'me@x.com', 1, 'GitHub', 1, 10),
      _c('m2', 'mail.com', 'me@x.com', 1, 'Mail', 1, 10),
    ];
    final file2 = [
      _c('p1', 'github.com', 'me@x.com', 1, 'GitHub PC', 2, 15), // mismo que m1, más nuevo
      _c('m2', 'mail.com', 'me@x.com', 1, 'Mail viejo', 1, 5),   // mismo id, más viejo
      _c('p3', 'bank.com', 'me@x.com', 1, 'Bank', 3, 3),         // nuevo
    ];
    // Como hace VaultExportService: unir los archivos entre sí y luego con el local
    final batch = VaultStorage.mergeContexts(VaultStorage.mergeContexts([], file1).contexts, file2).contexts;
    expect(batch, hasLength(3));

    final local = [_c('loc', 'mail.com', 'me@x.com', 1, 'Mail local', 1, 20)];
    final r = VaultStorage.mergeContexts(local, batch);
    expect(r.contexts, hasLength(3));
    expect((r.added, r.updated, r.unchanged), (2, 0, 1));
    expect(r.contexts.firstWhere((c) => c.site == 'github.com').name, 'GitHub PC');
    expect(r.contexts.firstWhere((c) => c.site == 'mail.com').name, 'Mail local');
  });

  test('Vault local ilegible: loadAll da [] pero loadAllStrict lanza (la importación aborta)', () async {
    SharedPreferences.setMockInitialValues({'vault_contexts_enc_v2': 'no-es-un-vault-cifrado'});
    expect(await VaultStorage.loadAll(), isEmpty);
    await expectLater(VaultStorage.loadAllStrict(), throwsA(anything));
    // Nada se ha sobrescrito
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('vault_contexts_enc_v2'), 'no-es-un-vault-cifrado');
  });

  test('sin Vault guardado, loadAllStrict devuelve vacío', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await VaultStorage.loadAllStrict(), isEmpty);
  });
}
