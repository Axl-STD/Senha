import 'dart:async';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:lottie/lottie.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;

  // ── Slide-up independiente por elemento (no toca el Lottie) ───────────────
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

    Timer(const Duration(milliseconds: 5000), _navigate);

    // Arrancar en el primer frame disponible — evita el frame en negro/quieto
    // que se percibe si forward() corre antes de que haya algo pintado.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.forward();
    });
  }

  Future<void> _navigate() async {
    if (!mounted) return;
    final destination = await AppRouter.getInitialDestination();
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
    return Scaffold(
      backgroundColor: AppTheme.scaffoldDark,
      body: Center(
        child: FadeTransition(
          opacity: _opacity,
          child: ScaleTransition(
            scale: _scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LottieOrFallback(controller: _controller),
                const SizedBox(height: 32),
                _SlideUp(
                  slide: _titleSlide,
                  fade:  _titleFade,
                  child: ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [AppTheme.accentAmber, Color.fromARGB(255, 112, 112, 112)],
                    ).createShader(bounds),
                    child: Text(
                      'Senha',
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        fontFamily: AppTheme.fontBrand,
                        color: Colors.white,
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
                    style: const TextStyle(
                      fontFamily: AppTheme.fontMono,
                      fontSize: 13,
                      color: AppTheme.inkMid,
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
                      backgroundColor: AppTheme.inkBorder,
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(AppTheme.accentAmber),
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

class _LottieOrFallback extends StatefulWidget {
  final Animation<double> controller; // Recibe el controlador padre

  const _LottieOrFallback({required this.controller});

  @override
  State<_LottieOrFallback> createState() => _LottieOrFallbackState();
}

class _LottieOrFallbackState extends State<_LottieOrFallback> {
  // Precarga la composición — evita el delay de decodificar el JSON
  // justo cuando la animación padre ya está corriendo.
  final _composition = AssetLottie('assets/animations/splash_key.json').load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LottieComposition>(
      future: _composition,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          // Placeholder del mismo tamaño — sin parpadeo de layout
          return const SizedBox(width: 160, height: 160);
        }
        return Lottie(
          composition: snapshot.data,
          width: 160,
          height: 160,
          fit: BoxFit.contain,
          repeat: false,
          delegates: LottieDelegates(
            text: (initialText) => initialText,
          ),
        );
      },
    );
  }
}