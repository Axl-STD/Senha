import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senha/core/app_theme.dart';
import 'package:senha/features/main/main_screen.dart';
import 'package:senha/shared/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(EasyLocalization(
    supportedLocales: const [Locale('es')],
    path:             'assets/translations',
    fallbackLocale:   const Locale('es'),
    child: Builder(builder: (context) => MaterialApp(
      theme:                  AppTheme.build(AppThemeId.breu.palette),
      localizationsDelegates: context.localizationDelegates,
      supportedLocales:       context.supportedLocales,
      locale:                 context.locale,
      home: Scaffold(body: Builder(builder: (context) => TextButton(
        onPressed: () => showPreferencesSheet(context),
        child: const Text('abrir'),
      ))),
    )),
  ));
  // easy_localization carga los JSON fuera del reloj falso de los tests
  for (var i = 0; i < 50 && find.text('abrir').evaluate().isEmpty; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  expect(find.byType(KfLanguageTile), findsWidgets);
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  // Un solo testWidgets: easy_localization no vuelve a cargar los JSON en un
  // segundo test del mismo archivo
  testWidgets('arrastrar hacia abajo la manija o la lista cierra el sheet de preferencias (tema + idioma)', (tester) async {
    await _pumpApp(tester);

    await _open(tester);
    final sheet = tester.getRect(find.byType(BottomSheet));
    // La manija de Material está en los primeros píxeles del sheet
    await tester.dragFrom(Offset(sheet.center.dx, sheet.top + 12), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);

    // Con la lista arriba del todo, arrastrarla hacia abajo también cierra
    await _open(tester);
    await tester.drag(find.byType(KfLanguageTile).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });
}
