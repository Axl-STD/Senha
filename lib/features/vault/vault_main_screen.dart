import 'package:flutter/material.dart';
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
import 'vault_import_sheet.dart';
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

  // Caché por color de tinta (mismo criterio que MainScreen.idleFor): la
  // animación no se re-decodifica por cada tecla del buscador, pero sigue
  // al tema.
  Color?  _idleInk;
  Widget? _idle;
  Widget _idleFor(Color ink) {
    if (ink != _idleInk) {
      _idleInk = ink;
      _idle = RepaintBoundary(
        child: Image.asset(
          'assets/animations/vault_idle.webp',
          width: 90, height: 90,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          color: ink, colorBlendMode: BlendMode.modulate,
          errorBuilder: (_, __, ___) => Icon(
            Icons.enhanced_encryption_rounded, color: ink, size: 56,
          ),
        ),
      );
    }
    return _idle!;
  }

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
    try {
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
    } catch (_) {
      // El guardado falló: la lista no cambió (ver VaultController.upsert)
      if (mounted) _showSnack('vault.unreadable'.tr());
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
        await _import();
    }
  }

  /// Elegir backups → resumen (Fusionar / Reemplazar todo / Cancelar) → aplicar.
  Future<void> _import() async {
    final VaultImportBatch? batch;
    try {
      batch = await VaultExportService.pickAndDecrypt();
    } catch (_) {
      if (mounted) _showSnack('vault.import_error'.tr());
      return;
    }
    if (batch == null || !mounted) return; // cancelado por el usuario
    if (batch.fileCount == 0) {
      _showSnack('${'vault.import_error'.tr()}\n'
          '${'vault.import_failed'.tr(namedArgs: {'files': batch.failedFiles.join(', ')})}');
      return;
    }

    // Si el Vault local existe pero no se puede leer, no se escribe nada:
    // fusionar o reemplazar lo sobrescribiría y se perdería.
    final List<VaultContext> current;
    try {
      current = await VaultStorage.loadAllStrict();
    } catch (_) {
      if (mounted) _showSnack('vault.import_local_unreadable'.tr());
      return;
    }
    final merge = VaultStorage.mergeContexts(current, batch.contexts);
    if (!mounted) return;
    final choice = await showVaultImportSheet(
      context,
      batch:      batch,
      merge:      merge,
      localCount: current.length,
    );
    if (choice == null || !mounted) return;

    try {
      switch (choice) {
        case VaultImportChoice.merge:
          await VaultStorage.saveAll(merge.contexts);
        case VaultImportChoice.replace:
          await VaultStorage.replaceAll(batch.contexts);
      }
      await _ctrl.reload();
      if (!mounted) return;
      _showSnack(choice == VaultImportChoice.merge
          ? 'vault.import_merged_result'.tr(namedArgs: {
              'added':   '${merge.added}',
              'updated': '${merge.updated}',
            })
          : 'vault.import_replaced_result'.tr(namedArgs: {'count': '${batch.contexts.length}'}));
    } catch (_) {
      if (mounted) _showSnack('vault.import_error'.tr());
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_showWelcome == null) {
      return Scaffold(
        backgroundColor: context.c.scaffold,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_showWelcome == true) {
      return VaultWelcomeScreen(onContinue: () => setState(() => _showWelcome = false));
    }

    final items = _ctrl.items;
    return Scaffold(
      backgroundColor: context.c.scaffold,
      appBar: AppBar(
        toolbarHeight: 64, // headroom para los íconos de marca 40x40
        titleSpacing: 0,   // menos espacio entre la flecha y el logo
        title: KfEntrance(dy: 12, child: Row(
          children: [
            Image.asset(
              'assets/icons/vault.png',
              color: context.c.ink, // logo blanco teñido con la tinta del tema
              width: 40,
              height: 40,
              errorBuilder: (_, __, ___) => Icon(
                Icons.enhanced_encryption_rounded,
                color: context.c.ink,
                size: 40,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'vault.title'.tr(),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontFamily: AppTheme.fontBrand,
                    fontWeight: FontWeight.w600,
                    color: context.c.ink,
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
              color: context.c.ink,
              width: 32,
              height: 32,
              errorBuilder: (_, __, ___) => Icon(
                Icons.key_rounded,
                color: context.c.ink,
                size: 24,
              ),
            ),
            tooltip: 'vault.back_to_senha'.tr(),
            onPressed: () => Navigator.of(context).maybePop(),
          )),
          const SizedBox(width: 8),
          KfEntrance(delay: const Duration(milliseconds: 120), dy: 12, child: PopupMenuButton<_VaultMenuAction>(
            tooltip: '',
            icon: Icon(Icons.more_vert_rounded, size: 20, color: context.c.inkMid),
            onSelected: _onMenuSelected,
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _VaultMenuAction.export,
                child: Row(children: [
                  Icon(Icons.upload_outlined, size: 18, color: context.c.inkLight),
                  const SizedBox(width: 10),
                  Text('vault.export'.tr()),
                ]),
              ),
              PopupMenuItem(
                value: _VaultMenuAction.import,
                child: Row(children: [
                  Icon(Icons.download_outlined, size: 18, color: context.c.inkLight),
                  const SizedBox(width: 10),
                  Text('vault.import'.tr()),
                ]),
              ),
            ],
          )),
          KfEntrance(delay: const Duration(milliseconds: 180), dy: 12, child: IconButton(
            icon: const Icon(Icons.info_outline_rounded, size: 20),
            color: context.c.inkMid,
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
                  child: Center(child: _idleFor(context.c.ink)),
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
                          style: TextStyle(
                            fontFamily: AppTheme.fontMono, fontSize: 15,
                            color: context.c.ink, letterSpacing: 0.3,
                            fontFeatures: AppTheme.monoFeatures,
                          ),
                          decoration: InputDecoration(
                            hintText: 'vault.search_hint'.tr(),
                            // Lupa decorativa (antes era una papelera que borraba)
                            prefixIcon: Icon(Icons.search_rounded,
                                size: 18, color: context.c.inkMid),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(Icons.close_rounded,
                                        size: 16, color: context.c.inkMid),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      _ctrl.clearQuery();
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Builder(builder: (context) {
                        final active = _ctrl.siteFilter != null;
                        return Material(
                          color: context.c.inkDeep,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: active ? context.c.accentAmber : context.c.inkBorder,
                              width: active ? 1.5 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: SizedBox(
                            width: 52, height: 52,
                            child: IconButton(
                              tooltip: 'vault.filter_tooltip'.tr(),
                              icon: Icon(Icons.tune_rounded, size: 20,
                                  color: active ? context.c.accentAmber : context.c.inkMid),
                              onPressed: _openFilter,
                            ),
                          ),
                        );
                      }),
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
                      backgroundColor: context.c.inkDeep,
                      shape: StadiumBorder(side: BorderSide(color: context.c.inkBorder)),
                      labelStyle: TextStyle(
                        fontFamily: AppTheme.fontMono, fontSize: 12, color: context.c.ink,
                        fontFeatures: AppTheme.monoFeatures,
                      ),
                      deleteIconColor: context.c.inkMid,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (_ctrl.state == VaultLoadState.loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Center(child: SizedBox(width: 24, height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2))),
                  )
                else if (_ctrl.state == VaultLoadState.unreadable)
                  const KfEntrance(
                    key: ValueKey('empty-unreadable'), dy: 24,
                    child: _VaultEmpty(filtered: false, unreadable: true, onAdd: null),
                  )
                else if (items.isEmpty)
                  // La key cambia entre "vacío" y "sin resultados" para que la entrada se repita
                  KfEntrance(
                    key: ValueKey('empty-${!_ctrl.isEmpty}'), dy: 24,
                    child: _VaultEmpty(filtered: !_ctrl.isEmpty, onAdd: _openAdd),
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
      // Sin "+" si el Vault no se pudo leer: guardar lo sobrescribiría
      floatingActionButton: _ctrl.state == VaultLoadState.unreadable ? null : KfEntrance(
        delay: const Duration(milliseconds: 400), dy: 20,
        child: FloatingActionButton(
          onPressed: _openAdd,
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
    final c = context.c;
    final site = context_.site;
    // InkWell dentro del Material opaco: así la pulsación sí se ve
    return Material(
      color: c.inkSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.inkBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        splashFactory: NoSplash.splashFactory,
        highlightColor: c.ink.withAlpha(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Monograma
              Container(
                width: 40, height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.inkDeep,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  site.isEmpty ? '?' : site[0].toUpperCase(),
                  style: TextStyle(
                    fontFamily: AppTheme.fontMono, fontSize: 16,
                    fontWeight: FontWeight.w700, color: c.ink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context_.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontDisplay, fontSize: 15,
                          fontWeight: FontWeight.w600, letterSpacing: -0.1,
                          color: c.ink,
                        )),
                    const SizedBox(height: 3),
                    Text('$site · ${context_.email}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontMono, fontSize: 12,
                          color: c.inkMid, fontFeatures: AppTheme.monoFeatures,
                        )),
                  ],
                ),
              ),
              if (context_.version > 1) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.inkDeep,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('v${context_.version}',
                      style: TextStyle(
                        fontFamily: AppTheme.fontMono, fontSize: 11,
                        fontWeight: FontWeight.w500, color: c.inkLight,
                        fontFeatures: AppTheme.monoFeatures,
                      )),
                ),
                const SizedBox(width: 8),
              ],
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, color: c.inkMid, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Vault vacío (o sin resultados para la búsqueda/filtro).
class _VaultEmpty extends StatelessWidget {
  const _VaultEmpty({required this.filtered, required this.onAdd, this.unreadable = false});
  final bool filtered;
  final bool unreadable;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              color: c.inkSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.inkBorder),
            ),
            child: Icon(
              unreadable ? Icons.error_outline
                  : filtered ? Icons.search_off_rounded : Icons.bookmark_add_outlined,
              size: 26, color: c.inkMid,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            (unreadable ? 'vault.unreadable'
                : filtered ? 'vault.empty_filtered' : 'vault.empty_title').tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.fontDisplay, fontSize: 15,
              fontWeight: FontWeight.w600, color: c.ink,
            ),
          ),
          if (!filtered && !unreadable && onAdd != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text('vault.add_context'.tr()),
              onPressed: onAdd,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
            ),
          ],
        ],
      ),
    );
  }
}
