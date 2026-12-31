import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/doc_scanner/domain/scan_export.dart';
import 'package:app/features/doc_scanner/presentation/review/page_previews.dart';
import 'package:app/features/doc_scanner/presentation/review/review_state.dart';
import 'package:app/features/doc_scanner/presentation/review/review_view_model.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/results.dart';
import 'review_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Deixa as respostas e os descartes em andamento terminarem.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<(ReviewFakes, ScannerViewModel)> withPages([int count = 3]) async {
    final fakes = ReviewFakes(pages: count);
    final viewModel = fakes.viewModel();
    addTearDown(viewModel.dispose);
    await viewModel.addFromCamera();
    return (fakes, viewModel);
  }

  group('entrada de páginas', () {
    test('páginas da câmera entram com o filtro Cores vivas', () async {
      final (_, viewModel) = await withPages();

      expect(viewModel.pages.map((page) => page.filter).toSet(), {
        ScanFilter.vivid,
      });
      expect(viewModel.canUndo, isFalse);
      expect(viewModel.notice.added, 0);
    });

    test('foto sem folha entra no original e pede ajuste', () async {
      final fakes = ReviewFakes();
      final viewModel = fakes.viewModel();
      addTearDown(viewModel.dispose);
      final corners = ok(
        ScanCorners.full.move(ScanCorner.topLeft, const ScanPoint(0.1, 0.1)),
      );

      await viewModel.addPhotos(
        () async => [
          const ScanInput('/temporario/sem-folha.jpg'),
          ScanInput('/temporario/folha.jpg', corners: corners),
        ],
      );

      expect(viewModel.pages.map((page) => page.filter), [
        ScanFilter.original,
        ScanFilter.vivid,
      ]);
      expect(viewModel.pages.map(viewModel.needsAdjust), [true, false]);
    });

    test('um segundo pedido é ignorado enquanto a câmera responde', () async {
      final fakes = ReviewFakes();
      fakes.camera.gate = Completer<void>();
      final viewModel = fakes.viewModel();
      addTearDown(viewModel.dispose);

      final first = viewModel.addFromCamera();
      expect(viewModel.adding, isTrue);
      expect(await viewModel.addFromCamera(), AddOutcome.ignored);
      fakes.camera.gate!.complete();

      expect(await first, AddOutcome.added);
      expect(viewModel.adding, isFalse);
      expect(viewModel.pages, hasLength(3));
    });

    test('desistir não muda nada', () async {
      final (fakes, viewModel) = await withPages();
      fakes.camera.paths = [];

      expect(await viewModel.addFromCamera(), AddOutcome.gaveUp);
      expect(viewModel.pages, hasLength(3));
    });

    test('foto recusada é descartada e avisada', () async {
      final fakes = ReviewFakes();
      fakes.processor.failures['/temporario/pagina-2.jpg'] =
          const ScanImageRejected(ScanImageProblem.unreadable);
      final viewModel = fakes.viewModel();
      addTearDown(viewModel.dispose);

      await viewModel.addFromCamera();

      expect(viewModel.pages, hasLength(2));
      expect(viewModel.refusals.single.number, 2);
      expect(viewModel.refusals.single.problem, ScanImageProblem.unreadable);
      expect(fakes.processor.discarded, ['/temporario/pagina-2.jpg']);
    });

    test('passa de 100: entram as que cabem e o resto é descartado', () async {
      final (fakes, viewModel) = await withPages(98);
      fakes.camera.paths = paths(5, 'extra');

      await viewModel.addFromCamera();

      expect(viewModel.pages, hasLength(100));
      expect(viewModel.notice.added, 2);
      expect(viewModel.notice.leftOut, 3);
      expect(fakes.processor.discarded, paths(5, 'extra').sublist(2));
    });

    test('sair com a câmera aberta descarta o que chegar', () async {
      final fakes = ReviewFakes();
      fakes.camera.gate = Completer<void>();
      final viewModel = fakes.viewModel();

      final pending = viewModel.addFromCamera();
      viewModel.dispose();
      fakes.camera.gate!.complete();

      expect(await pending, AddOutcome.ignored);
      expect(fakes.processor.discarded, paths(3));
    });
  });

  group('fotografar no lugar das fotos', () {
    test(
      'sem fotos (`null`), a câmera abre e a página entra em Cores vivas',
      () async {
        final fakes = ReviewFakes(pages: 1);
        final viewModel = fakes.viewModel();
        addTearDown(viewModel.dispose);

        final outcome = await viewModel.addPhotos(() async => null);

        expect(outcome, AddOutcome.added);
        expect(viewModel.pages.single.filter, ScanFilter.vivid);
        expect(viewModel.adding, isFalse);
      },
    );

    test(
      'escolher não é gravar: `saving` só depois que as fotos chegam',
      () async {
        final fakes = ReviewFakes();
        final viewModel = fakes.viewModel();
        addTearDown(viewModel.dispose);
        final chosen = Completer<List<ScanInput>>();
        fakes.processor.gate = Completer<void>();

        final request = viewModel.addPhotos(() => chosen.future);
        expect((viewModel.adding, viewModel.saving), (true, false));

        chosen.complete(const [ScanInput('/temporario/f.jpg')]);
        await Future<void>.delayed(Duration.zero);
        expect((viewModel.adding, viewModel.saving), (true, true));

        fakes.processor.gate!.complete();
        await request;
        expect((viewModel.adding, viewModel.saving), (false, false));
      },
    );

    test('desistir da câmera não conta como desistir das fotos', () async {
      final fakes = ReviewFakes(pages: 0);
      final viewModel = fakes.viewModel();
      addTearDown(viewModel.dispose);

      final outcome = await viewModel.addPhotos(() async => null);

      expect(outcome, AddOutcome.ignored);
      expect(viewModel.adding, isFalse);
    });
  });

  group('edição', () {
    test('excluir guarda o arquivo enquanto dá para desfazer', () async {
      final (fakes, viewModel) = await withPages();
      final id = viewModel.pages[1].id;

      expect(viewModel.delete(id), 2);
      expect(viewModel.delete(id), isNull);
      expect(viewModel.rotate(id), isFalse);
      expect(fakes.processor.discarded, isEmpty);

      viewModel.undo();
      expect(viewModel.pages.map((page) => page.path), paths(3));
    });

    test('sem volta, o arquivo excluído é apagado', () async {
      final (fakes, viewModel) = await withPages();
      viewModel.delete(viewModel.pages[1].id);
      fakes.camera.paths = paths(1, 'nova');

      await viewModel.addFromCamera();

      expect(fakes.processor.discarded, ['/temporario/pagina-2.jpg']);
      expect(viewModel.canUndo, isFalse);
    });

    test('ao sair, apaga todos os arquivos, inclusive os excluídos', () async {
      final fakes = ReviewFakes();
      final viewModel = fakes.viewModel();
      await viewModel.addFromCamera();
      viewModel.delete(viewModel.pages.first.id);

      viewModel.dispose();
      await settle();

      expect(fakes.processor.discarded, unorderedEquals(paths(3)));
    });

    test('reordenar, girar, filtrar e desfazer passo a passo', () async {
      final (_, viewModel) = await withPages();
      final first = viewModel.pages.first.id;

      expect(viewModel.move(first, 2), isTrue);
      expect(viewModel.move(first, 9), isFalse);
      viewModel.rotate(first);
      viewModel.setFilter(first, ScanFilter.grayscale, all: true);

      expect(viewModel.pages.last.quarterTurns, 1);
      expect(viewModel.pages.map((page) => page.filter).toSet(), {
        ScanFilter.grayscale,
      });
      viewModel.undo();
      viewModel.undo();
      viewModel.undo();
      expect(viewModel.pages.first.id, first);
      expect(viewModel.canUndo, isFalse);
    });

    test('o ajuste de cantos ignora toque duplo e página excluída', () async {
      final (_, viewModel) = await withPages();
      final id = viewModel.pages.first.id;
      final gate = Completer<ScanPage?>();
      var calls = 0;
      Future<ScanPage?> adjust(ScanPage page) {
        calls++;
        return gate.future;
      }

      final page = viewModel.pages.first;
      final first = viewModel.adjustCorners(id, adjust);
      await viewModel.adjustCorners(id, adjust);
      viewModel.delete(id);
      gate.complete(page.copyWith(quarterTurns: 1));
      await first;

      expect(calls, 1);
      expect(viewModel.pages, hasLength(2));
    });
  });

  group('exportação', () {
    test('usa A4, a data local e o nome sugerido', () async {
      final (fakes, viewModel) = await withPages();

      await viewModel.create();

      expect(fakes.exporter.requests.single.pageSize, ScanPageSize.a4);
      expect(fakes.exporter.requests.single.fileNames, [
        'documento-30-12-2026.pdf',
      ]);
      expect(viewModel.name, 'documento-30-12-2026');
      expect(viewModel.export, isA<ExportReady>());
    });

    test('um nome trocado vale para todos os JPEGs, sem barras', () async {
      final (fakes, viewModel) = await withPages();
      viewModel.setFormat(ScanFormat.jpeg);
      await viewModel.create();

      viewModel.rename('nota/março: 1');
      await viewModel.share();

      expect(fakes.sharer.shared.map((file) => file.name), [
        'nota_março_ 1-01.jpg',
        'nota_março_ 1-02.jpg',
        'nota_março_ 1-03.jpg',
      ]);
      expect(fakes.sharer.shared.first.mimeType, 'image/jpeg');
    });

    test('depois de compartilhar, sair não pede confirmação', () async {
      final (fakes, viewModel) = await withPages();
      expect(viewModel.needsExitConfirmation, isTrue);
      await viewModel.create();

      await viewModel.share();

      expect(viewModel.needsExitConfirmation, isFalse);
      expect(fakes.files.later, ['/temporario/documento-30-12-2026.pdf']);
      viewModel.closeExport();
      viewModel.rotate(viewModel.pages.first.id);
      expect(viewModel.needsExitConfirmation, isTrue);
    });

    test('cancelar a folha do iOS mantém o arquivo e a confirmação', () async {
      final (fakes, viewModel) = await withPages();
      fakes.sharer.result = const Ok(ShareOutcome.cancelled);
      await viewModel.create();

      await viewModel.share();

      expect(viewModel.needsExitConfirmation, isTrue);
      expect(fakes.files.discarded, isEmpty);
      expect(fakes.files.later, isEmpty);
    });

    test('um segundo toque em Criar é ignorado', () async {
      final (fakes, viewModel) = await withPages();
      fakes.exporter.gate = Completer<void>();

      final first = viewModel.create();
      await viewModel.create();
      fakes.exporter.gate!.complete();
      await first;

      expect(fakes.exporter.requests, hasLength(1));
    });

    test('cancelar não deixa arquivo', () async {
      final (fakes, viewModel) = await withPages();
      fakes.exporter.savingGate = Completer<void>();

      final pending = viewModel.create();
      await settle();
      viewModel.cancelExport();
      fakes.exporter.savingGate!.complete();
      await pending;

      expect(viewModel.export, isA<ExportIdle>());
      expect(fakes.exporter.files, isEmpty);
    });

    test('falha tipada fica no estado', () async {
      final (fakes, viewModel) = await withPages();
      fakes.exporter.failure = const ScanOutOfSpace();

      await viewModel.create();

      expect((viewModel.export as ExportIdle).failure, isA<ScanOutOfSpace>());
    });

    test('sair durante a exportação só apaga depois dela', () async {
      final fakes = ReviewFakes();
      fakes.exporter.gate = Completer<void>();
      final viewModel = fakes.viewModel();
      await viewModel.addFromCamera();
      final pending = viewModel.create();
      await settle();

      viewModel.dispose();
      expect(fakes.processor.discarded, isEmpty);
      fakes.exporter.gate!.complete();
      await pending;
      await settle();

      expect(fakes.processor.discarded, paths(3));
      expect(fakes.exporter.files, isEmpty);
    });
  });

  group('descartes e histórico', () {
    test('o Desfazer guarda 20 passos e apaga o que ficou para trás', () async {
      final (fakes, viewModel) = await withPages();
      viewModel.delete(viewModel.pages.first.id);
      final id = viewModel.pages.first.id;

      for (var i = 1; i < ScannerViewModel.maxUndo; i++) {
        viewModel.rotate(id);
      }
      expect(fakes.processor.discarded, isEmpty);
      viewModel.rotate(id);

      expect(fakes.processor.discarded, [paths(3).first]);
      var steps = 0;
      while (viewModel.canUndo) {
        viewModel.undo();
        steps++;
      }
      expect(steps, ScannerViewModel.maxUndo);
    });

    test('fotos iniciais que não entraram são apagadas ao sair', () async {
      final processor = FakePageProcessor();
      final viewModel = ReviewFakes().viewModelWith(
        processor: processor,
        initialPhotos: const [ScanInput('/temporario/a.jpg')],
      );

      viewModel.dispose();
      await settle();

      expect(processor.discarded, ['/temporario/a.jpg']);
      expect(await viewModel.addInitialPhotos(), AddOutcome.ignored);
    });

    test('fotos iniciais que entram são apagadas uma vez só', () async {
      final processor = FakePageProcessor();
      final viewModel = ReviewFakes().viewModelWith(
        processor: processor,
        initialPhotos: const [ScanInput('/temporario/a.jpg')],
      );

      expect(await viewModel.addInitialPhotos(), AddOutcome.added);
      viewModel.dispose();
      await settle();

      expect(processor.discarded, ['/temporario/a.jpg']);
    });

    test('ao sair, o ViewModel fecha as prévias', () async {
      final processor = _PreviewProcessor();
      final viewModel = ReviewFakes().viewModelWith(processor: processor);
      await viewModel.addPhotos(
        () async => const [ScanInput('/temporario/a.jpg')],
      );
      // Só a prévia fica presa: a entrada já passou pelo `inspect`.
      processor.gate = Completer<void>();
      final image = viewModel.previews.show(
        viewModel.pages.single,
        PagePreviews.chipSide,
      );
      await settle();

      viewModel.dispose();

      expect(processor.cancellations.single.isCancelled, isTrue);
      processor.gate!.complete();
      await settle();
      expect(image.value, isNull);
    });
  });

  group('prévias', () {
    const page = ScanPage(id: 1, path: '/temporario/a.jpg', quarterTurns: 1);

    test('pede sem o giro e cancela ao sair', () async {
      final processor = FakePageProcessor()..gate = Completer<void>();
      final previews = PagePreviews(processor);
      final image = previews.show(page, PagePreviews.largeSide);
      await settle();

      previews.dispose();
      processor.gate!.complete();
      await settle();

      expect(processor.previewed.single.quarterTurns, 0);
      expect(image.value, isNull);
    });

    test('a prévia que sai da tela é cancelada', () async {
      final processor = _PreviewProcessor()..gate = Completer<void>();
      final previews = PagePreviews(processor);
      addTearDown(previews.dispose);
      previews.show(page, PagePreviews.chipSide);
      await settle();
      expect(processor.cancellations.single.isCancelled, isFalse);

      previews.hide(PagePreviews.keyOf(page, PagePreviews.chipSide));

      expect(processor.cancellations.single.isCancelled, isTrue);
      processor.gate!.complete();
    });

    test('ao fechar, a imagem sai do cache do Flutter', () async {
      final processor = _PreviewProcessor();
      final previews = PagePreviews(processor);
      final image = previews.show(page, PagePreviews.chipSide);
      await settle();
      final key = MemoryImage((image.value! as Ok<Uint8List>).value);
      key.resolve(ImageConfiguration.empty);
      final cache = PaintingBinding.instance.imageCache;
      expect(cache.statusForKey(key).tracked, isTrue);

      previews.dispose();

      expect(cache.statusForKey(key).tracked, isFalse);
    });

    test('guarda a prévia e permite tentar de novo', () async {
      final processor = FakePageProcessor();
      processor.failures[page.path] = const ScanOutOfMemory();
      final previews = PagePreviews(processor);
      addTearDown(previews.dispose);
      final image = previews.show(page, PagePreviews.chipSide);
      await settle();
      expect(image.value, isA<Err<Object?>>());

      processor.failures.clear();
      previews.retry(PagePreviews.keyOf(page, PagePreviews.chipSide));
      await settle();
      previews.hide(PagePreviews.keyOf(page, PagePreviews.chipSide));
      previews.show(page, PagePreviews.chipSide);

      expect(processor.previewed, hasLength(2));
    });
  });
}

/// Devolve uma imagem de verdade, de 1 por 1, e guarda os cancelamentos.
class _PreviewProcessor extends FakePageProcessor {
  final cancellations = <ScanCancellation>[];

  @override
  Future<Result<Uint8List>> preview(
    ScanPage page, {
    required int maxSide,
    ScanCancellation? cancellation,
  }) async {
    cancellations.add(cancellation!);
    await gate?.future;
    return Ok(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9Q'
        'DwADhgGAWjR9awAAAABJRU5ErkJggg==',
      ),
    );
  }
}
