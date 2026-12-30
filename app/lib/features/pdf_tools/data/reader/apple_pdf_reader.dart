import 'dart:math';

import 'package:flutter/services.dart';

import '../../../../core/result.dart';
import '../../domain/pdf_reader.dart';
import 'pdf.g.dart';

/// Lê PDFs com o PDFKit. Nome, caminho e conteúdo não são registrados.
///
/// Sem prazo: um arquivo grande demora, e os pedidos são atendidos um de cada
/// vez no lado nativo.
final class ApplePdfReader implements PdfReader {
  ApplePdfReader({PdfReaderApi? api}) : _api = api ?? PdfReaderApi();

  /// Maior lado de uma miniatura, em pixels. Pedidos maiores são reduzidos a
  /// este valor, para não gastar memória demais.
  static const maxThumbnailSide = 2048;

  final PdfReaderApi _api;

  @override
  Future<Result<PdfSource>> read(PickedFile file) async {
    try {
      final info = await _api.read(file.path, PdfSource.maxPageCount);
      if (info.pageCount > PdfSource.maxPageCount) {
        return const Err(PdfTooManyPages(maxPages: PdfSource.maxPageCount));
      }
      if (info.pageCount < 1) return const Err(PdfCorrupted());
      return Ok(
        PdfSource(
          file: file,
          pageCount: info.pageCount,
          sizeInBytes: info.sizeInBytes,
          features: {
            if (info.signed) PdfFeature.signature,
            if (info.form) PdfFeature.form,
            if (info.bookmarks) PdfFeature.bookmarks,
            if (info.internalLinks) PdfFeature.links,
          },
        ),
      );
    } on PlatformException catch (error) {
      return Err(switch (error.code) {
        'password' => const PdfPasswordProtected(),
        'restricted' => const PdfRestricted(),
        'corrupted' => const PdfCorrupted(),
        'too-many-pages' => const PdfTooManyPages(
          maxPages: PdfSource.maxPageCount,
        ),
        'out-of-memory' => const PdfOutOfMemory(),
        _ => const PdfOperationFailed(),
      });
    } catch (_) {
      // Inclui `Error`: uma resposta malformada da ponte não derruba o app.
      return const Err(PdfOperationFailed());
    }
  }

  @override
  Future<Result<Uint8List>> thumbnail(
    PdfSource source, {
    required int pageNumber,
    required int maxSide,
  }) async {
    RangeError.checkValueInInterval(
      pageNumber,
      1,
      source.pageCount,
      'pageNumber',
    );
    if (maxSide < 1) throw RangeError.range(maxSide, 1, null, 'maxSide');
    try {
      return Ok(
        await _api.thumbnail(
          source.file.path,
          pageNumber,
          min(maxSide, maxThumbnailSide),
        ),
      );
    } on PlatformException catch (error) {
      return Err(switch (error.code) {
        'corrupted' => const PdfCorrupted(),
        'out-of-memory' => const PdfOutOfMemory(),
        _ => const PdfOperationFailed(),
      });
    } catch (_) {
      return const Err(PdfOperationFailed());
    }
  }
}
