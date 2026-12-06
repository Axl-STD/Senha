import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/app_theme.dart';
import '../../core/vault_export_service.dart';
import '../../core/vault_storage.dart';
import '../../shared/sheet.dart';

/// Qué hacer con los archivos importados.
enum VaultImportChoice { merge, replace }

/// Hoja de resumen tras elegir uno o varios backups: muestra qué cambiaría
/// al fusionar y deja elegir Fusionar (por defecto), Reemplazar todo o
/// cancelar. Mismo estilo que la hoja de contexto.
Future<VaultImportChoice?> showVaultImportSheet(
  BuildContext context, {
  required VaultImportBatch batch,
  required VaultMergeResult merge,
  required int localCount,
}) {
  return showSenhaSheet<VaultImportChoice>(
    context,
    initialSize: 0.75, // el resumen cabe entero sin hacer scroll
    builder: (ctx, scroll) => SingleChildScrollView(
      controller: scroll,
      child: _VaultImportSheet(batch: batch, merge: merge, localCount: localCount),
    ),
  );
}

class _VaultImportSheet extends StatelessWidget {
  const _VaultImportSheet({
    required this.batch,
    required this.merge,
    required this.localCount,
  });

  final VaultImportBatch batch;
  final VaultMergeResult merge;
  final int localCount;

  Future<void> _confirmReplace(BuildContext context) async {
    // Sin contextos locales no hay nada que perder: no hace falta confirmar
    final ok = localCount == 0 || (await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('vault.import_replace_confirm_title'.tr()),
        content: Text(
          'vault.import_replace_confirm_body'.tr(namedArgs: {
            'count':    '$localCount',
            'incoming': '${batch.contexts.length}',
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('vault.cancel'.tr(),
                style: TextStyle(color: context.c.inkLight)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('vault.import_replace'.tr(),
                style: TextStyle(color: context.c.accentRed, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    ) ?? false);
    if (ok && context.mounted) Navigator.pop(context, VaultImportChoice.replace);
  }

  @override
  Widget build(BuildContext context) {
    // Reemplazar borra el Vault local: solo si todos los archivos se leyeron
    final canReplace = batch.failedFiles.isEmpty && batch.contexts.isNotEmpty;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KfSheetHeader(title: 'vault.import_title'.tr()),
            Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _Stat(value: batch.fileCount, label: 'vault.import_files'.tr()),
                  const SizedBox(width: 8),
                  _Stat(value: merge.added, label: 'vault.import_new'.tr(), highlight: merge.added > 0),
                  const SizedBox(width: 8),
                  _Stat(value: merge.updated, label: 'vault.import_updated'.tr(), highlight: merge.updated > 0),
                  const SizedBox(width: 8),
                  _Stat(value: merge.unchanged, label: 'vault.import_unchanged'.tr()),
                ],
              ),
              if (batch.failedFiles.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'vault.import_failed'.tr(namedArgs: {'files': batch.failedFiles.join(', ')}),
                  style: TextStyle(color: context.c.accentRed, fontSize: 12, height: 1.4),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  autofocus: true,
                  onPressed: () => Navigator.pop(context, VaultImportChoice.merge),
                  child: Text('vault.import_merge'.tr()),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'vault.import_merge_hint'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.c.inkMid, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: context.c.accentRed),
                  onPressed: canReplace ? () => _confirmReplace(context) : null,
                  child: Text('vault.import_replace'.tr()),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                (batch.failedFiles.isNotEmpty
                        ? 'vault.import_replace_disabled'
                        : 'vault.import_replace_hint')
                    .tr(),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.c.inkMid, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('vault.cancel'.tr(),
                    style: TextStyle(color: context.c.inkLight)),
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

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.highlight = false});
  final int value;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: context.c.inkDeep,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.c.inkBorder),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontFamily: AppTheme.fontMono,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: highlight ? context.c.accentGreen : context.c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.c.inkMid, fontSize: 11, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}
