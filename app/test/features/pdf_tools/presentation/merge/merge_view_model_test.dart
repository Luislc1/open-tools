import 'dart:async';

import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/pdf_tools/domain/pdf_writer.dart';
import 'package:app/features/pdf_tools/presentation/merge/merge_state.dart';
import 'package:app/features/pdf_tools/presentation/merge/merge_view_model.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'merge_support.dart';

void main() {
  late MergeFakes fakes;
  late MergeViewModel viewModel;

  // O descarte das miniaturas passa pelo cache de imagens.
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    fakes = MergeFakes();
    viewModel = fakes.viewModel();
  });

  List<String> names() => [for (final item in viewModel.items) item.name];

  test('soma as escolhas e permite unir a partir de dois', () async {
    fakes.picker.picked = [fakeFile('contrato-padaria.pdf')];
    await viewModel.addFiles();
    expect(viewModel.canMerge, isFalse);

    fakes.picker.picked = [fakeFile('cardapio-verao.pdf')];
    await viewModel.addFiles();

    expect(names(), ['contrato-padaria.pdf', 'cardapio-verao.pdf']);
    expect(viewModel.canMerge, isTrue);
  });

  test('desistir da escolha não gera erro', () async {
    fakes.picker.picked = [];
    await viewModel.addFiles();

    expect(viewModel.state, isA<MergeEditing>());
    expect((viewModel.state as MergeEditing).failure, isNull);
    expect(viewModel.items, isEmpty);
  });

  test('falha da escolha fica na tela, sem oferecer gerar de novo', () async {
    fakes.picker.failure = const PdfOutOfSpace();
    await viewModel.addFiles();

    final state = viewModel.state as MergeEditing;
    expect(state.failure, isA<PdfOutOfSpace>());
    expect(state.whileGenerating, isFalse);
  });

  test('recusa um arquivo, apaga a cópia e mantém os outros', () async {
    fakes.reader.failures['cardapio-verao.pdf'] = const PdfPasswordProtected();
    await viewModel.addFiles();

    expect(names(), ['contrato-padaria.pdf']);
    expect(viewModel.refusals.single.name, 'cardapio-verao.pdf');
    expect(viewModel.refusals.single.failure, isA<PdfPasswordProtected>());
    expect(fakes.picker.discarded, ['/temporario/cardapio-verao.pdf']);

    viewModel.dismissRefusals();
    expect(viewModel.refusals, isEmpty);
  });

  test('um segundo pedido de escolha é ignorado', () async {
    fakes.picker.gate = Completer<void>();
    final first = viewModel.addFiles();
    final second = viewModel.addFiles();
    fakes.picker.gate!.complete();
    await Future.wait([first, second]);

    expect(viewModel.items, hasLength(2));
  });

  test('arquivo tirado durante a leitura não volta', () async {
    fakes.reader.gate = Completer<void>();
    final adding = viewModel.addFiles();
    await pumpEventQueue();
    expect(viewModel.canMerge, isFalse);

    viewModel.remove(viewModel.items.last.id);
    fakes.reader.gate!.complete();
    await adding;

    expect(names(), ['contrato-padaria.pdf']);
  });

  test('reordena, remove e une na ordem da lista', () async {
    await viewModel.addFiles();
    viewModel.move(1, 0);
    viewModel.move(0, -1);
    await viewModel.merge();

    expect(
      [for (final source in fakes.writer.merged.single) source.name],
      ['cardapio-verao.pdf', 'contrato-padaria.pdf'],
    );
    final ready = viewModel.state as MergeReady;
    expect(viewModel.name, 'cardapio-verao-unido');
    expect(ready.output.name, 'cardapio-verao-unido.pdf');
    expect(ready.pageCount, 10);
    await pumpEventQueue();
    expect((viewModel.state as MergeReady).sizeInBytes, 1024);
  });

  test('os avisos seguem só o que a lista tem', () async {
    fakes.reader.features = {PdfFeature.links};
    await viewModel.addFiles();
    expect(viewModel.losses, isEmpty);
  });

  test('um segundo toque em unir é ignorado', () async {
    await viewModel.addFiles();
    fakes.writer.gate = Completer<void>();
    final first = viewModel.merge();
    final second = viewModel.merge();
    fakes.writer.gate!.complete();
    await Future.wait([first, second]);

    expect(fakes.writer.merged, hasLength(1));
  });

  test('cancelar volta à lista, sem arquivo gerado', () async {
    await viewModel.addFiles();
    fakes.writer.gate = Completer<void>();
    final merging = viewModel.merge();

    viewModel.cancelMerge();
    expect((viewModel.state as MergeRunning).cancelling, isTrue);
    viewModel.remove(viewModel.items.first.id);
    expect(viewModel.items, hasLength(2), reason: 'a lista fica parada');

    fakes.writer.gate!.complete();
    await merging;

    expect((viewModel.state as MergeEditing).failure, isNull);
    expect(fakes.writer.files, isEmpty);
  });

  test('cancelar na gravação final também descarta', () async {
    await viewModel.addFiles();
    fakes.writer.savingGate = Completer<void>();
    final merging = viewModel.merge();
    await pumpEventQueue();

    viewModel.cancelMerge();
    final state = viewModel.state as MergeRunning;
    expect(state.progress, isA<PdfSaving>());
    expect(state.cancelling, isTrue);
    fakes.writer.savingGate!.complete();
    await merging;

    expect(viewModel.state, isA<MergeEditing>());
    expect(fakes.writer.files, isEmpty);
  });

  test('falha ao gerar permite tentar de novo', () async {
    await viewModel.addFiles();
    fakes.writer.failure = const PdfOutOfMemory();
    await viewModel.merge();

    final state = viewModel.state as MergeEditing;
    expect(state.failure, isA<PdfOutOfMemory>());
    expect(state.whileGenerating, isTrue);

    fakes.writer.failure = null;
    await viewModel.merge();
    expect(viewModel.state, isA<MergeReady>());
  });

  test('compartilha com o nome do campo e guarda o arquivo', () async {
    await viewModel.addFiles();
    await viewModel.merge();
    viewModel.rename('atas/2026');
    await viewModel.share();

    final shared = fakes.sharer.shared.single;
    expect(shared.name, 'atas_2026.pdf');
    expect(shared.mimeType, 'application/pdf');
    expect(fakes.files.later, [shared.path]);
    expect((viewModel.state as MergeReady).share, MergeShare.done);
  });

  test('nome vazio não compartilha', () async {
    await viewModel.addFiles();
    await viewModel.merge();
    viewModel.rename('  ');
    await viewModel.share();

    expect(fakes.sharer.shared, isEmpty);
  });

  test('um segundo toque não abre outra folha', () async {
    await viewModel.addFiles();
    await viewModel.merge();
    fakes.sharer.gate = Completer<void>();
    final first = viewModel.share();
    final second = viewModel.share();
    fakes.sharer.gate!.complete();
    await Future.wait([first, second]);

    expect(fakes.sharer.shared, hasLength(1));
  });

  test('cancelar a folha mantém o arquivo para outra tentativa', () async {
    fakes.sharer.result = const Ok(ShareOutcome.cancelled);
    await viewModel.addFiles();
    await viewModel.merge();
    await viewModel.share();

    expect((viewModel.state as MergeReady).share, MergeShare.idle);
    expect(fakes.files.discarded, isEmpty);
    expect(fakes.files.later, isEmpty);
  });

  test('falha ao compartilhar mostra o motivo', () async {
    fakes.sharer.result = const Err(SharingOutOfSpace());
    await viewModel.addFiles();
    await viewModel.merge();
    await viewModel.share();

    expect(
      (viewModel.state as MergeReady).shareFailure,
      isA<SharingOutOfSpace>(),
    );
  });

  test('voltar do "Pronto" descarta o arquivo e mantém a lista', () async {
    await viewModel.addFiles();
    await viewModel.merge();
    final path = (viewModel.state as MergeReady).output.path;
    viewModel.backToList();

    expect(viewModel.state, isA<MergeEditing>());
    expect(viewModel.items, hasLength(2));
    expect(fakes.files.discarded, [path]);
  });

  test('sair apaga as cópias e o arquivo gerado', () async {
    await viewModel.addFiles();
    await viewModel.merge();
    final path = (viewModel.state as MergeReady).output.path;
    viewModel.dispose();
    await pumpEventQueue();

    expect(fakes.files.discarded, [path]);
    expect(fakes.picker.discarded, hasLength(2));
  });

  test('sair gerando cancela e só depois apaga as cópias', () async {
    await viewModel.addFiles();
    fakes.writer.gate = Completer<void>();
    final merging = viewModel.merge();
    viewModel.dispose();
    await pumpEventQueue();
    expect(fakes.picker.discarded, isEmpty);

    fakes.writer.gate!.complete();
    await merging;
    await pumpEventQueue();

    expect(fakes.writer.files, isEmpty);
    expect(fakes.picker.discarded, hasLength(2));
  });

  test('sair com o seletor aberto apaga o que chegar', () async {
    // O seletor entrega mesmo depois do cancelamento.
    fakes.picker = _LatePicker()..picked = [fakeFile('contrato-padaria.pdf')];
    viewModel = fakes.viewModel();
    final adding = viewModel.addFiles();
    viewModel.dispose();
    expect(fakes.picker.discarded, isEmpty);
    fakes.picker.gate!.complete();
    await adding;

    expect(fakes.picker.discarded, ['/temporario/contrato-padaria.pdf']);
    expect(viewModel.items, isEmpty);
  });

  test('o PDF que fica pronto depois de sair é apagado', () async {
    // O motor responde pronto mesmo cancelado.
    fakes.writer = _LateWriter()..gate = Completer<void>();
    viewModel = fakes.viewModel();
    await viewModel.addFiles();
    final merging = viewModel.merge();
    viewModel.dispose();
    fakes.writer.gate!.complete();
    await merging;

    expect(fakes.files.discarded, ['/temporario/contrato-padaria-unido.pdf']);
  });

  test('carrega a miniatura de cada arquivo', () async {
    await viewModel.addFiles();
    await pumpEventQueue();

    expect(
      [for (final item in viewModel.items) item.thumbnail],
      [
        [1],
        [1],
      ],
    );
  });

  test('sair e tirar esvaziam o cache das miniaturas', () async {
    await viewModel.addFiles();
    await pumpEventQueue();
    final cache = PaintingBinding.instance.imageCache;
    final keys = [
      for (final item in viewModel.items) MemoryImage(item.thumbnail!),
    ];
    for (final key in keys) {
      cache.putIfAbsent(
        key,
        () => OneFrameImageStreamCompleter(Completer<ImageInfo>().future),
      );
      expect(cache.containsKey(key), isTrue);
    }

    viewModel.remove(viewModel.items.first.id);
    expect(cache.containsKey(keys.first), isFalse);
    viewModel.dispose();
    expect(cache.containsKey(keys.last), isFalse);
  });

  test('mudar a lista limpa a falha anterior', () async {
    await viewModel.addFiles();
    fakes.writer.failure = const PdfOperationFailed();
    for (final change in [
      () => viewModel.move(0, 1),
      () => viewModel.remove(viewModel.items.first.id),
    ]) {
      await viewModel.merge();
      expect((viewModel.state as MergeEditing).failure, isNotNull);
      change();
      expect((viewModel.state as MergeEditing).failure, isNull);
    }
  });

  test('um nome longo é cortado antes do sufixo', () async {
    fakes.picker.picked = [
      fakeFile('${'ç' * 99}ab.pdf'),
      fakeFile('cardapio-verao.pdf'),
    ];
    await viewModel.addFiles();
    await viewModel.merge();

    expect(viewModel.name, '${'ç' * 97}-unido');
    await viewModel.share();
    expect(fakes.sharer.shared.single.name, '${viewModel.name}.pdf');
  });

  test('sair com a folha aberta não apaga o arquivo em uso', () async {
    await viewModel.addFiles();
    await viewModel.merge();
    fakes.sharer.gate = Completer<void>();
    final sharing = viewModel.share();
    viewModel.dispose();
    expect(fakes.files.discarded, isEmpty);
    fakes.sharer.gate!.complete();
    await sharing;

    expect(fakes.files.later, hasLength(1));
  });
}

/// Entrega os arquivos mesmo depois de cancelado.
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

/// Termina o PDF mesmo depois de cancelado.
class _LateWriter extends FakePdfWriter {
  @override
  Future<Result<PdfOutput>> merge(
    List<PdfSource> sources, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) => super.merge(sources, name: name);
}
