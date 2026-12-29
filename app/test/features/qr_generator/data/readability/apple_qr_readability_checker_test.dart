import 'dart:async';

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

  test('outro código junto do esperado não é legível', () async {
    for (final read in [
      ['outro', _text],
      [_text, 'outro'],
    ]) {
      found(read);

      expect(await check(), ok(false), reason: '$read');
    }
  });

  test('o mesmo código lido duas vezes continua legível', () async {
    found([_text, _text]);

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

  test('duas conferências ao mesmo tempo não se misturam', () async {
    final first = Completer<Object?>();
    messenger.setMockDecodedMessageHandler<Object?>(_channel, (message) async {
      final path = (message! as List<Object?>).single! as String;
      if (path == '/a.png') return first.future;
      return <Object?>[
        ['B'],
      ];
    });
    const a = ExportedFile(path: '/a.png', format: QrExportFormat.png);
    const b = ExportedFile(path: '/b.png', format: QrExportFormat.png);

    final pending = check(expected: 'A', image: a);

    expect(await check(expected: 'B', image: b), ok(true));
    first.complete(<Object?>[
      ['A'],
    ]);
    expect(await pending, ok(true));
  });

  final lateReplies = <String, Object?>{
    'de sucesso': <Object?>[
      [_text],
    ],
    'de erro': <Object?>['unreadable-image', null, null],
    'malformada': <Object?>[],
  };
  for (final MapEntry(key: name, value: late) in lateReplies.entries) {
    test('resposta $name depois do prazo não vira erro solto', () async {
      final reply = Completer<Object?>();
      bridge(() => reply.future);

      final result = await check(timeout: const Duration(milliseconds: 5));

      expect(result, unavailable);
      reply.complete(late);
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
  }

  test('o caminho com espaços, acentos e emoji vai intacto', () async {
    const path = '/tmp/pasta com espaço/código ção 🚀 #%?.png';
    found([_text]);

    await check(
      image: const ExportedFile(path: path, format: QrExportFormat.png),
    );

    expect(sent, [
      [path],
    ]);
  });

  final malformed = <String, Object?>{
    'não é lista': 'x',
    'lista vazia': <Object?>[],
    'valor nulo': <Object?>[null],
    'valor que não é lista': <Object?>['x'],
    'lista de números': <Object?>[
      [1, 2],
    ],
    'lista com nulo': <Object?>[
      [null],
    ],
    'item inválido depois do esperado': <Object?>[
      [_text, 1],
    ],
    'código de erro que não é texto': <Object?>[1, null, null],
  };
  for (final MapEntry(key: name, value: reply) in malformed.entries) {
    test('resposta malformada ($name) é indisponível', () async {
      bridge(() async => reply);

      expect(await check(), unavailable);
    });
  }

  test('indisponível quando o canal lança um Error', () async {
    final checker = AppleQrReadabilityChecker(api: _BrokenApi());

    expect(
      await checker.check(image: _image, expectedText: _text),
      unavailable,
    );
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

final class _BrokenApi extends QrReaderApi {
  @override
  Future<List<String>> readQrCodes(String path) async => throw StateError('x');
}
