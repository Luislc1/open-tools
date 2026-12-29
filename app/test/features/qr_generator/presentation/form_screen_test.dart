import 'dart:async';

import 'package:app/features/qr_generator/data/encoding/qr_package_encoder.dart';
import 'package:app/features/qr_generator/domain/history_entry.dart';
import 'package:app/features/qr_generator/domain/qr_encoder.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_values.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_view_model.dart';
import 'package:app/features/qr_generator/presentation/preview/appearance_actions.dart';
import 'package:app/features/qr_generator/presentation/preview/qr_preview.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/choice_group.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../support/fakes.dart';
import '../support/results.dart';
import 'support.dart';

void main() {
  setUpAll(loadAppFont);

  late FakeQrEncoder encoder;
  setUp(() => encoder = FakeQrEncoder());

  testWidgets('abre vazia em Wi-Fi: orientação, sem erro e ação desligada', (
    tester,
  ) async {
    useScreen(tester);
    await pumpForm(tester, encoder);

    expect(
      find.text('Escreva o nome da rede e a senha para gerar o código.'),
      findsOneWidget,
    );
    expect(exportButton(tester).onPressed, isNull);
    expect(find.byType(QrPreview), findsOneWidget);
    expect(previewMatrix(tester), isNull);
    expect(find.bySemanticsLabel('Sem prévia'), findsOneWidget);
  });

  testWidgets('a prévia vazia diz onde o código aparece', (tester) async {
    useScreen(tester);
    await pumpForm(tester, encoder);

    expect(find.text('O código aparece aqui'), findsOneWidget);
  });

  testWidgets('o conteúdo fica inválido com o dedo em "Exportar"', (
    tester,
  ) async {
    useScreen(tester);
    await pumpForm(tester, encoder);
    await selectTab(tester, 'Texto');
    await enter(tester, 'Mensagem', 'a');
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(PrimaryButton)),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // O outro polegar apaga a última letra.
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(tester.takeException(), isNull);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('os quatro tipos geram código e são entregues', (tester) async {
    useScreen(tester);
    final delivered = <QrFormResult>[];
    await pumpForm(tester, encoder, onExport: (r) async => delivered.add(r));

    Future<void> export() async {
      await tester.pump(QrFormViewModel.previewDelay);
      expect(previewMatrix(tester), isNotNull);
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
    }

    await enter(tester, 'Nome da rede', 'Visitantes');
    await enter(tester, 'Senha', 'senha-ficticia');
    await export();
    await selectTab(tester, 'Link');
    await enter(tester, 'Endereço', 'exemplo.com');
    await export();
    await selectTab(tester, 'Texto');
    await enter(tester, 'Mensagem', 'Volto às 14h');
    await export();
    await selectTab(tester, 'Contato');
    await enter(tester, 'Nome', 'Ana Lima');
    await enter(tester, 'Telefone', '+55 11 5550-1234');
    await export();

    expect(delivered.map((r) => r.content.runtimeType.toString()), [
      'WifiContent',
      'LinkContent',
      'TextContent',
      'ContactContent',
    ]);
  });

  testWidgets('a prévia acompanha a digitação e some se ficar inválido', (
    tester,
  ) async {
    useScreen(tester);
    await pumpForm(
      tester,
      encoder,
      values: const QrFormValues(type: QrFormType.link),
    );

    await enter(tester, 'Endereço', 'exemplo.com');
    expect(previewMatrix(tester), isNull);
    await tester.pump(const Duration(milliseconds: 300));
    expect(previewMatrix(tester), isNotNull);
    expect(find.bySemanticsLabel('QR Code do link'), findsOneWidget);

    await enter(tester, 'Endereço', 'exemplo .com');
    await tester.pump();
    expect(previewMatrix(tester), isNull);
    expect(exportButton(tester).onPressed, isNull);
    expect(
      find.text(
        'O endereço tem um espaço. Tire o espaço depois de “exemplo” para '
        'gerar o código.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('erro incompleto aparece ao sair do campo e é anunciado', (
    tester,
  ) async {
    useScreen(tester);
    await pumpForm(
      tester,
      encoder,
      values: const QrFormValues(type: QrFormType.link),
    );
    const message =
        'O endereço não parece certo. Confira o domínio, como em exemplo.com.';

    await enter(tester, 'Endereço', 'exemplo');
    await tester.pump();
    expect(find.text(message), findsNothing);
    tester.takeAnnouncements();

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text(message), findsOneWidget);
    expect(tester.takeAnnouncements().map((a) => a.message), [message]);
  });

  testWidgets('cada recusa do domínio tem mensagem própria na tela', (
    tester,
  ) async {
    useScreen(tester);
    Future<void> expectError(
      QrFormType type,
      Map<String, String> typed,
      String message,
    ) async {
      await tester.pumpWidget(const SizedBox());
      await pumpForm(tester, encoder, values: QrFormValues(type: type));
      for (final MapEntry(:key, :value) in typed.entries) {
        // Escreve antes e troca, para um campo vazio contar como mexido.
        await enter(tester, key, 'x');
        await enter(tester, key, value);
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget, reason: '$typed');
    }

    const link = QrFormType.link;
    const wifi = QrFormType.wifi;
    const contact = QrFormType.contact;
    await expectError(link, {
      'Endereço': '',
    }, 'Escreva o endereço para gerar o código.');
    await expectError(link, {
      'Endereço': 'https:// exemplo.com',
    }, 'O endereço tem um espaço. Tire o espaço para gerar o código.');
    await expectError(
      link,
      {'Endereço': 'exemplo\u200B.com'},
      'O endereço tem um caractere que não aparece. Apague e escreva o '
      'endereço de novo.',
    );
    await expectError(
      link,
      {'Endereço': 'eu@exemplo.com'},
      'O endereço tem um usuário antes do @. Tire o usuário e o @ para gerar '
      'o código.',
    );
    await expectError(
      link,
      {'Endereço': 'ftp://exemplo.com'},
      'O código de link só aceita endereços http ou https. Troque o começo do '
      'endereço.',
    );
    await expectError(QrFormType.text, {
      'Mensagem': '  ',
    }, 'Escreva a mensagem para gerar o código.');
    await expectError(wifi, {'Nome da rede': ''}, 'Escreva o nome da rede.');
    await expectError(
      wifi,
      {'Nome da rede': 'a' * 33},
      'O nome da rede passa de 32 caracteres. Acentos e emojis contam mais. '
      'Confira o nome.',
    );
    await expectError(wifi, {
      'Nome da rede': 'Casa',
      'Senha': '',
    }, 'Escreva a senha da rede.');
    await expectError(wifi, {
      'Nome da rede': 'Casa',
      'Senha': '123',
    }, 'A senha WPA tem pelo menos 8 caracteres. Confira a senha.');
    await expectError(
      wifi,
      {'Nome da rede': 'Casa', 'Senha': 'a' * 65},
      'A senha WPA tem no máximo 63 caracteres. Acentos e emojis contam mais.',
    );
    await expectError(wifi, {
      'Nome da rede': 'Casa',
      'Senha': 'g' * 64,
    }, 'Com 64 caracteres, a senha só aceita números e letras de A a F.');
    await expectError(contact, {'Nome': ''}, 'Escreva o nome do contato.');
    await expectError(contact, {
      'Nome': 'Ana',
      'Telefone': '',
    }, 'Escreva um telefone ou um e-mail.');
    await expectError(
      contact,
      {'Nome': 'Ana', 'Telefone': 'abc'},
      'Confira o telefone. Use de 3 a 20 dígitos; +, espaços, traços e '
      'parênteses são aceitos.',
    );
    await expectError(contact, {
      'Nome': 'Ana',
      'E-mail': 'ana@',
    }, 'Confira o e-mail, como em nome@exemplo.com.');
  });

  testWidgets('acima da capacidade avisa e não gera código', (tester) async {
    useScreen(tester);
    encoder.failure = const QrCapacityExceeded();
    for (final (type, values, message) in [
      (
        QrFormType.text,
        const QrFormValues(type: QrFormType.text, text: 'a'),
        'O texto não cabe em um QR Code. Reduza o texto para gerar o código.',
      ),
      (
        QrFormType.link,
        const QrFormValues(type: QrFormType.link, link: 'exemplo.com'),
        'O endereço não cabe em um QR Code. Use um endereço menor para gerar '
            'o código.',
      ),
      (
        QrFormType.contact,
        const QrFormValues.contact(name: 'Ana', email: 'ana@exemplo.com'),
        'O contato não cabe em um QR Code. Reduza os dados para gerar o '
            'código.',
      ),
      (
        QrFormType.wifi,
        const QrFormValues(ssid: 'Casa', security: WifiSecurity.open),
        'Os dados da rede não cabem em um QR Code. Confira o nome e a senha.',
      ),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pumpForm(tester, encoder, values: values);
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget, reason: type.name);
      expect(previewMatrix(tester), isNull);
      expect(exportButton(tester).onPressed, isNull);
    }
  });

  testWidgets('trocar de tipo e voltar mantém o que foi digitado', (
    tester,
  ) async {
    useScreen(tester);
    await pumpForm(tester, encoder);
    await enter(tester, 'Nome da rede', 'Visitantes');
    await selectTab(tester, 'Link');
    await enter(tester, 'Endereço', 'exemplo.com');
    await selectTab(tester, 'Wi-Fi');
    expect(field(tester, 'Nome da rede').controller!.text, 'Visitantes');
    await selectTab(tester, 'Link');
    expect(field(tester, 'Endereço').controller!.text, 'exemplo.com');
  });

  testWidgets('senha oculta, revelada sem virar texto comum', (tester) async {
    useScreen(tester);
    await pumpForm(tester, encoder);
    await enter(tester, 'Senha', 'senha-ficticia');

    void expectSecret({required bool obscured}) {
      final input = field(tester, 'Senha');
      expect(input.obscureText, obscured);
      expect(input.autocorrect, isFalse);
      expect(input.enableSuggestions, isFalse);
      expect(input.enableIMEPersonalizedLearning, isFalse);
    }

    await tester.pump();
    expectSecret(obscured: true);
    await tester.tap(find.text('Mostrar'));
    await tester.pump();
    expectSecret(obscured: false);
    await tester.tap(find.text('Ocultar'));
    await tester.pump();
    expectSecret(obscured: true);

    // Trocar de aba volta a esconder.
    await tester.tap(find.text('Mostrar'));
    await selectTab(tester, 'Link');
    await selectTab(tester, 'Wi-Fi');
    expectSecret(obscured: true);
  });

  testWidgets('rede aberta esconde a senha', (tester) async {
    useScreen(tester);
    await pumpForm(tester, encoder);
    await enter(tester, 'Nome da rede', 'Visitantes');

    expect(find.text('WPA'), findsOneWidget);
    expect(find.text('WEP'), findsOneWidget);
    await tester.ensureVisible(find.text('Sem senha'));
    await tester.tap(find.text('Sem senha'));
    await tester.pumpAndSettle();

    expect(find.text('Senha'), findsNothing);
    expect(find.text('Sem senha'), findsOneWidget);
    expect(previewMatrix(tester), isNotNull);
  });

  testWidgets('teclado certo e sem correção onde ela atrapalha', (
    tester,
  ) async {
    useScreen(tester);
    await pumpForm(tester, encoder);
    void expectInput(String label, TextInputType type) {
      final input = field(tester, label);
      expect(input.keyboardType, type, reason: label);
      expect(input.autocorrect, isFalse, reason: label);
    }

    expectInput('Nome da rede', TextInputType.text);
    expectInput('Senha', TextInputType.visiblePassword);
    await selectTab(tester, 'Link');
    expectInput('Endereço', TextInputType.url);
    await selectTab(tester, 'Contato');
    expectInput('Telefone', TextInputType.phone);
    expectInput('E-mail', TextInputType.emailAddress);
  });

  testWidgets('a rede reaberta pede a senha', (tester) async {
    useScreen(tester);
    await pumpForm(
      tester,
      encoder,
      values: const QrFormValues(ssid: 'Casa', passwordNotStored: true),
    );

    expect(field(tester, 'Nome da rede').controller!.text, 'Casa');
    expect(
      find.text(
        'A senha não fica guardada. Escreva a senha para gerar o código.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('o VoiceOver lê o nome da rede e nunca a senha', (tester) async {
    useScreen(tester);
    await pumpForm(tester, encoder);
    await enter(tester, 'Nome da rede', 'Visitantes');
    await enter(tester, 'Senha', 'senha-ficticia');
    await tester.pump(QrFormViewModel.previewDelay);

    expect(find.bySemanticsLabel('QR Code da rede Visitantes'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('senha-ficticia')), findsNothing);
  });

  testWidgets('Código, Fundo e Logo pedem a aparência e aplicam a volta', (
    tester,
  ) async {
    useScreen(tester);
    final targets = <QrStyleTarget>[];
    await pumpForm(
      tester,
      encoder,
      onCustomize: (target, style, result) async {
        targets.add(target);
        return target == QrStyleTarget.code ? blueStyle : null;
      },
    );

    for (final label in ['Logo', 'Fundo', 'Código']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(targets, [
      QrStyleTarget.logo,
      QrStyleTarget.background,
      QrStyleTarget.code,
    ]);
    // A cor, para quem não vê a amostra.
    expect(
      tester.getSemantics(find.text('Código')),
      isSemantics(label: 'Código', value: '#1A3FD4', isButton: true),
    );
  });

  testWidgets('toque duplo entrega uma vez', (tester) async {
    useScreen(tester);
    final gate = Completer<void>();
    var calls = 0;
    await pumpForm(
      tester,
      encoder,
      values: const QrFormValues(type: QrFormType.text, text: 'Olá'),
      onExport: (_) {
        calls++;
        return gate.future;
      },
    );

    await tester.tap(find.byType(PrimaryButton));
    await tester.tap(find.byType(PrimaryButton));
    expect(calls, 1);
    gate.complete();
  });

  testWidgets('sair da tela durante a espera não quebra', (tester) async {
    useScreen(tester);
    final gate = Completer<QrStyle?>();
    await pumpForm(tester, encoder, onCustomize: (_, _, _) => gate.future);
    await enter(tester, 'Nome da rede', 'Casa');
    await tester.tap(find.text('Logo'));

    await tester.pumpWidget(const SizedBox());
    gate.complete(blueStyle);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('com o teclado aberto a ação continua alcançável', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 568));
    var calls = 0;
    await pumpForm(
      tester,
      encoder,
      values: const QrFormValues(type: QrFormType.link, link: 'exemplo.com'),
      onExport: (_) async => calls++,
    );
    await tester.ensureVisible(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrimaryButton));
    expect(calls, 1);
  });

  testWidgets('a tela rola até o erro que ficou fora da vista', (tester) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    await pumpForm(
      tester,
      encoder,
      values: const QrFormValues(type: QrFormType.link),
    );
    final input = find.byType(TextField, skipOffstage: false);
    await tester.ensureVisible(input);
    await tester.pumpAndSettle();

    await tester.enterText(input, 'a b');
    await tester.pumpAndSettle();

    final error = tester.getRect(find.textContaining('tem um espaço'));
    final action = tester.getRect(find.byType(PrimaryButton));
    expect(error.top, greaterThanOrEqualTo(0));
    expect(error.bottom, lessThanOrEqualTo(action.top));
  });

  for (final size in const [Size(320, 568), Size(375, 812), Size(390, 844)]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final brightness in Brightness.values) {
        testWidgets('cabe em ${size.width.toInt()}, fonte ${scale * 100}%, '
            '${brightness.name}', (tester) async {
          useScreen(
            tester,
            size: size,
            textScale: scale,
            brightness: brightness,
          );
          await pumpForm(tester, encoder, brightness: brightness);
          for (final type in ['Link', 'Texto', 'Contato', 'Wi-Fi']) {
            await selectTab(tester, type);
            expect(tester.takeException(), isNull, reason: type);
          }
          final preview = tester.getSize(find.byType(QrPreview));
          expect(preview.width, preview.height);
          expect(preview.width, inInclusiveRange(144, 250));
          await tester.ensureVisible(find.byType(PrimaryButton));
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('em 390, as medidas do desenho', (tester) async {
    useScreen(tester);
    await pumpForm(
      tester,
      encoder,
      values: const QrFormValues(type: QrFormType.link, link: 'exemplo.com'),
    );
    await tester.pumpAndSettle();

    final types = tester.getRect(find.byType(ChoiceGroup).first);
    final preview = tester.getRect(find.byType(QrPreview));
    expect(types.top, 47 + 60 + 12);
    expect(preview.size, const Size.square(250));
    expect(preview.top, types.bottom + 12);
    expect(preview.center.dx, 195);
    // A ação a 8 da área segura, e Código, Fundo e Logo em uma linha.
    expect(tester.getRect(find.byType(PrimaryButton)).bottom, 844 - 34 - 8);
    final actions = tester.getRect(find.byType(AppearanceActions));
    expect(actions.height, 48);
    expect(actions.width, 350);
  });

  testWidgets('a base da ação nunca fica a menos de 16 da borda', (
    tester,
  ) async {
    useScreen(tester, size: const Size(375, 667));
    tester.view.padding = FakeViewPadding.zero;
    tester.view.viewPadding = FakeViewPadding.zero;
    await pumpForm(tester, encoder);

    expect(tester.getRect(find.byType(PrimaryButton)).bottom, 667 - 16);
  });

  for (final (name, values) in const [
    ('Wi-Fi', QrFormValues(ssid: 'Padaria Sol Nascente')),
    ('Link', QrFormValues(type: QrFormType.link, link: 'exemplo.com')),
    ('Texto', QrFormValues(type: QrFormType.text, text: 'Volto às 14h')),
    (
      'Contato',
      QrFormValues.contact(name: 'Ana Lima', phone: '+55 11 5550-1234'),
    ),
  ]) {
    testWidgets('em 375 x 812, $name cabe sem rolar', (tester) async {
      useScreen(tester, size: const Size(375, 812));
      await pumpForm(tester, encoder, values: values);
      if (name == 'Wi-Fi') await enter(tester, 'Senha', 'senha da padaria');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      expect(find.text('Criar: $name'), findsOneWidget);
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.maxScrollExtent, 0);
      expect(
        tester.getSize(find.byType(QrPreview)).width,
        inInclusiveRange(160, 250),
      );
      expect(
        tester.getRect(find.byType(AppearanceActions)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(PrimaryButton)).top),
      );
    });
  }

  testWidgets('com o teclado aberto, o campo em foco e o erro ficam à vista', (
    tester,
  ) async {
    useScreen(tester, size: const Size(375, 812));
    await pumpForm(tester, encoder);
    await enter(tester, 'Nome da rede', 'Padaria');
    await enter(tester, 'Senha', 'pão');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextField).at(1));
    await tester.tap(find.byType(TextField).at(1));

    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();

    final input = tester.getRect(find.byType(TextField).at(1));
    final error = tester.getRect(find.textContaining('pelo menos 8'));
    final action = tester.getRect(find.byType(PrimaryButton));
    expect(input.top, greaterThanOrEqualTo(47 + 60));
    expect(error.bottom, lessThanOrEqualTo(action.top));
  });

  testWidgets('o logo ocupa a parte pedida do código, sem a margem', (
    tester,
  ) async {
    useScreen(tester);
    final style = QrStyle(logo: ok(QrLogo.create(fakeLogoImage())));
    await pumpForm(
      tester,
      encoder,
      values: const QrFormValues(type: QrFormType.text, text: 'Olá'),
      onCustomize: (_, _, _) async => style,
    );
    await tester.tap(find.text('Logo'));
    await tester.pumpAndSettle();

    final logo = tester.widget<Image>(
      find.descendant(of: find.byType(QrPreview), matching: find.byType(Image)),
    );
    // Matriz falsa de 21 módulos, mais 2 de margem de cada lado, em 250.
    // A área lisa tem 5 módulos, e a imagem, 3, como no arquivo exportado.
    final side = 250 / 25 * 3;
    expect(logo.width, closeTo(side, 0.01));
    // Decodificado no tamanho em que aparece.
    final provider = logo.image as ResizeImage;
    expect(provider.width, side.ceil());
    expect(provider.height, side.ceil());
  });

  testWidgets('a prévia pinta margem, cores e módulos sem frestas', (
    tester,
  ) async {
    final matrix = fakeMatrix(3);
    await tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          child: CustomPaint(
            size: const Size.square(70),
            painter: QrPainter(matrix, blueStyle),
          ),
        ),
      ),
    );

    // 3 módulos mais 2 de cada lado: 7 módulos de 10.
    expect(
      find.byType(CustomPaint),
      paints
        ..rect(
          rect: const Rect.fromLTWH(0, 0, 70, 70),
          color: const Color(0xFFFFFFFF),
        )
        ..path(
          color: const Color(0xFF1A3FD4),
          includes: const [Offset(25, 25), Offset(45, 25)],
          excludes: const [Offset(35, 25), Offset(15, 25), Offset(5, 5)],
        ),
    );
  });

  // Teclados de 375 x 812 e de 320 x 568.
  for (final (size, keyboard) in [
    (const Size(375, 812), 336.0),
    (const Size(320, 568), 216.0),
  ]) {
    testWidgets('fonte 200% e teclado aberto: o motivo do erro fica à vista '
        '(${size.width.toInt()} x ${size.height.toInt()})', (tester) async {
      useScreen(tester, size: size, textScale: 2);
      await pumpForm(tester, const QrPackageEncoder());
      await selectTab(tester, 'Link');
      await tester.showKeyboard(find.byType(TextField));
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'padaria do joao.com.br');
      await tester.pumpAndSettle();

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      final visible = tester.getRect(find.byType(SingleChildScrollView));
      final reason = tester.getRect(find.textContaining('tem um espaço'));
      expect(reason.top, greaterThanOrEqualTo(visible.top));
      expect(reason.bottom, lessThanOrEqualTo(visible.bottom));
      // O botão rola junto, e não toma o lugar do erro.
      expect(visible.bottom, size.height - keyboard);
    });
  }
}
