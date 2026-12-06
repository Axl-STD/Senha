import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senha/core/app_theme.dart';
import 'package:senha/features/main/main_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Con la fuente de test cada glifo mide 1 em: hay que medir con las reales.
Future<void> _loadFonts() async {
  const fonts = {
    AppTheme.fontBrand:   ['Syne-Regular', 'Syne-Bold', 'Syne-ExtraBold'],
    AppTheme.fontDisplay: ['Geologica-Regular', 'Geologica-Medium', 'Geologica-SemiBold', 'Geologica-Bold'],
    AppTheme.fontMono:    ['SourceCodePro-Regular', 'SourceCodePro-Medium', 'SourceCodePro-Bold'],
  };
  for (final e in fonts.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await loader.load();
  }
}

RenderParagraph _paragraph(WidgetTester tester, String text) => tester
    .renderObjectList<RenderParagraph>(find.byType(RichText))
    .firstWhere((p) => p.text.toPlainText() == text);

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('a 320 dp ni "Versión" ni el aviso del portapapeles se cortan', (tester) async {
    await tester.runAsync(_loadFonts);
    await tester.binding.setSurfaceSize(const Size(320, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(EasyLocalization(
      supportedLocales: const [Locale('es')],
      path:             'assets/translations',
      fallbackLocale:   const Locale('es'),
      child: Builder(builder: (context) => MaterialApp(
        theme:                  AppTheme.build(AppThemeId.breu.palette),
        localizationsDelegates: context.localizationDelegates,
        supportedLocales:       context.supportedLocales,
        locale:                 context.locale,
        home:                   const MainScreen(),
      )),
    ));
    final fields = find.byType(TextField);
    for (var i = 0; i < 50 && fields.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 2));

    // Orden: maestra, PIN, sitio, correo, versión
    await tester.enterText(fields.at(0), 'maestra');
    await tester.enterText(fields.at(1), '1234');
    await tester.enterText(fields.at(2), 'github');
    await tester.enterText(fields.at(3), 'yo@correo.com');
    await tester.pump();
    // El overlay de sugerencias del sitio tapa el botón: se pulsa directamente
    tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed!();

    final clip = find.text('main.clipboard_clear'.tr());
    for (var i = 0; i < 200 && clip.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(clip, findsOneWidget);

    final version = _paragraph(tester, 'Versión');
    expect(version.getMaxIntrinsicWidth(double.infinity), lessThanOrEqualTo(version.size.width + 0.5));
    final footer = _paragraph(tester, 'main.clipboard_clear'.tr());
    expect(footer.didExceedMaxLines, isFalse);
    // Cabe la palabra más larga: no se parte a mitad («Portapa peles»)
    expect(footer.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(footer.size.width + 0.5));
  });
}
