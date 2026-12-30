import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';

import '../../../../core/result.dart';
import '../../domain/pdf_file_picker.dart';
import '../files/pdf_temporary_files.dart';
import '../reader/pdf.g.dart';

/// O seletor de documentos do iOS.
typedef OpenDocuments = Future<List<XFile>> Function({
  List<XTypeGroup> acceptedTypeGroups,
});

/// [PdfFilePicker] pelos seletores do iOS.
///
/// O seletor de documentos, do `file_selector`, entrega uma cópia na pasta
/// temporária do app; o de fotos, do próprio app, grava direto na pasta do PDF.
/// Nos dois casos a cópia é movida para um nome do PDF. Um arquivo de fora da
/// pasta temporária é só lido e copiado: o original nunca é movido nem apagado.
///
/// O app deve usar uma única instância: os seletores atendem um pedido por vez,
/// e é a instância que os enfileira.
final class SystemPdfFilePicker implements PdfFilePicker {
  SystemPdfFilePicker({
    required this._files,
    this._openDocuments = openFiles,
    PdfPhotoPickerApi? gallery,
    Directory? temporary,
  }) : _gallery = gallery ?? PdfPhotoPickerApi(),
       _temporary = temporary ?? Directory.systemTemp;

  static const _pdfTypes = XTypeGroup(
    uniformTypeIdentifiers: ['com.adobe.pdf'],
  );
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

  final PdfTemporaryFiles _files;
  final OpenDocuments _openDocuments;
  final PdfPhotoPickerApi _gallery;

  /// Onde ficam as cópias dos seletores.
  final Directory _temporary;

  int _galleryCount = 0;

  /// O fim do último pedido da fila.
  Future<void> _last = Future.value();

  @override
  Future<Result<List<PickedFile>>> pickPdfs({
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) => _pick(
    () => _documents(_pdfTypes),
    _originalName,
    onProgress,
    cancellation,
  );

  @override
  Future<Result<List<PickedFile>>> pickImages(
    ImageOrigin origin, {
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) => switch (origin) {
    ImageOrigin.files => _pick(
      () => _documents(_imageTypes),
      _originalName,
      onProgress,
      cancellation,
    ),
    ImageOrigin.gallery => _pick(
      () => _photos(cancellation),
      _galleryName,
      onProgress,
      cancellation,
    ),
  };

  @override
  Future<void> discard(List<PickedFile> files) async {
    for (final file in files) {
      if (await _files.contains(file.path)) await _files.discard(file.path);
    }
  }

  /// Para a abertura do app: apaga a pasta do PDF e as cópias que os seletores
  /// deixaram, por exemplo se o app foi encerrado no meio de uma escolha.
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

  /// As cópias já vêm na pasta do PDF.
  Future<List<String>> _photos(PdfCancellation? cancellation) async {
    final folder = File(await _files.newFilePath('')).parent.path;
    // Cancelado enquanto a pasta era criada, o seletor nem abre.
    if (_isCancelled(cancellation)) return const [];

    var answered = false;
    final photos = _gallery.pickPhotos(folder);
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

  Future<Result<List<PickedFile>>> _pick(
    Future<List<String>> Function() open,
    String Function(String path) nameOf,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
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
        return Err<List<PickedFile>>(switch (error.code) {
          'cancelled' => const PdfCancelled(),
          'out-of-space' => const PdfOutOfSpace(),
          _ => const PdfOperationFailed(),
        });
      } on FileSystemException catch (error) {
        return Err<List<PickedFile>>(_fileFailure(error));
      } on Exception {
        await _deleteLeftovers();
        return const Err<List<PickedFile>>(PdfOperationFailed());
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

  static const Result<List<PickedFile>> _cancelled = Err(PdfCancelled());

  static bool _isCancelled(PdfCancellation? cancellation) =>
      cancellation?.isCancelled ?? false;

  /// Traz os arquivos entregues pelo seletor para a pasta do PDF.
  Future<Result<List<PickedFile>>> _keep(
    List<String> sources,
    String Function(String path) nameOf,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  ) async {
    final kept = <PickedFile>[];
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
        onProgress?.call(
          PdfProcessing(completed: min(done, total), total: max(total, 1)),
        );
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
        kept.add(PickedFile(path: target, name: nameOf(source)));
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

  static PdfFailure _fileFailure(FileSystemException error) =>
      error.osError?.errorCode == _noSpaceLeft
      ? const PdfOutOfSpace()
      : const PdfOperationFailed();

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
    PdfCancellation? cancellation,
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
