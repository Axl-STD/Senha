import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

// Logo estático (blanco sobre transparente, 480 px = 3x de 160 dp)
const String _kSplashArt = 'assets/icons/senha_splash.webp';

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // Se resuelve en paralelo con la animación de entrada. Si falla la lectura
  // de preferencias, se arranca por la intro en vez de quedarse bloqueado.
  final Future<String> _destination =
      AppRouter.getInitialDestination().catchError((_) => AppRoutes.intro);
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;

  // ── Slide-up independiente por elemento (no toca el logo) ────────────
  late final Animation<double> _titleSlide;
  late final Animation<double> _titleFade;
  late final Animation<double> _taglineSlide;
  late final Animation<double> _taglineFade;
  late final Animation<double> _barSlide;
  late final Animation<double> _barFade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _opacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );
    _scale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
      ),
    );

    // Título "Senha" — entra primero
    _titleSlide = Tween<double>(begin: 24.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.35, 0.75, curve: Curves.easeOutCubic)),
    );
    _titleFade = CurvedAnimation(
      parent: _controller, curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
    );

    // Frase/tagline — entra después del título
    _taglineSlide = Tween<double>(begin: 18.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.5, 0.85, curve: Curves.easeOutCubic)),
    );
    _taglineFade = CurvedAnimation(
      parent: _controller, curve: const Interval(0.5, 0.85, curve: Curves.easeOut),
    );

    // Barra de progreso — entra al final
    _barSlide = Tween<double>(begin: 14.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.65, 1.0, curve: Curves.easeOutCubic)),
    );
    _barFade = CurvedAnimation(
      parent: _controller, curve: const Interval(0.65, 1.0, curve: Curves.easeOut),
    );

    // Arrancar en el primer frame disponible — evita el frame en negro/quieto
    // que se percibe si forward() corre antes de que haya algo pintado.
    // Se navega cuando terminan la entrada (~1.2 s) Y el destino.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.forward().then((_) => _navigate());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage(_kSplashArt), context);
  }

  Future<void> _navigate() async {
    final destination = await _destination;
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(destination);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Splash fijo en Breu, sea cual sea el tema: continuidad con el splash
    // nativo #0A0A0B. El cambio a un tema claro ocurre en el fundido de salida.
    final c = AppThemeId.breu.palette.colors;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyle(AppThemeId.breu.palette),
      child: Scaffold(
      backgroundColor: c.scaffold,
      body: Center(
        child: FadeTransition(
          opacity: _opacity,
          child: ScaleTransition(
            scale: _scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  _kSplashArt,
                  color: c.ink, // logo blanco teñido con la tinta
                  width: 160, height: 160,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, __, ___) => const SizedBox(width: 160, height: 160),
                ),
                const SizedBox(height: 32),
                _SlideUp(
                  slide: _titleSlide,
                  fade:  _titleFade,
                  child: ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [c.ink, c.inkMid],
                    ).createShader(bounds),
                    child: Text(
                      'Senha',
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        fontFamily: AppTheme.fontBrand,
                        color: Colors.white, // fijo: máscara del degradado
                        fontSize: 40,
                        letterSpacing: -1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _SlideUp(
                  slide: _taglineSlide,
                  fade:  _taglineFade,
                  child: Text(
                    'splash.tagline'.tr(),
                    style: TextStyle(
                      fontFamily: AppTheme.fontMono,
                      fontSize: 13,
                      color: c.inkMid,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 64),
                _SlideUp(
                  slide: _barSlide,
                  fade:  _barFade,
                  child: SizedBox(
                    width: 100,
                    child: LinearProgressIndicator(
                      backgroundColor: c.inkBorder,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(c.accentAmber),
                      borderRadius: BorderRadius.circular(4),
                      minHeight: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// Slide-up (de abajo hacia arriba) + fade, independiente del Scale/Fade padre.
class _SlideUp extends StatelessWidget {
  const _SlideUp({required this.slide, required this.fade, required this.child});
  final Animation<double> slide;
  final Animation<double> fade;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: slide,
      builder: (_, c) => Opacity(
        opacity: fade.value,
        child: Transform.translate(
          offset: Offset(0, slide.value),
          child: c,
        ),
      ),
      child: child,
    );
  }
}
