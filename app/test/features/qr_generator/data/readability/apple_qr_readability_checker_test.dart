import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/data/readability/apple_qr_readability_checker.dart';
import 'package:app/features/qr_generator/data/readability/qr_reader.g.dart';
import 'package:app/features/qr_generator/domain/qr_readability_checker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = BasicMessageChannel<Object?>(
  'dev.flutter.pigeon.app.QrReaderApi.readQrCodes',
  QrReaderApi.pigeonChannelCodec,
);
const _image = ExportedFile(path: '/tmp/qr.png', format: QrExportFormat.png);
const _text = r'WIFI:T:WPA;S:Café;P:senha\;fictícia;;';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final sent = <Object?>[];

  /// Simula o lado Swift: [reply] é o envelope que o Pigeon devolveria.
  void bridge(Future<Object?> Function() reply) {
    messenger.setMockDecodedMessageHandler<Object?>(_channel, (message) {
      sent.add(message);
      return reply();
    });
  }

  void found(List<String> texts) => bridge(() async => <Object?>[texts]);

  Future<Result<bool>> check({
    String expected = _text,
    ExportedFile image = _image,
    Duration timeout = const Duration(seconds: 10),
  }) =>
      AppleQrReadabilityChecker(timeout: timeout)
          .check(image: image, expectedText: expected);

  Matcher ok(bool value) =>
      isA<Ok<bool>>().having((r) => r.value, 'value', value);
  final unavailable = isA<Err<bool>>().having(
    (r) => r.failure,
    'failure',
    isA<ReadabilityUnavailable>(),
  );

  setUp(sent.clear);
  tearDown(
    () => messenger.setMockDecodedMessageHandler<Object?>(_channel, null),
  );

  test('legível quando o texto lido é idêntico', () async {
    found([_text]);

    expect(await check(), ok(true));
  });

  test('envia só o caminho, nunca o texto esperado', () async {
    found([_text]);

    await check();

    expect(sent, [
      [_image.path],
    ]);
  });

  test('basta um dos códigos lidos ser idêntico', () async {
    found(['outro', _text]);

    expect(await check(), ok(true));
  });

  test('não é legível quando o texto é diferente', () async {
    for (final other in ['$_text ', _text.toUpperCase(), 'Café']) {
      found([other]);

      expect(await check(), ok(false), reason: other);
    }
  });

  test('não iguala acentos compostos de formas diferentes', () async {
    found(['Cafe\u0301']);

    expect(await check(expected: 'Caf\u00E9'), ok(false));
  });

  test('não é legível quando nenhum código é encontrado', () async {
    found([]);

    expect(await check(), ok(false));
  });

  test('indisponível quando o lado nativo devolve erro', () async {
    for (final code in ['unreadable-image', 'detector-unavailable']) {
      bridge(() async => <Object?>[code, null, null]);

      expect(await check(), unavailable, reason: code);
    }
  });

  test('indisponível sem o lado nativo registrado', () async {
    expect(await check(), unavailable);
  });

  test('indisponível quando o canal lança exceção de plugin ausente', () async {
    final checker = AppleQrReadabilityChecker(api: _MissingPluginApi());

    expect(
      await checker.check(image: _image, expectedText: _text),
      unavailable,
    );
  });

  test('indisponível quando a resposta demora demais', () async {
    bridge(
      () => Future<Object?>.delayed(
        const Duration(milliseconds: 200),
        () => <Object?>[
          [_text],
        ],
      ),
    );

    expect(await check(timeout: const Duration(milliseconds: 10)), unavailable);
  });

  test('indisponível para SVG, sem chamar o detector', () async {
    found([_text]);

    const svg = ExportedFile(path: '/tmp/qr.svg', format: QrExportFormat.svg);

    expect(await check(image: svg), unavailable);
    expect(sent, isEmpty);
  });
}

final class _MissingPluginApi extends QrReaderApi {
  @override
  Future<List<String>> readQrCodes(String path) async =>
      throw MissingPluginException();
}
