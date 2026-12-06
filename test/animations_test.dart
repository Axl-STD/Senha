import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // repetitionCount: 0 = se reproduce una vez, -1 = bucle infinito
  const expected = {
    'vault_splash': (frames: 84,  repeat: -1),
    'main_idle':    (frames: 144, repeat: -1),  // 12 fps, 12 s
    'vault_idle':   (frames: 144, repeat: -1),
  };

  for (final e in expected.entries) {
    testWidgets('${e.key}.webp se decodifica con loop correcto', (tester) async {
      await tester.runAsync(() async {
        final bytes = File('assets/animations/${e.key}.webp').readAsBytesSync();
        final codec = await ui.instantiateImageCodec(bytes);
        expect(codec.frameCount, e.value.frames);
        expect(codec.repetitionCount, e.value.repeat);
        final frame = await codec.getNextFrame();
        expect(frame.image.width, greaterThanOrEqualTo(270));
        frame.image.dispose();
        codec.dispose();
      });
    });
  }
}
