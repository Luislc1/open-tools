import '../../../core/result.dart';
import 'page_plan.dart';
import 'pdf_failure.dart';
import 'pdf_output.dart';
import 'pdf_source.dart';
import 'pdf_task.dart';
import 'split_plan.dart';

export 'page_plan.dart';
export 'pdf_failure.dart';
export 'pdf_file_name.dart';
export 'pdf_output.dart';
export 'pdf_source.dart';
export 'pdf_task.dart';
export 'split_plan.dart';

/// Gera PDFs novos a partir de cópias, sem tocar nas origens. As regras de
/// andamento, cancelamento e arquivos em caso de falha estão em `pdf_task.dart`.
///
/// Links e marcadores que apontariam para páginas de fora são retirados, e o
/// conteúdo delas não fica escondido no arquivo. O espaço livre é conferido
/// antes de gravar.
///
/// O `name` recebido é uma sugestão sem extensão. Em [merge] e [organize], o
/// motor a passa por `pdfFileName`, que limpa o texto e acrescenta `.pdf`, e o
/// resultado é o `PdfOutput.name`. Em [split], é o começo dos nomes.
///
/// Falhas de todas as operações: [PdfCorrupted], [PdfOutOfSpace],
/// [PdfOutOfMemory], [PdfCancelled] e [PdfOperationFailed].
abstract interface class PdfWriter {
  /// Todas as páginas de [sources], na ordem da lista. Título, marcadores e
  /// outros dados do documento vêm do primeiro. Menos de dois é erro de
  /// programação.
  Future<Result<PdfOutput>> merge(
    List<PdfSource> sources, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  });

  /// Um arquivo por item de `plan.parts`, na ordem, com os nomes de
  /// `plan.fileNames(name)`: `<name>-01.pdf`, `<name>-02.pdf` e assim por
  /// diante. [name] é o começo do nome que a pessoa pode editar na tela.
  /// [plan] é do mesmo total de páginas de [source].
  Future<Result<List<PdfOutput>>> split(
    PdfSource source,
    SplitPlan plan, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  });

  /// As páginas de `plan.pages`, na ordem e com os giros do plano. Serve para
  /// organizar e extrair. [plan] é do mesmo total de páginas de [source].
  Future<Result<PdfOutput>> organize(
    PdfSource source,
    PagePlan plan, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  });
}
