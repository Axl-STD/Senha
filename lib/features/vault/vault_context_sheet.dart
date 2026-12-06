import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/app_theme.dart';
import '../../core/crypto_engine.dart';
import '../../core/vault_models.dart';
import '../../shared/widgets.dart';
import '../../shared/site_field.dart';
import '../../shared/sheet.dart';

/// Resultado posible al cerrar la hoja.
sealed class VaultSheetResult {}
final class VaultSheetSaved extends VaultSheetResult {
  VaultSheetSaved(this.context_);
  final VaultContext context_;
}
final class VaultSheetDeleted extends VaultSheetResult {
  VaultSheetDeleted(this.id);
  final String id;
}
final class VaultSheetUsed extends VaultSheetResult {
  VaultSheetUsed(this.context_);
  final VaultContext context_;
}

/// Abre la hoja de "Add/Edit context". Si [existing] es null, se abre en
/// modo creación (equivalente a "Add context" del diseño); si no, se abre
/// en modo visualización con botones editar/eliminar/usar, igual al flujo
/// descrito en el PDF.
Future<VaultSheetResult?> showVaultContextSheet(
  BuildContext context, {
  VaultContext? existing,
}) {
  return showSenhaSheet<VaultSheetResult>(
    context,
    builder: (ctx, scroll) => SingleChildScrollView(
      controller: scroll,
      child: _VaultContextSheet(existing: existing),
    ),
  );
}

class _VaultContextSheet extends StatefulWidget {
  const _VaultContextSheet({this.existing});
  final VaultContext? existing;

  @override
  State<_VaultContextSheet> createState() => _VaultContextSheetState();
}

class _VaultContextSheetState extends State<_VaultContextSheet> {
  late final TextEditingController _siteCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _versionCtrl;
  late final TextEditingController _nameCtrl;
  final FocusNode _siteFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _versionFocus = FocusNode();

  String _witnessId = '[------]';
  Timer? _debounce;

  bool get _isEditing => widget.existing != null;
  // Modo "solo lectura + editar/eliminar/usar" hasta que el usuario pulse
  // "editar" — igual al flujo descrito en el PDF ("Funcionamiento boton
  // visualizar un contexto agregado").
  late bool _readOnly = _isEditing;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _siteCtrl    = TextEditingController(text: e?.site ?? '');
    _emailCtrl   = TextEditingController(text: e?.email ?? '');
    _versionCtrl = TextEditingController(text: (e?.version ?? 1).toString());
    _nameCtrl    = TextEditingController(text: e?.name ?? '');
    _siteCtrl.addListener(_onFieldChanged);
    _emailCtrl.addListener(_onFieldChanged);
    _versionCtrl.addListener(_onFieldChanged);
    _nameCtrl.addListener(_onFieldChanged);
    _updateWitness();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _siteCtrl.dispose();
    _emailCtrl.dispose();
    _versionCtrl.dispose();
    _nameCtrl.dispose();
    _siteFocus.dispose();
    _emailFocus.dispose();
    _versionFocus.dispose();
    super.dispose();
  }

  /// Se dispara con CADA tecla en cualquier campo (site/email/version/
  /// nombre): actualiza el estado del botón "Guardar" inmediatamente vía
  /// `setState`, y además programa (debounced) el recálculo del witness
  /// ID, que sí conviene esperar 300ms para no golpear PBKDF2/SHA-256 en
  /// cada pulsación.
  ///
  /// Antes solo site/email/version tenían listener, y ese listener recién
  /// llamaba `setState` 300ms después (dentro de `_updateWitness`, tras el
  /// debounce). El campo "nombre" no tenía listener en absoluto. Resultado:
  /// si el usuario llenaba site+email y escribía el nombre al final, el
  /// botón "Guardar" quedaba visualmente deshabilitado hasta que se tocaba
  /// de nuevo site/email/versión (lo que disparaba el único rebuild
  /// existente) — exactamente el bug reportado.
  void _onFieldChanged() {
    setState(() {}); // _canSave se re-evalúa en cada build
    _scheduleWitnessUpdate();
  }

  void _scheduleWitnessUpdate() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _updateWitness);
  }

  Future<void> _updateWitness() async {
    final v = int.tryParse(_versionCtrl.text.trim());
    final id = await CryptoEngine.computeWitnessId(
      _siteCtrl.text, _emailCtrl.text, (v == null || v < 1) ? 1 : v);
    if (mounted) setState(() => _witnessId = id);
  }

  bool get _canSave =>
      _siteCtrl.text.trim().isNotEmpty &&
      _emailCtrl.text.trim().isNotEmpty &&
      _nameCtrl.text.trim().isNotEmpty;

  VaultContext _buildContext() {
    final v = int.tryParse(_versionCtrl.text.trim());
    final now = DateTime.now();
    return VaultContext(
      id: widget.existing?.id ?? now.microsecondsSinceEpoch.toString(),
      site: _siteCtrl.text.trim().toLowerCase(),
      email: _emailCtrl.text.trim().toLowerCase(),
      version: (v == null || v < 1) ? 1 : v,
      name: _nameCtrl.text.trim(),
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
    );
  }

  void _save() {
    if (!_canSave) return;
    Navigator.pop(context, VaultSheetSaved(_buildContext()));
  }

  void _delete() {
    if (widget.existing == null) return;
    Navigator.pop(context, VaultSheetDeleted(widget.existing!.id));
  }

  void _use() {
    Navigator.pop(context, VaultSheetUsed(_buildContext()));
  }

  @override
  Widget build(BuildContext context) {
    const iconBox = BoxConstraints.tightFor(width: 40, height: 40);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KfSheetHeader(
              title: (_isEditing ? 'vault.context_title' : 'vault.add_context').tr(),
              trailing: [
                if (_isEditing && _readOnly) ...[
                  IconButton(
                    constraints: iconBox, padding: EdgeInsets.zero,
                    tooltip: 'vault.delete'.tr(),
                    icon: Icon(Icons.delete_outline_rounded,
                        color: context.c.accentRed, size: 20),
                    onPressed: _delete,
                  ),
                  IconButton(
                    constraints: iconBox, padding: EdgeInsets.zero,
                    tooltip: 'vault.edit'.tr(),
                    icon: Icon(Icons.edit_outlined,
                        color: context.c.inkMid, size: 20),
                    onPressed: () => setState(() => _readOnly = false),
                  ),
                ],
              ],
            ),
            Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IgnorePointer(
                ignoring: _readOnly,
                child: Opacity(
                  opacity: _readOnly ? 0.7 : 1,
                  child: KfSiteField(
                    label:      'main.site'.tr(),
                    controller: _siteCtrl,
                    focusNode:  _siteFocus,
                    onChanged:  (_) {},
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: IgnorePointer(
                      ignoring: _readOnly,
                      child: Opacity(
                        opacity: _readOnly ? 0.7 : 1,
                        child: KfTextField(
                          label:       'main.email'.tr(),
                          hint:        'main.email_hint'.tr(),
                          controller:  _emailCtrl,
                          focusNode:   _emailFocus,
                          readOnly:    _readOnly,
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Ancho fijo: a 320 dp con flex la etiqueta se cortaba
                  SizedBox(
                    width: 88,
                    child: IgnorePointer(
                      ignoring: _readOnly,
                      child: Opacity(
                        opacity: _readOnly ? 0.7 : 1,
                        child: KfTextField(
                          label:       'main.version'.tr(),
                          controller:  _versionCtrl,
                          focusNode:   _versionFocus,
                          readOnly:    _readOnly,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Apilados: en fila la insignia se truncaba a 320 dp
              IgnorePointer(
                ignoring: _readOnly,
                child: Opacity(
                  opacity: _readOnly ? 0.7 : 1,
                  child: KfTextField(
                    label:    'vault.name_label'.tr(),
                    hint:     'vault.name_hint'.tr(),
                    controller: _nameCtrl,
                    readOnly: _readOnly,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: KfWitnessBadge(
                  witnessId: _witnessId,
                  label:     'main.unique_id'.tr(),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isEditing && _readOnly
                      ? _use
                      : (_canSave ? _save : null),
                  child: Text(
                    (_isEditing && _readOnly ? 'vault.use' : 'vault.save').tr(),
                  ),
                ),
              ),
            ],
          ),
            ),
          ],
        ),
      ),
    );
  }
}