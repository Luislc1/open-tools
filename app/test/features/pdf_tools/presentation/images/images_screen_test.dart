import 'dart:async';
import 'dart:ui' as ui;

import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/pdf_tools/domain/image_pdf_builder.dart';
import 'package:app/features/pdf_tools/domain/pdf_file_picker.dart';
import 'package:app/features/pdf_tools/presentation/images/images_messages.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/contrast.dart';
import '../../../../support/pump_app.dart';
import '../../support/fakes.dart';
import 'images_support.dart';

void main() {
  setUpAll(loadAppFont);

  late ImagesFakes fakes;
  setUp(() => fakes = ImagesFakes());

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    // Com fonte grande, a ação está no fim da rolagem.
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tap(
    WidgetTester tester,
    String text, {
    bool settle = true,
  }) async {
    await reveal(tester, find.text(text));
    await tester.tap(find.text(text));
    if (settle) await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester) async {
    await pumpImages(tester, fakes);
    await tap(tester, 'Escolher na galeria');
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  /// O que o VoiceOver ouviu.
  List<String> listenAnnouncements(WidgetTester tester) {
    final heard = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (message) async {
        final map = message! as Map<Object?, Object?>;
        if (map['type'] == 'announce') {
          heard.add((map['data']! as Map)['message'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            null,
          ),
    );
    return heard;
  }

  Finder row(String name) =>
      find.bySemanticsLabel(RegExp('^${isolated(name)}, '));

  testWidgets('escolhe, cria e compartilha', (tester) async {
    useScreen(tester, size: const Size(390, 1100));
    final heard = listenAnnouncements(tester);
    await pumpImages(tester, fakes);
    expect(find.text('Escolha as imagens'), findsOneWidget);

    await tap(tester, 'Escolher na galeria');
    expect(find.text('2 imagens'), findsOneWidget);
    expect(find.text('JPEG · 1,9 MB'), findsOneWidget);
    expect(find.text('PNG · 1,9 MB'), findsOneWidget);
    expect(find.byType(RawImage), findsNWidgets(2));
    expect(
      find.text(
        'A localização, a data e outros dados das fotos não vão para o PDF.',
      ),
      findsOneWidget,
    );
    expect(heard, contains('2 imagens'));
    expect(PaintingBinding.instance.imageCache.currentSize, 0);

    fakes.picker.picked = [fakeFile('foto.heic')];
    await tap(tester, 'Dos arquivos');
    expect(fakes.picker.origins.last, ImageOrigin.files);
    await tap(tester, 'Da galeria');
    expect(fakes.picker.origins.last, ImageOrigin.gallery);
    expect(find.text('4 imagens'), findsOneWidget);

    await tap(tester, 'Criar PDF com 4 imagens');
    expect(find.text('PDF pronto'), findsOneWidget);
    expect(find.text('4 páginas · 1,9 MB'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'imagens-09-12-2026',
    );
    expect(heard, contains('PDF pronto'));

    await tester.tap(find.text('Salvar ou compartilhar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pronto'), findsOneWidget);
    expect(fakes.sharer.shared.single.name, 'imagens-09-12-2026.pdf');
    await tester.pump(AppMotion.doneHold);

    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('4 imagens'), findsOneWidget);
    expect(fakes.files.discarded, hasLength(1));
  });

  testWidgets('escolhe o tamanho da página', (tester) async {
    useScreen(tester, size: const Size(390, 1100));
    final semantics = tester.ensureSemantics();
    await choose(tester);
    SemanticsData option(String label) => tester
        .getSemantics(find.bySemanticsLabel(RegExp('^$label\n')))
        .getSemanticsData();
    expect(option('A4').flagsCollection.isSelected, ui.Tristate.isTrue);

    await tap(tester, 'Da imagem');
    expect(option('Da imagem').flagsCollection.isSelected, ui.Tristate.isTrue);
    expect(option('A4').flagsCollection.isSelected, ui.Tristate.isFalse);
    await tap(tester, 'Criar PDF com 2 imagens');
    expect(fakes.builder.built.single.first.pageWidth, 400);
    semantics.dispose();
  });

  testWidgets('tirar tudo volta ao vazio e apaga as cópias', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await choose(tester);
    for (final name in ['quadro-aula.jpg', 'vista.png']) {
      await tester.tap(
        find.bySemanticsLabel('Tirar ${isolated(name)} da lista'),
      );
      await tester.pumpAndSettle();
    }

    expect(find.text('Escolha as imagens'), findsOneWidget);
    expect(heard, contains('${isolated('vista.png')} saiu da lista'));
    expect(fakes.picker.discarded, hasLength(2));
    expect(fakes.thumbnails.made.every((made) => made.debugDisposed), isTrue);
  });

  testWidgets('sair solta as miniaturas e apaga as cópias', (tester) async {
    useScreen(tester);
    await choose(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(fakes.picker.discarded, hasLength(2));
    expect(fakes.thumbnails.made.every((made) => made.debugDisposed), isTrue);
  });

  testWidgets('lista longa só decodifica o que está perto', (tester) async {
    useScreen(tester);
    fakes.picker.picked = [for (var i = 0; i < 80; i++) fakeFile('f$i.jpg')];
    await choose(tester);

    expect(fakes.thumbnails.asked.length, lessThan(25));
    expect(find.text('Criar PDF com 80 imagens'), findsOneWidget);
  });

  testWidgets('recusadas aparecem com o motivo num anúncio só', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.picker.picked = [
      fakeFile('boa.jpg'),
      fakeFile('convite.gif'),
      fakeFile('antiga.heic'),
      fakeFile('panorama.jpg'),
    ];
    fakes.builder.unsupported
      ..['convite.gif'] = UnsupportedImageReason.unsupportedFormat
      ..['antiga.heic'] = UnsupportedImageReason.unreadable
      ..['panorama.jpg'] = UnsupportedImageReason.tooLarge;
    await choose(tester);

    expect(
      find.text('3 imagens não entraram. As outras continuam na lista.'),
      findsOneWidget,
    );
    final reasons = [
      '${isolated('convite.gif')} não é JPEG, PNG nem HEIC.',
      '${isolated('antiga.heic')} não abriu. Escolha outra imagem.',
      '${isolated('panorama.jpg')} é grande demais para abrir neste '
          'aparelho. Use uma cópia menor da imagem.',
    ];
    for (final reason in reasons) {
      expect(find.text(reason), findsOneWidget);
    }
    expect(heard, hasLength(1));
    for (final reason in reasons) {
      expect(heard.single, contains(reason));
    }
    await tap(tester, 'Entendi');
    expect(find.textContaining('não entraram'), findsNothing);
  });

  testWidgets('um nome com inversão de direção fica isolado', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.picker.picked = [fakeFile('ata\u2069\u202Egpj.jpg')];
    await choose(tester);
    await tester.tap(
      find.bySemanticsLabel('Tirar \u2068ata\u202Egpj.jpg\u2069 da lista'),
    );
    await tester.pumpAndSettle();

    expect(heard, contains('\u2068ata\u202Egpj.jpg\u2069 saiu da lista'));
  });

  testWidgets('reordena pela alça, sem arrastar', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await choose(tester);
    await tester.tap(
      find.bySemanticsLabel(
        'Mover ${isolated('vista.png')}. Arraste para mudar a ordem',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mover para cima'));
    await tester.pumpAndSettle();

    expect(top(tester, 'vista.png'), lessThan(top(tester, 'quadro-aula.jpg')));
    expect(heard, contains('${isolated('vista.png')}, posição 1 de 2'));
  });

  testWidgets('as ações do VoiceOver movem e o nó acompanha', (tester) async {
    useScreen(tester);
    final semantics = tester.ensureSemantics();
    await choose(tester);

    final data = tester.getSemantics(row('quadro-aula.jpg'));
    final id = data.id;
    expect(data.getSemanticsData().label, endsWith('posição 1 de 2'));
    expect([
      for (final action in data.getSemanticsData().customSemanticsActionIds!)
        CustomSemanticsAction.getAction(action)!.label,
    ], unorderedEquals(['Mover para baixo', 'Tirar da lista']));

    tester.semantics.customAction(
      find.semantics.byLabel(data.getSemanticsData().label),
      const CustomSemanticsAction(label: 'Mover para baixo'),
    );
    await tester.pumpAndSettle();
    expect(top(tester, 'vista.png'), lessThan(top(tester, 'quadro-aula.jpg')));
    expect(tester.getSemantics(row('quadro-aula.jpg')).id, id);
    semantics.dispose();
  });

  testWidgets('reordena arrastando pela alça', (tester) async {
    useScreen(tester);
    await choose(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(
        find.bySemanticsLabel(
          'Mover ${isolated('quadro-aula.jpg')}. Arraste para mudar a ordem',
        ),
      ),
    );
    for (var step = 0; step < 5; step++) {
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(top(tester, 'vista.png'), lessThan(top(tester, 'quadro-aula.jpg')));
  });

  testWidgets('antes dos 300 ms a tela não muda; depois, cancelar', (
    tester,
  ) async {
    useScreen(tester, size: const Size(390, 1100));
    final heard = listenAnnouncements(tester);
    final semantics = tester.ensureSemantics();
    await choose(tester);
    fakes.builder.gate = Completer<void>();

    await tester.tap(find.text('Criar PDF com 2 imagens'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Cancelar'), findsNothing);
    expect(find.text('Da galeria'), findsOneWidget);
    await tester.tap(find.text('Criar PDF com 2 imagens'));
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Criando o PDF: 0 de 1'), findsOneWidget);
    expect(find.text('Da galeria'), findsNothing);
    expect(
      find.semantics.byLabel('Tirar ${isolated('vista.png')} da lista'),
      findsNothing,
    );
    await tester.tap(find.text('Da imagem'));
    await tester.pump();
    expect(heard, contains('Criando o PDF: 0 de 1'));
    expect(fakes.builder.built, hasLength(1));

    await tester.tap(find.text('Cancelar'));
    await tester.pump();
    expect(find.text('Cancelando.'), findsOneWidget);
    expect(heard, contains('Cancelando.'));
    fakes.builder.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Criar PDF com 2 imagens'), findsOneWidget);
    expect(heard, contains('Cancelado. Nada foi salvo.'));
    semantics.dispose();
  });

  testWidgets('a cópia demorada mostra andamento e cancela', (tester) async {
    useScreen(tester);
    final picker = _CopyingPicker();
    fakes.picker = picker;
    await pumpImages(tester, fakes);
    await tester.tap(find.text('Escolher na galeria'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Cancelar'), findsNothing);
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Copiando as imagens'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    picker.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Escolha as imagens'), findsOneWidget);
  });

  testWidgets('copiando, os botões de somar ficam desligados', (tester) async {
    useScreen(tester, size: const Size(390, 1100));
    final semantics = tester.ensureSemantics();
    final picker = _CopyingPicker()..gate = null;
    fakes.picker = picker;
    await choose(tester);

    picker.gate = Completer<void>();
    await tester.tap(find.text('Da galeria'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Copiando as imagens'), findsOneWidget);
    for (final label in ['Da galeria', 'Dos arquivos']) {
      expect(
        tester
            .getSemantics(find.text(label))
            .getSemanticsData()
            .flagsCollection
            .isEnabled,
        ui.Tristate.isFalse,
      );
    }
    picker.gate!.complete();
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('a leitura demorada é mostrada', (tester) async {
    useScreen(tester);
    fakes.builder.gate = Completer<void>();
    await pumpImages(tester, fakes);
    await tester.tap(find.text('Escolher na galeria'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Lendo as imagens'), findsOneWidget);
    expect(find.text('Lendo a imagem'), findsNWidgets(2));
    fakes.builder.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Criar PDF com 2 imagens'), findsOneWidget);
  });

  for (final (failure, message) in <(PdfFailure, String)>[
    (
      const PdfOutOfSpace(),
      'Não deu para criar o PDF porque falta espaço no aparelho. Libere '
          'espaço e tente de novo.',
    ),
    (
      const PdfOutOfMemory(),
      'Não deu para terminar porque o aparelho ficou sem memória. Feche '
          'outros apps ou use menos imagens e tente de novo.',
    ),
    (
      const PdfUnsupportedImage('vista.png', UnsupportedImageReason.unreadable),
      '\u2068vista.png\u2069 não abriu. Tire essa imagem da lista e crie o '
          'PDF de novo.',
    ),
    (
      const PdfOperationFailed(),
      'Não deu para concluir. Os originais não mudaram. Tente de novo.',
    ),
  ]) {
    testWidgets('com a lista rolada, mostra e anuncia '
        '${failure.runtimeType}', (tester) async {
      useScreen(tester, size: const Size(320, 568), textScale: 2);
      final heard = listenAnnouncements(tester);
      await choose(tester);
      fakes.builder.failure = failure;
      await tap(tester, 'Criar PDF com 2 imagens');

      expect(find.text(message).hitTestable(), findsOneWidget);
      expect(heard, contains(message));
      await reveal(tester, find.text('Tentar de novo'));
    });
  }

  testWidgets('a falha de compartilhamento aparece no topo e é dita', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    final heard = listenAnnouncements(tester);
    fakes.sharer.result = const Err(SharingUnavailable());
    await choose(tester);
    await tap(tester, 'Criar PDF com 2 imagens');
    await reveal(tester, find.text('Nome do arquivo'));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tap(tester, 'Salvar ou compartilhar');

    const message = 'Não deu para abrir o compartilhamento. Tente de novo.';
    expect(find.text(message).hitTestable(), findsOneWidget);
    expect(heard, contains(message));
  });

  testWidgets('nome vazio mostra o erro e desliga a ação', (tester) async {
    useScreen(tester);
    await choose(tester);
    await tap(tester, 'Criar PDF com 2 imagens');
    await tester.enterText(find.byType(TextField), ' ');
    await tester.pump();

    expect(find.text('Escreva um nome para o arquivo.'), findsOneWidget);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );
  });

  testWidgets('com fonte grande, Cancelar fica fixo', (tester) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    await choose(tester);
    fakes.builder.gate = Completer<void>();
    await tap(tester, 'Criar PDF com 2 imagens', settle: false);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Cancelar').hitTestable(), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('Cancelar'),
        matching: find.byType(CustomScrollView),
      ),
      findsNothing,
    );
    fakes.builder.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('desistir de somar mantém a recusa e não diz nada', (
    tester,
  ) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.builder.unsupported['vista.png'] = UnsupportedImageReason.unreadable;
    await choose(tester);
    heard.clear();

    fakes.picker.picked = [];
    await tap(tester, 'Da galeria');
    fakes.picker.failure = const PdfCancelled();
    await tap(tester, 'Dos arquivos');

    expect(find.textContaining('não entrou'), findsOneWidget);
    expect(heard, isEmpty);
  });

  testWidgets('lendo, somar fica desligado; esvaziar traz a escolha', (
    tester,
  ) async {
    useScreen(tester, size: const Size(390, 1100));
    final semantics = tester.ensureSemantics();
    await pumpImages(tester, fakes);
    fakes.builder.gate = Completer<void>();
    await tester.tap(find.text('Escolher na galeria'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    for (final label in ['Da galeria', 'Dos arquivos']) {
      expect(
        tester
            .getSemantics(find.text(label))
            .getSemanticsData()
            .flagsCollection
            .isEnabled,
        ui.Tristate.isFalse,
      );
    }
    for (final name in ['quadro-aula.jpg', 'vista.png']) {
      await tester.tap(
        find.bySemanticsLabel('Tirar ${isolated(name)} da lista'),
      );
      await tester.pump();
    }

    expect(find.text('Escolher na galeria'), findsOneWidget);
    expect(find.text('Escolher nos arquivos'), findsOneWidget);
    expect(find.text('Lendo as imagens'), findsNothing);
    fakes.builder.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Escolha as imagens'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('sem altura para fixar, rola até o Cancelar', (tester) async {
    useScreen(tester, size: const Size(320, 400), textScale: 2);
    fakes.picker.picked = [for (var i = 0; i < 30; i++) fakeFile('f$i.jpg')];
    await choose(tester);
    fakes.builder.gate = Completer<void>();
    const label = 'Criar PDF com 30 imagens';
    await tester.scrollUntilVisible(
      find.text(label),
      400,
      maxScrolls: 200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    // De volta ao começo, antes de o andamento aparecer.
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Cancelar').hitTestable(), findsOneWidget);
    fakes.builder.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('com o fim longe da estimativa, ainda chega ao Cancelar', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 400), textScale: 2);
    // As primeiras linhas são baixas e as outras, altas: a lista, montada aos
    // poucos, só conhece o fim depois de vários saltos.
    final long = 'nome bem comprido ' * 8;
    fakes.picker.picked = [
      for (var i = 0; i < 30; i++)
        fakeFile(i < 12 ? 'f$i.jpg' : 'f$i $long.jpg'),
    ];
    await choose(tester);
    fakes.builder.gate = Completer<void>();
    const label = 'Criar PDF com 30 imagens';
    await tester.scrollUntilVisible(
      find.text(label),
      400,
      maxScrolls: 200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    // De volta ao começo, antes de o andamento aparecer.
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Cancelar').hitTestable(), findsOneWidget);
    fakes.builder.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('com Reduzir Movimento, o erro leva direto ao topo', (
    tester,
  ) async {
    useScreen(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    fakes.picker.picked = [for (var i = 0; i < 30; i++) fakeFile('f$i.jpg')];
    await choose(tester);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(800);
    await tester.pump();

    fakes.builder.failure = const PdfOperationFailed();
    await tester.tap(find.text('Criar PDF com 30 imagens'));
    await tester.pump();
    await tester.pump();

    expect(position.pixels, 0);
  });

  testWidgets('o andamento é dito a cada quarto', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    final builder = _SteppedBuilder();
    fakes = ImagesFakes(builder: builder);
    await choose(tester);
    heard.clear();
    await tester.tap(find.text('Criar PDF com 2 imagens'));
    await tester.pump(const Duration(milliseconds: 350));
    for (var done = 1; done <= 8; done++) {
      builder.report!(PdfProcessing(completed: done, total: 8));
      await tester.pump();
    }

    expect(heard, [
      'Criando o PDF',
      for (final done in [2, 4, 6, 8]) 'Criando o PDF: $done de 8',
    ]);
    builder.done.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('com fonte grande, a miniatura some', (tester) async {
    useScreen(tester, size: const Size(390, 1100), textScale: 1.5);
    await choose(tester);

    expect(find.text('quadro-aula.jpg'), findsOneWidget);
    expect(find.byType(RawImage), findsNothing);
    expect(fakes.thumbnails.asked, isEmpty);
  });

  test('o tamanho nunca aparece como zero', () {
    expect(megabytes(1), 0.1);
    expect(megabytes(2500000), 2.5);
  });

  testWidgets('o cabeçalho usa a cor do PDF', (tester) async {
    useScreen(tester);
    await pumpImages(tester, fakes);

    final title = tester.element(find.text('Imagens para PDF'));
    expect(title.colors.plate, AppColors.light.pdfPlate);
  });

  testWidgets('com Reduzir Movimento, nada fica animando', (tester) async {
    useScreen(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    fakes.builder.gate = Completer<void>();
    await pumpImages(tester, fakes);
    await tester.tap(find.text('Escolher na galeria'));
    await tester.pump(const Duration(milliseconds: 350));
    // Com blocos andando, isto não assentaria.
    await tester.pumpAndSettle();

    expect(find.text('Lendo as imagens'), findsOneWidget);
    fakes.builder.gate!.complete();
    await tester.pumpAndSettle();
  });

  for (final brightness in Brightness.values) {
    for (final (size, scale) in [
      (const Size(390, 844), 1.0),
      (const Size(320, 568), 1.0),
      (const Size(320, 568), 2.0),
    ]) {
      testWidgets(
        'todos os estados cabem em ${size.width.toInt()} a ${scale}x, '
        '${brightness.name}',
        (tester) async {
          useScreen(
            tester,
            size: size,
            textScale: scale,
            brightness: brightness,
          );
          Future<void> check() async {
            expect(tester.takeException(), isNull);
            await expectLater(tester, meetsGuideline(appliedContrast));
          }

          fakes.picker.picked = [
            fakeFile('fotografia-da-reuniao-da-associacao-2026.jpeg'),
            fakeFile('vista.png'),
            fakeFile('convite.gif'),
          ];
          fakes.builder.unsupported['convite.gif'] =
              UnsupportedImageReason.unsupportedFormat;
          await pumpImages(tester, fakes, brightness: brightness);
          await check();

          await tap(tester, 'Escolher na galeria');
          await check();
          await reveal(tester, find.text('Da imagem'));
          await check();

          fakes.builder.gate = Completer<void>();
          await tap(tester, 'Criar PDF com 2 imagens', settle: false);
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pumpAndSettle();
          expect(find.text('Cancelar'), findsOneWidget);
          await check();

          fakes.builder.failure = const PdfOutOfSpace();
          fakes.builder.gate!.complete();
          await tester.pumpAndSettle();
          await check();

          fakes.builder
            ..failure = null
            ..gate = null;
          await tap(tester, 'Tentar de novo');
          expect(find.text('PDF pronto'), findsOneWidget);
          await check();
        },
      );
    }
  }
}

/// Um seletor que já devolveu os arquivos e ainda os está copiando.
class _CopyingPicker extends FakePdfFilePicker {
  _CopyingPicker() {
    gate = Completer<void>();
  }

  @override
  Future<Result<List<PickedFile>>> pickImages(
    ImageOrigin origin, {
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) {
    onProgress?.call(const PdfProcessing(completed: 1, total: 4));
    return super.pickImages(origin, cancellation: cancellation);
  }
}

/// Uma geração que avisa o andamento quando o teste manda.
class _SteppedBuilder extends FakeImagePdfBuilder {
  PdfProgressListener? report;
  final done = Completer<void>();

  @override
  Future<Result<PdfOutput>> build(
    List<ImagePageLayout> pages, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) async {
    report = onProgress;
    await done.future;
    return const Err(PdfCancelled());
  }
}
