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

/// Confere o aninhamento e os atributos, e devolve os nomes dos elementos.
List<String> elementsOfWellFormed(String svg) {
  const declaration = '<?xml version="1.0" encoding="UTF-8"?>';
  expect(svg, startsWith(declaration));
  final tag = RegExp(
    r'<(/?)([A-Za-z]+)((?:\s+[A-Za-z:-]+="[^"<&]*")*)\s*(/?)>',
  );
  final open = <String>[];
  final names = <String>[];
  var roots = 0;
  var rest = svg.substring(declaration.length);
  for (final match in tag.allMatches(rest)) {
    if (match[1] == '/') {
      expect(open.removeLast(), match[2]);
    } else {
      if (open.isEmpty) roots++;
      names.add(match[2]!);
      if (match[4] != '/') open.add(match[2]!);
    }
  }
  expect(open, isEmpty);
  expect(roots, 1);
  // Entre as marcas só há espaço em branco.
  expect(rest.replaceAll(tag, '').trim(), isEmpty);
  return names;
}

void main() {
  late Directory directory;
  late QrFileExporter exporter;

  const secret = 'Rede-Secreta-123';
  final matrix = ok(
    const QrPackageEncoder().encode(
      ok(
        WifiContent.create(
          ssid: secret,
          security: WifiSecurity.wpa,
          password: 'senha-ficticia',
        ),
      ),
    ),
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('qr_svg');
    exporter = QrFileExporter(directory: () async => directory);
  });
  tearDown(() => directory.delete(recursive: true));

  Future<String> export({QrLogo? logo, int width = 2048}) async {
    final file = ok(
      await exporter.export(
        matrix: matrix,
        style: QrStyle(codeColor: ok(QrColor.fromHex('#1A3FD4')), logo: logo),
        format: QrExportFormat.svg,
        width: width,
      ),
    );
    expect(file.format, QrExportFormat.svg);
    return File(file.path).readAsString();
  }

  /// Os módulos pintados pelo `path`, em coordenadas do `viewBox`.
  Set<(int, int)> painted(String svg) => {
    for (final run in RegExp(r'M(\d+) (\d+)h(\d+)v1h-\3z').allMatches(svg))
      for (var i = 0; i < int.parse(run[3]!); i++)
        (int.parse(run[2]!), int.parse(run[1]!) + i),
  };

  Set<(int, int)> darkModules() => {
    for (var row = 0; row < matrix.size; row++)
      for (var column = 0; column < matrix.size; column++)
        if (matrix.isDark(row, column)) (row + 4, column + 4),
  };

  test('é bem formado, com viewBox, margem e cores', () async {
    final svg = await export();
    final side = matrix.size + 8;

    expect(elementsOfWellFormed(svg), ['svg', 'rect', 'path']);
    expect(svg, contains('viewBox="0 0 $side $side"'));
    expect(svg, contains('width="2048" height="2048"'));
    expect(svg, contains('<rect width="$side" height="$side" fill="#FFFFFF"'));
    expect(svg, contains('<path fill="#1A3FD4"'));
    // Um só `path`: preenchimentos separados deixariam linhas ao ampliar.
    expect('<path'.allMatches(svg), hasLength(1));
    expect(painted(svg), darkModules());
  });

  test('não leva título, conteúdo, script nem referência externa', () async {
    final logo = ok(QrLogo.create(pngLogo(8, 8, (x, y) => 0xFF0000FF)));
    final svg = await export(logo: logo);

    expect(svg, isNot(contains(secret)));
    for (final forbidden in ['<title', '<desc', '<metadata', '<script']) {
      expect(svg, isNot(contains(forbidden)));
    }
    // Só os nomes dos espaços XML e o logo embutido.
    final links = RegExp(r'(?:href|src)="([^"]{0,22})').allMatches(svg);
    expect(links.map((m) => m[1]), ['data:image/png;base64,']);
    expect(svg, isNot(contains('url(')));
  });

  test('nenhum módulo é desenhado sob a área do logo', () async {
    // Os valores vêm do desenho: 37 módulos, área lisa de 9 e imagem de 7.
    final file = ok(
      await exporter.export(
        matrix: QrMatrix(size: 37, modules: List.filled(37 * 37, true)),
        style: QrStyle(logo: ok(QrLogo.create(pngLogo(8, 8, (x, y) => 0)))),
        format: QrExportFormat.svg,
        width: 512,
      ),
    );
    final svg = await File(file.path).readAsString();

    final modules = painted(svg);
    expect(modules, hasLength(37 * 37 - 9 * 9));
    // Em coordenadas do `viewBox`, com os 4 módulos de margem.
    expect(modules, isNot(contains((18, 18))));
    expect(modules, isNot(contains((26, 26))));
    expect(modules, containsAll([(17, 17), (27, 27)]));
    expect(svg, contains('<image x="19" y="19" width="7" height="7"'));
  });

  test('o logo vai embutido e centralizado', () async {
    final logo = ok(QrLogo.create(pngLogo(300, 150, (x, y) => 0xFF0000FF)));
    final svg = await export(logo: logo);
    final area = LogoArea(matrix.size, 0.25);
    final start = area.imageStart + 4;

    expect(elementsOfWellFormed(svg), ['svg', 'rect', 'path', 'image']);
    expect(
      svg,
      contains(
        '<image x="$start" y="$start" width="${area.imageSide}" '
        'height="${area.imageSide}" preserveAspectRatio="xMidYMid meet"',
      ),
    );
    final pixels = await Pixels.decode(embeddedLogo(svg));
    // Não é ampliado, e mantém a proporção.
    expect((pixels.width, pixels.height), (300, 150));
    expect(pixels.rgb(150, 75), 0xFF0000);
  });

  test('logo grande é reduzido para até 1024 pixels', () async {
    final logo = ok(QrLogo.create(pngLogo(3000, 1500, (x, y) => 0x00FF00FF)));
    final pixels = await Pixels.decode(embeddedLogo(await export(logo: logo)));

    expect((pixels.width, pixels.height), (1024, 512));
  });

  test('o logo recodificado perde o EXIF e mantém a orientação', () async {
    const marker = 'LOCAL-FICTICIO-DA-FOTO';
    final bytes = jpegWithExif(marker);
    expect(latin1.decode(bytes), contains(marker));
    final logo = ok(
      QrLogo.create(LogoImage(bytes: bytes, format: LogoFormat.jpeg)),
    );

    final png = embeddedLogo(await export(logo: logo));

    expect(pngChunks(png), ['IHDR', 'IDAT', 'IEND']);
    expect(latin1.decode(png), isNot(contains(marker)));
    expect(latin1.decode(png), isNot(contains('Exif')));
    final pixels = await Pixels.decode(png);
    // Girado 90 graus: o vermelho, que era a esquerda, fica em cima.
    expect((pixels.width, pixels.height), (8, 16));
    expect(pixels.rgb(4, 2) >> 16, greaterThan(200));
    expect(pixels.rgb(4, 13) & 0xFF, greaterThan(200));
  });
}

Uint8List embeddedLogo(String svg) =>
    base64Decode(RegExp('base64,([^"]+)"').firstMatch(svg)![1]!);
