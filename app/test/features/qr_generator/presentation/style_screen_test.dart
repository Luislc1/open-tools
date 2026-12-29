import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/qr_generator/domain/logo_picker.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:app/features/qr_generator/presentation/style/channel_slider.dart';
import 'package:app/features/qr_generator/presentation/preview/appearance_actions.dart';
import 'package:app/features/qr_generator/presentation/preview/qr_preview.dart';
import 'package:app/features/qr_generator/presentation/style/qr_style_screen.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/choice_group.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../data/export/support.dart';
import '../support/fakes.dart';
import '../support/results.dart';

final _blue = QrStyle(codeColor: ok(QrColor.fromHex('#1A3FD4')));

QrStyle _withLogo(QrStyle style) =>
    style.withLogo(ok(QrLogo.create(pngLogo(8, 8, (_, _) => 0x202020FF))));

void main() {
  setUpAll(loadAppFont);

  late FakeLogoPicker picker;
  setUp(() => picker = FakeLogoPicker()..image = _withLogo(_blue).logo!.image);

  /// Abre a tela por cima de outra e devolve o que ela fechar devolvendo.
  Future<List<QrStyle?>> open(
    WidgetTester tester, {
    QrStyle? style,
    QrStyleTarget target = QrStyleTarget.code,
    Brightness brightness = Brightness.light,
  }) async {
    final results = <QrStyle?>[];
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(brightness),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('pt', 'BR')],
        locale: const Locale('pt', 'BR'),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await Navigator.of(context).push<QrStyle>(
                MaterialPageRoute(
                  builder: (_) => QrStyleScreen(
                    target: target,
                    style: style ?? _blue,
                    encoder: FakeQrEncoder(),
                    picker: picker,
                  ),
                ),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return results;
  }

  Finder input(String label) => find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == label,
    ),
    matching: find.byType(TextField),
  );
  String value(WidgetTester tester, String label) =>
      tester.widget<TextField>(input(label)).controller!.text;
  Future<void> enter(WidgetTester tester, String label, String text) async {
    await tester.ensureVisible(input(label));
    await tester.enterText(input(label), text);
    await tester.pumpAndSettle();
  }

  QrStyle preview(WidgetTester tester) =>
      tester.widget<QrPreview>(find.byType(QrPreview)).style;

  Future<void> tab(WidgetTester tester, String label) async {
    final finder = find.descendant(
      of: find.byType(ChoiceGroup),
      matching: find.text(label),
    );
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('HEX e RGB andam juntos e a prévia acompanha', (tester) async {
    useScreen(tester);
    await open(tester);
    expect(tester.widget<QrPreview>(find.byType(QrPreview)).matrix, isNotNull);

    await enter(tester, 'HEX', '#7C93E8');
    expect(value(tester, 'Vermelho'), '124');
    expect(value(tester, 'Azul'), '232');
    expect(preview(tester).codeColor.hex, '#7C93E8');
    expect(
      find.text('Contraste de 2,9 para 1, pode não ser lido'),
      findsOneWidget,
    );

    await enter(tester, 'Vermelho', '0');
    await enter(tester, 'Verde', '0');
    await enter(tester, 'Azul', '0');
    expect(value(tester, 'HEX'), '#000000');
    expect(preview(tester).codeColor, QrColor.black);
    expect(
      find.text('Contraste de 21,0 para 1, bom para leitura'),
      findsOneWidget,
    );
  });

  testWidgets('o cursor do canal muda o campo, o HEX e a prévia', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester);

    await tester.tapAt(tester.getCenter(find.byType(Slider).first));
    await tester.pumpAndSettle();

    final red = preview(tester).codeColor.red;
    expect(red, inInclusiveRange(125, 130));
    expect(value(tester, 'Vermelho'), '$red');
    expect(value(tester, 'HEX'), preview(tester).codeColor.hex);
  });

  testWidgets('valor inválido diz o motivo, anuncia e não muda a cor', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester);
    const hex =
        'Use # e 6 caracteres, de 0 a 9 e de A a F. A cor continua #1A3FD4.';
    const channel = 'Use um número de 0 a 255. A cor continua #1A3FD4.';

    await enter(tester, 'HEX', '#1A3FZ');
    expect(find.text(hex), findsOneWidget);
    expect(preview(tester).codeColor.hex, '#1A3FD4');
    expect(tester.takeAnnouncements().map((a) => a.message), [hex]);

    await enter(tester, 'HEX', '#1A3FD4');
    await enter(tester, 'Vermelho', '300');
    expect(find.text(channel), findsOneWidget);
    expect(preview(tester).codeColor.hex, '#1A3FD4');
    expect(tester.takeAnnouncements().map((a) => a.message), [channel]);
  });

  testWidgets('o erro é anunciado uma vez, e não a cada tecla', (tester) async {
    useScreen(tester);
    await open(tester);

    for (final text in ['#1A3FZ', '#1A3FZZ', '#1A3FZZ1']) {
      await enter(tester, 'HEX', text);
    }

    expect(tester.takeAnnouncements(), hasLength(1));
  });

  testWidgets('arrastar um canal com outro inválido não repete o anúncio', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester);
    await enter(tester, 'Vermelho', '300');
    await tester.pumpAndSettle();
    expect(tester.takeAnnouncements(), hasLength(1));

    final green = find.byType(Slider).at(1);
    await tester.ensureVisible(green);
    await tester.pumpAndSettle();
    final drag = await tester.startGesture(tester.getCenter(green));
    for (var i = 0; i < 8; i++) {
      await drag.moveBy(const Offset(8, 0));
      await tester.pumpAndSettle();
    }
    await drag.up();
    await tester.pumpAndSettle();

    expect(tester.takeAnnouncements(), isEmpty);
    // A frase na tela segue a cor atual.
    expect(preview(tester).codeColor.green, greaterThan(0));
    expect(
      find.textContaining('A cor continua ${preview(tester).codeColor.hex}'),
      findsOneWidget,
    );
  });

  testWidgets('cada trilho vai da cor sem o canal até a cor com ele todo', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester);
    await enter(tester, 'HEX', '#1F5C4A');
    await tester.pumpAndSettle();

    expect(
      [
        for (final slider in tester.widgetList<ChannelSlider>(
          find.byType(ChannelSlider),
        ))
          (slider.from.toARGB32(), slider.to.toARGB32()),
      ],
      [
        (0xFF005C4A, 0xFFFF5C4A),
        (0xFF1F004A, 0xFF1FFF4A),
        (0xFF1F5C00, 0xFF1F5CFF),
      ],
    );
  });

  testWidgets('o contraste só é anunciado quando muda de bom para baixo', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester);
    List<String> announced() => [
      for (final a in tester.takeAnnouncements()) a.message,
    ];

    await enter(tester, 'HEX', '#000000');
    expect(announced(), isEmpty);

    await enter(tester, 'HEX', '#7C93E8');
    expect(announced(), ['Contraste de 2,9 para 1, pode não ser lido']);

    await enter(tester, 'HEX', '#8CA3F8');
    expect(announced(), isEmpty);

    await enter(tester, 'HEX', '#000000');
    expect(announced(), ['Contraste de 21,0 para 1, bom para leitura']);
  });

  testWidgets('em 320 com fonte de 200%, os sete caracteres do HEX aparecem', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    await open(tester);

    for (final digit in '0123456789ABCDEF'.split('')) {
      await enter(tester, 'HEX', '#${digit * 6}');
      final field = tester.state<ScrollableState>(
        find.descendant(of: input('HEX'), matching: find.byType(Scrollable)),
      );
      expect(field.position.maxScrollExtent, 0, reason: digit);
    }
  });

  testWidgets('canal vazio só reclama quando a pessoa sai dele', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester);

    await enter(tester, 'Verde', '');
    expect(find.textContaining('Use um número'), findsNothing);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.textContaining('Use um número'), findsOneWidget);
  });

  testWidgets('a aba Fundo edita o fundo; código mais claro avisa', (
    tester,
  ) async {
    useScreen(tester);
    final results = await open(tester);

    await tab(tester, 'Fundo');
    expect(value(tester, 'HEX'), '#FFFFFF');
    await enter(tester, 'HEX', '#000000');
    expect(
      find.text('O código precisa ser mais escuro que o fundo'),
      findsOneWidget,
    );

    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(results.single!.backgroundColor, QrColor.black);
    expect(results.single!.codeColor, _blue.codeColor);
  });

  testWidgets('Voltar devolve null', (tester) async {
    useScreen(tester);
    final results = await open(tester);
    await enter(tester, 'HEX', '#000000');

    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();

    expect(results, [null]);
  });

  testWidgets('abre na aba pedida, escolhe, troca e remove o logo', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester, target: QrStyleTarget.logo);
    expect(find.text('Sem logo'), findsOneWidget);
    expect(find.text('Remover'), findsNothing);

    await tap(tester, 'Escolher imagem');
    expect(preview(tester).logo, isNotNull);
    expect(find.text('Seu logo'), findsOneWidget);
    await tap(tester, 'Trocar imagem');
    expect(picker.calls, 2);

    expect(find.bySemanticsLabel('Remover logo'), findsOneWidget);
    await tap(tester, 'Remover');
    expect(preview(tester).logo, isNull);
  });

  testWidgets('enquanto a imagem é preparada, não dá para sair por engano', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester, target: QrStyleTarget.logo);
    picker.gate = Completer<void>();

    await tester.tap(find.text('Escolher imagem'));
    await tester.pump();

    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );
    picker.gate!.complete();
    await tester.pumpAndSettle();
    expect(preview(tester).logo, isNotNull);
  });

  testWidgets('imagem inválida explica e mantém o logo anterior', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester, target: QrStyleTarget.logo, style: _withLogo(_blue));
    picker.failure = const LogoUnsupportedImage();

    await tap(tester, 'Trocar imagem');

    expect(find.text('Não deu para usar esta imagem'), findsOneWidget);
    expect(find.textContaining('Contraste'), findsNothing);
    expect(find.text('Trocar imagem'), findsNothing);
    expect(find.text('Remover'), findsOneWidget);
    expect(preview(tester).logo, isNotNull);
    expect(tester.takeAnnouncements().map((a) => a.message), [
      'Não deu para usar esta imagem',
    ]);

    picker.failure = null;
    await tap(tester, 'Escolher imagem');
    expect(find.text('Não deu para usar esta imagem'), findsNothing);
  });

  testWidgets('permissão negada explica e o resto continua funcionando', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester, target: QrStyleTarget.logo);
    picker.failure = const LogoPermissionDenied();

    await tap(tester, 'Escolher imagem');

    expect(find.text('O Open Tool não tem acesso às fotos'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
    await tab(tester, 'Código');
    await enter(tester, 'HEX', '#000000');
    expect(preview(tester).codeColor, QrColor.black);
  });

  testWidgets('o VoiceOver lê as amostras, os cursores e o erro do campo', (
    tester,
  ) async {
    useScreen(tester);
    final semantics = tester.ensureSemantics();
    await open(tester);

    expect(
      find.bySemanticsLabel('Cor atual do código: #1A3FD4'),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.byType(Slider).first),
      isSemantics(label: 'Vermelho', value: '26', isSlider: true),
    );
    await enter(tester, 'HEX', 'XY');
    expect(find.bySemanticsLabel(RegExp('^HEX')), findsWidgets);
    expect(
      tester
          .widget<Semantics>(
            find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.label == 'HEX',
            ),
          )
          .properties
          .hint,
      startsWith('Use # e 6 caracteres'),
    );
    await tab(tester, 'Fundo');
    expect(
      find.bySemanticsLabel('Cor atual do fundo: #FFFFFF'),
      findsOneWidget,
    );
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  for (final width in [320.0, 375.0, 390.0]) {
    for (final scale in [1.0, 2.0]) {
      for (final brightness in Brightness.values) {
        testWidgets('cabe em $width, fonte $scale, ${brightness.name}', (
          tester,
        ) async {
          useScreen(
            tester,
            size: Size(width, width == 320 ? 568 : 844),
            textScale: scale,
            brightness: brightness,
          );
          await open(tester, brightness: brightness, style: _withLogo(_blue));
          await enter(tester, 'HEX', '#1A3FZ');
          await enter(tester, 'Azul', '999');
          await tab(tester, 'Logo');
          for (final failure in <LogoPickFailure>[
            const LogoPermissionDenied(),
            const LogoUnsupportedImage(),
          ]) {
            picker.failure = null;
            await tab(tester, 'Código');
            await tab(tester, 'Logo');
            picker.failure = failure;
            final action = find.byWidgetPredicate(
              (w) =>
                  w is Text &&
                  const [
                    'Trocar imagem',
                    'Escolher imagem',
                    'Tentar de novo',
                  ].contains(w.data),
            );
            await tester.ensureVisible(action.last);
            await tester.pumpAndSettle();
            await tester.tap(action.last);
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('com o teclado aberto, o campo, o erro e a ação se alcançam', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 568));
    await open(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 291);
    await tester.pumpAndSettle();

    await tester.ensureVisible(input('Azul'));
    await tester.tap(input('Azul'));
    await tester.enterText(input('Azul'), '999');
    await tester.pumpAndSettle();

    final visible = 568 - 291.0;
    expect(
      tester.getRect(find.textContaining('Use um número')).bottom,
      lessThanOrEqualTo(visible),
    );
    await tester.ensureVisible(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(PrimaryButton)).bottom,
      lessThanOrEqualTo(visible),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('em 390, as medidas do desenho', (tester) async {
    useScreen(tester);
    await open(tester);

    expect(tester.getSize(find.byType(QrPreview)), const Size(250, 250));
    expect(tester.getTopLeft(find.byType(QrPreview)).dx, 70);
    expect(tester.getSize(find.byType(Slider).first).height, 48);
    expect(
      tester.getSize(find.byType(PrimaryButton)).height,
      AppSizes.buttonHeight,
    );
    expect(tester.getRect(find.byType(PrimaryButton)).bottom, 844 - 42);
  });

  /// Onde o anel e o trilho do primeiro cursor estão desenhados, na tela.
  ({Offset ring, Rect track}) channelPaint(WidgetTester tester) {
    final slider = find.byType(Slider).first;
    Offset? ring;
    Rect? track;
    expect(
      slider,
      paints..something((method, arguments) {
        if (method == #drawRRect) {
          track ??= (arguments[0] as RRect).outerRect;
        }
        if (method == #drawCircle && arguments[1] == 14.0) {
          ring ??= arguments[0] as Offset;
        }
        return ring != null;
      }),
    );
    final origin = tester.getTopLeft(slider);
    return (ring: origin + ring!, track: track!.shift(origin));
  }

  int red(WidgetTester tester) => preview(tester).codeColor.red;

  for (final width in [320.0, 375.0, 390.0]) {
    for (final (end, hex, side) in [(0, '#000000', -1), (255, '#FF0000', 1)]) {
      testWidgets('o anel em $end responde da borda de fora, em $width', (
        tester,
      ) async {
        useScreen(tester, size: Size(width, 844));
        final style = QrStyle(codeColor: ok(QrColor.fromHex(hex)));
        // Da borda de fora, do meio da metade de fora e do centro.
        for (final from in [13.0, 7.0, 0.0]) {
          await open(tester, style: style);
          await tester.ensureVisible(find.byType(Slider).first);
          await tester.pumpAndSettle();
          final (:ring, :track) = channelPaint(tester);

          await tester.dragFrom(
            ring + Offset(from * side, 0),
            Offset(-60.0 * side, 0),
          );
          await tester.pumpAndSettle();
          expect(red(tester), isNot(end), reason: 'a $from do centro');
          // O trilho acaba onde o anel encosta.
          expect(
            ring.dx + 14 * side,
            moreOrLessEquals(side < 0 ? track.left : track.right),
          );
          // Sobram 48 de toque em volta do anel.
          final box = tester.getRect(find.byType(Slider).first);
          expect(box.left, lessThanOrEqualTo(ring.dx - 24));
          expect(box.right, greaterThanOrEqualTo(ring.dx + 24));
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  }

  testWidgets('em 320 com fonte em 200%, anel e campos têm respiro', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 844), textScale: 2);
    await open(
      tester,
      style: QrStyle(codeColor: ok(QrColor.fromHex('#000000'))),
    );
    await tester.ensureVisible(find.byType(Slider).first);
    await tester.pumpAndSettle();

    final ring = channelPaint(tester).ring;
    expect(
      ring.dx - 14 - tester.getRect(find.text('R')).right,
      greaterThanOrEqualTo(8),
    );
    expect(
      tester.getRect(input('Verde')).top -
          tester.getRect(input('Vermelho')).bottom,
      greaterThanOrEqualTo(8),
    );
    expect(tester.takeException(), isNull);
  });
}
