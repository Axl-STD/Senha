import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senha/core/app_theme.dart';
import 'package:senha/features/main/main_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _idle = find.byWidgetPredicate((w) =>
    w is Image && w.image is AssetImage &&
    (w.image as AssetImage).assetName.endsWith('main_idle.webp'));

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('teclear no reconstruye la animación; cambiar de tema sí la retiñe', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    await tester.pumpWidget(EasyLocalization(
      supportedLocales: const [Locale('es')],
      path:             'assets/translations',
      fallbackLocale:   const Locale('es'),
      child: Builder(builder: (context) => ValueListenableBuilder<AppThemeId>(
        valueListenable: AppTheme.current,
        builder: (context, id, _) => MaterialApp(
          theme:                  AppTheme.build(id.palette),
          localizationsDelegates: context.localizationDelegates,
          supportedLocales:       context.supportedLocales,
          locale:                 context.locale,
          home:                   const MainScreen(),
        ),
      )),
    ));
    for (var i = 0; i < 50 && _idle.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 2));

    final before = tester.widget<Image>(_idle);
    expect(before.colorBlendMode, BlendMode.modulate);
    expect(before.color, AppThemeId.breu.palette.colors.ink);

    await tester.enterText(find.byType(TextField).at(2), 'github'); // sitio
    await tester.pump();
    expect(identical(tester.widget<Image>(_idle), before), isTrue);

    AppTheme.current.value = AppThemeId.papel;
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(tester.widget<Image>(_idle).color, AppThemeId.papel.palette.colors.ink);
    AppTheme.current.value = AppThemeId.breu;
  });
}
