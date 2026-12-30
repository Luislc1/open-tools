import 'dart:io';

import 'package:flutter/services.dart';

import '../../../../core/files/temporary_files.dart';
import '../../../../core/result.dart';
import '../../domain/document_camera.dart';
import '../scanner.g.dart';

/// A pasta temporária do digitalizador. O app usa uma só instância para a
/// câmera, o processamento, a exportação e a limpeza.
TemporaryFiles scanTemporaryFiles({Directory? temporary}) =>
    TemporaryFiles('doc_scanner', prefix: 'scan_', temporary: temporary);

/// [DocumentCamera] pela câmera de documentos da Apple.
final class AppleDocumentCamera implements DocumentCamera {
  AppleDocumentCamera({required this._files, DocumentCameraApi? api})
    : _api = api ?? DocumentCameraApi();

  /// "Sem espaço no dispositivo", no iOS, no macOS e no Linux.
  static const _noSpaceLeft = 28;

  final TemporaryFiles _files;
  final DocumentCameraApi _api;

  @override
  Future<Result<List<String>>> scan() async {
    try {
      // O Swift grava direto na pasta, que precisa existir.
      final folder = File(await _files.newFilePath('')).parent.path;
      return Ok(List.unmodifiable(await _api.scan(folder, _files.prefix)));
    } on PlatformException catch (error) {
      // Só o código é lido: a mensagem pode levar caminhos.
      return Err(switch (error.code) {
        'unavailable' => const ScanCameraUnavailable(),
        'permission-denied' => const ScanPermissionDenied(),
        'out-of-space' => const ScanOutOfSpace(),
        _ => const ScanOperationFailed(),
      });
    } on FileSystemException catch (error) {
      return Err(
        error.osError?.errorCode == _noSpaceLeft
            ? const ScanOutOfSpace()
            : const ScanOperationFailed(),
      );
    }
  }
}
