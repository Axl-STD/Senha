import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'vault_models.dart';
import 'vault_storage.dart';

/// Archivo de Vault inválido, corrupto o no generado por Senha.
class VaultFileException implements Exception {
  const VaultFileException(this.message);
  final String message;
  @override
  String toString() => 'VaultFileException: $message';
}

/// Exporta/importa Vault como un archivo cifrado `.senhavault`.
///
/// Formato (binario):
///   magic "SNHV" (4) | versión (1) | salt (16) | nonce (12) | cifrado | mac (16)
/// Cifrado AES-256-GCM; la clave se deriva con HKDF-SHA256 a partir de un
/// secreto interno de la app + el salt aleatorio de cada archivo. GCM además
/// autentica: un archivo alterado o ajeno se rechaza al importar.
///
/// Nota: al estar el secreto dentro de la app, protege contra lectura casual
/// y archivos ajenos, pero no contra alguien que analice el binario de Senha.
///
/// Guardado/lectura: `file_picker` (diálogo nativo de guardar/abrir en
/// Android, iOS, Windows, macOS, Linux y Web). Si en escritorio el diálogo no
/// está disponible (ej. Linux sin zenity/kdialog) se guarda en Descargas.
final class VaultExportService {
  VaultExportService._();

  static const String fileExtension = 'senhavault';

  static const List<int> _magic = [0x53, 0x4E, 0x48, 0x56]; // "SNHV"
  static const int _formatVersion = 1;
  static const int _headerLen = 5;
  static const int _saltLen = 16, _nonceLen = 12, _macLen = 16;
  static const String _appSecret = 'senha.vault::k7Q2x-Vn9Lp4-Zt8Rw3-Hd6Ys1::v1';

  static final AesGcm _aes = AesGcm.with256bits();
  static final Hkdf _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);

  static bool get _isMobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  // ─── Cifrado ───────────────────────────────────────────────────────────

  static Future<SecretKey> _deriveKey(List<int> salt) => _hkdf.deriveKey(
        secretKey: SecretKey(utf8.encode(_appSecret)),
        nonce: salt,
        info: utf8.encode('senha-vault-file'),
      );

  static Uint8List _randomBytes(int n) {
    final r = Random.secure();
    return Uint8List.fromList(List.generate(n, (_) => r.nextInt(256)));
  }

  static Future<Uint8List> encrypt(String json) async {
    final header = [..._magic, _formatVersion];
    final salt = _randomBytes(_saltLen);
    final box = await _aes.encrypt(
      utf8.encode(json),
      secretKey: await _deriveKey(salt),
      aad: header,
    );
    return (BytesBuilder()
          ..add(header)
          ..add(salt)
          ..add(box.concatenation()))
        .toBytes();
  }

  static Future<String> decrypt(Uint8List data) async {
    if (data.length < _headerLen + _saltLen + _nonceLen + _macLen) {
      throw const VaultFileException('Archivo demasiado corto');
    }
    for (var i = 0; i < _magic.length; i++) {
      if (data[i] != _magic[i]) {
        throw const VaultFileException('No es un archivo de Vault');
      }
    }
    if (data[4] != _formatVersion) {
      throw const VaultFileException('Versión de archivo no soportada');
    }
    try {
      final header = data.sublist(0, _headerLen);
      final salt = data.sublist(_headerLen, _headerLen + _saltLen);
      final box = SecretBox.fromConcatenation(
        data.sublist(_headerLen + _saltLen),
        nonceLength: _nonceLen,
        macLength: _macLen,
      );
      final clear = await _aes.decrypt(box, secretKey: await _deriveKey(salt), aad: header);
      return utf8.decode(clear);
    } catch (_) {
      throw const VaultFileException('Archivo corrupto o alterado');
    }
  }

  // ─── Exportar ──────────────────────────────────────────────────────────

  /// Devuelve `null` si el usuario canceló, `''` si se guardó sin ruta
  /// conocida (Web), o la ruta del archivo guardado.
  static Future<String?> export() async {
    // Un Vault vacío no se exporta (debe tener al menos 1 contexto).
    if ((await VaultStorage.loadAll()).isEmpty) {
      throw const VaultFileException('Vault vacío');
    }
    final bytes = await encrypt(await VaultStorage.exportJson());
    final fileName =
        'senha_vault_${DateTime.now().toIso8601String().split('T').first}.$fileExtension';

    String? path;
    try {
      path = await FilePicker.platform.saveFile(
        dialogTitle: 'Vault',
        fileName: fileName,
        // Android/iOS/Web escriben con esto; en escritorio escribimos nosotros
        // (en macOS pasarlos acaba guardando dentro del sandbox)
        bytes: (kIsWeb || _isMobile) ? bytes : null,
        type: FileType.any,
      );
    } catch (_) {
      if (kIsWeb || _isMobile) rethrow;
      return _saveToDownloads(fileName, bytes); // escritorio sin diálogo
    }

    if (kIsWeb) return '';
    if (path == null) return null; // cancelado
    if (_isMobile) return path;

    // Escritorio: el diálogo solo devuelve la ruta; escribimos nosotros.
    if (!path.toLowerCase().endsWith('.$fileExtension')) path = '$path.$fileExtension';
    await File(path).writeAsBytes(bytes, flush: true);
    return path;
  }

  static Future<String> _saveToDownloads(String fileName, Uint8List bytes) async {
    final env = Platform.environment;
    final home = Platform.isWindows ? env['USERPROFILE'] : env['HOME'];
    if (home == null) throw const VaultFileException('Sin carpeta de destino');
    final dir = Directory('$home${Platform.pathSeparator}Downloads');
    if (!await dir.exists()) await dir.create(recursive: true);
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  // ─── Importar ──────────────────────────────────────────────────────────

  /// Elige uno o varios archivos y los descifra (no toca el Vault local).
  /// Si un archivo falla se anota su nombre y se sigue con los demás. Los
  /// contextos de todos los archivos se unen entre sí con la misma regla
  /// que [VaultStorage.mergeContexts]. Devuelve `null` si se canceló.
  static Future<VaultImportBatch?> pickAndDecrypt() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any, // filtrar por extensión falla en Android (MIME)
      allowMultiple: true,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    var contexts = <VaultContext>[];
    var okCount  = 0;
    final failed = <String>[];
    for (final file in result.files) {
      try {
        Uint8List? bytes = file.bytes;
        if (bytes == null && !kIsWeb && file.path != null) {
          bytes = await File(file.path!).readAsBytes();
        }
        if (bytes == null) throw const VaultFileException('No se pudo leer el archivo');
        final incoming = VaultStorage.parseExport(await decrypt(bytes));
        contexts = VaultStorage.mergeContexts(contexts, incoming).contexts;
        okCount++;
      } catch (_) {
        failed.add(file.name);
      }
    }
    return VaultImportBatch(fileCount: okCount, contexts: contexts, failedFiles: failed);
  }
}

/// Archivos de Vault elegidos y descifrados, pendientes de aplicar.
final class VaultImportBatch {
  const VaultImportBatch({
    required this.fileCount,
    required this.contexts,
    required this.failedFiles,
  });

  final int fileCount;               // archivos leídos correctamente
  final List<VaultContext> contexts; // ya unidos entre sí
  final List<String> failedFiles;    // nombres de los que no se pudieron leer
}
