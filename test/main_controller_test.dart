import 'package:flutter_test/flutter_test.dart';
import 'package:senha/features/main/main_controller.dart';

const _golden = r'L,sXS_ZIC5^Z?#eJ%3%c'; // mismo valor que crypto_golden_test

MainController _filled() => MainController()
  ..masterCtrl.text = 'correct horse battery'
  ..pinCtrl.text    = '1234'
  ..siteCtrl.text   = 'GitHub.com'
  ..emailCtrl.text  = 'me@example.com';

/// Espera (con límite amplio) hasta que [done] sea cierto.
Future<void> _waitUntil(bool Function() done, {Duration timeout = const Duration(seconds: 60)}) async {
  final sw = Stopwatch()..start();
  while (!done()) {
    if (sw.elapsed > timeout) fail('timeout esperando la condición');
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el pre-cálculo deja la contraseña lista y generar la reutiliza', () async {
    final c = _filled();

    // Pre-cálculo: cuando termina, generar no vuelve a derivar (sin "generating" largo)
    await _waitUntil(() => c.isPrecomputeReady);
    expect(c.state, GenerationState.idle); // nada visible antes de pulsar

    await c.generate();
    expect(c.state, GenerationState.done);
    expect(c.outputCtrl.text, _golden);
    c.dispose();
  });

  test('editar una entrada tras generar oculta la contraseña vieja', () async {
    final c = _filled();
    await c.generate();
    expect(c.outputCtrl.text, _golden);

    c.pinCtrl.text = '12345';
    expect(c.state, GenerationState.idle);
    expect(c.outputCtrl.text, isEmpty);

    // Volver a generar da la contraseña de las entradas nuevas
    await c.generate();
    expect(c.state, GenerationState.done);
    expect(c.outputCtrl.text, isNot(_golden));
    c.dispose();
  });

  test('editar una entrada durante generate no muestra el resultado', () async {
    final c = _filled();
    final pending = c.generate();
    expect(c.state, GenerationState.generating);
    c.siteCtrl.text = 'gitlab.com';
    await pending;
    expect(c.state, GenerationState.idle);
    expect(c.outputCtrl.text, isEmpty);
    c.dispose();
  });
}
