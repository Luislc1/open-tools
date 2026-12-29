import 'dart:async';

import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/domain/qr_content.dart';
import 'package:app/features/qr_generator/domain/qr_matrix.dart';
import 'package:app/features/qr_generator/presentation/form/length_limit.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_values.dart';
import 'package:app/features/qr_generator/presentation/preview/qr_preview.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/contrast.dart';
import '../../../support/pump_app.dart';
import '../support/fakes.dart';
import 'support.dart';

class _ThrowingEncoder extends FakeQrEncoder {
  bool broken = false;

  @override
  Result<QrMatrix> encode(QrContent content) {
    if (broken) throw StateError('codificador quebrado');
    return super.encode(content);
  }
}

/// Roda [action] e devolve os erros que ninguém capturou.
Future<List<Object>> _uncaught(Future<void> Function() action) async {
  final errors = <Object>[];
  final done = Completer<void>();
  runZonedGuarded(() async {
    await action();
    done.complete();
  }, (error, _) => errors.add(error));
  await done.future;
  return errors;
}

const _link = QrFormValues(type: QrFormType.link);

void main() {
  setUpAll(loadAppFont);

  late FakeQrEncoder encoder;
  setUp(() => encoder = FakeQrEncoder());

  testWidgets('digitando sem parar, a prévia não atrasa mais de 300 ms', (
    tester,
  ) async {
    useScreen(tester);
    await pumpForm(
      tester,
      encoder,
      values: const QrFormValues(type: QrFormType.text, text: 'a'),
    );
    // Uma letra a cada 150 ms por 3 s.
    for (var typed = 2; typed <= 21; typed++) {
      await enter(tester, 'Mensagem', 'a' * typed);
      await tester.pump(const Duration(milliseconds: 150));
      expect(previewMatrix(tester), isNotNull);
      // No máximo, falta a letra que acabou de ser escrita.
      expect(
        encoder.encoded.last.payload.length,
        greaterThanOrEqualTo(typed - 1),
        reason: 'letra $typed',
      );
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(encoder.encoded.last.payload, 'a' * 21);
  });

  for (final (name, act) in <(String, Future<void> Function(WidgetTester))>[
    (
      'no prazo',
      (tester) async {
        await enter(tester, 'Endereço', 'novo.com');
        await tester.pump(const Duration(milliseconds: 250));
      },
    ),
    (
      'ao exportar antes do prazo',
      (tester) async {
        await enter(tester, 'Endereço', 'novo.com');
        await tester.tap(find.byType(PrimaryButton));
        await tester.pump();
      },
    ),
  ]) {
    testWidgets('codificador que lança $name não deixa o código antigo', (
      tester,
    ) async {
      useScreen(tester);
      final broken = _ThrowingEncoder();
      final sent = <String>[];
      await pumpForm(
        tester,
        broken,
        values: const QrFormValues(type: QrFormType.link, link: 'antigo.com'),
        onExport: (r) async => sent.add(r.content.payload),
      );
      broken.broken = true;
      final errors = await _uncaught(() => act(tester));
      await tester.pump();

      expect(errors, [isStateError]);
      expect(previewMatrix(tester), isNull);
      expect(exportButton(tester).onPressed, isNull);
      expect(sent, isEmpty);
    });
  }

  testWidgets('o VoiceOver sabe qual segurança está escolhida', (tester) async {
    useScreen(tester);
    final handle = tester.ensureSemantics();
    await pumpForm(tester, encoder);
    await tester.tap(find.text('WPA'));
    await tester.pumpAndSettle();

    for (final (label, selected) in [
      ('WPA', true),
      ('WEP', false),
      ('Sem senha', false),
    ]) {
      // O nó que o VoiceOver lê: o que não foi absorvido por outro.
      final node = find.semantics
          .byPredicate(
            (n) => !n.isMergedIntoParent && n.getSemanticsData().label == label,
          )
          .evaluate()
          .single;
      expect(
        node,
        isSemantics(isButton: true, isSelected: selected, hasTapAction: true),
        reason: label,
      );
    }
    handle.dispose();
  });

  testWidgets('o link diz o domínio que o código abre', (tester) async {
    useScreen(tester);
    await pumpForm(tester, encoder, values: _link);
    const otherAlphabet =
        'O endereço usa letras de outro alfabeto. Confira antes de usar.';
    const unencrypted = 'Com http://, a conexão não é criptografada.';
    String opens(String host) => 'O código abre \u2068$host\u2069';

    Future<void> type(String address, String host) async {
      await enter(tester, 'Endereço', address);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(opens(host)), findsOneWidget, reason: address);
      expect(exportButton(tester).onPressed, isNotNull, reason: address);
    }

    await type('banco.com.br.exemplo.com/a', 'banco.com.br.exemplo.com');
    expect(find.text(otherAlphabet), findsNothing);
    expect(find.text(unencrypted), findsNothing);
    await type('café.com.br', 'café.com.br');
    expect(find.text(otherAlphabet), findsNothing);
    // As duas primeiras letras são cirílicas.
    await type('\u0440\u0430ypal.com', '\u0440\u0430ypal.com');
    expect(find.text(otherAlphabet), findsOneWidget);
    await type('مثال.مصر', 'مثال.مصر');
    expect(find.text(otherAlphabet), findsOneWidget);
    await type('HTTP://exemplo.com', 'exemplo.com');
    expect(find.text(unencrypted), findsOneWidget);

    final long = '${'a' * 60}.${'b' * 60}.exemplo.com';
    await type(long, long);
    final notice = tester.widget<Text>(find.text(opens(long)));
    expect(notice.maxLines, isNull);
    expect(notice.overflow, isNull);
    expect(tester.getSize(find.text(opens(long))).height, greaterThan(40));

    await enter(tester, 'Endereço', 'a b');
    await tester.pump();
    expect(find.textContaining('O código abre'), findsNothing);
  });

  testWidgets('o link longo termina em reticências fora da edição', (
    tester,
  ) async {
    useScreen(tester);
    final address = 'exemplo.com/${'a' * 80}';
    await pumpForm(
      tester,
      encoder,
      values: QrFormValues(type: QrFormType.link, link: address),
    );
    final ellipsized = find.byWidgetPredicate(
      (w) => w is Text && w.overflow == TextOverflow.ellipsis,
    );
    expect(tester.widget<Text>(ellipsized).data, address);
    expect(field(tester, 'Endereço').style!.color, Colors.transparent);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(ellipsized, findsNothing);
    expect(field(tester, 'Endereço').style!.color, isNot(Colors.transparent));
  });

  testWidgets(
    'o toque no link longo que saiu de edição cai onde a pessoa tocou',
    (tester) async {
      useScreen(tester);
      final address = 'exemplo.com/inicio/${'abcdefghij/' * 8}fim';
      await pumpForm(tester, encoder, values: _link);
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await enter(tester, 'Endereço', address);
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      final box = tester.getRect(find.byType(EditableText));
      await tester.tapAt(Offset(box.left + 30, box.center.dy));
      await tester.pumpAndSettle();

      final selection = field(tester, 'Endereço').controller!.selection;
      expect(selection.baseOffset, inInclusiveRange(0, 20));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('as reticências não entram na semântica', (tester) async {
    useScreen(tester);
    final handle = tester.ensureSemantics();
    final address = 'exemplo.com/${'a' * 80}';
    await pumpForm(
      tester,
      encoder,
      values: QrFormValues(type: QrFormType.link, link: address),
    );

    // O endereço é lido uma vez só, como valor do campo.
    expect(find.semantics.byValue(address), findsOne);
    expect(find.semantics.byLabel(RegExp(address)), findsNothing);
    handle.dispose();
  });

  test('campo cheio não perde o fim ao escrever no meio', () {
    final full = TextEditingValue(
      text: '${'a' * (maxFieldLength - 1)}z',
      selection: const TextSelection.collapsed(offset: 10),
    );
    final typed = TextEditingValue(
      text: full.text.replaceRange(10, 10, 'b'),
      selection: const TextSelection.collapsed(offset: 11),
    );

    expect(const LengthLimit().formatEditUpdate(full, typed), full);
  });

  testWidgets('cada campo para em 4096 unidades, sem partir um par', (
    tester,
  ) async {
    useScreen(tester);
    await pumpForm(
      tester,
      encoder,
      values: const QrFormValues(type: QrFormType.text),
    );
    String typed() => field(tester, 'Mensagem').controller!.text;

    await enter(tester, 'Mensagem', 'a' * 5000);
    expect(typed().length, maxFieldLength);
    await enter(tester, 'Mensagem', '');
    await enter(tester, 'Mensagem', '${'a' * 4095}😀');
    expect(typed(), 'a' * 4095);
    await enter(tester, 'Mensagem', '');
    // Um só grafema com milhares de unidades também é cortado.
    await enter(tester, 'Mensagem', 'a${'\u0301' * 10000}');
    expect(typed().length, maxFieldLength);
  });

  testWidgets('o erro do e-mail não some com o telefone pela metade', (
    tester,
  ) async {
    useScreen(tester);
    for (final values in const [
      QrFormValues.contact(name: 'Ana'),
      QrFormValues.contact(),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pumpForm(tester, encoder, values: values);
      await enter(tester, 'E-mail', 'ana@');
      await enter(tester, 'Telefone', '1');
      await tester.pumpAndSettle();

      expect(find.textContaining('Confira o e-mail'), findsOneWidget);
      expect(find.textContaining('Confira o telefone'), findsNothing);
    }
  });

  testWidgets('senha curta já visitada é explicada mesmo sem a rede', (
    tester,
  ) async {
    useScreen(tester);
    await pumpForm(tester, encoder);
    await enter(tester, 'Senha', '123');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    expect(find.textContaining('pelo menos 8'), findsOneWidget);
  });

  testWidgets('"Mostrar" só com senha, que volta a ficar oculta', (
    tester,
  ) async {
    useScreen(tester);
    await pumpForm(tester, encoder);
    bool obscured() => field(tester, 'Senha').obscureText;
    Future<void> reveal() async {
      await tester.tap(find.text('Mostrar'));
      await tester.pump();
      expect(obscured(), isFalse);
    }

    expect(find.text('Mostrar'), findsNothing);
    await enter(tester, 'Nome da rede', 'Casa');
    await enter(tester, 'Senha', 'senha-ficticia');
    await tester.pump(const Duration(milliseconds: 300));

    await reveal();
    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    expect(obscured(), isTrue);

    await reveal();
    await tester.tap(find.text('Logo'));
    await tester.pump();
    expect(obscured(), isTrue);

    await reveal();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(obscured(), isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    await reveal();
    await enter(tester, 'Senha', '');
    await tester.pump();
    expect(find.text('Mostrar'), findsNothing);
    await enter(tester, 'Senha', 'outra-senha');
    await tester.pump();
    expect(obscured(), isTrue);
  });

  testWidgets('a senha fica fora da semântica; alvos, rótulos e contraste', (
    tester,
  ) async {
    useScreen(tester);
    final handle = tester.ensureSemantics();
    await pumpForm(tester, encoder);
    await enter(tester, 'Nome da rede', 'Casa');
    await enter(tester, 'Senha', 'segredo-ficticio');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(
      tester.takeAnnouncements().map((a) => a.message).join(),
      isNot(contains('segredo-ficticio')),
    );
    expect(find.semantics.byLabel(RegExp('segredo-ficticio')), findsNothing);
    expect(find.semantics.byValue(RegExp('segredo-ficticio')), findsNothing);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    for (final brightness in Brightness.values) {
      await pumpForm(tester, encoder, brightness: brightness);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(appliedContrast));
    }
    handle.dispose();
  });

  testWidgets('tema e fonte mudam sem perder o que foi digitado', (
    tester,
  ) async {
    useScreen(tester);
    await pumpForm(tester, encoder);
    await enter(tester, 'Nome da rede', 'Casa 🏠');
    await enter(tester, 'Senha', 'senha-ficticia');
    for (final (scale, brightness) in [
      (2.0, Brightness.dark),
      (1.0, Brightness.light),
      (1.3, Brightness.dark),
    ]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await pumpForm(tester, encoder, brightness: brightness);
      await tester.pumpAndSettle();
      expect(field(tester, 'Nome da rede').controller!.text, 'Casa 🏠');
      expect(field(tester, 'Senha').controller!.text, 'senha-ficticia');
      expect(field(tester, 'Senha').obscureText, isTrue);
      expect(find.byType(QrPreview), findsOneWidget);
      expect(previewMatrix(tester), isNotNull);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('se o retorno de exportar falha, o botão volta', (tester) async {
    useScreen(tester);
    var calls = 0;
    await pumpForm(
      tester,
      encoder,
      values: const QrFormValues(type: QrFormType.text, text: 'Olá'),
      onExport: (_) async {
        calls++;
        throw StateError('falhou');
      },
    );
    for (var i = 0; i < 2; i++) {
      final errors = await _uncaught(
        () => tester.tap(find.byType(PrimaryButton)),
      );
      await tester.pump();
      expect(errors, [isStateError]);
    }
    expect(calls, 2);
  });
}
