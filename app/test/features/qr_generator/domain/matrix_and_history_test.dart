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

    Future<List<String>> titles({int limit = 100, int offset = 0}) async => [
      for (final entry in ok(await history.list(limit: limit, offset: offset)))
        entry.content.title,
    ];

    expect(await titles(limit: 2), ['três', 'dois']);
    expect(await titles(limit: 2, offset: 2), ['um']);
    expect(() => history.list(limit: 101), throwsRangeError);
    expect(() => history.list(limit: 0), throwsRangeError);

    ok(await history.delete(history.entries.first.id));
    expect(await titles(), ['dois', 'um']);
    ok(await history.clear());
    expect(await titles(), isEmpty);

    history.failure = const HistoryReadFailed();
    expect(err(await history.list()), isA<HistoryReadFailed>());
  });
}
