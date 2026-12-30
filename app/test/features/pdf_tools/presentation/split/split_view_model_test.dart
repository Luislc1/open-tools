import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/pdf_tools/domain/pdf_writer.dart';
import 'package:app/features/pdf_tools/presentation/split/split_state.dart';
import 'package:app/features/pdf_tools/presentation/split/split_view_model.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'split_support.dart';

void main() {
  late SplitFakes fakes;
  late SplitViewModel viewModel;

  // O descarte das miniaturas passa pelo cache de imagens.
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    fakes = SplitFakes();
    viewModel = fakes.viewModel();
  });

  /// Escolhe o arquivo e digita os intervalos.
  Future<void> ready([String ranges = '1-3, 5']) async {
    await viewModel.choose();
    viewModel.setRanges(ranges);
  }

  List<String> outputPaths() => [
    for (final output in (viewModel.state as SplitReady).outputs) output.path,
  ];

  test('escolhe um arquivo, com plano só depois dos intervalos', () async {
    await viewModel.choose();
    expect(viewModel.source!.name, 'contrato-padaria.pdf');
    expect(viewModel.plan, isNull);
    expect(viewModel.fileNames, isEmpty);
    await viewModel.split();
    expect(fakes.writer.splits, isEmpty);

    viewModel.setRanges('1-3, 5');
    expect(viewModel.fileNames, [
      'contrato-padaria-01.pdf',
      'contrato-padaria-02.pdf',
    ]);
  });

  test('o erro do intervalo só aparece ao sair, e some ao valer', () async {
    await viewModel.choose();
    viewModel.setRanges('1-30');
    expect(viewModel.rangeFailure, isNull);

    expect(viewModel.leaveRanges(), isTrue);
    expect(viewModel.rangeFailure, isA<PageRangeOutsideDocument>());
    viewModel.setRanges('1-31');
    expect(viewModel.rangeFailure, isA<PageRangeOutsideDocument>());

    viewModel.setRanges('1-3');
    expect(viewModel.rangeFailure, isNull);
    expect(viewModel.leaveRanges(), isFalse);
  });

  test('uma página por arquivo não usa o texto', () async {
    await viewModel.choose();
    viewModel.setMode(SplitMode.everyPage);

    expect(viewModel.plan!.parts, hasLength(12));
    expect(viewModel.fileNames.last, 'contrato-padaria-12.pdf');
    await viewModel.split();
    expect((viewModel.state as SplitReady).outputs, hasLength(12));
  });

  test('os avisos seguem o arquivo e o plano', () async {
    fakes.reader.features = {PdfFeature.signature, PdfFeature.links};
    await viewModel.choose();
    expect(viewModel.losses, {PdfFeature.signature});
    viewModel.setRanges('1-3');
    expect(viewModel.losses, {PdfFeature.signature, PdfFeature.links});
    viewModel.setRanges('1-12');
    expect(viewModel.losses, {PdfFeature.signature});
  });

  test('de vários escolhidos, fica o primeiro e apaga o resto', () async {
    fakes.picker.picked = [
      fakeFile('contrato-padaria.pdf'),
      fakeFile('cardapio-verao.pdf'),
    ];
    await viewModel.choose();

    expect(viewModel.source!.name, 'contrato-padaria.pdf');
    expect(viewModel.onlyFirst, isTrue);
    expect(fakes.picker.discarded, ['/temporario/cardapio-verao.pdf']);
  });

  test('trocar apaga a cópia anterior e limpa os intervalos', () async {
    await ready();
    fakes.picker.picked = [fakeFile('cardapio-verao.pdf')];
    await viewModel.choose();

    expect(viewModel.source!.name, 'cardapio-verao.pdf');
    expect(viewModel.ranges, isEmpty);
    expect(fakes.picker.discarded, ['/temporario/contrato-padaria.pdf']);
  });

  test('um arquivo recusado não tira o que já estava', () async {
    await ready();
    fakes.picker.picked = [fakeFile('orcamento.pdf')];
    fakes.reader.failures['orcamento.pdf'] = const PdfPasswordProtected();
    await viewModel.choose();

    expect(viewModel.source!.name, 'contrato-padaria.pdf');
    expect(viewModel.ranges, '1-3, 5');
    expect(viewModel.refusal!.name, 'orcamento.pdf');
    expect(fakes.picker.discarded, ['/temporario/orcamento.pdf']);
    viewModel.dismissRefusal();
    expect(viewModel.refusal, isNull);
  });

  test('desistir da escolha não muda nada', () async {
    fakes.picker.picked = [];
    await viewModel.choose();
    expect(viewModel.state, isA<SplitEditing>());
    expect((viewModel.state as SplitEditing).failure, isNull);
  });

  test('um segundo pedido de escolha é ignorado', () async {
    fakes.picker.gate = Completer<void>();
    final first = viewModel.choose();
    final second = viewModel.choose();
    fakes.picker.gate!.complete();
    await Future.wait([first, second]);
    expect(fakes.picker.discarded, isEmpty);
  });

  test('um segundo toque em dividir é ignorado', () async {
    await ready();
    fakes.writer.gate = Completer<void>();
    final first = viewModel.split();
    final second = viewModel.split();
    fakes.writer.gate!.complete();
    await Future.wait([first, second]);
    expect(fakes.writer.splits, hasLength(1));
  });

  test('cancelar volta à escolha, sem arquivos, e trava o plano', () async {
    await ready();
    fakes.writer.gate = Completer<void>();
    final splitting = viewModel.split();
    viewModel.cancelSplit();
    viewModel
      ..setRanges('1')
      ..setMode(SplitMode.everyPage);
    expect((viewModel.state as SplitRunning).cancelling, isTrue);
    expect(viewModel.ranges, '1-3, 5');
    expect(viewModel.mode, SplitMode.ranges);

    fakes.writer.gate!.complete();
    await splitting;
    expect((viewModel.state as SplitEditing).failure, isNull);
    expect(fakes.writer.files, isEmpty);
  });

  test('falha ao gerar permite tentar de novo, e mudar limpa', () async {
    await ready();
    fakes.writer.failure = const PdfOutOfMemory();
    await viewModel.split();
    expect((viewModel.state as SplitEditing).whileGenerating, isTrue);

    viewModel.setRanges('2');
    expect((viewModel.state as SplitEditing).failure, isNull);
  });

  test('compartilha todos juntos com o começo digitado', () async {
    await ready();
    await viewModel.split();
    viewModel.rename('atas/2026');
    expect(viewModel.fileNames, ['atas_2026-01.pdf', 'atas_2026-02.pdf']);
    await viewModel.share();

    expect([
      for (final file in fakes.sharer.shared) file.name,
    ], viewModel.fileNames);
    expect(fakes.sharer.shared.first.mimeType, 'application/pdf');
    expect(fakes.files.later, outputPaths());
    expect((viewModel.state as SplitReady).share, SplitShare.done);
  });

  test('começo vazio não compartilha', () async {
    await ready();
    await viewModel.split();
    viewModel.rename('  ');
    await viewModel.share();
    expect(fakes.sharer.shared, isEmpty);
  });

  test('um segundo toque não abre outra folha', () async {
    await ready();
    await viewModel.split();
    fakes.sharer.gate = Completer<void>();
    final first = viewModel.share();
    final second = viewModel.share();
    fakes.sharer.gate!.complete();
    await Future.wait([first, second]);
    expect(fakes.sharer.shared, hasLength(2), reason: 'uma folha, dois PDFs');
  });

  test('cancelar a folha mantém os arquivos', () async {
    fakes.sharer.result = const Ok(ShareOutcome.cancelled);
    await ready();
    await viewModel.split();
    await viewModel.share();
    expect((viewModel.state as SplitReady).share, SplitShare.idle);
    expect(fakes.files.discarded, isEmpty);
    expect(fakes.files.later, isEmpty);
  });

  test('falha ao compartilhar mostra o motivo', () async {
    fakes.sharer.result = const Err(SharingOutOfSpace());
    await ready();
    await viewModel.split();
    await viewModel.share();
    expect(
      (viewModel.state as SplitReady).shareFailure,
      isA<SharingOutOfSpace>(),
    );
  });

  testWidgets('perto do prazo renova; depois, gera de novo', (tester) async {
    await ready();
    await viewModel.split();
    viewModel.rename('ata');
    await viewModel.share();
    // Passa o "Pronto" do botão.
    await tester.pump(AppMotion.doneHold);
    fakes.clock = fakes.clock.add(const Duration(minutes: 9, seconds: 59));
    fakes.sharer.gate = Completer<void>();
    final again = viewModel.share();
    expect(fakes.files.later, hasLength(4), reason: 'renovado com ela aberta');
    fakes.sharer.gate!.complete();
    await again;
    await tester.pump(AppMotion.doneHold);
    expect(fakes.writer.splits, hasLength(1));

    fakes.sharer.gate = null;
    fakes.clock = fakes.clock.add(const Duration(minutes: 10));
    await viewModel.share();
    await tester.pump(AppMotion.doneHold);
    expect(fakes.writer.splits, hasLength(2));
    expect(fakes.sharer.shared, hasLength(6));
    expect(fakes.sharer.shared.last.name, 'ata-02.pdf');
  });

  testWidgets('mudar o plano depois da falha volta ao começo sugerido', (
    tester,
  ) async {
    await ready();
    await viewModel.split();
    viewModel.rename('ata');
    await viewModel.share();
    await tester.pump(AppMotion.doneHold);
    fakes.clock = fakes.clock.add(const Duration(minutes: 10));
    fakes.writer.failure = const PdfOperationFailed();
    await viewModel.share();
    expect(viewModel.fileNames.first, 'ata-01.pdf');

    viewModel.setRanges('2');
    expect(viewModel.fileNames, ['contrato-padaria-01.pdf']);
    fakes.writer.failure = null;
    await viewModel.split();
    expect(viewModel.name, 'contrato-padaria');
  });

  test('a miniatura atrasada do arquivo anterior é ignorada', () async {
    final reader = _SlowThumbnails();
    final viewModel = SplitViewModel(
      picker: fakes.picker,
      reader: reader,
      writer: fakes.writer,
      sharer: fakes.sharer,
      files: fakes.files,
    );
    await viewModel.choose();
    fakes.picker.picked = [fakeFile('cardapio-verao.pdf')];
    await viewModel.choose();

    reader.thumbnails['cardapio-verao.pdf']!.complete(2);
    await pumpEventQueue();
    reader.thumbnails['contrato-padaria.pdf']!.complete(1);
    await pumpEventQueue();

    expect(viewModel.thumbnail, [2]);
    viewModel.dispose();
  });

  testWidgets('falhou ao refazer: tentar de novo mantém o começo', (
    tester,
  ) async {
    await ready();
    await viewModel.split();
    viewModel.rename('ata');
    await viewModel.share();
    await tester.pump(AppMotion.doneHold);
    fakes.clock = fakes.clock.add(const Duration(minutes: 10));
    fakes.writer.failure = const PdfOperationFailed();
    await viewModel.share();
    expect((viewModel.state as SplitEditing).whileGenerating, isTrue);
    expect(viewModel.fileNames.first, 'ata-01.pdf');

    fakes.writer.failure = null;
    await viewModel.split();
    expect(viewModel.name, 'ata');
    expect((viewModel.state as SplitReady).outputs.first.name, 'ata-01.pdf');
  });

  test('voltar do "Pronto" descarta os arquivos e mantém a escolha', () async {
    await ready();
    await viewModel.split();
    final paths = outputPaths();
    viewModel.backToForm();
    await pumpEventQueue();

    expect(viewModel.state, isA<SplitEditing>());
    expect(viewModel.ranges, '1-3, 5');
    expect(fakes.files.discarded, paths);
  });

  test('sair apaga a cópia e os arquivos gerados', () async {
    await ready();
    await viewModel.split();
    final paths = outputPaths();
    viewModel.dispose();
    await pumpEventQueue();

    expect(fakes.files.discarded, paths);
    expect(fakes.picker.discarded, ['/temporario/contrato-padaria.pdf']);
  });

  test('sair gerando cancela e só depois apaga a cópia', () async {
    await ready();
    fakes.writer.gate = Completer<void>();
    final splitting = viewModel.split();
    viewModel.dispose();
    await pumpEventQueue();
    expect(fakes.picker.discarded, isEmpty);

    fakes.writer.gate!.complete();
    await splitting;
    await pumpEventQueue();
    expect(fakes.writer.files, isEmpty);
    expect(fakes.picker.discarded, hasLength(1));
  });

  test('os PDFs que ficam prontos depois de sair são apagados', () async {
    fakes.writer = _LateWriter()..gate = Completer<void>();
    viewModel = fakes.viewModel();
    await ready();
    final splitting = viewModel.split();
    viewModel.dispose();
    fakes.writer.gate!.complete();
    await splitting;

    expect(fakes.files.discarded, [
      '/temporario/contrato-padaria-01.pdf',
      '/temporario/contrato-padaria-02.pdf',
    ]);
  });

  test('sair com o seletor aberto apaga o que chegar', () async {
    fakes.picker = _LatePicker()..picked = [fakeFile('contrato-padaria.pdf')];
    viewModel = fakes.viewModel();
    final choosing = viewModel.choose();
    viewModel.dispose();
    fakes.picker.gate!.complete();
    await choosing;

    expect(fakes.picker.discarded, ['/temporario/contrato-padaria.pdf']);
  });

  test('sair lendo apaga a cópia', () async {
    fakes.reader.gate = Completer<void>();
    final choosing = viewModel.choose();
    await pumpEventQueue();
    expect(viewModel.pendingName, 'contrato-padaria.pdf');
    viewModel.dispose();
    await pumpEventQueue();
    fakes.reader.gate!.complete();
    await choosing;

    expect(fakes.picker.discarded, ['/temporario/contrato-padaria.pdf']);
    expect(viewModel.source, isNull);
  });

  test('trocar e sair tiram a miniatura do cache', () async {
    final cache = PaintingBinding.instance.imageCache;
    MemoryImage hold() {
      final key = MemoryImage(viewModel.thumbnail!);
      cache.putIfAbsent(
        key,
        () => OneFrameImageStreamCompleter(Completer<ImageInfo>().future),
      );
      expect(cache.containsKey(key), isTrue);
      return key;
    }

    await viewModel.choose();
    await pumpEventQueue();
    final first = hold();
    fakes.picker.picked = [fakeFile('cardapio-verao.pdf')];
    await viewModel.choose();
    await pumpEventQueue();
    expect(cache.containsKey(first), isFalse);
    final second = hold();
    viewModel.dispose();
    expect(cache.containsKey(second), isFalse);
  });

  test('um nome longo cortado bate com o arquivo entregue', () async {
    fakes.picker.picked = [fakeFile('${'ç' * 150}.pdf')];
    await ready('1');
    await viewModel.split();
    expect(viewModel.name, 'ç' * 100);
    expect(viewModel.fileNames.single, '${viewModel.name}-01.pdf');
  });

  test('o começo sugerido não muda ao ser limpo de novo', () async {
    fakes.picker.picked = [fakeFile('ata.pdf.pdf')];
    await ready('1');
    await viewModel.split();
    expect(viewModel.name, 'ata');
    expect(viewModel.fileNames.single, 'ata-01.pdf');
  });

  test('a entrega que falha depois de sair apaga os arquivos', () async {
    fakes.sharer.result = const Err(SharingUnavailable());
    await ready();
    await viewModel.split();
    final paths = outputPaths();
    fakes.sharer.gate = Completer<void>();
    final sharing = viewModel.share();
    viewModel.dispose();
    fakes.sharer.gate!.complete();
    await sharing;
    await pumpEventQueue();
    expect(fakes.files.discarded, paths);
  });

  test('sair com a folha aberta não apaga o que está em uso', () async {
    await ready();
    await viewModel.split();
    fakes.sharer.gate = Completer<void>();
    final sharing = viewModel.share();
    viewModel.dispose();
    expect(fakes.files.discarded, isEmpty);
    fakes.sharer.gate!.complete();
    await sharing;
    expect(fakes.files.later, hasLength(2));
  });
}

/// Entrega o arquivo mesmo depois de cancelado.
class _LatePicker extends FakePdfFilePicker {
  _LatePicker() {
    gate = Completer<void>();
  }

  @override
  Future<Result<List<PickedFile>>> pickPdfs({
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) => super.pickPdfs();
}

/// Termina os PDFs mesmo depois de cancelado.
class _LateWriter extends FakePdfWriter {
  @override
  Future<Result<List<PdfOutput>>> split(
    PdfSource source,
    SplitPlan plan, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) => super.split(source, plan, name: name);
}

/// Entrega cada miniatura quando o teste manda.
class _SlowThumbnails extends FakePdfReader {
  final thumbnails = <String, Completer<int>>{};

  @override
  Future<Result<Uint8List>> thumbnail(
    PdfSource source, {
    required int pageNumber,
    required int maxSide,
  }) async {
    final completer = thumbnails[source.name] = Completer<int>();
    return Ok(Uint8List.fromList([await completer.future]));
  }
}
