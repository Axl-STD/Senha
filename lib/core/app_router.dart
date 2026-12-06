import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';
import '../features/splash/splash_screen.dart';
import '../features/intro/intro_screen.dart';
import '../features/tutorial/tutorial_screen.dart';
import '../features/main/main_screen.dart';
import '../features/help/help_screen.dart';
import '../features/vault/vault_main_screen.dart';
import '../features/vault/vault_help_screen.dart';

abstract final class AppRoutes {
  static const String splash   = '/';
  static const String intro    = '/intro';
  static const String tutorial = '/tutorial';
  static const String main     = '/main';
  static const String help     = '/help';
  static const String vault    = '/vault';
  static const String vaultHelp = '/vault/help';
}

abstract final class AppRouter {
  static const String _kOnboardingKey = 'has_seen_onboarding';

  /// Determina a qué pantalla inicializar la app según si el usuario ya completó el onboarding.
  static Future<String> getInitialDestination() async {
    final prefs  = await SharedPreferences.getInstance();
    final seen   = prefs.getBool(_kOnboardingKey) ?? false;
    return seen ? AppRoutes.main : AppRoutes.intro;
  }

  /// Marca el onboarding como completado para que la próxima vez se vaya directo a la pantalla principal.
  static Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingKey, true);
  }

  // ─── Route builder ───────────────────────────────────────────────────────

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    return switch (settings.name) {
      AppRoutes.splash   => _fade(const SplashScreen()),
      AppRoutes.intro    => _slide(const IntroScreen(), fromRight: true),
      AppRoutes.tutorial => _slide(const TutorialScreen(), fromRight: true),
      AppRoutes.main     => _fade(const MainScreen()),
      AppRoutes.help     => _slide(const HelpScreen(), fromRight: true),
      AppRoutes.vault    => _vault(const VaultMainScreen()),
      AppRoutes.vaultHelp => _slide(const VaultHelpScreen(), fromRight: true),
      _                  => _fade(const MainScreen()),
    };
  }

  // ─── Transition builders ─────────────────────────────────────────────────

  static PageRouteBuilder<void> _fade(Widget child) {
    return PageRouteBuilder(
      pageBuilder: (_, __, ___) => child,
      transitionDuration: const Duration(milliseconds: 500),
      reverseTransitionDuration: const Duration(milliseconds: 350),
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        );
      },
    );
  }

  /// Transición Senha <-> Vault: da la ilusión de una sola ventana.
  /// Ida (300 ms): Senha se desvanece hacia negro; al terminar, los
  /// elementos de Vault entran con sus propios `KfEntrance`.
  /// Vuelta (650 ms): primero el contenido de Vault se desvanece (~300 ms),
  /// luego el fondo negro se disuelve y Senha vuelve a animar su entrada.
  static PageRouteBuilder<void> _vault(Widget child) {
    double iv(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
    return PageRouteBuilder(
      pageBuilder: (_, __, ___) => child,
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 650),
      transitionsBuilder: (context, animation, __, child) {
        return AnimatedBuilder(
          animation: animation,
          builder: (_, __) {
            final t = animation.value;
            final double cover, content;
            if (animation.status == AnimationStatus.reverse) {
              cover   = Curves.easeIn.transform(iv(t, 0.0, 0.54));
              content = Curves.easeIn.transform(iv(t, 0.54, 1.0));
            } else {
              cover = content = Curves.easeOut.transform(t);
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                Opacity(opacity: cover, child: ColoredBox(color: context.c.scaffold)),
                Opacity(opacity: content, child: child),
              ],
            );
          },
        );
      },
    );
  }

  static PageRouteBuilder<void> _slide(Widget child, {bool fromRight = true}) {
    final begin = fromRight ? const Offset(1.0, 0.0) : const Offset(-1.0, 0.0);
    return PageRouteBuilder(
      pageBuilder: (_, __, ___) => child,
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      transitionsBuilder: (_, animation, secondaryAnimation, child) {
        // se usa SlideTransition para la entrada y salida de la pantalla, y FadeTransition para la opacidad de la pantalla entrante
        final slideIn = Tween<Offset>(begin: begin, end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        );
        final fadeIn = CurvedAnimation(parent: animation, curve: Curves.easeOut);
        // La pantalla saliente se desliza hacia la izquierda (o derecha) ligeramente, mientras que la entrante se desliza desde el borde de la pantalla.
        final slideOut = Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-0.15, 0.0),
        ).animate(CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeIn));

        return SlideTransition(
          position: slideOut,
          child: SlideTransition(
            position: slideIn,
            child: FadeTransition(opacity: fadeIn, child: child),
          ),
        );
      },
    );
  }
}