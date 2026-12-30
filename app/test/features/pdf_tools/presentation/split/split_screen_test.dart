import 'dart:async';

import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/pdf_tools/domain/pdf_writer.dart';
import 'package:app/features/pdf_tools/presentation/split/split_messages.dart';
import 'package:app/features/pdf_tools/presentation/split/split_ready.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/contrast.dart';
import '../../../../support/pump_app.dart';
import '../../support/fakes.dart';
import 'split_support.dart';

void main() {
  setUpAll(loadAppFont);

  late SplitFakes fakes;
  setUp(() => fakes = SplitFakes());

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

  Future<void> tap(
    WidgetTester tester,
    String text, {
    bool settle = true,
  }) async {
    final finder = find.text(text);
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
    await tester.tap(finder);
    if (settle) await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester) async {
    await pumpSplit(tester, fakes);
    await tap(tester, 'Escolher PDF');
  }

  /// Digita os intervalos e sai do campo, como no "OK" do teclado.
  Future<void> type(WidgetTester tester, String ranges) async {
    final field = find.byType(TextField);
    if (field.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        field,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, ranges);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  Future<void> start(WidgetTester tester) async {
    await choose(tester);
    await type(tester, '1-3, 5');
  }

  VoidCallback? action(WidgetTester tester) =>
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed;

  testWidgets('escolhe, divide e compartilha', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await pumpSplit(tester, fakes);
    expect(find.text('Escolha um PDF'), findsOneWidget);

    await tap(tester, 'Escolher PDF');
    expect(find.text('12 páginas · 0,1\u00a0MB'), findsOneWidget);
    expect(
      find.text(
        'Hífen junta páginas e vírgula separa arquivos. '
        'O arquivo tem 12 páginas.',
      ),
      findsOneWidget,
    );
    expect(find.text('Dividir'), findsOneWidget);
    expect(action(tester), isNull);
    expect(find.text('Antes de dividir'), findsNothing);
    expect(heard, ['${isolated('contrato-padaria.pdf')}, 12 páginas']);

    await type(tester, '1-3, 5');
    expect(find.text('Vai gerar 2 arquivos'), findsOneWidget);
    expect(find.text('contrato-padaria-01.pdf'), findsOneWidget);
    expect(find.text('Páginas 1 a 3'), findsOneWidget);
    expect(find.text('Página 5'), findsOneWidget);
    expect(heard.last, 'Vai gerar 2 arquivos');

    await tap(tester, 'Dividir em 2 arquivos');
    expect(find.text('2 PDFs prontos'), findsOneWidget);
    expect(find.text('De ${isolated('contrato-padaria.pdf')}'), findsOneWidget);
    expect(find.text('contrato-padaria-02.pdf'), findsOneWidget);
    expect(heard.last, '2 PDFs prontos');

    await tester.enterText(find.byType(TextField), 'ata');
    await tester.pump();
    expect(find.text('ata-02.pdf'), findsOneWidget);

    await tester.tap(find.text('Salvar ou compartilhar os 2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pronto'), findsOneWidget);
    expect(
      [for (final file in fakes.sharer.shared) file.name],
      ['ata-01.pdf', 'ata-02.pdf'],
    );
    await tester.pump(AppMotion.doneHold);
    expect(find.text('Salvar ou compartilhar os 2'), findsOneWidget);
  });

  testWidgets('o erro aparece ao sair do campo, dito uma vez', (tester) async {
    useScreen(tester);
    await choose(tester);
    final heard = listenAnnouncements(tester);
    await tester.enterText(find.byType(TextField), '1-3, 15');
    await tester.pump();
    const message = 'A página 15 não existe. O arquivo tem 12 páginas.';
    expect(find.text(message), findsNothing);
    expect(find.textContaining('Vai gerar'), findsNothing);
    expect(action(tester), isNull);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text(message), findsOneWidget);
    // Quem diz é a região viva, e só ela.
    expect(heard, isEmpty);
    expect(
      tester.getSemantics(find.text(message)),
      isSemantics(label: message, isLiveRegion: true),
    );

    await tester.enterText(find.byType(TextField), '1-3');
    await tester.pumpAndSettle();
    expect(find.text(message), findsNothing);
    expect(find.text('Criar 1 arquivo'), findsOneWidget);
  });

  testWidgets('o nome fica isolado nos textos e nos anúncios', (tester) async {
    useScreen(tester, size: const Size(390, 1400));
    final heard = listenAnnouncements(tester);
    fakes.reader.features = {PdfFeature.signature, PdfFeature.form};
    fakes.picker.picked = [fakeFile('ata\u2069\u202Efdp.pdf')];
    await choose(tester);
    const name = '\u2068ata\u202Efdp.pdf\u2069';

    expect(heard, ['$name, 12 páginas']);
    expect(
      find.text('Assinatura: a de $name deixa de valer nos arquivos novos.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Formulário: o que foi preenchido em $name continua visível, mas os '
        'campos podem deixar de ser editáveis.',
      ),
      findsOneWidget,
    );
    await tap(tester, 'Uma página por arquivo');
    await tap(tester, 'Dividir em 12 arquivos');
    expect(find.text('De $name'), findsOneWidget);
  });

  testWidgets('cada intervalo errado diz o motivo', (tester) async {
    useScreen(tester);
    fakes.reader.pageCount = 3;
    await choose(tester);
    for (final (text, message) in [
      ('', 'Escreva as páginas de cada arquivo. Exemplo: 1-3, 5.'),
      (' , ', 'Escreva as páginas de cada arquivo. Exemplo: 1-3, 5.'),
      ('1a', 'Use só números, hífen e vírgula. Exemplo: 1-3, 5.'),
      ('1--2', '“${isolated('1--2')}” não é um intervalo. Use o formato 1-3.'),
      ('0-2', 'As páginas começam em 1.'),
      (
        '99999999999999999999',
        'A página 99999999999999999999 não existe. O arquivo tem 3 páginas.',
      ),
      ('3-1', 'Escreva do menor para o maior: 1-3, não 3-1.'),
      (
        '1,1,1,1',
        'São 4 intervalos, e o arquivo tem 3 páginas. '
            'Faça no máximo 3 arquivos.',
      ),
    ]) {
      // Passa por um texto válido, para cada caso começar do zero.
      await type(tester, '1');
      await type(tester, text);
      expect(find.text(message), findsOneWidget, reason: text);
      expect(action(tester), isNull, reason: text);
    }
  });

  testWidgets('uma página por arquivo tira o campo e diz o total', (
    tester,
  ) async {
    useScreen(tester, size: const Size(390, 1400));
    await choose(tester);
    await type(tester, '1');
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    final heard = listenAnnouncements(tester);

    await tap(tester, 'Uma página por arquivo');
    const title = 'Vai gerar 12 arquivos, um por página';
    expect(find.byType(TextField), findsNothing);
    expect(find.text(title), findsOneWidget);
    expect(find.text('E mais 8'), findsOneWidget);
    expect(find.text('Dividir em 12 arquivos'), findsOneWidget);
    expect(find.textContaining('Pode demorar'), findsNothing);
    expect(heard, [title]);
  });

  testWidgets('com 300 arquivos ainda não avisa', (tester) async {
    useScreen(tester, size: const Size(390, 1400));
    fakes.reader.pageCount = 300;
    await choose(tester);
    await tap(tester, 'Uma página por arquivo');

    expect(find.text('Dividir em 300 arquivos'), findsOneWidget);
    expect(find.textContaining('Pode demorar'), findsNothing);
  });

  testWidgets('avisa que centenas de arquivos demoram', (tester) async {
    useScreen(tester, size: const Size(390, 1400));
    fakes.reader.pageCount = 301;
    await choose(tester);
    await tap(tester, 'Uma página por arquivo');

    expect(
      find.text(
        'São 301 arquivos. Pode demorar. Dá para cancelar a qualquer momento.',
      ),
      findsOneWidget,
    );
    expect(find.text('contrato-padaria-001.pdf'), findsOneWidget);
  });

  testWidgets('milhares de arquivos são montados sob demanda', (tester) async {
    useScreen(tester);
    fakes.reader.pageCount = 5000;
    await choose(tester);
    await tap(tester, 'Uma página por arquivo');
    await tap(tester, 'Dividir em 5000 arquivos');

    expect(find.text('5000 PDFs prontos'), findsOneWidget);
    expect(find.byType(SplitOutputRow).evaluate().length, lessThan(30));
  });

  testWidgets('avisa só o que aquele arquivo e o plano perdem', (tester) async {
    useScreen(tester, size: const Size(390, 1400));
    fakes.reader.features = {PdfFeature.signature, PdfFeature.bookmarks};
    await choose(tester);
    expect(find.text('Assinado'), findsOneWidget);
    expect(find.textContaining('Assinatura:'), findsOneWidget);
    expect(find.textContaining('Marcadores:'), findsNothing);

    await type(tester, '1-3');
    expect(find.textContaining('Marcadores:'), findsOneWidget);
    expect(find.textContaining('Links:'), findsNothing);
    expect(find.textContaining('Formulário:'), findsNothing);

    await type(tester, '1-12');
    expect(find.textContaining('Marcadores:'), findsNothing);
  });

  testWidgets('um recusado é dito uma vez, e o atual fica', (tester) async {
    useScreen(tester);
    await choose(tester);
    final heard = listenAnnouncements(tester);
    fakes.picker.picked = [fakeFile('orcamento.pdf')];
    fakes.reader.failures['orcamento.pdf'] = const PdfPasswordProtected();
    await tap(tester, 'Trocar');

    const title = 'O arquivo não entrou. O anterior continua aqui.';
    expect(find.text(title), findsOneWidget);
    expect(find.text('contrato-padaria.pdf'), findsOneWidget);
    expect(heard, [
      '$title ${isolated('orcamento.pdf')} tem senha. '
          'O Open Tool não abre arquivos com senha.',
    ]);
    await tap(tester, 'Entendi');
    expect(find.text(title), findsNothing);
  });

  testWidgets('o primeiro recusado deixa o vazio', (tester) async {
    useScreen(tester);
    fakes.reader.failures['contrato-padaria.pdf'] = const PdfCorrupted();
    await choose(tester);
    expect(find.text('O arquivo não entrou.'), findsOneWidget);
    expect(find.text('Escolha um PDF'), findsOneWidget);
  });

  testWidgets('de vários, avisa que ficou o primeiro', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.picker.picked = [
      fakeFile('contrato-padaria.pdf'),
      fakeFile('cardapio-verao.pdf'),
    ];
    await choose(tester);

    const note =
        'Só dá para dividir um PDF por vez. Os outros que você escolheu '
        'ficaram de fora.';
    expect(find.text(note), findsOneWidget);
    expect(heard.single, endsWith(note));
  });

  testWidgets('o primeiro de vários recusado avisa dos outros', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.picker.picked = [
      fakeFile('orcamento.pdf'),
      fakeFile('cardapio-verao.pdf'),
    ];
    fakes.reader.failures['orcamento.pdf'] = const PdfCorrupted();
    await choose(tester);

    const note =
        'Só dá para dividir um PDF por vez. Os outros que você escolheu '
        'ficaram de fora.';
    expect(find.text('O arquivo não entrou.'), findsOneWidget);
    expect(find.text(note), findsOneWidget);
    expect(heard.single, endsWith(note));
    expect(fakes.picker.discarded, hasLength(2));
  });

  double offset(WidgetTester tester) => tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position
      .pixels;

  void scrollToEnd(WidgetTester tester) {
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(position.maxScrollExtent);
  }

  /// Os PDFs prontos, um por página.
  Future<void> everyPage(WidgetTester tester, int pageCount) async {
    fakes.reader.pageCount = pageCount;
    await choose(tester);
    await tap(tester, 'Uma página por arquivo');
    await tap(tester, 'Dividir em $pageCount arquivos');
  }

  testWidgets('com fonte grande, a entrega fica fixa', (tester) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    await everyPage(tester, 301);

    final share = find.text('Salvar ou compartilhar os 301');
    expect(share.hitTestable(), findsOneWidget);
    scrollToEnd(tester);
    await tester.pumpAndSettle();
    expect(share.hitTestable(), findsOneWidget);
  });

  testWidgets('com o teclado numa tela pequena, nada estoura', (tester) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    await everyPage(tester, 12);
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('a falha ao compartilhar aparece com a lista rolada', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    fakes.sharer.result = const Err(SharingUnavailable());
    await everyPage(tester, 40);
    scrollToEnd(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar ou compartilhar os 40'));
    await tester.pumpAndSettle();

    expect(
      find
          .text('Não deu para abrir o compartilhamento. Tente de novo.')
          .hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('a falha ao gerar aparece com a tela rolada', (tester) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    await start(tester);
    fakes.writer.failure = const PdfOperationFailed();
    scrollToEnd(tester);
    await tester.pumpAndSettle();
    expect(offset(tester), greaterThan(0));
    await tester.tap(find.text('Dividir em 2 arquivos'));
    await tester.pumpAndSettle();

    expect(
      find
          .text('Não deu para concluir. O original não mudou. Tente de novo.')
          .hitTestable(),
      findsOneWidget,
    );
  });

  for (final reduceMotion in [false, true]) {
    testWidgets('volta ao topo, Reduzir Movimento $reduceMotion', (
      tester,
    ) async {
      useScreen(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(reduceMotion: reduceMotion);
      fakes.sharer.result = const Err(SharingUnavailable());
      await everyPage(tester, 40);
      scrollToEnd(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar ou compartilhar os 40'));
      await tester.pump();

      // Sem movimento é um salto; com ele, ainda está a caminho.
      expect(offset(tester), reduceMotion ? 0 : greaterThan(0));
      await tester.pumpAndSettle();
      expect(offset(tester), 0);
    });
  }

  testWidgets('um anúncio de andamento a cada quarto', (tester) async {
    useScreen(tester);
    final writer = _SteppedWriter();
    fakes.writer = writer;
    await choose(tester);
    await tap(tester, 'Uma página por arquivo');
    final heard = listenAnnouncements(tester);
    await tester.tap(find.text('Dividir em 12 arquivos'));
    await tester.pump(const Duration(milliseconds: 350));
    for (var done = 1; done <= 12; done++) {
      writer.report(PdfProcessing(completed: done, total: 12));
      await tester.pump();
    }

    expect(heard, [
      for (final done in [0, 3, 6, 9, 12]) 'Dividindo o arquivo: $done de 12',
    ]);
    writer.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('começo apagado esconde os nomes', (tester) async {
    useScreen(tester);
    await start(tester);
    await tap(tester, 'Dividir em 2 arquivos');
    await tester.enterText(find.byType(TextField), '  ');
    await tester.pump();
    expect(find.byType(SplitOutputRow), findsNothing);

    await tester.enterText(find.byType(TextField), 'ata');
    await tester.pump();
    expect(find.text('ata-02.pdf'), findsOneWidget);
  });

  testWidgets('andamento só depois de 300 ms, com cancelar', (tester) async {
    useScreen(tester);
    await start(tester);
    final heard = listenAnnouncements(tester);
    fakes.writer.gate = Completer<void>();

    await tester.tap(find.text('Dividir em 2 arquivos'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Cancelar'), findsNothing);
    expect(find.text('Trocar'), findsOneWidget);
    await tester.tap(find.text('Dividir em 2 arquivos'));
    await tester.tap(find.text('Uma página por arquivo'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Dividindo o arquivo: 0 de 1'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect(find.text('Trocar'), findsNothing);
    expect(find.text('Vai gerar 2 arquivos'), findsOneWidget);
    expect(heard, ['Dividindo o arquivo: 0 de 1']);
    expect(fakes.writer.splits, hasLength(1));

    await tester.tap(find.text('Cancelar'));
    await tester.pump();
    expect(find.text('Cancelando.'), findsOneWidget);
    fakes.writer.gate!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Dividir em 2 arquivos'), findsOneWidget);
    expect(heard.last, 'Cancelado. Nada foi salvo.');
  });

  testWidgets('a gravação final é dita como tal', (tester) async {
    useScreen(tester);
    await start(tester);
    fakes.writer.savingGate = Completer<void>();
    await tester.tap(find.text('Dividir em 2 arquivos'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Gravando o arquivo'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pump();
    expect(
      find.text(
        'Cancelando. Os arquivos são descartados assim que a gravação '
        'terminar.',
      ),
      findsOneWidget,
    );
    fakes.writer.savingGate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a cópia demorada mostra andamento e cancela', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    final picker = _CopyingPicker();
    fakes.picker = picker;
    await pumpSplit(tester, fakes);
    await tester.tap(find.text('Escolher PDF'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Cancelar'), findsNothing);
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Copiando o arquivo'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(heard, ['Copiando o arquivo']);

    await tester.tap(find.text('Cancelar'));
    picker.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Escolha um PDF'), findsOneWidget);
    expect(find.text('Cancelar'), findsNothing);
  });

  testWidgets('a leitura demorada é mostrada', (tester) async {
    useScreen(tester);
    fakes.reader.gate = Completer<void>();
    await pumpSplit(tester, fakes);
    await tester.tap(find.text('Escolher PDF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('contrato-padaria.pdf'), findsOneWidget);
    expect(find.text('Lendo o arquivo'), findsNWidgets(2));
    fakes.reader.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Dividir'), findsOneWidget);
  });

  for (final (failure, message) in [
    (
      const PdfOutOfSpace(),
      'Não deu para criar os arquivos porque falta espaço no aparelho. Libere '
          'uns 30 MB e tente de novo.',
    ),
    (
      const PdfOutOfMemory(),
      'Não deu para terminar porque o aparelho ficou sem memória. Feche '
          'outros apps ou use menos páginas e tente de novo.',
    ),
    (
      const PdfOperationFailed(),
      'Não deu para concluir. O original não mudou. Tente de novo.',
    ),
  ]) {
    testWidgets('mostra e anuncia ${failure.runtimeType}', (tester) async {
      useScreen(tester);
      await start(tester);
      final heard = listenAnnouncements(tester);
      fakes.writer.failure = failure;
      await tap(tester, 'Dividir em 2 arquivos');

      expect(find.text(message), findsOneWidget);
      expect(heard, [message]);
      expect(find.text('Tentar de novo'), findsOneWidget);
    });
  }

  testWidgets('a falha de compartilhamento aparece e é dita', (tester) async {
    useScreen(tester);
    fakes.sharer.result = const Err(SharingUnavailable());
    await start(tester);
    await tap(tester, 'Dividir em 2 arquivos');
    final heard = listenAnnouncements(tester);
    await tap(tester, 'Salvar ou compartilhar os 2');

    const message = 'Não deu para abrir o compartilhamento. Tente de novo.';
    expect(find.text(message), findsOneWidget);
    expect(heard, [message]);
  });

  testWidgets('começo vazio mostra o erro e desliga a ação', (tester) async {
    useScreen(tester);
    await start(tester);
    await tap(tester, 'Dividir em 2 arquivos');
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();

    expect(find.text('Escreva o começo do nome.'), findsOneWidget);
    expect(action(tester), isNull);
  });

  testWidgets('voltar do "Pronto" volta à escolha', (tester) async {
    useScreen(tester);
    await start(tester);
    await tap(tester, 'Dividir em 2 arquivos');
    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('Dividir em 2 arquivos'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '1-3, 5',
    );
    expect(fakes.files.discarded, hasLength(2));
  });

  testWidgets('o cabeçalho usa a cor do PDF', (tester) async {
    useScreen(tester);
    await pumpSplit(tester, fakes);
    final title = tester.element(find.text('Dividir PDF'));
    expect(title.colors.plate, AppColors.light.pdfPlate);
  });

  testWidgets('com Reduzir Movimento, nada fica animando', (tester) async {
    useScreen(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    await start(tester);
    fakes.writer.gate = Completer<void>();
    await tester.tap(find.text('Dividir em 2 arquivos'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Cancelar'), findsOneWidget);
    fakes.writer.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('com fonte grande, Cancelar fica fixo', (tester) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    await start(tester);
    fakes.writer.gate = Completer<void>();
    await tap(tester, 'Dividir em 2 arquivos', settle: false);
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
    fakes.writer.gate!.complete();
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
            fakeFile('relatorio-anual-associacao-de-moradores-2026.pdf'),
            fakeFile('contrato-padaria.pdf'),
          ];
          fakes.reader.features = {PdfFeature.signature, PdfFeature.links};
          await pumpSplit(tester, fakes, brightness: brightness);
          await check();

          await tap(tester, 'Escolher PDF');
          await check();
          await type(tester, '1-3, 15');
          await check();
          await type(tester, '1-3, 5');
          await check();

          fakes.writer.gate = Completer<void>();
          await tap(tester, 'Dividir em 2 arquivos', settle: false);
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pumpAndSettle();
          expect(find.text('Cancelar'), findsOneWidget);
          await check();

          fakes.writer.failure = const PdfOutOfSpace();
          fakes.writer.gate!.complete();
          await tester.pumpAndSettle();
          await check();

          fakes.writer
            ..failure = null
            ..gate = null;
          await tap(tester, 'Tentar de novo');
          expect(find.text('2 PDFs prontos'), findsOneWidget);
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
  Future<Result<List<PickedFile>>> pickPdfs({
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) {
    onProgress?.call(const PdfProcessing(completed: 1, total: 4));
    return super.pickPdfs(cancellation: cancellation);
  }
}

/// Avisa o andamento quando o teste manda.
class _SteppedWriter extends FakePdfWriter {
  _SteppedWriter() {
    gate = Completer<void>();
  }

  late PdfProgressListener report;

  @override
  Future<Result<List<PdfOutput>>> split(
    PdfSource source,
    SplitPlan plan, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) async {
    report = onProgress!;
    report(PdfProcessing(completed: 0, total: plan.parts.length));
    await gate!.future;
    return const Err(PdfOperationFailed());
  }
}
