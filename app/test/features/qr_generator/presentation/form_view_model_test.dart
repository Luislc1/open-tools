import 'dart:async';

import 'package:app/features/qr_generator/domain/history_entry.dart';
import 'package:app/features/qr_generator/domain/qr_encoder.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_values.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/results.dart';

const _delay = QrFormViewModel.previewDelay;

void main() {
  late FakeQrEncoder encoder;

  setUp(() => encoder = FakeQrEncoder());

  QrFormViewModel build([QrFormValues values = const QrFormValues()]) {
    final viewModel = QrFormViewModel(
      encoder,
      FakeQrAppearanceCheck(),
      initialValues: values,
    );
    addTearDown(viewModel.dispose);
    return viewModel;
  }

  const link = QrFormValues(type: QrFormType.link);

  test('abre em Wi-Fi, vazio, sem código e sem erro', () {
    final viewModel = build();

    expect(viewModel.type, QrFormType.wifi);
    expect(viewModel.security, WifiSecurity.wpa);
    expect(viewModel.preview, isA<QrPreviewNone>());
    expect(viewModel.result, isNull);
    expect(viewModel.visibleFailure, isNull);
  });

  testWidgets('a prévia sai em até 300 ms, sem recomeçar a cada tecla', (
    tester,
  ) async {
    expect(_delay, lessThanOrEqualTo(const Duration(milliseconds: 300)));
    final viewModel = build(link);

    viewModel.edit(QrInput.link, 'exemplo.co');
    await tester.pump(const Duration(milliseconds: 100));
    viewModel.edit(QrInput.link, 'exemplo.com');
    await tester.pump(_delay - const Duration(milliseconds: 101));
    expect(encoder.encoded, isEmpty);

    await tester.pump(const Duration(milliseconds: 1));
    expect(encoder.encoded.single.payload, 'https://exemplo.com');
    expect(viewModel.preview, isA<QrPreviewReady>());
  });

  testWidgets('conteúdo inválido tira o código na hora', (tester) async {
    final viewModel = build(
      const QrFormValues(type: QrFormType.link, link: 'exemplo.com'),
    );
    expect(viewModel.result, isNotNull);

    viewModel.edit(QrInput.link, 'exemplo .com');

    expect(viewModel.preview, isA<QrPreviewNone>());
    expect(viewModel.result, isNull);
  });

  test('erro de conteúdo incompleto só aparece ao sair do campo', () {
    final viewModel = build(link);

    viewModel.leave(QrInput.link);
    expect(viewModel.visibleFailure, isNull, reason: 'nada foi escrito');

    viewModel.edit(QrInput.link, 'exemplo');
    expect(viewModel.visibleFailure, isNull);

    viewModel.leave(QrInput.link);
    expect(viewModel.visibleFailure, isA<LinkInvalidDomain>());

    viewModel.edit(QrInput.link, '');
    expect(viewModel.visibleFailure, isA<LinkEmpty>());
  });

  test('erro que mais digitação não resolve aparece na hora', () {
    for (final (input, failure) in [
      ('a b.com', isA<LinkHasSpace>()),
      ('exemplo\u200B.com', isA<LinkHasHiddenCharacter>()),
      ('eu@exemplo.com', isA<LinkHasUserInfo>()),
      ('ftp://exemplo.com', isA<LinkUnsupportedScheme>()),
    ]) {
      final viewModel = build(link)..edit(QrInput.link, input);
      expect(viewModel.visibleFailure, failure, reason: input);
    }
  });

  test('cada recusa de rede e contato aparece ao sair do campo', () {
    QrContentFailure? after(QrFormType type, Map<QrInput, String> typed) {
      final viewModel = build(QrFormValues(type: type));
      typed.forEach(viewModel.edit);
      typed.keys.forEach(viewModel.leave);
      return viewModel.visibleFailure;
    }

    const wifi = QrFormType.wifi;
    const contact = QrFormType.contact;
    expect(after(wifi, {QrInput.ssid: 'a' * 33}), isA<WifiNameTooLong>());
    expect(
      after(wifi, {QrInput.ssid: 'Casa', QrInput.password: '123'}),
      isA<WpaPasswordTooShort>(),
    );
    expect(
      after(wifi, {QrInput.ssid: 'Casa', QrInput.password: 'a' * 65}),
      isA<WpaPasswordTooLong>(),
    );
    expect(
      after(wifi, {QrInput.ssid: 'Casa', QrInput.password: 'g' * 64}),
      isA<WpaKeyNotHexadecimal>(),
    );
    expect(
      after(contact, {QrInput.contactName: '   '}),
      isA<ContactNameEmpty>(),
    );
    expect(
      after(contact, {QrInput.contactName: 'Ana', QrInput.phone: 'abc'}),
      isA<ContactInvalidPhone>(),
    );
    expect(
      after(contact, {QrInput.contactName: 'Ana', QrInput.email: 'ana@'}),
      isA<ContactInvalidEmail>(),
    );
    expect(
      after(contact, {QrInput.contactName: 'Ana', QrInput.phone: ' '}),
      isA<ContactWithoutPhoneOrEmail>(),
    );
  });

  test('nome e senha apagados são cobrados', () {
    final viewModel = build()
      ..edit(QrInput.ssid, 'a')
      ..edit(QrInput.ssid, '')
      ..leave(QrInput.ssid);
    expect(viewModel.visibleFailure, isA<WifiNameEmpty>());

    viewModel
      ..edit(QrInput.ssid, 'Casa')
      ..edit(QrInput.password, 'a')
      ..edit(QrInput.password, '')
      ..leave(QrInput.password);
    expect(viewModel.visibleFailure, isA<WifiPasswordEmpty>());
  });

  test('trocar de tipo e voltar não apaga o que foi digitado', () {
    final viewModel = build()
      ..edit(QrInput.ssid, 'Casa')
      ..edit(QrInput.password, 'senha-ficticia')
      ..selectType(QrFormType.text)
      ..edit(QrInput.text, 'Olá')
      ..selectType(QrFormType.wifi);

    expect(viewModel.value(QrInput.ssid), 'Casa');
    expect(viewModel.value(QrInput.password), 'senha-ficticia');
    expect(viewModel.value(QrInput.text), 'Olá');
    expect(viewModel.result!.content, isA<WifiContent>());
  });

  test('rede aberta ignora a senha, que volta com a segurança', () {
    final viewModel = build()
      ..edit(QrInput.ssid, 'Casa')
      ..edit(QrInput.password, 'senha-ficticia')
      ..selectSecurity(WifiSecurity.open);
    expect(viewModel.result!.content.payload, 'WIFI:T:nopass;S:Casa;;');

    viewModel.selectSecurity(WifiSecurity.wep);
    expect(viewModel.result!.content.payload, contains('P:senha-ficticia;'));
  });

  test('valores iniciais geram o código na hora', () {
    final viewModel = build(
      const QrFormValues.contact(name: 'Ana Lima', phone: '+55 11 5550-1234'),
    );

    expect(viewModel.type, QrFormType.contact);
    expect(viewModel.result!.content, isA<ContactContent>());
  });

  test('valor inicial inválido é explicado desde o começo', () {
    final viewModel = build(
      const QrFormValues.contact(name: 'Ana', email: 'ana@'),
    );

    expect(viewModel.visibleFailure, isA<ContactInvalidEmail>());
  });

  test('item do histórico reabre cada tipo; a rede pede a senha', () {
    QrFormValues reopen(QrContent content) =>
        QrFormValues.fromHistory(HistoryContent.from(content)!);

    final link = reopen(ok(LinkContent.create('exemplo.com')));
    expect((link.type, link.link), (QrFormType.link, 'https://exemplo.com'));
    final text = reopen(ok(TextContent.create('Olá')));
    expect((text.type, text.text), (QrFormType.text, 'Olá'));
    final contact = reopen(
      ok(ContactContent.create(name: 'Ana', email: 'ana@exemplo.com')),
    );
    expect(
      (contact.type, contact.contactName, contact.email),
      (QrFormType.contact, 'Ana', 'ana@exemplo.com'),
    );

    final wifi = reopen(
      ok(
        WifiContent.create(
          ssid: 'Casa',
          security: WifiSecurity.wep,
          password: 'senha-ficticia',
        ),
      ),
    );
    final viewModel = build(wifi);
    expect(viewModel.value(QrInput.ssid), 'Casa');
    expect(viewModel.security, WifiSecurity.wep);
    expect(viewModel.value(QrInput.password), isEmpty);
    expect(viewModel.passwordNotStored, isTrue);
    expect(viewModel.result, isNull);
    expect(viewModel.visibleFailure, isNull);
  });

  test('conteúdo acima da capacidade não gera código', () {
    encoder.failure = const QrCapacityExceeded();
    final viewModel = build(
      const QrFormValues(type: QrFormType.text, text: 'longo'),
    );

    expect(viewModel.preview, isA<QrPreviewOverCapacity>());
    expect(viewModel.result, isNull);
  });

  test('exportar antes do prazo entrega o que está escrito agora', () async {
    final viewModel = build(
      const QrFormValues(type: QrFormType.link, link: 'exemplo.com'),
    );
    viewModel.edit(QrInput.link, 'exemplo.com/novo');
    final delivered = <QrFormResult>[];

    await viewModel.export((result) async => delivered.add(result));

    expect(delivered.single.content.payload, 'https://exemplo.com/novo');
  });

  test('um segundo toque é ignorado até o primeiro terminar', () async {
    final viewModel = build(
      const QrFormValues(type: QrFormType.text, text: 'Olá'),
    );
    final gate = Completer<void>();
    var calls = 0;
    Future<void> action(QrFormResult result) {
      calls++;
      return gate.future;
    }

    final first = viewModel.export(action);
    await viewModel.export(action);
    expect(calls, 1);

    gate.complete();
    await first;
    await viewModel.export(action);
    expect(calls, 2);
  });

  test('uma falha na ação não trava o botão', () async {
    final viewModel = build(
      const QrFormValues(type: QrFormType.text, text: 'Olá'),
    );
    await expectLater(
      viewModel.export((_) async => throw StateError('falha')),
      throwsStateError,
    );
    var called = false;
    await viewModel.export((_) async => called = true);
    expect(called, isTrue);
  });

  test('a aparência devolvida passa a valer; null mantém', () async {
    final viewModel = build();
    final style = QrStyle(codeColor: ok(QrColor.fromHex('#1A3FD4')));

    await viewModel.customize((_, _) async => style);
    expect(viewModel.style, style);

    await viewModel.customize((_, _) async => null);
    expect(viewModel.style, style);
  });

  testWidgets('nada notifica depois do dispose', (tester) async {
    final viewModel = QrFormViewModel(
      encoder,
      FakeQrAppearanceCheck(),
      initialValues: link,
    );
    final gate = Completer<QrStyle?>();
    var notifications = 0;
    viewModel.addListener(() => notifications++);
    final pending = viewModel.customize((_, _) => gate.future);
    viewModel.edit(QrInput.link, 'exemplo.com');
    expect(notifications, 1);

    viewModel.dispose();
    gate.complete(const QrStyle());
    await pending;
    await tester.pump(_delay);
    viewModel
      ..edit(QrInput.link, 'outro.com')
      ..leave(QrInput.link)
      ..selectType(QrFormType.text)
      ..selectSecurity(WifiSecurity.open);
    await viewModel.export((_) async => fail('não deveria exportar'));

    expect(notifications, 1);
    expect(encoder.encoded, isEmpty);
  });

  test('o que foi digitado não aparece no toString', () {
    const values = QrFormValues(ssid: 'Casa', text: 'segredo');
    expect('$values', 'QrFormValues');
  });
}
