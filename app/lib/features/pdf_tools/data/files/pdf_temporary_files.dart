import 'dart:io';

import '../../../../core/sharing/temporary_exported_files.dart';

/// A pasta temporária do PDF: as cópias de trabalho e os arquivos gerados. Ela
/// fica em `tmp/`, que o iOS não põe no backup.
///
/// Os nomes no disco não levam nada do nome que a pessoa deu ao arquivo. Quem
/// grava aqui pede o caminho a [newFilePath], para a limpeza reconhecê-lo.
///
/// `app/` chama [deleteAll] na abertura e [deleteExpiredFiles] quando o app
/// volta à frente.
final class PdfTemporaryFiles extends TemporaryExportedFiles {
  PdfTemporaryFiles({Directory? temporary, super.sharedFileGrace, super.now})
    : super(
        directory: () async => Directory(
          '${(temporary ?? Directory.systemTemp).path}/$folderName',
        ),
        owns: (name) => name.startsWith(_prefix),
      );

  static const folderName = 'pdf_tools';
  static const _prefix = 'pdf_';

  int _count = 0;

  /// Um caminho novo, ainda sem arquivo, com a pasta já criada. [extension] vem
  /// sem o ponto e pode ser vazia.
  Future<String> newFilePath(String extension) async {
    await waitForCleanup();
    final folder = await (await directory()).create(recursive: true);
    final name = '$_prefix${DateTime.now().microsecondsSinceEpoch}_${_count++}';
    return '${folder.path}/$name${extension.isEmpty ? '' : '.$extension'}';
  }

  /// Se [path] é um arquivo desta pasta.
  Future<bool> contains(String path) async =>
      File(path).parent.path == (await directory()).path;
}
