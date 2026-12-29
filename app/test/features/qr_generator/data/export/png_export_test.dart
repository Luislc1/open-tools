import 'dart:convert';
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
  int expected(int x, int y, int width) {
    final scale = width ~/ (matrix.size + 8);
    final origin = (width - matrix.size * scale) ~/ 2;
    if (x < origin || y < origin) return background.value;
    final row = (y - origin) ~/ scale;
    final column = (x - origin) ~/ scale;
    if (row >= matrix.size || column >= matrix.size) return background.value;
    return matrix.isDark(row, column) ? code.value : background.value;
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

  // Todos os módulos escuros: o que sair da cor do fundo foi o exportador que
  // limpou. Os valores vêm do desenho (37 módulos: área lisa de 9 e imagem de
  // 7), sem usar o cálculo do próprio app. Em 512 px, são 45 módulos com a
  // margem, de 11 px cada um, e o código começa em 52.
  group('logo', () {
    const red = 0xFF0000FF;
    final dark = QrMatrix(size: 37, modules: List.filled(37 * 37, true));
    int centre(int module) => 52 + module * 11 + 5;

    Future<Pixels> withLogo(LogoImage image) async => Pixels.decode(
      await export(512, of: dark, logo: ok(QrLogo.create(image))),
    );

    test('fica no centro, sobre uma área lisa alinhada aos módulos', () async {
      final pixels = await withLogo(pngLogo(64, 64, (x, y) => red));

      // Código de 52 a 459, área lisa de 206 a 304 e imagem de 217 a 293.
      bool within(int x, int y, int from, int to) =>
          x >= from && x < to && y >= from && y < to;
      final wrong = [
        for (var y = 0; y < 512; y++)
          for (var x = 0; x < 512; x++)
            if (pixels.rgb(x, y) !=
                (within(x, y, 217, 294)
                    ? 0xFF0000
                    : within(x, y, 52, 459) && !within(x, y, 206, 305)
                    ? code.value
                    : background.value))
              (x, y),
      ];
      expect(wrong, isEmpty);
    });

    test('sob o logo transparente e no respiro só há fundo', () async {
      final pixels = await withLogo(pngLogo(8, 8, (x, y) => 0));

      for (var row = 12; row < 25; row++) {
        for (var column = 12; column < 25; column++) {
          final cleared = row >= 14 && row < 23 && column >= 14 && column < 23;
          expect(
            pixels.rgb(centre(column), centre(row)),
            cleared ? background.value : code.value,
            reason: 'módulo ($row, $column)',
          );
        }
      }
    });

    test('imagem larga mantém a proporção e fica centralizada', () async {
      final pixels = await withLogo(pngLogo(70, 35, (x, y) => red));

      final xs = <int>[], ys = <int>[];
      for (var y = 0; y < 512; y++) {
        for (var x = 0; x < 512; x++) {
          if (pixels.rgb(x, y) == 0xFF0000) {
            xs.add(x);
            ys.add(y);
          }
        }
      }
      xs.sort();
      ys.sort();
      expect(xs.last - xs.first + 1, 77);
      expect(ys.last - ys.first + 1, closeTo(38.5, 1));
      // A área de 9 módulos vai de 206 a 305; o centro é 255,5.
      expect((xs.first + xs.last + 1) / 2, closeTo(255.5, 1));
      expect((ys.first + ys.last + 1) / 2, closeTo(255.5, 1));
    });

    test('a transparência mostra a cor do fundo', () async {
      final pixels = await withLogo(
        pngLogo(64, 64, (x, y) => x < 32 ? 0x00000000 : red),
      );

      expect(pixels.rgb(236, 255), background.value);
      expect(pixels.rgb(274, 255), 0xFF0000);
    });

    test('o EXIF do logo não chega ao arquivo', () async {
      const marker = 'LOCAL-FICTICIO-DA-FOTO';
      final logo = ok(
        QrLogo.create(
          LogoImage(bytes: jpegWithExif(marker), format: LogoFormat.jpeg),
        ),
      );

      final png = await export(512, logo: logo);

      expect(pngChunks(png), ['IHDR', 'IDAT', 'IEND']);
      expect(latin1.decode(png), isNot(contains(marker)));
      expect(latin1.decode(png), isNot(contains('Exif')));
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
