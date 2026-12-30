import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart' show ImagePicker;

import '../../../../core/result.dart';
import '../../domain/pdf_file_picker.dart';
import '../files/pdf_temporary_files.dart';

/// O seletor de documentos do iOS.
typedef OpenDocuments = Future<List<XFile>> Function({
  List<XTypeGroup> acceptedTypeGroups,
});

/// O seletor de fotos do iOS.
typedef OpenGallery = Future<List<XFile>> Function();

/// [PdfFilePicker] pelos seletores do iOS.
///
/// Os dois plugins entregam uma cópia na pasta temporária do app, que aqui é
/// movida para a pasta do PDF. Um arquivo de fora dessa pasta temporária é só
/// lido e copiado: o original nunca é movido nem apagado.
///
/// O app deve usar uma única instância: os plugins atendem um pedido por vez, e
/// é a instância que os enfileira.
final class SystemPdfFilePicker implements PdfFilePicker {
  SystemPdfFilePicker({
    required this._files,
    this._openDocuments = openFiles,
    this._openGallery = _fromGallery,
    Directory? temporary,
  }) : _temporary = temporary ?? Directory.systemTemp;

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

  /// O começo do nome das cópias do seletor de fotos.
  static const _galleryPrefix = 'image_picker_';

  /// O fim do nome da pasta das cópias do seletor de documentos.
  static const _inboxSuffix = '-Inbox';

  /// "Sem espaço no dispositivo", no iOS, no macOS e no Linux.
  static const _noSpaceLeft = 28;

  final PdfTemporaryFiles _files;
  final OpenDocuments _openDocuments;
  final OpenGallery _openGallery;

  /// Onde os plugins deixam as cópias deles.
  final Directory _temporary;

  int _galleryCount = 0;

  /// O fim do último pedido da fila.
  Future<void> _last = Future.value();

  /// Sem os metadados completos, o iOS não pede permissão. O plugin grava uma
  /// cópia, com HEIC convertido para JPEG.
  static Future<List<XFile>> _fromGallery() =>
      ImagePicker().pickMultiImage(requestFullMetadata: false);

  @override
  Future<Result<List<PickedFile>>> pickPdfs({
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) => _pick(
    () => _openDocuments(acceptedTypeGroups: const [_pdfTypes]),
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
      () => _openDocuments(acceptedTypeGroups: const [_imageTypes]),
      _originalName,
      onProgress,
      cancellation,
    ),
    ImageOrigin.gallery => _pick(
      _openGallery,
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

  /// As cópias que ficaram com os plugins.
  Future<void> _deleteLeftovers() async {
    try {
      await for (final entry in _temporary.list(followLinks: false)) {
        final name = entry.path.split('/').last;
        if ((entry is File && name.startsWith(_galleryPrefix)) ||
            (entry is Directory && name.endsWith(_inboxSuffix))) {
          await _delete(entry);
        }
      }
    } on FileSystemException {
      // Sem a pasta, não há o que apagar.
    }
  }

  /// Um trabalho por vez, na ordem em que foi pedido.
  Future<T> _queued<T>(Future<T> Function() work) {
    final result = _last.then((_) => work());
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<Result<List<PickedFile>>> _pick(
    Future<List<XFile>> Function() open,
    String Function(String path) nameOf,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  ) {
    var answered = false;
    final work = _queued(() async {
      if (_isCancelled(cancellation)) return _cancelled;
      final List<XFile> chosen;
      try {
        chosen = await open();
      } on PlatformException catch (error) {
        // Outro pedido tomou o lugar deste.
        if (error.code == 'multiple_request') {
          return const Ok<List<PickedFile>>([]);
        }
        // O plugin pode ter gravado parte das cópias antes de falhar.
        await _deleteLeftovers();
        return Err<List<PickedFile>>(switch (error.code) {
          'photo_access_denied' ||
          'photo_access_restricted' => const PdfPermissionDenied(),
          _ => const PdfOperationFailed(),
        });
      } on Exception {
        await _deleteLeftovers();
        return const Err<List<PickedFile>>(PdfOperationFailed());
      }
      answered = true;
      return _keep(
        [for (final file in chosen) file.path],
        nameOf,
        onProgress,
        cancellation,
      );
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
      return Err(
        error.osError?.errorCode == _noSpaceLeft
            ? const PdfOutOfSpace()
            : const PdfOperationFailed(),
      );
    } finally {
      if (!delivered) {
        for (final path in written) {
          await _files.discard(path);
        }
        await _deleteThrowaways(sources);
      }
    }
  }

  /// As cópias do plugin que não foram movidas não ficam para trás.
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
