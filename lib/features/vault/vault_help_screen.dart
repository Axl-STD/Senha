import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/app_theme.dart';
import '../../shared/widgets.dart';
import '../../shared/layout.dart';

/// Ayuda propia de Vault. Deliberadamente separada de `HelpScreen` (la de
/// Senha): explica qué es Vault, no la fórmula criptográfica de Senha —
/// son conceptos distintos y no deben compartir pantalla.
class VaultHelpScreen extends StatelessWidget {
  const VaultHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldDark,
      appBar: AppBar(
        backgroundColor: AppTheme.scaffoldDark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: AppTheme.inkMid, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('vault.help_page_title'.tr(),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 17)),
      ),
      body: KfConstrainedPage(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: kContentPadding, vertical: 8),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KfEntrance(
                delay: const Duration(milliseconds: 80), dy: 40,
                child: Center(
                  child: Image.asset('assets/icons/vault.png', width: 48, height: 48,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.enhanced_encryption_rounded, color: AppTheme.accentAmber, size: 48)),
                ),
              ),
              const SizedBox(height: 20),
              KfEntrance(delay: const Duration(milliseconds: 160), dy: 50,
                child: _VaultHelpSection(
                  icon: Icons.auto_awesome_rounded, iconColor: AppTheme.accentAmber,
                  title: 'vault.help_what_title'.tr(), body: 'vault.help_what_body'.tr())),
              KfEntrance(delay: const Duration(milliseconds: 240), dy: 50,
                child: _VaultHelpSection(
                  icon: Icons.save_outlined, iconColor: AppTheme.accentAmber,
                  title: 'vault.help_storage_title'.tr(), body: 'vault.help_storage_body'.tr())),
              KfEntrance(delay: const Duration(milliseconds: 320), dy: 50,
                child: _VaultHelpSection(
                  icon: Icons.badge_outlined, iconColor: AppTheme.accentGreen,
                  title: 'vault.help_witness_title'.tr(), body: 'vault.help_witness_body'.tr())),
              KfEntrance(delay: const Duration(milliseconds: 400), dy: 50,
                child: _VaultHelpSection(
                  icon: Icons.sync_alt_rounded, iconColor: AppTheme.accentAmber,
                  title: 'vault.help_sync_title'.tr(), body: 'vault.help_sync_body'.tr())),
              KfEntrance(delay: const Duration(milliseconds: 480), dy: 50,
                child: _VaultHelpSection(
                  icon: Icons.import_export_rounded, iconColor: AppTheme.accentGreen,
                  title: 'vault.help_export_title'.tr(), body: 'vault.help_export_body'.tr())),
              const SizedBox(height: 8),
              KfEntrance(
                delay: const Duration(milliseconds: 560), dy: 40,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: const Border.fromBorderSide(BorderSide(color: AppTheme.inkBorder)),
                    color: AppTheme.inkSurface,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, color: AppTheme.inkMid, size: 18),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'vault.help_optional_note'.tr(),
                          style: const TextStyle(
                            fontFamily: AppTheme.fontMono, fontSize: 11,
                            color: AppTheme.inkLight, height: 1.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _VaultHelpSection extends StatelessWidget {
  const _VaultHelpSection({
    required this.icon, required this.iconColor,
    required this.title, required this.body,
  });
  final IconData icon;
  final Color    iconColor;
  final String   title, body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: KfCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: iconColor, size: 18),
            const SizedBox(width: 10),
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontFamily: AppTheme.fontDisplay, color: AppTheme.scaffoldLight, fontWeight: FontWeight.w500, fontSize: 14)),
          ]),
          const SizedBox(height: 10),
          Text(body, style: const TextStyle(
            fontFamily: AppTheme.fontDisplay, fontSize: 14,
            fontWeight: FontWeight.w400, color: AppTheme.inkLight, height: 1.6)),
        ]),
      ),
    );
  }
}