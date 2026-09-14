import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'vault_models.dart';

/// Capa de persistencia de Vault.
///
/// Decisión de storage: SharedPreferences (mismo mecanismo que ya usa
/// `AppRouter` para el flag de onboarding), guardando la lista completa
/// como un único string JSON. Razones:
///
/// 1. Es local por dispositivo por construcción — no hay sincronización
///    en la nube ni servidor detrás, así que jamás puede "interferir" con
///    lo guardado en otro dispositivo: cada instalación tiene su propia
///    copia, punto.
/// 2. El formato de guardado (JSON) es exactamente el formato que
///    necesita exportar/importar, así que no hay una capa de
///    serialización aparte que mantener sincronizada a futuro.
/// 3. No agrega una dependencia nativa nueva (SQLite/Hive) solo para
///    guardar, en el peor caso, unos cientos de registros pequeños.
final class VaultStorage {
  VaultStorage._();

  static const String _kStorageKey    = 'vault_contexts_v1';
  static const String _kWelcomeSeenKey = 'vault_has_seen_welcome';

  // ─── CRUD ─────────────────────────────────────────────────────────────

  static Future<List<VaultContext>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kStorageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = (jsonDecode(raw) as List)
          .map((e) => VaultContext.fromJson(e as Map<String, dynamic>))
          .toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    } catch (_) {
      // JSON corrupto (ej. editado manualmente fuera de la app): no
      // tumbamos la app, tratamos el vault como vacío en vez de crashear.
      return [];
    }
  }

  static Future<void> saveAll(List<VaultContext> items) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_kStorageKey, raw);
  }

  static Future<bool> hasSeenWelcome() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kWelcomeSeenKey) ?? false;
  }

  static Future<void> markWelcomeSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kWelcomeSeenKey, true);
  }

  // ─── Export / Import ──────────────────────────────────────────────────

  /// Serializa todos los contextos a JSON, listo para compartir/guardar
  /// como archivo `.json`.
  static Future<String> exportJson() async {
    final items = await loadAll();
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'senha-vault',
      'schema_version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'contexts': items.map((e) => e.toJson()).toList(),
    });
  }

  /// Importa un JSON previamente exportado. Si un contexto con el mismo
  /// [VaultContext.id] ya existe localmente, gana el más reciente por
  /// `updatedAt` (evita que importar un backup viejo pise cambios nuevos).
  /// Retorna cuántos contextos venían en el archivo importado.
  static Future<int> importJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr);
    final rawList = decoded is Map<String, dynamic>
        ? (decoded['contexts'] as List? ?? const [])
        : decoded as List; // tolera también un array plano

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
