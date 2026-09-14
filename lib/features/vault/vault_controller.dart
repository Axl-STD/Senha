import 'package:flutter/material.dart';
import '../../core/vault_models.dart';
import '../../core/vault_storage.dart';

enum VaultLoadState { loading, ready }

/// Lógica de negocio de la pantalla principal de Vault, separada de la UI
/// (mismo patrón que `MainController`).
class VaultController extends ChangeNotifier {
  List<VaultContext> _all = [];
  String _query = '';
  String? _siteFilter;
  VaultLoadState state = VaultLoadState.loading;

  bool get isEmpty => _all.isEmpty;
  String get query => _query;
  String? get siteFilter => _siteFilter;

  List<VaultContext> get items {
    Iterable<VaultContext> result = _all;
    if (_siteFilter != null && _siteFilter!.isNotEmpty) {
      result = result.where((c) => c.site == _siteFilter);
    }
    if (_query.trim().isNotEmpty) {
      final q = _query.trim().toLowerCase();
      result = result.where((c) =>
          c.name.toLowerCase().contains(q) ||
          c.site.toLowerCase().contains(q) ||
          c.email.toLowerCase().contains(q));
    }
    return result.toList();
  }

  Future<void> load() async {
    state = VaultLoadState.loading;
    notifyListeners();
    _all = await VaultStorage.loadAll();
    state = VaultLoadState.ready;
    notifyListeners();
  }

  Future<void> reload() async {
    _all = await VaultStorage.loadAll();
    notifyListeners();
  }

  void setQuery(String q) {
    _query = q;
    notifyListeners();
  }

  void clearQuery() {
    _query = '';
    notifyListeners();
  }

  void setSiteFilter(String? site) {
    _siteFilter = site;
    notifyListeners();
  }

  void clearSiteFilter() {
    _siteFilter = null;
    notifyListeners();
  }

  Future<void> upsert(VaultContext ctx) async {
    final idx = _all.indexWhere((c) => c.id == ctx.id);
    _all = idx == -1 ? [ctx, ..._all] : (List.of(_all)..[idx] = ctx);
    await VaultStorage.saveAll(_all);
    notifyListeners();
  }

  Future<void> delete(String id) async {
    _all = _all.where((c) => c.id != id).toList();
    await VaultStorage.saveAll(_all);
    notifyListeners();
  }
}
