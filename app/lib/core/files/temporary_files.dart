import 'dart:io';

import '../sharing/temporary_exported_files.dart';

/// A pasta temporária de um módulo: as cópias de trabalho e os arquivos
/// gerados. Ela fica em `tmp/`, que o iOS não põe no backup.
///
/// Os nomes no disco não levam nada do nome que a pessoa deu ao arquivo. Quem
/// grava aqui pede o caminho a [newFilePath], para a limpeza reconhecê-lo.
///
/// `app/` chama [deleteAll] na abertura e [deleteExpiredFiles] quando o app
/// volta à frente.
class TemporaryFiles extends TemporaryExportedFiles {
  /// [folder] é o nome da pasta dentro da temporária, e [prefix] começa o nome
  /// de todo arquivo dela: só o que o leva é apagado.
  ///
  /// [folder] é um nome simples, e [prefix], de 1 a 16 letras ou números
  /// seguidos de `_`, a mesma regra da ponte com o Swift. Fora disso é erro de
  /// programação: um prefixo vazio faria a limpeza apagar tudo na pasta.
  TemporaryFiles(
    String folder, {
    required this.prefix,
    Directory? temporary,
    super.sharedFileGrace,
    super.now,
  }) : super(
         directory: () async =>
             Directory('${(temporary ?? Directory.systemTemp).path}/$folder'),
         owns: (name) => name.startsWith(prefix),
       ) {
    if (folder.isEmpty ||
        folder == '.' ||
        folder.contains('..') ||
        folder.contains('/')) {
      throw ArgumentError.value(folder, 'folder', 'não é um nome simples');
    }
    if (!_validPrefix.hasMatch(prefix)) {
      throw ArgumentError.value(prefix, 'prefix', 'fora da regra');
    }
  }

  static final _validPrefix = RegExp(r'^[A-Za-z0-9]{1,16}_$');

  final String prefix;

  int _count = 0;

  /// Um caminho novo, ainda sem arquivo, com a pasta já criada. [extension] vem
  /// sem o ponto e pode ser vazia.
  Future<String> newFilePath(String extension) async {
    await waitForCleanup();
    final folder = await (await directory()).create(recursive: true);
    final name = '$prefix${DateTime.now().microsecondsSinceEpoch}_${_count++}';
    return '${folder.path}/$name${extension.isEmpty ? '' : '.$extension'}';
  }

  /// Se [path] é um arquivo desta pasta.
  Future<bool> contains(String path) async =>
      File(path).parent.path == (await directory()).path;
}
