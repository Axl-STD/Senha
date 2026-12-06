import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Aplana el JSON anidado a {"seccion.clave": valor}.
Map<String, String> _flatten(Map<String, dynamic> json, [String prefix = '']) {
  final out = <String, String>{};
  json.forEach((k, v) {
    if (v is Map<String, dynamic>) {
      out.addAll(_flatten(v, '$prefix$k.'));
    } else {
      out['$prefix$k'] = v as String;
    }
  });
  return out;
}

/// Placeholders de easy_localization: `{}` y `{nombre}`.
List<String> _placeholders(String s) =>
    RegExp(r'\{[^{}]*\}').allMatches(s).map((m) => m.group(0)!).toList()..sort();

Map<String, String> _load(String path) =>
    _flatten(jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>);

void main() {
  const dir = 'assets/translations';
  final es = _load('$dir/es.json');
  final files = Directory(dir)
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))
      .toList();

  test('están los 19 idiomas soportados', () {
    final codes = files.map((f) => f.uri.pathSegments.last.replaceAll('.json', '')).toSet();
    expect(codes, {
      'es', 'en', 'ru', 'pt', 'zh', 'hi', 'fr', 'ar', 'bn', 'ja', 'ko',
      'de', 'it', 'tr', 'id', 'vi', 'pl', 'uk', 'nl',
    });
  });

  for (final file in files) {
    final name = file.uri.pathSegments.last;
    test('$name tiene las mismas claves y placeholders que es.json', () {
      final t = _load(file.path);
      expect(t.keys.toSet().difference(es.keys.toSet()), isEmpty, reason: 'claves de más');
      expect(es.keys.toSet().difference(t.keys.toSet()), isEmpty, reason: 'claves que faltan');
      for (final key in es.keys) {
        expect(_placeholders(t[key]!), _placeholders(es[key]!), reason: '$name → $key');
        expect(t[key]!.trim(), isNotEmpty, reason: '$name → $key vacío');
      }
    });
  }
}
