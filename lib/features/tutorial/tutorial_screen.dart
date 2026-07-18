import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:video_player/video_player.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../shared/layout.dart';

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
      _videoCtrl!.play();
    }).catchError((_) {
      // Si el backend de video falla en esta plataforma, no tumbamos la
      // app: mostramos el fallback y dejamos avanzar igual al usuario.
      if (mounted) setState(() => _videoError = true);
    });
    _videoCtrl!.addListener(() {
      if (_videoCtrl!.value.position >= _videoCtrl!.value.duration) {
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
      backgroundColor: AppTheme.scaffoldDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation:       0,
        leading: IconButton(
          icon:    const Icon(Icons.arrow_back_ios_rounded, color: AppTheme.inkMid),
          onPressed: _goBack,
        ),
        actions: [
          TextButton(
            onPressed: _complete,
            child: Text(
              'tutorial.skip'.tr(),
              style: const TextStyle(
                fontFamily: AppTheme.fontMono,
                color:      AppTheme.inkMid,
                fontSize:   13,
              ),
            ),
          ),
        ],
      ),
      body: KfConstrainedPage(
        child: FadeTransition(
        opacity: _fadeIn,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: kContentPadding, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'tutorial.title'.tr(),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 24),

              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _VideoContainer(controller: _videoCtrl, hasError: _videoError),
                ),
              ),

              const SizedBox(height: 28),

              AnimatedOpacity(
                opacity:  (_videoFinished || _videoError) ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                child: AnimatedSlide(
                  offset:   (_videoFinished || _videoError) ? Offset.zero : const Offset(0, 0.3),
                  duration: const Duration(milliseconds: 400),
                  curve:    Curves.easeOutCubic,
                  child: ElevatedButton(
                    onPressed: (_videoFinished || _videoError) ? _complete : null,
                    child: Text('tutorial.start'.tr()),
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
        ),
      ),
      ),
    );
  }
}

class _VideoContainer extends StatelessWidget {
  const _VideoContainer({this.controller, this.hasError = false});
  final VideoPlayerController? controller;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    if (hasError) {
      return const Center(
        child: Icon(Icons.movie_filter_outlined, size: 48, color: AppTheme.inkMid),
      );
    }
    if (controller != null && controller!.value.isInitialized) {
      return AspectRatio(
        aspectRatio: controller!.value.aspectRatio,
        child: VideoPlayer(controller!),
      );
    }
    return const Center(
      child: CircularProgressIndicator(color: AppTheme.accentAmber),
    );
  }
}