import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';

import '../files/temporary_files.dart';
import '../result.dart';
import 'photo_picker.dart';
import 'photos.g.dart';

export 'photo_picker.dart';

/// O seletor de documentos do iOS.
typedef OpenDocuments = Future<List<XFile>> Function({
  List<XTypeGroup> acceptedTypeGroups,
});

/// [PhotoPicker] pelos seletores do iOS, que também escolhe documentos.
///
/// O seletor de documentos, do `file_selector`, entrega uma cópia na pasta
/// temporária do app; o de fotos, do próprio app, grava direto na pasta do
/// módulo. Nos dois casos a cópia é movida para um nome novo dessa pasta. Um
/// arquivo de fora da pasta temporária é só lido e copiado: o original nunca é
/// movido nem apagado.
///
/// Cada módulo deve usar uma única instância: os seletores atendem um pedido
/// por vez, e é a instância que os enfileira.
final class SystemPhotoPicker implements PhotoPicker {
  SystemPhotoPicker({
    required this._files,
    this._openDocuments = openFiles,
    PhotoPickerApi? gallery,
    Directory? temporary,
  }) : _gallery = gallery ?? PhotoPickerApi(),
       _temporary = temporary ?? Directory.systemTemp;

  static const _imageTypes = XTypeGroup(
    uniformTypeIdentifiers: [
      'public.jpeg',
      'public.png',
      'public.heic',
      'public.heif',
    ],
  );

  /// O fim do nome da pasta das cópias do seletor de documentos.
  static const _inboxSuffix = '-Inbox';

  /// "Sem espaço no dispositivo", no iOS, no macOS e no Linux.
  static const _noSpaceLeft = 28;

  final TemporaryFiles _files;
  final OpenDocuments _openDocuments;
  final PhotoPickerApi _gallery;

  /// Onde ficam as cópias dos seletores.
  final Directory _temporary;

  int _galleryCount = 0;

  /// O fim do último pedido da fila.
  Future<void> _last = Future.value();

  /// Documentos dos tipos [uniformTypes], pelo seletor do app Arquivos. Segue
  /// as mesmas regras de [pickImages].
  Future<Result<List<PickedCopy>>> pickDocuments(
    List<String> uniformTypes, {
    PickProgressListener? onProgress,
    PickCancellation? cancellation,
  }) => _pick(
    () => _documents(XTypeGroup(uniformTypeIdentifiers: uniformTypes)),
    _originalName,
    onProgress,
    cancellation,
  );

  @override
  Future<Result<List<PickedCopy>>> pickImages(
    PhotoSource source, {
    PickProgressListener? onProgress,
    PickCancellation? cancellation,
  }) => switch (source) {
    PhotoSource.files => _pick(
      () => _documents(_imageTypes),
      _originalName,
      onProgress,
      cancellation,
    ),
    PhotoSource.gallery => _pick(
      () => _photos(cancellation),
      _galleryName,
      onProgress,
      cancellation,
    ),
  };

  @override
  Future<void> discard(List<String> paths) async {
    for (final path in paths) {
      if (await _files.contains(path)) await _files.discard(path);
    }
  }

  /// Para a abertura do app: apaga a pasta do módulo e as cópias que os
  /// seletores deixaram, por exemplo se o app foi encerrado no meio de uma
  /// escolha.
  Future<void> cleanUp() => _queued(() async {
    await _files.deleteAll();
    await _deleteLeftovers();
  });

  /// As cópias que ficaram com o seletor de documentos.
  Future<void> _deleteLeftovers() async {
    try {
      await for (final entry in _temporary.list(followLinks: false)) {
        final name = entry.path.split('/').last;
        if (entry is Directory && name.endsWith(_inboxSuffix)) {
          await _delete(entry);
        }
      }
    } on FileSystemException {
      // Sem a pasta, não há o que apagar.
    }
  }

  Future<List<String>> _documents(XTypeGroup types) async => [
    for (final file in await _openDocuments(acceptedTypeGroups: [types]))
      file.path,
  ];

  /// As cópias já vêm na pasta do módulo.
  Future<List<String>> _photos(PickCancellation? cancellation) async {
    final folder = File(await _files.newFilePath('')).parent.path;
    // Cancelado enquanto a pasta era criada, o seletor nem abre.
    if (_isCancelled(cancellation)) return const [];

    var answered = false;
    final photos = _gallery.pickPhotos(folder, _files.prefix);
    // Sem isso, a fila ficaria presa até o iOS terminar de baixar as fotos.
    unawaited(
      cancellation?.whenCancelled.then((_) async {
        if (!answered) await _stopPhotos();
      }),
    );
    try {
      return await photos;
    } finally {
      answered = true;
    }
  }

  Future<void> _stopPhotos() async {
    try {
      await _gallery.cancelPickPhotos();
    } on PlatformException {
      // O pedido de fotos responde sozinho, e o resultado já foi descartado.
    }
  }

  /// Um trabalho por vez, na ordem em que foi pedido.
  Future<T> _queued<T>(Future<T> Function() work) {
    final result = _last.then((_) => work());
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<Result<List<PickedCopy>>> _pick(
    Future<List<String>> Function() open,
    String Function(String path) nameOf,
    PickProgressListener? onProgress,
    PickCancellation? cancellation,
  ) {
    var answered = false;
    final work = _queued(() async {
      if (_isCancelled(cancellation)) return _cancelled;
      final List<String> chosen;
      try {
        chosen = await open();
      } on PlatformException catch (error) {
        // O plugin pode ter gravado parte das cópias antes de falhar.
        await _deleteLeftovers();
        // Só o código é lido: a mensagem pode levar caminhos.
        return Err<List<PickedCopy>>(switch (error.code) {
          'cancelled' => const PickCancelled(),
          'out-of-space' => const PickOutOfSpace(),
          _ => const PickFailed(),
        });
      } on FileSystemException catch (error) {
        return Err<List<PickedCopy>>(_fileFailure(error));
      } on Exception {
        await _deleteLeftovers();
        return const Err<List<PickedCopy>>(PickFailed());
      }
      answered = true;
      return _keep(chosen, nameOf, onProgress, cancellation);
    });
    if (cancellation == null) return work;
    // Enquanto o seletor não responde, não há o que esperar. Depois disso, a
    // resposta só sai com as cópias já apagadas.
    return Future.any([
      work,
      cancellation.whenCancelled.then(
        (_) => answered ? work : Future.value(_cancelled),
      ),
    ]);
  }

  static const Result<List<PickedCopy>> _cancelled = Err(PickCancelled());

  static bool _isCancelled(PickCancellation? cancellation) =>
      cancellation?.isCancelled ?? false;

  /// Traz os arquivos entregues pelo seletor para a pasta do módulo.
  Future<Result<List<PickedCopy>>> _keep(
    List<String> sources,
    String Function(String path) nameOf,
    PickProgressListener? onProgress,
    PickCancellation? cancellation,
  ) async {
    final kept = <PickedCopy>[];
    final written = <String>[];
    var delivered = false;
    try {
      if (_isCancelled(cancellation)) return _cancelled;
      if (sources.isEmpty) return const Ok([]);

      var total = 0;
      for (final source in sources) {
        total += await File(source).length();
      }
      var done = 0;
      void report() {
        if (_isCancelled(cancellation)) return;
        onProgress?.call(min(done, total), max(total, 1));
      }

      report();
      for (final source in sources) {
        final target = await _files.newFilePath(_extension(source));
        // Entra antes de gravar, para a limpeza cobrir a cópia pela metade.
        written.add(target);
        if (await _isThrowaway(source)) {
          final size = await File(source).length();
          await File(source).rename(target);
          done += size;
          report();
        } else {
          await _copy(source, target, cancellation, (bytes) {
            done += bytes;
            report();
          });
        }
        if (_isCancelled(cancellation)) return _cancelled;
        kept.add(PickedCopy(path: target, name: nameOf(source)));
      }
      await _deleteThrowaways(sources);
      // Depois do último `await`: um cancelamento até aqui ainda vale.
      if (_isCancelled(cancellation)) return _cancelled;
      delivered = true;
      return Ok(List.unmodifiable(kept));
    } on FileSystemException catch (error) {
      return Err(_fileFailure(error));
    } finally {
      if (!delivered) {
        for (final path in written) {
          await _files.discard(path);
        }
        await _deleteThrowaways(sources);
      }
    }
  }

  static PickFailure _fileFailure(FileSystemException error) =>
      error.osError?.errorCode == _noSpaceLeft
      ? const PickOutOfSpace()
      : const PickFailed();

  /// As cópias dos seletores que não foram movidas não ficam para trás.
  Future<void> _deleteThrowaways(List<String> sources) async {
    for (final source in sources) {
      if (await _isThrowaway(source)) await _delete(File(source));
    }
  }

  /// Copia em pedaços, para dar andamento e parar no meio.
  Future<void> _copy(
    String source,
    String target,
    PickCancellation? cancellation,
    void Function(int bytes) onBytes,
  ) async {
    final output = await File(target).open(mode: FileMode.writeOnly);
    try {
      await for (final chunk in File(source).openRead()) {
        if (_isCancelled(cancellation)) return;
        await output.writeFrom(chunk);
        onBytes(chunk.length);
      }
    } finally {
      await output.close();
    }
  }

  /// Se [path] está na pasta temporária do app, onde só há cópias. Os atalhos
  /// são resolvidos: no iPhone, `/var` aponta para `/private/var`.
  Future<bool> _isThrowaway(String path) async {
    try {
      final file = await File(path).parent.resolveSymbolicLinks();
      final temporary = await _temporary.resolveSymbolicLinks();
      return file == temporary || file.startsWith('$temporary/');
    } on FileSystemException {
      return false;
    }
  }

  static Future<void> _delete(FileSystemEntity entry) async {
    try {
      await entry.delete(recursive: entry is Directory);
    } on FileSystemException {
      // Já apagado, ou fica para a limpeza da próxima abertura.
    }
  }

  static String _originalName(String path) => path.split('/').last;

  String _galleryName(String path) {
    final extension = _extension(path);
    final name = 'imagem-${++_galleryCount}';
    return extension.isEmpty ? name : '$name.$extension';
  }

  /// A extensão em minúsculas e sem o ponto, ou vazia.
  static String _extension(String path) =>
      RegExp(r'\.([A-Za-z0-9]{1,5})$').firstMatch(path)?[1]?.toLowerCase() ??
      '';
}
