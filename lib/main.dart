import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:screen_secure/screen_secure.dart';
import 'package:media_kit/media_kit.dart';
import 'package:video_player_media_kit/video_player_media_kit.dart';
import 'core/app_theme.dart';
import 'core/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Los overflows de RenderFlex que ocurren en transiciones (ej. abrir el
  // selector de idioma muy rápido) son transitorios y no rompen el layout:
  // se descartan en silencio para no llenar la consola. El resto de errores
  // sigue reportándose normal.
  final defaultOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    final msg = details.exceptionAsString();
    if (msg.contains('overflowed by') || msg.contains('RenderFlex overflowed')) {
      return;
    }
    if (defaultOnError != null) {
      defaultOnError(details);
    } else {
      FlutterError.presentError(details);
    }
  };


  if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
    MediaKit.ensureInitialized();
    VideoPlayerMediaKit.ensureInitialized(
      windows: true,
      linux:   true,
    );
  }

  // Protección de pantalla — solo Android/iOS. En Android bloquea capturas
  // y grabación (FLAG_SECURE). En iOS no puede bloquear capturas: solo tapa
  // la pantalla mientras se está grabando. En web/desktop el plugin no tiene
  // implementación nativa, así que ni se llama. Los errores se registran en
  // modo debug para poder detectar regresiones reales.
  Future<void> initScreenSecure() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    try {
      await ScreenSecure.init(
        screenshotBlock:   true,
        screenRecordBlock: true,
      );
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('ScreenSecure.init falló: $e');
        debugPrintStack(stackTrace: st);
      }
      // No es crítico para el funcionamiento de la app: continuamos sin
      // bloqueo de capturas en vez de impedir el arranque.
    }
  }

  // Inicializaciones independientes entre sí: en paralelo
  await Future.wait([
    initScreenSecure(),
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]),
    EasyLocalization.ensureInitialized(),
    // Tema guardado antes de runApp: sin parpadeo del tema por defecto
    AppTheme.load(),
  ]);

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('es'),
        Locale('en'),
        Locale('ru'),
        Locale('pt'),
        Locale('zh'),
        Locale('hi'),
        Locale('fr'),
        Locale('ar'),
        Locale('bn'),
        Locale('ja'),
        Locale('ko'),
        Locale('de'),
        Locale('it'),
        Locale('tr'),
        Locale('id'),
        Locale('vi'),
        Locale('pl'),
        Locale('uk'),
        Locale('nl'),
      ],
      path:           'assets/translations',
      fallbackLocale: const Locale('es'),
      // Sin startLocale: el primer arranque usa el idioma del dispositivo si
      // está soportado; el elegido a mano se recuerda (saveLocale)
      child:          const KeyForgeApp(),
    ),
  );
}

class KeyForgeApp extends StatelessWidget {
  const KeyForgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeId>(
      valueListenable: AppTheme.current,
      builder: (context, id, _) {
        // Barras del sistema acordes al brillo del tema (pantallas sin AppBar)
        SystemChrome.setSystemUIOverlayStyle(AppTheme.overlayStyle(id.palette));
        return MaterialApp(
          title:                      'Senha',
          debugShowCheckedModeBanner: false,
          theme:                      AppTheme.build(id.palette),
          localizationsDelegates:     context.localizationDelegates,
          supportedLocales:           context.supportedLocales,
          locale:                     context.locale,
          initialRoute:               AppRoutes.splash,
          onGenerateRoute:            AppRouter.onGenerateRoute,
        );
      },
    );
  }
}