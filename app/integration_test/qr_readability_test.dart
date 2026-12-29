import 'dart:io';
import 'dart:ui';

import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/data/readability/apple_qr_readability_checker.dart';
import 'package:app/features/qr_generator/domain/qr_content.dart';
import 'package:app/features/qr_generator/domain/qr_readability_checker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/qr_png.dart';

/// Precisa do simulador ou de um aparelho iOS. Os dados são fictícios.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  T valid<T>(Result<T> result) => (result as Ok<T>).value;

  final contents = <String, QrContent>{
    'link': valid(LinkContent.create('exemplo.com/caminho?a=1&b=2')),
    'texto com acentos': valid(
      TextContent.create('Ação, coração e pão: é só à vovó. Größe'),
    ),
    'texto com emojis': valid(
      TextContent.create('Olá, mundo 👩‍👩‍👧 🚀 ✓ 🇧🇷'),
    ),
    'wifi': valid(
      WifiContent.create(
        ssid: 'Café da Praça ☕',
        security: WifiSecurity.wpa,
        password: r'fictícia;,:"\123',
      ),
    ),
    'contato': valid(
      ContactContent.create(
        name: 'João da Conceição',
        phone: '+55 11 90000-0000',
        email: 'joao@exemplo.com',
      ),
    ),
  };

  final checker = AppleQrReadabilityChecker();
  late Directory folder;

  setUpAll(() async {
    folder = await Directory.systemTemp.createTemp('qr_readability_');
  });
  tearDownAll(() => folder.delete(recursive: true));

  Future<Result<bool>> check(File file, String expected) => checker.check(
    image: ExportedFile(path: file.path, format: QrExportFormat.png),
    expectedText: expected,
  );

  Matcher ok(bool value) =>
      isA<Ok<bool>>().having((r) => r.value, 'value', value);
  final unavailable = isA<Err<bool>>().having(
    (r) => r.failure,
    'failure',
    isA<ReadabilityUnavailable>(),
  );

  for (final MapEntry(key: name, value: content) in contents.entries) {
    testWidgets('lê $name, simples, colorido e com logo', (tester) async {
      final styles = <String, Future<void> Function(File)>{
        'simples': (file) => writeQrPng(file, content.payload),
        'colorido': (file) => writeQrPng(
          file,
          content.payload,
          code: const Color(0xFF1A237E),
          background: const Color(0xFFFFF8E1),
        ),
        'com logo': (file) => writeQrPng(file, content.payload, logo: true),
        'colorido com logo': (file) => writeQrPng(
          file,
          content.payload,
          code: const Color(0xFF004D40),
          background: const Color(0xFFE0F2F1),
          logo: true,
        ),
      };
      for (final MapEntry(key: style, value: write) in styles.entries) {
        final file = File('${folder.path}/qr.png');
        await write(file);

        expect(await check(file, content.payload), ok(true), reason: style);
      }
    });
  }

  testWidgets('não aceita um texto diferente do lido', (tester) async {
    final file = File('${folder.path}/outro.png');
    await writeQrPng(file, 'Ação');

    expect(await check(file, 'Acao'), ok(false));
  });

  testWidgets('imagem sem código não é legível', (tester) async {
    final file = File('${folder.path}/branco.png');
    await writeBlankPng(file);

    expect(await check(file, 'qualquer'), ok(false));
  });

  testWidgets('aceita até 4096 de lado e recusa acima disso', (tester) async {
    final file = File('${folder.path}/grande.png');

    await writeBlankPng(file, side: 4096);
    expect(await check(file, 'qualquer'), ok(false), reason: 'no limite');

    await writeBlankPng(file, side: 4097);
    expect(await check(file, 'qualquer'), unavailable, reason: 'acima');
  });

  testWidgets('arquivo inexistente é verificação indisponível', (tester) async {
    final file = File('${folder.path}/nao_existe.png');

    expect(await check(file, 'qualquer'), unavailable);
  });

  testWidgets('arquivo corrompido é verificação indisponível', (tester) async {
    final file = File('${folder.path}/corrompido.png');
    await writeQrPng(file, 'qualquer');
    final bytes = await file.readAsBytes();

    await file.writeAsBytes(bytes.sublist(0, bytes.length ~/ 2), flush: true);
    expect(await check(file, 'qualquer'), unavailable, reason: 'cortado');

    await file.writeAsString('isto não é um PNG', flush: true);
    expect(await check(file, 'qualquer'), unavailable, reason: 'outro formato');
  });
}
