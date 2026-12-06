import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/app_theme.dart';
import '../../core/vault_storage.dart';
import '../../shared/widgets.dart';
import '../../shared/layout.dart';

/// Pantalla de bienvenida de Vault. `VaultMainScreen` la muestra como
/// estado inicial únicamente la primera vez (no es una ruta separada: así
/// "usar un contexto" siempre hace `pop` directo de vuelta a Senha sin
/// pasar por una cadena de rutas intermedias).
class VaultWelcomeScreen extends StatelessWidget {
  const VaultWelcomeScreen({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.c.scaffold,
      body: KfConstrainedPage(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: kContentPadding, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                KfEntrance(
                  delay: const Duration(milliseconds: 80), dy: 30,
                  child: Center(
                    child: RepaintBoundary(
                      child: Image.asset(
                        'assets/animations/vault_splash.webp',
                        width: 140, height: 140,
                        gaplessPlayback: true,
                        filterQuality: FilterQuality.medium,
                        // Tinte barato (sin capa); aquí no hay rebuild por tecla
                        color: context.c.ink, colorBlendMode: BlendMode.modulate,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.enhanced_encryption_rounded,
                          color: context.c.ink, size: 72,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                KfEntrance(
                  delay: const Duration(milliseconds: 180), dy: 36,
                  child: Text(
                    'vault.title'.tr(),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      fontFamily: AppTheme.fontBrand, color: context.c.ink, fontSize: 34, letterSpacing: -1,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                KfEntrance(
                  delay: const Duration(milliseconds: 260), dy: 40,
                  child: Text(
                    'vault.welcome_description'.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.fontDisplay, fontSize: 16,
                      color: context.c.inkLight, height: 1.55,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                KfEntrance(
                  delay: const Duration(milliseconds: 340), dy: 30,
                  child: KfCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded,
                            color: context.c.inkMid, size: 18),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'vault.welcome_note'.tr(),
                            style: TextStyle(
                              fontFamily: AppTheme.fontDisplay, fontSize: 13,
                              color: context.c.inkLight, height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(flex: 2),
                KfEntrance(
                  delay: const Duration(milliseconds: 440), dy: 30,
                  child: SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () async {
                        await VaultStorage.markWelcomeSeen();
                        onContinue();
                      },
                      child: Text('vault.continue'.tr()),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}