import 'package:flutter/services.dart';

import '../../../../core/result.dart';
import '../../domain/pdf_writer.dart';
import '../files/pdf_temporary_files.dart';
import '../reader/pdf.g.dart';

/// Um passo de um arquivo, antes de gravá-lo.
typedef _Step = Future<void> Function(int job);

/// Um arquivo a gerar.
typedef _Plan = ({String name, List<_Step> steps});

/// [PdfWriter] com o PDFKit. Nome, caminho e conteúdo não são registrados.
///
/// O lado nativo faz um passo por pedido, e é entre um passo e outro que o
/// cancelamento vale e o andamento é avisado. Sem prazo: um arquivo grande
/// demora.
///
/// Nunca devolve [PdfOutOfMemory]: o PDFKit só diz que não conseguiu, sem o
/// motivo, e a falha sai como [PdfOperationFailed].
///
/// Depois de unir, os widgets das páginas não são os objetos listados em
/// `/AcroForm/Fields`: o PDFKit cria cópias soltas. Os valores aparecem, mas um
/// leitor estrito pode não tratar os campos como preenchíveis.
/// Conforme o primeiro arquivo, o iOS grava os campos dos seguintes sem nome, e
/// um grupo de opções deixa de ser um grupo.
final class ApplePdfWriter implements PdfWriter {
  ApplePdfWriter({required this._files, PdfWriterApi? api})
    : _api = api ?? PdfWriterApi();

  /// Sobra exigida no aparelho além do tamanho das origens.
  static const spaceMargin = 20 * 1024 * 1024;

  /// Os trabalhos são do lado nativo, que é um só para todas as instâncias.
  static int _jobs = 0;

  final PdfTemporaryFiles _files;
  final PdfWriterApi _api;

  @override
  Future<Result<PdfOutput>> merge(
    List<PdfSource> sources, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) async {
    if (sources.length < 2) {
      throw ArgumentError.value(sources.length, 'sources', 'use dois ou mais');
    }
    final [first, ...others] = sources;
    return _single(
      (
        name: pdfFileName(name),
        steps: [
          (job) => _api.load(job, first.file.path, const []),
          for (final source in others)
            (job) => _api.append(job, source.file.path),
        ],
      ),
      sources.fold(0, (total, source) => total + source.sizeInBytes),
      onProgress,
      cancellation,
    );
  }

  @override
  Future<Result<List<PdfOutput>>> split(
    PdfSource source,
    SplitPlan plan, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) {
    final names = plan.fileNames(name);
    return _generate(
      [
        for (final (i, part) in plan.parts.indexed)
          (
            name: names[i],
            steps: [
              (job) => _api.load(job, source.file.path, [
                for (var page = part.first; page <= part.last; page++)
                  PdfPageChoice(index: page - 1, quarterTurns: 0),
              ]),
            ],
          ),
      ],
      source.sizeInBytes,
      onProgress,
      cancellation,
    );
  }

  @override
  Future<Result<PdfOutput>> organize(
    PdfSource source,
    PagePlan plan, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) => _single(
    (
      name: pdfFileName(name),
      steps: [
        (job) => _api.load(job, source.file.path, [
          for (final page in plan.pages)
            PdfPageChoice(
              index: page.number - 1,
              quarterTurns: page.quarterTurns,
            ),
        ]),
      ],
    ),
    source.sizeInBytes,
    onProgress,
    cancellation,
  );

  Future<Result<PdfOutput>> _single(
    _Plan plan,
    int sourceBytes,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  ) async =>
      switch (await _generate([plan], sourceBytes, onProgress, cancellation)) {
        Ok(:final value) => Ok(value.single),
        Err(:final failure) => Err(failure),
      };

  /// Gera os arquivos de [plans], um por vez. É tudo ou nada. Cada um exige
  /// livre o tamanho das origens, [sourceBytes], mais [spaceMargin].
  Future<Result<List<PdfOutput>>> _generate(
    List<_Plan> plans,
    int sourceBytes,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  ) async {
    bool cancelled() => cancellation?.isCancelled ?? false;
    const Result<List<PdfOutput>> stopped = Err(PdfCancelled());

    final total = plans.fold(0, (sum, plan) => sum + plan.steps.length);
    var done = 0;
    void report(PdfProgress progress) {
      if (!cancelled()) onProgress?.call(progress);
    }

    void processing() => report(PdfProcessing(completed: done, total: total));

    final outputs = <PdfOutput>[];
    final written = <String>[];
    var delivered = false;
    int? job;
    try {
      if (cancelled()) return stopped;
      processing();
      for (final (i, plan) in plans.indexed) {
        final last = i == plans.length - 1;
        final current = job = ++_jobs;
        for (final step in plan.steps) {
          if (cancelled()) return stopped;
          await step(current);
          done++;
          // No último arquivo, o andamento vem passo a passo; nos outros, só
          // com o arquivo já gravado.
          if (last) processing();
        }
        final path = await _files.newFilePath('pdf');
        if (cancelled()) return stopped;
        if (last) report(const PdfSaving());
        // Entra antes de gravar, para a limpeza cobrir o arquivo pela metade.
        written.add(path);
        await _api.save(current, path, sourceBytes + spaceMargin);
        job = null;
        outputs.add(PdfOutput(path: path, name: plan.name));
        if (!last) processing();
      }
      // Um pedido feito durante a gravação final ainda descarta tudo.
      if (cancelled()) return stopped;
      delivered = true;
      return Ok(List.unmodifiable(outputs));
    } on PlatformException catch (error) {
      if (cancelled()) return stopped;
      return Err(switch (error.code) {
        'corrupted' => const PdfCorrupted(),
        'out-of-space' => const PdfOutOfSpace(),
        _ => const PdfOperationFailed(),
      });
    } catch (_) {
      // Inclui a pasta que não pôde ser criada e uma ponte que não responde.
      return cancelled() ? stopped : const Err(PdfOperationFailed());
    } finally {
      if (!delivered) {
        for (final path in written) {
          await _files.discard(path);
        }
        if (job case final open?) await _discardJob(open);
      }
    }
  }

  Future<void> _discardJob(int job) async {
    try {
      await _api.discard(job);
    } catch (_) {
      // O resultado já é uma falha; o documento sai junto com o app.
    }
  }
}
