import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/app_theme.dart';
import '../../core/vault_storage.dart';
import '../../shared/widgets.dart';
import '../../shared/layout.dart';

/// Pantalla de bienvenida de Vault. `VaultMainScreen` la muestra como
/// estado inicial únicamente la primera vez (no es una ruta separada: así
/// "usar un contexto" siempre hace `pop` directo de vuelta a Senha sin
/// pasar por una cadena de rutas intermedias).
class VaultWelcomeScreen extends StatefulWidget {
  const VaultWelcomeScreen({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  State<VaultWelcomeScreen> createState() => _VaultWelcomeScreenState();
}

class _VaultWelcomeScreenState extends State<VaultWelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lottieController;

  @override
  void initState() {
    super.initState();
    _lottieController = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _lottieController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldDark,
      body: KfConstrainedPage(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: kContentPadding, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                KfEntrance(
                  delay: const Duration(milliseconds: 80),
                  dy: 30,
                  child: Center(
                    child: Lottie.asset(
                      'assets/animations/vault_splash.json',
                      controller: _lottieController,
                      onLoaded: (composition) {
                        // Se establece la duración total de la composición
                        // y se reproduce únicamente una vez. Al llegar al final,
                        // se mantiene congelada en el último fotograma.
                        _lottieController
                          ..duration = composition.duration
                          ..forward();
                      },
                      width: 140,
                      height: 140,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.enhanced_encryption_rounded,
                        color: AppTheme.accentAmber,
                        size: 72,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                KfEntrance(
                  delay: const Duration(milliseconds: 180),
                  dy: 36,
                  child: Text(
                    'vault.title'.tr(),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          color: AppTheme.accentAmber,
                          fontSize: 34,
                          letterSpacing: -1,
                        ),
                  ),
                ),
                const SizedBox(height: 16),
                KfEntrance(
                  delay: const Duration(milliseconds: 260),
                  dy: 40,
                  child: Text(
                    'vault.welcome_description'.tr(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontDisplay,
                      fontSize: 15,
                      color: AppTheme.inkLight,
                      height: 1.6,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                KfEntrance(
                  delay: const Duration(milliseconds: 340),
                  dy: 30,
                  child: KfCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline_rounded,
                            color: AppTheme.inkMid, size: 18),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'vault.welcome_note'.tr(),
                            style: const TextStyle(
                              fontFamily: AppTheme.fontMono,
                              fontSize: 12,
                              color: AppTheme.inkLight,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(flex: 2),
                KfEntrance(
                  delay: const Duration(milliseconds: 440),
                  dy: 30,
                  child: SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () async {
                        await VaultStorage.markWelcomeSeen();
                        widget.onContinue();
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