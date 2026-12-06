import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senha/core/app_theme.dart';
import 'package:senha/features/main/main_controller.dart';
import 'package:senha/features/main/main_screen.dart';

const _golden = r'L,sXS_ZIC5^Z?#eJ%3%c'; // mismo valor que crypto_golden_test

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.build(AppThemeId.brasa.palette),
  home: Scaffold(body: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('la agrupación es solo visual: los grupos unidos son la contraseña exacta', () {
    for (final p in [_golden, 'abc', 'abcd', 'a' * 64, '']) {
      final groups = passwordGroups(p);
      expect(groups.join(), p);
      expect(groups.every((g) => g.length <= 4 && !g.contains(' ')), isTrue);
    }
  });

  test('copiar pone en el portapapeles la contraseña sin espacios ni separadores', () async {
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    final c = MainController()
      ..masterCtrl.text = 'correct horse battery'
      ..pinCtrl.text    = '1234'
      ..siteCtrl.text   = 'GitHub.com'
      ..emailCtrl.text  = 'me@example.com';
    await c.generate();
    await c.copyToClipboard();
    expect(copied, _golden);
    expect(copied, isNot(contains(' ')));
    c.dispose();
  });

  testWidgets('seleccionar los bloques no cuela separadores visuales', (tester) async {
    SelectedContent? selected;
    await tester.pumpWidget(_app(SelectionArea(
      onSelectionChanged: (c) => selected = c,
      child: const PasswordBlocks(password: _golden, visible: true),
    )));
    // Hay varios bloques (el hueco entre ellos es espacio del Wrap)
    expect(find.byType(RichText), findsNWidgets(passwordGroups(_golden).length));
    final region = tester.state<SelectableRegionState>(find.byType(SelectableRegion));
    region.selectAll();
    await tester.pump();
    expect(selected?.plainText, _golden);
  });

  testWidgets('dígitos y símbolos se colorean con pwDigit y pwSymbol', (tester) async {
    final c = AppThemeId.brasa.palette.colors;
    final span = passwordSpan('k7#Q', c);
    final colors = [
      for (final s in span.children!.cast<TextSpan>())
        for (final _ in s.text!.split('')) s.style!.color,
    ];
    expect(colors, [c.ink, c.pwDigit, c.pwSymbol, c.ink]);
  });

  test('los ids de tema viejos se mapean a los nuevos', () {
    expect(AppTheme.parseId('obsidian'), AppThemeId.breu);
    expect(AppTheme.parseId('midnight'), AppThemeId.brasa);
    expect(AppTheme.parseId('paper'),    AppThemeId.papel);
    expect(AppTheme.parseId('frost'),    AppThemeId.cal);
    expect(AppTheme.parseId('cal'),      AppThemeId.cal);
    expect(AppTheme.parseId(null),       AppThemeId.breu);
    expect(AppTheme.parseId('raro'),     AppThemeId.breu);
  });
}
