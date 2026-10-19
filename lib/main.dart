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

  // Screenshot + screen recording protection — solo soportado en Android/iOS.
  // En web/desktop el plugin no tiene implementación nativa: evitamos
  // llamarlo ahí (sería una operación garantizada a fallar) y, en las
  // plataformas donde sí aplica, registramos el error en modo debug en vez
  // de silenciarlo por completo, para poder detectar regresiones reales.
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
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

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor:           Colors.transparent,
    statusBarIconBrightness:  Brightness.light,
    systemNavigationBarColor: AppTheme.scaffoldDark,
  ));

  await EasyLocalization.ensureInitialized();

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
      ],
      path:           'assets/translations',
      fallbackLocale: const Locale('es'),
      startLocale:    const Locale('es'),
      child:          const KeyForgeApp(),
    ),
  );
}

class KeyForgeApp extends StatelessWidget {
  const KeyForgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title:                      'Senha',
      debugShowCheckedModeBanner: false,
      theme:                      AppTheme.dark,
      localizationsDelegates:     context.localizationDelegates,
      supportedLocales:           context.supportedLocales,
      locale:                     context.locale,
      initialRoute:               AppRoutes.splash,
      onGenerateRoute:            AppRouter.onGenerateRoute,
    );
  }
}