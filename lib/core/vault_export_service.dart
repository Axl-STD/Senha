import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'vault_storage.dart';

/// Exporta/importa el contenido de Vault como archivo `.json`, cubriendo
/// las 5 plataformas soportadas por Senha.
///
/// Análisis de viabilidad:
/// - `share_plus` resuelve el "compartir archivo" de forma nativa en cada
///   plataforma sin que Senha tenga que implementar nada distinto por SO:
///   en Android/iOS abre la hoja de compartir del sistema (guardar en
///   Archivos, enviar por otra app, etc); en Windows/macOS/Linux, donde no
///   existe una "hoja de compartir" del sistema operativo, abre un diálogo
///   nativo de "Guardar como"; en Web dispara la descarga del archivo por
///   el navegador. Un solo llamado cubre los 3 comportamientos.
/// - `file_picker` resuelve la lectura de vuelta con la misma cobertura,
///   incluyendo lectura por bytes (`withData: true`), imprescindible en
///   Web porque ahí no existe filesystem real al que apuntar con una ruta.
///
/// Con ambos paquetes ampliamente mantenidos y ya soportando las 5
/// plataformas del proyecto, la propuesta es viable sin trabajo adicional
/// por plataforma — por eso se implementa en esta primera versión.
final class VaultExportService {
  VaultExportService._();

  static Future<void> export() async {
    final jsonStr = await VaultStorage.exportJson();
    final bytes = utf8.encode(jsonStr);
    final fileName =
        'senha_vault_${DateTime.now().toIso8601String().split('T').first}.json';

    await Share.shareXFiles(
      [XFile.fromData(bytes, name: fileName, mimeType: 'application/json')],
      subject: fileName,
    );
  }

  /// Retorna la cantidad de contextos que traía el archivo importado, o
  /// `null` si el usuario canceló la selección.
  static Future<int?> import() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true, // requerido para que funcione también en Web
    );
    if (result == null || result.files.isEmpty) return null;

    final bytes = result.files.single.bytes;
    if (bytes == null) return null;

    return VaultStorage.importJson(utf8.decode(bytes));
  }
}
