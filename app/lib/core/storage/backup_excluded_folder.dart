import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../failure.dart';
import '../result.dart';
import 'private_folder.dart';
import 'private_folder.g.dart';

/// Pasta própria em Application Support, marcada pela ponte com o Swift.
///
/// Cada chamada confere a marca de novo, então uma pasta apagada volta marcada.
/// Chamadas ao mesmo tempo dividem o mesmo trabalho.
final class BackupExcludedFolder implements PrivateFolder {
  BackupExcludedFolder({
    PrivateFolderApi? api,
    this._supportDirectory = getApplicationSupportDirectory,
    this.name = 'private_data',
  }) : _api = api ?? PrivateFolderApi();

  final PrivateFolderApi _api;
  final Future<Directory> Function() _supportDirectory;

  /// Nome da pasta dentro de Application Support. Só os testes trocam.
  final String name;

  Future<Result<String>>? _preparing;

  @override
  Future<Result<String>> path() => _preparing ??= _prepare().whenComplete(() {
    _preparing = null;
  });

  Future<Result<String>> _prepare() async {
    try {
      final folder = '${(await _supportDirectory()).path}/$name';
      if (!await _api.excludeFromBackup(folder)) {
        return const Err(StorageFailure());
      }
      return Ok(folder);
    } catch (_) {
      // Inclui `Error`: uma resposta malformada da ponte não derruba o app.
      return const Err(StorageFailure());
    }
  }
}
