import 'dart:async';

import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/pdf_tools/domain/pdf_writer.dart';
import 'package:app/features/pdf_tools/presentation/organize/organize_state.dart';
import 'package:app/features/pdf_tools/presentation/organize/organize_view_model.dart';
import 'package:app/features/pdf_tools/presentation/organize/page_thumbnails.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import 'organize_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OrganizeFakes fakes;
  setUp(() => fakes = OrganizeFakes());

  Future<OrganizeViewModel> chosen() async {
    final viewModel = fakes.viewModel();
    await viewModel.choose();
    return viewModel;
  }

  List<int> numbers(OrganizeViewModel viewModel) => [
    for (final page in viewModel.pages) page.number,
  ];

  List<int> turns(OrganizeViewModel viewModel) => [
    for (final page in viewModel.pages) page.quarterTurns,
  ];

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('escolhe e mostra as páginas na ordem do arquivo', () async {
    final viewModel = await chosen();
    expect(numbers(viewModel), [1, 2, 3, 4, 5, 6, 7, 8]);
    expect(viewModel.selectedCount, 0);
    expect(viewModel.canUndo, isFalse);
  });

  test('o bloco escolhido anda num passo só, e desfazer volta', () async {
    final viewModel = await chosen();
    viewModel
      ..toggle(3)
      ..toggle(4);
    expect(viewModel.moveSelection(-1), isTrue);
    expect(numbers(viewModel), [1, 3, 4, 2, 5, 6, 7, 8]);
    expect(viewModel.moveSelection(1), isTrue);
    expect(viewModel.moveSelection(1), isTrue);
    expect(numbers(viewModel), [1, 2, 5, 3, 4, 6, 7, 8]);
    viewModel
      ..undo()
      ..undo()
      ..undo();
    expect(numbers(viewModel), [1, 2, 3, 4, 5, 6, 7, 8]);
    expect(viewModel.canUndo, isFalse);
  });

  test('nas pontas e com escolhidas separadas, não anda', () async {
    final viewModel = await chosen();
    viewModel.toggle(1);
    expect(viewModel.canMoveSelection(-1), isFalse);
    expect(viewModel.canMoveSelection(1), isTrue);
    viewModel.toggle(8);
    expect(viewModel.canMoveSelection(1), isFalse);
    expect(viewModel.moveSelection(1), isFalse);
    viewModel
      ..toggle(1)
      ..toggle(8)
      ..toggle(8);
    expect(viewModel.canMoveSelection(1), isFalse);
  });

  test('gira para os dois lados, e a escolha segue a página', () async {
    final viewModel = await chosen();
    viewModel
      ..toggle(2)
      ..rotateSelection(-1);
    expect(turns(viewModel)[1], 3);
    viewModel.rotateSelection(1);
    viewModel.rotateSelection(1);
    expect(turns(viewModel)[1], 1);
    viewModel.movePage(2, 5);
    expect(viewModel.isSelected(2), isTrue);
    viewModel.rotateSelection(1);
    expect(viewModel.pages[5], const PlannedPage(2, quarterTurns: 2));
  });

  test('escolher não é um passo do desfazer', () async {
    final viewModel = await chosen();
    viewModel
      ..toggle(1)
      ..toggle(2);
    expect(viewModel.canUndo, isFalse);
  });

  test('exclui sem deixar zerar o documento', () async {
    final viewModel = await chosen();
    for (var page = 1; page <= 8; page++) {
      viewModel.toggle(page);
    }
    expect(viewModel.allSelected, isTrue);
    expect(viewModel.removeSelection(), 0);
    expect(viewModel.pages, hasLength(8));
    viewModel.toggle(8);
    expect(viewModel.removeSelection(), 7);
    expect(numbers(viewModel), [8]);
    expect(viewModel.selectedCount, 0);
    expect(viewModel.removePage(8), isFalse);
    viewModel.undo();
    expect(viewModel.pages, hasLength(8));
  });

  test('gera o que está na tela, com o nome sugerido', () async {
    final viewModel = await chosen();
    viewModel
      ..rotatePage(1, 1)
      ..removePage(2);
    await viewModel.generate();
    final plan = fakes.writer.organized.single;
    expect([for (final p in plan.pages) p.number], [1, 3, 4, 5, 6, 7, 8]);
    expect(plan.pages.first.quarterTurns, 1);
    expect(viewModel.name, 'apostila-pao-organizado');
    final ready = viewModel.state as OrganizeReady;
    expect((ready.pageCount, ready.extracted), (7, false));
  });

  for (final (pages, suffix) in [
    ([2, 3, 4, 5], '-paginas-2-5'),
    ([2, 5], '-paginas-escolhidas'),
    ([3], '-paginas-3'),
  ]) {
    test('extrai $pages sem mudar a tela', () async {
      final viewModel = await chosen();
      for (final page in pages) {
        viewModel.toggle(page);
      }
      await viewModel.extract();
      expect([
        for (final p in fakes.writer.organized.single.pages) p.number,
      ], pages);
      expect(viewModel.name, 'apostila-pao$suffix');
      viewModel.backToPages();
      expect(viewModel.pages, hasLength(8));
      expect(viewModel.selectedCount, pages.length);
      expect(fakes.files.discarded, hasLength(1));
    });
  }

  test('um nome longo é cortado antes do sufixo', () async {
    fakes.picker.picked = [fakeFile('${'a' * 300}.pdf')];
    final viewModel = await chosen();
    await viewModel.generate();
    expect(viewModel.name, endsWith('-organizado'));
    expect(pdfBaseName(viewModel.name), viewModel.name);
    await viewModel.share();
    expect(fakes.sharer.shared.single.name, '${viewModel.name}.pdf');
  });

  test('os avisos seguem o arquivo, a exclusão e a escolha', () async {
    fakes.reader.features = {PdfFeature.bookmarks, PdfFeature.signature};
    final viewModel = await chosen();
    const without = {PdfFeature.signature};
    const all = {PdfFeature.signature, PdfFeature.bookmarks};
    expect(viewModel.losses, without);
    viewModel.toggle(1);
    expect(viewModel.losses, all);
    for (var page = 2; page <= 8; page++) {
      viewModel.toggle(page);
    }
    expect(viewModel.losses, without);
    viewModel.clearSelection();
    viewModel.removePage(1);
    expect(viewModel.losses, all);
  });

  test('um segundo toque em gerar é ignorado, e nada muda gerando', () async {
    final viewModel = await chosen();
    fakes.writer.gate = Completer<void>();
    final first = viewModel.generate();
    await viewModel.generate();
    viewModel
      ..toggle(1)
      ..removePage(1);
    fakes.writer.gate!.complete();
    await first;
    expect(fakes.writer.organized, hasLength(1));
    expect(viewModel.pages, hasLength(8));
    expect(viewModel.selectedCount, 0);
  });

  test('cancelar volta às páginas sem arquivo', () async {
    final viewModel = await chosen();
    fakes.writer.gate = Completer<void>();
    final generation = viewModel.generate();
    viewModel.cancelGeneration();
    fakes.writer.gate!.complete();
    await generation;
    expect(viewModel.state, isA<OrganizeEditing>());
    expect(fakes.writer.files, isEmpty);
  });

  test('tentar de novo repete a extração; mudar limpa a falha', () async {
    final viewModel = await chosen();
    viewModel.toggle(2);
    fakes.writer.failure = const PdfOutOfMemory();
    await viewModel.extract();
    expect((viewModel.state as OrganizeEditing).whileGenerating, isTrue);
    fakes.writer.failure = null;
    await viewModel.retry();
    expect(fakes.writer.organized.last.pages, hasLength(1));
    expect((viewModel.state as OrganizeReady).extracted, isTrue);

    viewModel.backToPages();
    fakes.writer.failure = const PdfOutOfMemory();
    await viewModel.generate();
    viewModel.toggle(3);
    expect((viewModel.state as OrganizeEditing).failure, isNull);
    await viewModel.retry();
    expect(fakes.writer.organized, hasLength(3));
  });

  testWidgets('perto do prazo renova; depois, gera de novo com o nome', (
    tester,
  ) async {
    final viewModel = await chosen();
    await viewModel.generate();
    viewModel.rename('ata');
    await viewModel.share();
    await tester.pump(const Duration(seconds: 2));
    fakes.clock = fakes.clock.add(const Duration(minutes: 9));
    await viewModel.share();
    await tester.pump(const Duration(seconds: 2));
    expect(fakes.writer.organized, hasLength(1));

    fakes.clock = fakes.clock.add(const Duration(minutes: 11));
    fakes.writer.failure = const PdfOutOfSpace();
    await viewModel.share();
    fakes.writer.failure = null;
    await viewModel.retry();
    expect(viewModel.name, 'ata');

    await viewModel.share();
    await tester.pump(const Duration(seconds: 2));
    fakes.clock = fakes.clock.add(const Duration(minutes: 11));
    await viewModel.share();
    await tester.pump(const Duration(seconds: 2));
    expect(fakes.writer.organized, hasLength(4));
    expect(fakes.sharer.shared.last.name, 'ata.pdf');
    viewModel.dispose();
  });

  test('um segundo toque não abre outra folha', () async {
    final viewModel = await chosen();
    await viewModel.generate();
    fakes.sharer.gate = Completer<void>();
    final first = viewModel.share();
    await viewModel.share();
    fakes.sharer.result = const Ok(ShareOutcome.cancelled);
    fakes.sharer.gate!.complete();
    await first;
    expect(fakes.sharer.shared, hasLength(1));
    expect(fakes.files.discarded, isEmpty);
  });

  test('sair apaga a cópia e o arquivo gerado', () async {
    final viewModel = await chosen();
    await viewModel.generate();
    viewModel.dispose();
    await settle();
    expect(fakes.picker.discarded, ['/temporario/apostila-pao.pdf']);
    expect(fakes.files.discarded, hasLength(1));
  });

  test('sair gerando cancela e só depois apaga a cópia', () async {
    final viewModel = await chosen();
    fakes.writer.gate = Completer<void>();
    final generation = viewModel.generate();
    viewModel.dispose();
    await settle();
    expect(fakes.picker.discarded, isEmpty);
    fakes.writer.gate!.complete();
    await generation;
    await settle();
    expect(fakes.picker.discarded, hasLength(1));
    expect(fakes.writer.files, isEmpty);
  });

  test('o PDF que fica pronto depois de sair é apagado', () async {
    fakes.writer = _IgnoresCancel()..gate = Completer<void>();
    final viewModel = await chosen();
    final generation = viewModel.generate();
    viewModel.dispose();
    fakes.writer.gate!.complete();
    await generation;
    expect(fakes.files.discarded, hasLength(1));
  });

  test('sair com o seletor aberto apaga o que chegar', () async {
    fakes.picker = _Uncancellable()..gate = Completer<void>();
    final viewModel = fakes.viewModel();
    final choosing = viewModel.choose();
    viewModel.dispose();
    fakes.picker.gate!.complete();
    await choosing;
    expect(fakes.picker.discarded, ['/temporario/a.pdf']);
  });

  test('um recusado não tira o atual, e trocar apaga o anterior', () async {
    final viewModel = await chosen();
    viewModel
      ..toggle(1)
      ..rotatePage(1, 1);
    fakes.picker.picked = [fakeFile('b.pdf'), fakeFile('c.pdf')];
    fakes.reader.failures['b.pdf'] = const PdfPasswordProtected();
    await viewModel.choose();
    expect(viewModel.source!.name, 'apostila-pao.pdf');
    expect(viewModel.refusal!.name, 'b.pdf');
    expect(viewModel.onlyFirst, isTrue);
    expect(viewModel.selectedCount, 1);

    fakes.reader.failures.clear();
    await viewModel.choose();
    expect(viewModel.source!.name, 'b.pdf');
    expect(viewModel.selectedCount, 0);
    expect(viewModel.canUndo, isFalse);
    expect(fakes.picker.discarded, contains('/temporario/apostila-pao.pdf'));
  });

  test('trocar e sair largam as miniaturas', () async {
    final viewModel = await chosen();
    final first = viewModel.thumbnails!..show(1);
    await settle();
    expect(first.cached, 1);
    await viewModel.choose();
    expect(first.cached, 0);
    final second = viewModel.thumbnails!..show(1);
    await settle();
    viewModel.dispose();
    expect(second.cached, 0);
  });

  test('cada mudança na escolha muda a revisão', () async {
    final viewModel = await chosen();
    var last = viewModel.selectionRevision;
    void changed() {
      expect(viewModel.selectionRevision, greaterThan(last));
      last = viewModel.selectionRevision;
    }

    viewModel.toggle(1);
    changed();
    viewModel.toggle(2);
    changed();
    viewModel.toggle(2);
    changed();
    viewModel.removeSelection();
    changed();
    viewModel.toggle(3);
    changed();
    viewModel.clearSelection();
    changed();
  });

  test('levar a página para onde está não muda nada', () async {
    final viewModel = await chosen();
    var notified = 0;
    viewModel.addListener(() => notified++);
    expect(viewModel.movePage(2, 1), isFalse);
    expect(notified, 0);
    expect(viewModel.canUndo, isFalse);
  });

  test('as cópias extras e a recusada são apagadas na hora', () async {
    fakes.picker.picked = [fakeFile('a.pdf'), fakeFile('b.pdf')];
    fakes.reader.failures['a.pdf'] = const PdfCorrupted();
    final viewModel = await chosen();
    await settle();
    expect(fakes.picker.discarded, ['/temporario/b.pdf', '/temporario/a.pdf']);
    expect(viewModel.source, isNull);
  });

  testWidgets('compartilhar de novo renova o prazo antes da folha', (
    tester,
  ) async {
    final viewModel = await chosen();
    await viewModel.generate();
    await viewModel.share();
    await tester.pump(const Duration(seconds: 2));
    expect(fakes.files.later, hasLength(1));

    // Mesmo desistindo da folha, o prazo conta a partir de agora.
    fakes.sharer.result = const Ok(ShareOutcome.cancelled);
    fakes.clock = fakes.clock.add(const Duration(minutes: 9));
    await viewModel.share();
    expect(fakes.files.later, hasLength(2));
    fakes.clock = fakes.clock.add(const Duration(minutes: 9));
    await viewModel.share();
    expect(fakes.writer.organized, hasLength(1));
    viewModel.dispose();
  });

  test('o "Pronto" ganha o tamanho do arquivo gerado', () async {
    final viewModel = await chosen();
    await viewModel.generate();
    await settle();
    expect((viewModel.state as OrganizeReady).sizeInBytes, 1024);
  });

  group('miniaturas', () {
    PageThumbnails thumbnails({int capacity = 3}) => PageThumbnails(
      fakes.reader,
      fakeSource(pageCount: 50),
      capacity: capacity,
    );

    test('só duas por vez, e a que saiu da tela não é pedida', () async {
      fakes.reader.thumbnailGate = Completer<void>();
      final cache = thumbnails();
      for (var page = 1; page <= 6; page++) {
        cache.show(page);
      }
      await settle();
      cache.hide(4);
      fakes.reader.thumbnailGate!.complete();
      await settle();
      await settle();
      expect(fakes.reader.mostRunning, 2);
      expect(fakes.reader.requested, hasLength(5));
      expect(fakes.reader.requested, isNot(contains(4)));
    });

    test('guarda até o limite, sem tirar as que estão à vista', () async {
      final cache = thumbnails();
      for (var page = 1; page <= 5; page++) {
        cache.show(page);
      }
      await settle();
      await settle();
      expect(cache.cached, 5);
      for (var page = 1; page <= 5; page++) {
        cache.hide(page);
      }
      cache.show(6);
      await settle();
      expect(cache.cached, 3);
    });

    test('a que sai, e todas no fim, saem do cache de imagens', () async {
      final cache = thumbnails(capacity: 1);
      final images = PaintingBinding.instance.imageCache;
      final first = cache.show(1);
      await settle();
      final key = MemoryImage(first.value!);
      images.putIfAbsent(
        key,
        () => OneFrameImageStreamCompleter(Completer<ImageInfo>().future),
      );
      cache
        ..hide(1)
        ..show(2);
      await settle();
      expect(images.containsKey(key), isFalse);

      final second = MemoryImage(cache.show(2).value!);
      images.putIfAbsent(
        second,
        () => OneFrameImageStreamCompleter(Completer<ImageInfo>().future),
      );
      cache.dispose();
      expect(images.containsKey(second), isFalse);
    });

    test('a resposta atrasada depois do fim é ignorada', () async {
      fakes.reader.thumbnailGate = Completer<void>();
      final cache = thumbnails();
      final image = cache.show(1);
      await settle();
      cache.dispose();
      fakes.reader.thumbnailGate!.complete();
      await settle();
      expect(image.value, isNull);
      expect(cache.cached, 0);
    });
  });
}

class _IgnoresCancel extends FakePdfWriter {
  @override
  Future<Result<PdfOutput>> organize(
    PdfSource source,
    PagePlan plan, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) => super.organize(source, plan, name: name);
}

class _Uncancellable extends FakePdfFilePicker {
  _Uncancellable() {
    picked = [fakeFile('a.pdf')];
  }

  @override
  Future<Result<List<PickedFile>>> pickPdfs({
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) => super.pickPdfs();
}
