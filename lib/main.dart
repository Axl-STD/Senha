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


  if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
    MediaKit.ensureInitialized();
    VideoPlayerMediaKit.ensureInitialized(
      windows: true,
      linux:   true,
    );
  }

  // Screenshot + screen recording protection — Android & iOS
  try {
    await ScreenSecure.init(
      screenshotBlock:   true,
      screenRecordBlock: true,
    );
  } catch (_) {}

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