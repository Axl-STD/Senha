import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:video_player/video_player.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';

class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _videoCtrl;
  bool _videoFinished = false;
  bool _videoError    = false;
  late final AnimationController _fadeCtrl;
  late final Animation<double>   _fadeIn;

  @override
  void initState() {
    super.initState();

    _fadeCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 600),
    )..forward();

    _fadeIn = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);

    _videoCtrl = VideoPlayerController.asset('assets/videos/tuto_video.mp4');
    _videoCtrl!.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      // En web el autoplay con sonido está bloqueado por el navegador
      if (kIsWeb) _videoCtrl!.setVolume(0);
      _videoCtrl!.play();
    }).catchError((_) {
      // Si el backend de video falla en esta plataforma, no tumbamos la
      // app: mostramos el fallback y dejamos avanzar igual al usuario.
      if (mounted) setState(() => _videoError = true);
    });
    _videoCtrl!.addListener(() {
      // Antes de inicializar position y duration valen 0: no cuenta como fin
      final v = _videoCtrl!.value;
      if (v.isInitialized && !_videoFinished && v.position >= v.duration) {
        if (mounted) setState(() => _videoFinished = true);
      }
    });
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _videoCtrl?.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    await AppRouter.completeOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.main);
  }

  // Si se llegó vía pushReplacementNamed (primera vez, desde Intro) no hay
  // ruta previa en el stack — pop() dejaría pantalla negra. En ese caso
  // navegamos explícitamente a Intro en vez de hacer pop().
  void _goBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.intro);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: Navigator.of(context).canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
      backgroundColor: context.c.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation:       0,
        centerTitle:     true,
        leading: IconButton(
          icon:    Icon(Icons.arrow_back_ios_rounded, color: context.c.inkMid),
          onPressed: _goBack,
        ),
        // Título en la barra: todo el alto restante es para el video (9:16)
        title: Text(
          'tutorial.title'.tr(),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(letterSpacing: -0.2),
        ),
        actions: [
          TextButton(
            onPressed: _complete,
            child: Text(
              'tutorial.skip'.tr(),
              style: TextStyle(
                fontFamily: AppTheme.fontMono,
                color:      context.c.inkMid,
                fontSize:   13,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: FadeTransition(
          opacity: _fadeIn,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Center(
              child: _VideoContainer(
                controller: _videoCtrl,
                hasError:   _videoError,
                done:       _videoFinished || _videoError,
                onStart:    _complete,
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _VideoContainer extends StatelessWidget {
  const _VideoContainer({
    required this.controller,
    required this.hasError,
    required this.done,
    required this.onStart,
  });
  final VideoPlayerController? controller;
  final bool hasError;
  final bool done;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final ctrl  = controller;
    final ready = ctrl != null && ctrl.value.isInitialized && !hasError;
    // El mayor 9:16 que quepa en el hueco (alto en escritorio, ancho en móvil)
    return AspectRatio(
      aspectRatio: ready ? ctrl.value.aspectRatio : 9 / 16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (ready)
              GestureDetector(
                // Tocar el video pausa/reanuda
                onTap: () => ctrl.value.isPlaying ? ctrl.pause() : ctrl.play(),
                child: VideoPlayer(ctrl),
              )
            else
              ColoredBox(
                color: context.c.inkSurface,
                child: Center(
                  child: hasError
                      ? Icon(Icons.movie_filter_outlined, size: 48, color: context.c.inkMid)
                      // Color del indicador: progressIndicatorTheme (acento)
                      : const CircularProgressIndicator(),
                ),
              ),
            if (ready)
              ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: ctrl,
                builder: (context, v, _) => IgnorePointer(
                  child: AnimatedOpacity(
                    opacity:  !v.isPlaying && !done ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                        child: Padding(
                          padding: EdgeInsets.all(14),
                          child: Icon(Icons.play_arrow_rounded, size: 36, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            // Al terminar, el botón aparece sobre el video (no reserva hueco)
            Positioned(
              left: 16, right: 16, bottom: 16,
              child: IgnorePointer(
                ignoring: !done,
                child: AnimatedOpacity(
                  opacity:  done ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 400),
                  child: AnimatedSlide(
                    offset:   done ? Offset.zero : const Offset(0, 0.3),
                    duration: const Duration(milliseconds: 400),
                    curve:    Curves.easeOutCubic,
                    child: ElevatedButton(
                      onPressed: done ? onStart : null,
                      child: Text('tutorial.start'.tr()),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
