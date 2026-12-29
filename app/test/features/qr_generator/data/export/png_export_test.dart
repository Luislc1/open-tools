import 'dart:io';
import 'dart:typed_data';

import 'package:app/features/qr_generator/data/encoding/qr_package_encoder.dart';
import 'package:app/features/qr_generator/data/export/qr_file_exporter.dart';
import 'package:app/features/qr_generator/data/export/qr_layout.dart';
import 'package:app/features/qr_generator/domain/qr_content.dart';
import 'package:app/features/qr_generator/domain/qr_exporter.dart';
import 'package:app/features/qr_generator/domain/qr_matrix.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/results.dart';
import 'support.dart';

void main() {
  late Directory directory;
  late QrFileExporter exporter;

  final code = ok(QrColor.fromHex('#1A3FD4'));
  final background = ok(QrColor.fromHex('#FFF4E0'));
  final matrix = ok(
    const QrPackageEncoder().encode(
      ok(TextContent.create('Texto de teste com acentuação 😀')),
    ),
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('qr_png');
    exporter = QrFileExporter(directory: () async => directory);
  });
  tearDown(() => directory.delete(recursive: true));

  Future<Uint8List> export(int width, {QrMatrix? of, QrLogo? logo}) async {
    final file = ok(
      await exporter.export(
        matrix: of ?? matrix,
        style: QrStyle(
          codeColor: code,
          backgroundColor: background,
          logo: logo,
        ),
        format: QrExportFormat.png,
        width: width,
      ),
    );
    return File(file.path).readAsBytes();
  }

  /// A cor esperada em cada ponto, com a sobra da divisão repartida na margem.
  int expected(int x, int y, int width, {LogoArea? logo}) {
    final scale = width ~/ (matrix.size + 8);
    final origin = (width - matrix.size * scale) ~/ 2;
    if (x < origin || y < origin) return background.value;
    final row = (y - origin) ~/ scale;
    final column = (x - origin) ~/ scale;
    if (row >= matrix.size || column >= matrix.size) return background.value;
    return isPainted(matrix, logo, row, column) ? code.value : background.value;
  }

  for (final width in [512, 1000, 1024, 4096]) {
    test('tem exatamente $width pixels de largura e altura', () async {
      final pixels = await Pixels.decode(await export(width));

      expect((pixels.width, pixels.height), (width, width));
    });
  }

  for (final width in [512, 1000]) {
    test(
      'margem e módulos têm as cores pedidas, sem borrão ($width)',
      () async {
        final pixels = await Pixels.decode(await export(width));

        final wrong = [
          for (var y = 0; y < width; y++)
            for (var x = 0; x < width; x++)
              if (pixels.rgb(x, y) != expected(x, y, width)) (x, y),
        ];
        expect(wrong, isEmpty);
      },
    );
  }

  test('a margem tem pelo menos 4 módulos, na maior matriz também', () async {
    final largest = ok(
      const QrPackageEncoder().encode(ok(TextContent.create('a' * 1273))),
    );
    final pixels = await Pixels.decode(await export(512, of: largest));
    final scale = 512 ~/ (177 + 8);
    final origin = (512 - 177 * scale) ~/ 2;

    expect(origin, greaterThanOrEqualTo(4 * scale));
    expect(pixels.rgb(origin - 1, origin - 1), background.value);
    expect(pixels.rgb(origin, origin), code.value);
  });

  group('logo', () {
    const red = 0xFF0000FF;
    const width = 1024;
    final area = LogoArea(matrix.size, 0.25);
    final scale = width ~/ (matrix.size + 8);
    final origin = (width - matrix.size * scale) ~/ 2;
    final start = origin + area.imageStart * scale;
    final side = area.imageSide * scale;

    Future<Pixels> withLogo(LogoImage image) async =>
        Pixels.decode(await export(width, logo: ok(QrLogo.create(image))));

    test('fica no centro, sobre uma área lisa alinhada aos módulos', () async {
      final pixels = await withLogo(pngLogo(64, 64, (x, y) => red));

      final wrong = [
        for (var y = 0; y < width; y++)
          for (var x = 0; x < width; x++)
            if (pixels.rgb(x, y) !=
                (x >= start &&
                        x < start + side &&
                        y >= start &&
                        y < start + side
                    ? 0xFF0000
                    : expected(x, y, width, logo: area)))
              (x, y),
      ];
      expect(wrong, isEmpty);
    });

    test('mantém a proporção da imagem', () async {
      final pixels = await withLogo(pngLogo(200, 100, (x, y) => red));
      final middle = start + side ~/ 2;

      expect(pixels.rgb(start, middle), 0xFF0000);
      expect(pixels.rgb(start + side - 1, middle), 0xFF0000);
      expect(pixels.rgb(middle, start + side ~/ 8), background.value);
      expect(pixels.rgb(middle, start + side * 7 ~/ 8), background.value);
    });

    test('a transparência mostra a cor do fundo', () async {
      final pixels = await withLogo(
        pngLogo(64, 64, (x, y) => x < 32 ? 0x00000000 : red),
      );
      final middle = start + side ~/ 2;

      expect(pixels.rgb(start + side ~/ 4, middle), background.value);
      expect(pixels.rgb(start + side * 3 ~/ 4, middle), 0xFF0000);
    });
  });

  test('a área lisa não passa da fração pedida, como no desenho', () {
    for (final (size, area, image) in [(21, 5, 3), (37, 9, 7), (177, 43, 41)]) {
      final logo = LogoArea(size, 0.25);

      expect((logo.side, logo.imageSide), (area, image));
      expect(logo.start * 2 + logo.side, size);
    }
    expect(LogoArea(21, 0.01).imageSide, 1);
  });

  for (final width in [0, 511, 4097]) {
    test('largura $width é erro de programação', () {
      expect(() => export(width), throwsRangeError);
    });
  }
}
