import 'dart:io';

import 'package:share_plus/share_plus.dart';

import '../result.dart';
import 'file_sharer.dart';
import 'named_copies.dart';

/// [FileSharer] pela folha de compartilhamento do iOS.
///
/// No iPad, o plugin ancora a folha no centro da tela quando não recebe origem.
///
/// O destino recebe o nome do próprio arquivo: com um nome sugerido diferente,
/// a folha leva uma cópia, que fica ao lado do original e sai junto com ele.
final class SystemFileSharer implements FileSharer {
  SystemFileSharer({Future<ShareResult> Function(ShareParams)? share})
    : _share = share ?? SharePlus.instance.share;

  /// "Sem espaço no dispositivo", no iOS, no macOS e no Linux.
  static const _noSpaceLeft = 28;

  final Future<ShareResult> Function(ShareParams) _share;

  @override
  Future<Result<ShareOutcome>> share(List<SharedFile> files) async {
    if (files.isEmpty) {
      throw ArgumentError.value(files, 'files', 'lista vazia');
    }
    for (final SharedFile(:name) in files) {
      if (name != null &&
          (name.contains('/') || const {'', '.', '..'}.contains(name))) {
        throw ArgumentError('o nome sugerido não é um nome de arquivo');
      }
    }
    final copies = <Directory>[];
    var delivered = false;
    try {
      final result = await _share(
        ShareParams(
          files: [
            for (final file in files)
              XFile(await _named(file, copies), mimeType: file.mimeType),
          ],
        ),
      );
      delivered = result.status == ShareResultStatus.success;
      return switch (result.status) {
        ShareResultStatus.success => const Ok(ShareOutcome.completed),
        ShareResultStatus.dismissed => const Ok(ShareOutcome.cancelled),
        ShareResultStatus.unavailable => const Err(SharingUnavailable()),
      };
    } on FileSystemException catch (error) {
      return Err(
        error.osError?.errorCode == _noSpaceLeft
            ? const SharingOutOfSpace()
            : const SharingUnavailable(),
      );
    } on Exception {
      return const Err(SharingUnavailable());
    } finally {
      // O que ninguém recebeu não precisa esperar o original.
      if (!delivered) await _delete(copies);
    }
  }

  /// O caminho a entregar. Cada cópia tem a própria pasta: nomes iguais não se
  /// sobrescrevem, nem o que uma entrega anterior ainda pode estar lendo.
  Future<String> _named(SharedFile file, List<Directory> copies) async {
    final SharedFile(:path, :name) = file;
    if (name == null || name == path.split('/').last) return path;
    final folder = await Directory(namedCopiesPath(path)).create();
    final own = await folder.createTemp();
    copies.add(own);
    return (await File(path).copy('${own.path}/$name')).path;
  }

  Future<void> _delete(List<Directory> copies) async {
    for (final copy in copies) {
      try {
        await copy.delete(recursive: true);
      } on FileSystemException {
        // Sai junto com o original.
      }
    }
  }
}
