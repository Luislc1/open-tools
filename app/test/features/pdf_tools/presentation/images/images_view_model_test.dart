import 'dart:async';

import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/pdf_tools/domain/image_pdf_builder.dart';
import 'package:app/features/pdf_tools/domain/pdf_file_picker.dart';
import 'package:app/features/pdf_tools/presentation/images/images_state.dart';
import 'package:app/features/pdf_tools/presentation/images/images_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'images_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ImagesFakes fakes;
  late ImagesViewModel viewModel;
  setUp(() {
    fakes = ImagesFakes();
    viewModel = fakes.viewModel();
  });

  Future<void> add([ImageOrigin origin = ImageOrigin.gallery]) =>
      viewModel.addImages(origin);

  Future<void> pump() => Future<void>.delayed(Duration.zero);

  List<String> names() => [for (final item in viewModel.items) item.name];

  test('soma as imagens da galeria e dos arquivos', () async {
    await add();
    fakes.picker.picked = [fakeFile('foto.heic')];
    await add(ImageOrigin.files);

    expect(names(), ['quadro-aula.jpg', 'vista.png', 'foto.heic']);
    expect(fakes.picker.origins, [ImageOrigin.gallery, ImageOrigin.files]);
    expect(viewModel.items.last.sizeInBytes, 1900000);
    expect(viewModel.canGenerate, isTrue);
  });

  test('desistir da escolha não muda nada', () async {
    fakes.picker.picked = [];
    await add();

    expect(viewModel.items, isEmpty);
    expect(viewModel.state, isA<ImagesEditing>());
    expect(viewModel.canGenerate, isFalse);
  });

  test('recusadas saem com o motivo e a cópia; as outras ficam', () async {
    fakes.picker.picked = [fakeFile('a.gif'), fakeFile('b.jpg')];
    fakes.builder.unsupported['a.gif'] =
        UnsupportedImageReason.unsupportedFormat;
    await add();

    expect(names(), ['b.jpg']);
    expect(viewModel.refusals.single.name, 'a.gif');
    expect(fakes.picker.discarded, ['/temporario/a.gif']);
    viewModel.dismissRefusals();
    expect(viewModel.refusals, isEmpty);
  });

  test('desistir de somar mantém a recusa', () async {
    fakes.builder.unsupported['vista.png'] = UnsupportedImageReason.unreadable;
    await add();

    fakes.picker.picked = [];
    await add();
    expect(viewModel.refusals, hasLength(1));
    fakes.picker.failure = const PdfCancelled();
    await add();
    expect(viewModel.refusals, hasLength(1));

    fakes.picker
      ..failure = null
      ..picked = [fakeFile('outra.jpg')];
    await add();
    expect(viewModel.refusals, isEmpty);
  });

  test('esvaziada na leitura, dá para escolher de novo', () async {
    final gate = fakes.builder.gate = Completer<void>();
    final first = add();
    await pump();
    for (final item in viewModel.items) {
      viewModel.remove(item.id);
    }
    expect(viewModel.state, isA<ImagesEditing>());

    fakes.picker
      ..gate = Completer<void>()
      ..picked = [fakeFile('nova.jpg')];
    final second = add();
    gate.complete();
    await first;
    // A leitura antiga não encerra a escolha nova.
    expect(viewModel.state, isA<ImagesAdding>());

    fakes.picker.gate!.complete();
    await second;
    expect(names(), ['nova.jpg']);
    expect(viewModel.state, isA<ImagesEditing>());
  });

  test('falha da escolha vira estado, e cancelar não é falha', () async {
    fakes.picker.failure = const PdfOutOfSpace();
    await add();
    expect((viewModel.state as ImagesEditing).failure, const PdfOutOfSpace());

    fakes.picker.failure = const PdfCancelled();
    await add();
    expect((viewModel.state as ImagesEditing).failure, isNull);
  });

  test('toque duplo abre um seletor só', () async {
    fakes.picker.gate = Completer<void>();
    final first = add();
    final second = add();
    fakes.picker.gate!.complete();
    await Future.wait([first, second]);

    expect(fakes.picker.origins, hasLength(1));
  });

  test('cancelar a escolha não traz imagens', () async {
    fakes.picker.gate = Completer<void>();
    final adding = add();
    viewModel.cancelAdding();
    fakes.picker.gate!.complete();
    await adding;

    expect(viewModel.items, isEmpty);
    expect((viewModel.state as ImagesEditing).failure, isNull);
  });

  test('resposta do seletor depois de sair é descartada', () async {
    final picker = _LatePicker()..gate = Completer<void>();
    fakes.picker = picker;
    viewModel = fakes.viewModel();
    final adding = add();
    viewModel.dispose();
    picker.gate!.complete();
    await adding;

    expect(picker.discarded, hasLength(2));
  });

  test('sair durante a leitura apaga todas as cópias', () async {
    fakes.builder.gate = Completer<void>();
    final adding = add();
    await pump();
    viewModel.dispose();
    fakes.builder.gate!.complete();
    await adding;

    expect(fakes.picker.discarded, hasLength(2));
  });

  test('tirada durante a leitura, a imagem não volta', () async {
    fakes.builder.gate = Completer<void>();
    final adding = add();
    await pump();
    expect(viewModel.canGenerate, isFalse);
    viewModel.remove(viewModel.items.first.id);
    fakes.builder.gate!.complete();
    await adding;

    expect(names(), ['vista.png']);
    expect(fakes.picker.discarded, ['/temporario/quadro-aula.jpg']);
  });

  test('reordena, e o PDF segue a ordem e o tamanho', () async {
    await add();
    expect(viewModel.move(1, 0), isTrue);
    expect(viewModel.move(0, -1), isFalse);
    expect(viewModel.move(0, 2), isFalse);
    viewModel.setPageSize(ImagePageSize.image);
    await viewModel.generate();
    await pump();

    final pages = fakes.builder.built.single;
    expect(
      [for (final page in pages) page.image.file.name],
      ['vista.png', 'quadro-aula.jpg'],
    );
    expect(pages.first.pageWidth, 400);
    expect(viewModel.name, 'imagens-09-12-2026');
    final ready = viewModel.state as ImagesReady;
    expect(ready.pageCount, 2);
    expect(ready.sizeInBytes, 1900000);
  });

  test('o padrão é A4', () async {
    await add();
    await viewModel.generate();

    expect(
      fakes.builder.built.single.first.pageWidth,
      closeTo(ImagePageLayout.a4LongSide, 0.01),
    );
  });

  test('gerando, a lista e o tamanho não mudam', () async {
    await add();
    fakes.builder.gate = Completer<void>();
    final generating = viewModel.generate();
    unawaited(viewModel.generate());

    expect(viewModel.remove(viewModel.items.first.id), isFalse);
    expect(viewModel.move(0, 1), isFalse);
    viewModel.setPageSize(ImagePageSize.image);
    expect(viewModel.pageSize, ImagePageSize.a4);
    fakes.builder.gate!.complete();
    await generating;
    expect(fakes.builder.built, hasLength(1));
  });

  test('cancelar a geração volta à lista sem arquivo', () async {
    await add();
    fakes.builder.gate = Completer<void>();
    final generating = viewModel.generate();
    viewModel.cancelGeneration();
    fakes.builder.gate!.complete();
    await generating;

    expect((viewModel.state as ImagesEditing).failure, isNull);
    expect(fakes.builder.files, isEmpty);
  });

  test('sair gerando cancela e só depois apaga as cópias', () async {
    await add();
    fakes.builder.savingGate = Completer<void>();
    final generating = viewModel.generate();
    await pump();
    viewModel.dispose();
    await pump();
    expect(fakes.picker.discarded, isEmpty);

    fakes.builder.savingGate!.complete();
    await generating;
    await pump();
    expect(fakes.picker.discarded, hasLength(2));
    expect(fakes.builder.files, isEmpty);
  });

  test(
    'o nome sobrevive à falha na regeneração e sai quando a lista muda',
    () async {
      await add();
      await viewModel.generate();
      viewModel.rename('ata');

      Future<void> expireAndFail() async {
        await viewModel.share();
        await Future<void>.delayed(const Duration(milliseconds: 1600));
        fakes.clock = fakes.clock.add(const Duration(minutes: 10));
        fakes.builder.failure = const PdfOperationFailed();
        await viewModel.share();
        fakes.builder.failure = null;
      }

      await expireAndFail();
      expect(fakes.builder.built, hasLength(2));
      expect(viewModel.state, isA<ImagesEditing>());
      await viewModel.generate();
      expect(viewModel.name, 'ata');

      await expireAndFail();
      viewModel.setPageSize(ImagePageSize.image);
      await viewModel.generate();
      expect(viewModel.name, 'imagens-09-12-2026');

      // Somar imagens também faz um PDF novo.
      viewModel.rename('ata');
      await expireAndFail();
      await add();
      await viewModel.generate();
      expect(viewModel.name, 'imagens-09-12-2026');
    },
  );

  test('depois do prazo, gera de novo antes de compartilhar', () async {
    await add();
    await viewModel.generate();
    await viewModel.share();
    fakes.clock = fakes.clock.add(const Duration(minutes: 9, seconds: 59));
    await viewModel.share();
    // No "Pronto" do botão, outro toque é ignorado.
    expect(fakes.sharer.shared, hasLength(1));
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    await viewModel.share();
    expect(fakes.builder.built, hasLength(1));

    await Future<void>.delayed(const Duration(milliseconds: 1600));
    fakes.clock = fakes.clock.add(const Duration(minutes: 10));
    await viewModel.share();
    await pump();
    expect(fakes.builder.built, hasLength(2));
    expect(fakes.sharer.shared, hasLength(3));
  });

  test('toque duplo abre uma folha só, com o nome do campo', () async {
    await add();
    await viewModel.generate();
    viewModel.rename('férias');
    fakes.sharer.gate = Completer<void>();
    final first = viewModel.share();
    final second = viewModel.share();
    fakes.sharer.gate!.complete();
    await Future.wait([first, second]);

    expect(fakes.sharer.shared.single.name, 'férias.pdf');
    expect(fakes.sharer.shared.single.mimeType, 'application/pdf');
    expect(fakes.files.later, hasLength(1));
  });

  test('voltar do Pronto e sair apagam o arquivo', () async {
    await add();
    await viewModel.generate();
    viewModel.backToList();
    expect(fakes.files.discarded, hasLength(1));
    expect(viewModel.items, hasLength(2));

    await viewModel.generate();
    viewModel.dispose();
    await pump();
    expect(fakes.files.discarded, hasLength(2));
    expect(fakes.picker.discarded, hasLength(2));
  });

  test('sair com a folha aberta e desistir apaga o arquivo', () async {
    await add();
    await viewModel.generate();
    fakes.sharer
      ..gate = Completer<void>()
      ..result = const Ok(ShareOutcome.cancelled);
    final sharing = viewModel.share();
    viewModel.dispose();
    expect(fakes.files.discarded, isEmpty);
    fakes.sharer.gate!.complete();
    await sharing;

    expect(fakes.files.discarded, hasLength(1));
  });
}

/// Entrega mesmo depois de cancelado, como uma resposta que já vinha.
class _LatePicker extends FakePdfFilePicker {
  @override
  Future<Result<List<PickedFile>>> pickImages(
    ImageOrigin origin, {
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) async {
    await gate?.future;
    return Ok([fakeFile('a.jpg'), fakeFile('b.jpg')]);
  }
}
