import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../core/vault_models.dart';
import '../../core/vault_storage.dart';
import '../../shared/widgets.dart';
import '../../shared/layout.dart';
import '../../shared/site_field.dart';
import '../../core/vault_export_service.dart';
import 'vault_controller.dart';
import 'vault_context_sheet.dart';
import 'vault_welcome_screen.dart';

/// Alto aproximado del contenido de Senha (sin contraseña generada); sirve de
/// alto mínimo para que Vault se centre igual que Senha en ventanas altas.
const double _kReferenceHeight = 694.0;

class VaultMainScreen extends StatefulWidget {
  const VaultMainScreen({super.key});
  @override
  State<VaultMainScreen> createState() => _VaultMainScreenState();
}

class _VaultMainScreenState extends State<VaultMainScreen> {
  late final VaultController _ctrl;
  final TextEditingController _searchCtrl = TextEditingController();

  // null mientras se resuelve el flag; true/false una vez conocido. Esto
  // evita un parpadeo mostrando la lista y luego la bienvenida.
  bool? _showWelcome;

  // Widget estático (no depende del estado de búsqueda/filtro): se
  // construye una sola vez para que Lottie no se re-decodifique/re-anime
  // en cada rebuild disparado por cada tecla del buscador — mismo criterio
  // aplicado antes en MainScreen con `_idleAnimation`.
  late final Widget _idleAnimation = Lottie.asset(
    'assets/animations/vault_idle.json',
    width: 90, height: 90,
    errorBuilder: (_, __, ___) => const Icon(
      Icons.enhanced_encryption_rounded, color: AppTheme.accentAmber, size: 56,
    ),
  );

  @override
  void initState() {
    super.initState();
    _ctrl = VaultController()..addListener(_onCtrl);
    _ctrl.load();
    VaultStorage.hasSeenWelcome().then((seen) {
      if (mounted) setState(() => _showWelcome = !seen);
    });
  }

  void _onCtrl() => setState(() {});

  @override
  void dispose() {
    _ctrl.removeListener(_onCtrl);
    _ctrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openAdd() async {
    final result = await showVaultContextSheet(context);
    await _handleSheetResult(result);
  }

  Future<void> _openExisting(VaultContext c) async {
    final result = await showVaultContextSheet(context, existing: c);
    await _handleSheetResult(result);
  }

  Future<void> _handleSheetResult(VaultSheetResult? result) async {
    if (result == null || !mounted) return;
    switch (result) {
      case VaultSheetSaved(:final context_):
        await _ctrl.upsert(context_);
      case VaultSheetDeleted(:final id):
        await _ctrl.delete(id);
      case VaultSheetUsed(:final context_):
        // Vuelve a Senha (MainScreen) con el contexto elegido — MainScreen
        // rellena los campos site/email/version con este resultado.
        if (mounted) Navigator.of(context).pop(context_);
    }
  }

  void _openFilter() {
    showSiteBrowserSheet(context, onSelect: (site) => _ctrl.setSiteFilter(site));
  }

  Future<void> _onMenuSelected(_VaultMenuAction action) async {
    switch (action) {
      case _VaultMenuAction.export:
        if (_ctrl.isEmpty) {
          _showSnack('vault.export_empty'.tr());
          return;
        }
        try {
          final path = await VaultExportService.export();
          if (path == null) return; // cancelado por el usuario
          if (mounted) {
            final msg = 'vault.export_success'.tr();
            _showSnack(path.isEmpty ? msg : '$msg\n$path');
          }
        } catch (_) {
          if (mounted) _showSnack('vault.export_error'.tr());
        }
      case _VaultMenuAction.import:
        try {
          final count = await VaultExportService.import();
          if (count == null) return; // cancelado por el usuario
          await _ctrl.reload();
          if (mounted) _showSnack('${'vault.import_success'.tr()} ($count)');
        } catch (_) {
          if (mounted) _showSnack('vault.import_error'.tr());
        }
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_showWelcome == null) {
      return const Scaffold(
        backgroundColor: AppTheme.scaffoldDark,
        body: Center(child: CircularProgressIndicator(color: AppTheme.accentAmber)),
      );
    }
    if (_showWelcome == true) {
      return VaultWelcomeScreen(onContinue: () => setState(() => _showWelcome = false));
    }

    final items = _ctrl.items;
    return Scaffold(
      backgroundColor: AppTheme.scaffoldDark,
      appBar: AppBar(
        backgroundColor: AppTheme.scaffoldDark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 64, // headroom para los íconos de marca 40x40
        titleSpacing: 0,   // menos espacio entre la flecha y el logo
        title: KfEntrance(dy: 12, child: Row(
          children: [
            Image.asset(
              'assets/icons/vault.png',
              width: 40,
              height: 40,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.enhanced_encryption_rounded,
                color: AppTheme.accentAmber,
                size: 40,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'vault.title'.tr(),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontFamily: AppTheme.fontBrand,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accentAmber,
                    fontSize: 20,
                  ),
            ),
          ],
        )),
        actions: [
          KfEntrance(delay: const Duration(milliseconds: 60), dy: 12, child: IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: Image.asset(
              'assets/icons/senha.png',
              width: 32,
              height: 32,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.key_rounded,
                color: AppTheme.accentAmber,
                size: 24,
              ),
            ),
            tooltip: 'vault.back_to_senha'.tr(),
            onPressed: () => Navigator.of(context).maybePop(),
          )),
          const SizedBox(width: 8),
          KfEntrance(delay: const Duration(milliseconds: 120), dy: 12, child: PopupMenuButton<_VaultMenuAction>(
            tooltip: '',
            icon: const Icon(Icons.more_vert_rounded, size: 20, color: AppTheme.inkMid),
            color: AppTheme.inkSurface,
            onSelected: _onMenuSelected,
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _VaultMenuAction.export,
                child: Row(children: [
                  const Icon(Icons.upload_outlined, size: 18, color: AppTheme.inkLight),
                  const SizedBox(width: 10),
                  Text('vault.export'.tr()),
                ]),
              ),
              PopupMenuItem(
                value: _VaultMenuAction.import,
                child: Row(children: [
                  const Icon(Icons.download_outlined, size: 18, color: AppTheme.inkLight),
                  const SizedBox(width: 10),
                  Text('vault.import'.tr()),
                ]),
              ),
            ],
          )),
          KfEntrance(delay: const Duration(milliseconds: 180), dy: 12, child: IconButton(
            icon: const Icon(Icons.info_outline_rounded, size: 20),
            color: AppTheme.inkMid,
            tooltip: 'vault.help_tooltip'.tr(),
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.vaultHelp),
          )),
          const SizedBox(width: 4),
        ],
      ),
      // Misma estructura que MainScreen (scroll con padding 12, sin
      // SafeArea) para que ambas pantallas se distribuyan igual. El alto
      // mínimo hace que en ventanas altas Vault se centre como Senha.
      body: KfConstrainedPage(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: kContentPadding, vertical: 12),
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _kReferenceHeight - 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KfEntrance(
                  delay: const Duration(milliseconds: 80), dy: 30,
                  child: Center(child: _idleAnimation),
                ),
                const SizedBox(height: 12),
                KfEntrance(
                  delay: const Duration(milliseconds: 140), dy: 24,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: _ctrl.setQuery,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontMono, fontSize: 14,
                            color: AppTheme.scaffoldLight,
                          ),
                          decoration: InputDecoration(
                            hintText: 'vault.search_hint'.tr(),
                            prefixIcon: IconButton(
                              icon: const Icon(Icons.delete_outline_rounded,
                                  size: 18, color: AppTheme.inkMid),
                              onPressed: () {
                                _searchCtrl.clear();
                                _ctrl.clearQuery();
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.inkSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _ctrl.siteFilter != null
                                ? AppTheme.accentAmber
                                : AppTheme.inkBorder,
                          ),
                        ),
                        child: IconButton(
                          tooltip: 'vault.filter_tooltip'.tr(),
                          icon: Icon(Icons.tune_rounded,
                              color: _ctrl.siteFilter != null
                                  ? AppTheme.accentAmber : AppTheme.inkMid),
                          onPressed: _openFilter,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_ctrl.siteFilter != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InputChip(
                      label: Text(_ctrl.siteFilter!),
                      onDeleted: _ctrl.clearSiteFilter,
                      backgroundColor: AppTheme.inkSurface,
                      labelStyle: const TextStyle(color: AppTheme.scaffoldLight, fontSize: 12),
                      deleteIconColor: AppTheme.inkMid,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (_ctrl.state == VaultLoadState.loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Center(child: CircularProgressIndicator(color: AppTheme.accentAmber)),
                  )
                else if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Center(
                      child: Text(
                        _ctrl.isEmpty ? 'vault.empty_title'.tr() : 'vault.empty_filtered'.tr(),
                        style: const TextStyle(color: AppTheme.inkMid, fontSize: 13),
                      ),
                    ),
                  )
                else
                  for (var i = 0; i < items.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: KfEntrance(
                        delay: Duration(milliseconds: 40 * i),
                        dy: 16,
                        child: _VaultTile(
                          context_: items[i],
                          onTap: () => _openExisting(items[i]),
                        ),
                      ),
                    ),
                const SizedBox(height: 88), // espacio para el botón "+"
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: KfEntrance(
        delay: const Duration(milliseconds: 400), dy: 20,
        child: FloatingActionButton(
          onPressed: _openAdd,
          backgroundColor: AppTheme.accentAmber,
          foregroundColor: AppTheme.scaffoldDark,
          child: const Icon(Icons.add_rounded),
        ),
      ),
    );
  }
}

enum _VaultMenuAction { export, import }

class _VaultTile extends StatelessWidget {
  const _VaultTile({required this.context_, required this.onTap});
  final VaultContext context_;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.inkSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.inkBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context_.name,
                      style: const TextStyle(
                        color: AppTheme.scaffoldLight, fontSize: 14, fontWeight: FontWeight.w600,
                      )),
                  const SizedBox(height: 2),
                  Text('${context_.site} ·${context_.email}',
                      style: const TextStyle(
                        color: AppTheme.inkMid, fontSize: 11, fontFamily: AppTheme.fontMono,
                      ),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.inkMid, size: 20),
          ],
        ),
      ),
    );
  }
}