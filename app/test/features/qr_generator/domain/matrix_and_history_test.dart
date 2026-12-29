import 'package:app/features/qr_generator/domain/history_repository.dart';
import 'package:app/features/qr_generator/domain/qr_matrix.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/results.dart';

void main() {
  test('a matriz não muda e confere o tamanho', () {
    final modules = [true, false, false, true];
    final matrix = QrMatrix(size: 2, modules: modules);
    modules[0] = false;

    expect(matrix.isDark(0, 0), isTrue);
    expect(matrix.isDark(0, 1), isFalse);
    expect(matrix.isDark(1, 1), isTrue);
    expect(() => matrix.isDark(0, 2), throwsRangeError);
    expect(() => QrMatrix(size: 2, modules: [true]), throwsArgumentError);
    expect(() => QrMatrix(size: 0, modules: []), throwsArgumentError);
  });

  test('o Wi-Fi guardado não leva a senha e a pede para reabrir', () {
    final wifi = ok(
      WifiContent.create(
        ssid: 'Casa',
        security: WifiSecurity.wpa,
        password: 'senha-ficticia',
      ),
    );
    final saved = HistoryContent.from(wifi)! as HistoryWifi;

    expect((saved.ssid, saved.security), ('Casa', WifiSecurity.wpa));
    expect(saved.title, 'Casa');
    expect(saved.needsPassword, isTrue);
    expect(err(saved.reopen()), isA<WifiPasswordEmpty>());
    expect(ok(saved.reopen(password: 'senha-ficticia')).payload, wifi.payload);
  });

  test('rede aberta reabre sem senha, e o nome é validado ao restaurar', () {
    final open = ok(
      HistoryWifi.restore(ssid: 'Praça', security: WifiSecurity.open),
    );

    expect(open.needsPassword, isFalse);
    ok(open.reopen());
    expect(
      err(HistoryWifi.restore(ssid: '', security: WifiSecurity.open)),
      isA<WifiNameEmpty>(),
    );
  });

  test('os outros tipos guardam o conteúdo e o título', () {
    final contents = <QrContent>[
      ok(LinkContent.create('exemplo.com')),
      ok(TextContent.create('oi')),
      ok(ContactContent.create(name: 'Ana', phone: '190')),
    ];

    for (final content in contents) {
      expect(HistoryContent.from(content)!.title, content.title);
    }
  });

  test('texto que começa com WIFI: não se guarda', () {
    for (final text in [
      'WIFI:T:WPA;S:Casa;P:senha-ficticia;;',
      'wifi:s:Casa;;',
      '  \n\tWiFi:P:x',
      '\u200B\uFEFF \u202E\u0085WIFI:P:x',
    ]) {
      final content = ok(TextContent.create(text));

      expect(HistoryContent.from(content), isNull, reason: text);
      expect(err(HistoryText.restore(text)), isA<TextNotStorable>());
    }
  });

  test('outros textos se guardam e voltam idênticos', () {
    for (final text in ['Senha do WIFI: pergunte', 'WIFI :x', ' oi\n']) {
      expect(ok(HistoryText.restore(text)).content.text, text);
    }
    expect(err(HistoryText.restore(' \u200B')), isA<TextEmpty>());
  });

  group('rede com senha dentro de outro conteúdo', () {
    const network = 'WIFI:T:WPA;S:Loja;P:senha da padaria;;';

    HistoryContent? text(String value) =>
        HistoryContent.from(ok(TextContent.create(value)));

    test('texto com a rede em qualquer posição não se guarda', () {
      for (final value in [
        'Rede:\n$network',
        '"$network"',
        'WIFI :T:WPA;P:x;;',
        'wifi\u00A0: s:a; p : x',
        'veja WiFi:P:x',
        'WI\u200BFI\uFEFF:T:WPA;\u2060P\u200E:x',
        'ＷＩＦＩ：Ｐ：x',
        '\uFFFCWIFI:P:x',
        '\u0301WIFI:P:x',
        'a WIFI:T:WPA\nP:x',
        'rede WIFI%3AT%3AWPA%3BP%3Ax',
      ]) {
        expect(text(value), isNull, reason: value);
        expect(err(HistoryText.restore(value)), isA<TextNotStorable>());
      }
    });

    test('começar com WIFI: já basta, mesmo com invisíveis antes', () {
      for (final prefix in [
        ' ',
        '\n\n',
        '\t',
        '\uFEFF',
        '\u00A0',
        '\u3000',
        '\u0000',
        '\u00AD',
        '\u3164',
        '\u2800',
        '\u{E0001}',
      ]) {
        expect(text('${prefix}wifi:S:a;;'), isNull);
      }
    });

    test('link e todos os campos do contato também', () {
      for (final address in [
        'exemplo.com/$network'.replaceAll(' ', '_'),
        'exemplo.com/?r=WIFI%3AT%3AWPA%3BP%3Ax',
      ]) {
        final link = ok(LinkContent.create(address));
        expect(HistoryContent.from(link), isNull, reason: address);
      }
      // O telefone só aceita números; o e-mail não aceita `:` nem `;`.
      for (final name in ['Ana $network', 'Ana\n$network']) {
        final contact = ok(ContactContent.create(name: name, phone: '190'));
        expect(HistoryContent.from(contact), isNull, reason: name);
      }
    });

    test('codificada até três vezes também não se guarda', () {
      for (final address in [
        'exemplo.com/?r=WIFI%253AT%253AWPA%253BP%253Ax',
        'exemplo.com/?r=WIFI%25253AT%25253AWPA%25253BP%25253Ax',
      ]) {
        final link = ok(LinkContent.create(address));
        expect(HistoryContent.from(link), isNull, reason: address);
      }
    });

    test('um trecho longo codificado é lido sem custo quadrático', () {
      final text = ok(TextContent.create('%41' * 200000));
      final watch = Stopwatch()..start();
      expect(HistoryContent.from(text), isA<HistoryText>());
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    });

    test('o que não traz a rede continua sendo guardado', () {
      for (final value in [
        'Senha do WIFI: pergunte',
        'Nosso WIFI: https://exemplo.com',
        'P: antes, depois WIFI: livre',
        'senha: 1234',
      ]) {
        expect(text(value), isA<HistoryText>(), reason: value);
      }
      final link = ok(LinkContent.create('exemplo.com/wifi'));
      expect(HistoryContent.from(link), isA<HistoryLink>());
    });
  });

  test('a data do item fica em UTC', () {
    final entry = HistoryEntry(
      id: '1',
      createdAt: DateTime(2026, 12, 28, 10),
      content: HistoryContent.from(ok(TextContent.create('oi')))!,
      style: const QrStyle(),
    );

    expect(entry.createdAt.isUtc, isTrue);
    expect(entry.createdAt.toLocal(), DateTime(2026, 12, 28, 10));
  });

  test('o histórico falso pagina, apaga e falha', () async {
    final history = FakeHistoryRepository();
    for (final text in ['um', 'dois', 'três']) {
      await history.save(
        content: HistoryContent.from(ok(TextContent.create(text)))!,
        style: const QrStyle(),
      );
    }

    Future<List<String>> titles({
      int limit = 100,
      HistoryEntry? after,
    }) async => [
      for (final entry in ok(await history.list(limit: limit, after: after)))
        entry.content.title,
    ];

    expect(await titles(limit: 2), ['três', 'dois']);
    final page = ok(await history.list(limit: 2));
    expect(await titles(limit: 2, after: page.last), ['um']);
    expect(() => history.list(limit: 101), throwsRangeError);
    expect(() => history.list(limit: 0), throwsRangeError);

    ok(await history.delete(history.entries.first.id));
    expect(await titles(), ['dois', 'um']);
    ok(await history.clear());
    expect(await titles(), isEmpty);

    history.failure = const HistoryReadFailed();
    expect(err(await history.list()), isA<HistoryReadFailed>());
  });

  test('o que é coberto em segundo plano segue o critério do histórico', () {
    const secret = 'WIFI:S:Padaria;P:senha da padaria;;';
    expect(isSensitive(ok(TextContent.create(secret))), isTrue);
    expect(isSensitive(ok(LinkContent.create('padaria.example'))), isFalse);
    expect(
      isSensitive(
        ok(
          WifiContent.create(
            ssid: 'Padaria',
            security: WifiSecurity.open,
            password: '',
          ),
        ),
      ),
      isTrue,
    );
    expect(isSensitive(ok(TextContent.create('Volto às 14h'))), isFalse);
  });
}
