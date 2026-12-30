/// O pedido de exportação, os nomes sugeridos e quem gera os arquivos.
library;

import 'dart:math';

import '../../../core/result.dart';
import 'scan_session.dart';
import 'scan_task.dart';

export 'scan_session.dart';
export 'scan_task.dart';

/// PDF com todas as páginas, ou um JPEG por página.
enum ScanFormat { pdf, jpeg }

/// Tamanho da página do PDF, com as mesmas regras de "Imagens para PDF":
///
/// - [a4]: a folha deita quando a imagem é mais larga que alta, e a imagem
///   cresce ou encolhe até encostar em dois lados, centrada.
/// - [image]: a página tem o tamanho da imagem.
enum ScanPageSize { a4, image }

/// Os nomes que a folha do iOS sugere, na ordem das páginas:
/// `documento-dd-mm-aaaa.pdf`, ou `documento-dd-mm-aaaa-01.jpg` em diante. O
/// número tem pelo menos dois algarismos, ou quantos o total pedir, para a
/// ordem alfabética ser a das páginas.
List<String> scanFileNames(
  ScanFormat format, {
  required DateTime date,
  required int pageCount,
}) {
  RangeError.checkValueInInterval(
    pageCount,
    1,
    ScanSession.maxPages,
    'pageCount',
  );
  String pad(int value, int width) => '$value'.padLeft(width, '0');
  final base =
      'documento-${pad(date.day, 2)}-${pad(date.month, 2)}-'
      '${pad(date.year, 4)}';
  final width = max(2, '$pageCount'.length);
  return switch (format) {
    ScanFormat.pdf => ['$base.pdf'],
    ScanFormat.jpeg => [
      for (var i = 1; i <= pageCount; i++) '$base-${pad(i, width)}.jpg',
    ],
  };
}

/// O que exportar. Só existe com pelo menos uma página.
final class ScanExportRequest {
  /// [date] é o dia de hoje no aparelho, usado só nos nomes. Sessão vazia é
  /// erro de programação: a tela confere `ScanSession.canExport`.
  ///
  /// [pageSize] só vale para o PDF.
  factory ScanExportRequest(
    ScanSession session, {
    required ScanFormat format,
    required DateTime date,
    ScanPageSize pageSize = ScanPageSize.a4,
  }) {
    if (!session.canExport) {
      throw ArgumentError('Não há páginas para exportar.');
    }
    return ScanExportRequest._(
      session.pages,
      format,
      pageSize,
      List.unmodifiable(
        scanFileNames(format, date: date, pageCount: session.pages.length),
      ),
    );
  }

  const ScanExportRequest._(
    this.pages,
    this.format,
    this.pageSize,
    this.fileNames,
  );

  final List<ScanPage> pages;
  final ScanFormat format;
  final ScanPageSize pageSize;

  /// Um nome no PDF e um por página no JPEG.
  final List<String> fileNames;
}

/// Arquivo temporário que o app gerou, com o nome sugerido para salvar.
final class ScanOutput {
  const ScanOutput({required this.path, required this.name});

  final String path;

  /// É só a sugestão para a folha do iOS, e não faz parte de [path].
  final String name;
}

/// Gera os arquivos finais, na resolução original e sem os dados das fotos.
abstract interface class ScanExporter {
  /// Um arquivo por item de `request.fileNames`, na mesma ordem. O espaço livre
  /// é conferido antes de gravar. As regras de andamento, cancelamento e
  /// arquivos em caso de falha estão em `scan_task.dart`.
  ///
  /// Falhas: [ScanImageRejected], com o número da página, [ScanOutOfSpace],
  /// [ScanOutOfMemory], [ScanCancelled] e [ScanOperationFailed].
  Future<Result<List<ScanOutput>>> export(
    ScanExportRequest request, {
    ScanProgressListener? onProgress,
    ScanCancellation? cancellation,
  });
}
