// Folha encontrada, recorte, filtros e exportação no iOS, com fotos fictícias
// desenhadas pelo próprio teste.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/core/result.dart';
import 'package:app/features/doc_scanner/data/camera/apple_document_camera.dart';
import 'package:app/features/doc_scanner/data/export/apple_scan_exporter.dart';
import 'package:app/features/doc_scanner/data/processing/apple_page_processor.dart';
import 'package:app/features/doc_scanner/data/scanner.g.dart';
import 'package:app/features/doc_scanner/domain/scan_export.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'pdf_image_fixtures.dart';

const _width = 1200;
const _height = 1600;

/// A folha na foto em pé, sem simetria, a partir do canto superior esquerdo.
const _sheet = [(0.25, 0.10), (0.72, 0.16), (0.80, 0.92), (0.18, 0.86)];

/// Uma folha em perspectiva sobre uma mesa escura, com sombra do lado esquerdo,
/// linhas de texto e uma marca vermelha no alto à esquerda. Com [sideways], a
/// foto é gravada deitada, para a marca de orientação 6 a pôr em pé. [paper] é a
/// cor da folha.
Future<Uint8List> _drawing({
  bool sheet = true,
  bool sideways = false,
  int paper = 0xFFE0DEDA,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  if (sideways) {
    canvas.translate(0, _width.toDouble());
    canvas.rotate(-pi / 2);
  }
  ui.Offset at(double x, double y) => ui.Offset(x * _width, y * _height);
  ui.Paint color(int value) => ui.Paint()..color = ui.Color(value);
  final whole = ui.Rect.fromLTWH(0, 0, _width * 1.0, _height * 1.0);
  canvas.drawRect(whole, color(0xFF211C19));
  if (sheet) {
    canvas.clipPath(
      ui.Path()..addPolygon([for (final (x, y) in _sheet) at(x, y)], true),
    );
    canvas.drawRect(whole, color(paper));
    for (var i = 0; i < 14; i++) {
      canvas.drawRect(
        ui.Rect.fromLTWH(390, 480 + i * 60, 260 + (i * 97) % 200, 18),
        color(0xFF1A1A1A),
      );
    }
    canvas.drawRect(
      const ui.Rect.fromLTWH(360, 260, 130, 100),
      color(0xFFE60000),
    );
    canvas.drawRect(
      whole,
      ui.Paint()
        ..shader = ui.Gradient.linear(at(0.2, 0), at(0.9, 0), const [
          ui.Color(0x66000000),
          ui.Color(0x00000000),
        ]),
    );
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    sideways ? _height : _width,
    sideways ? _width : _height,
  );
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return png!.buffer.asUint8List();
}

/// O bloco EXIF, com câmera, data e localização fictícias, de [jpegPhoto].
List<int> _exif(int orientation) {
  final bytes = jpegPhoto(orientation: orientation).dirty;
  final at = latin1.decode(bytes).indexOf('Exif\x00\x00') - 4;
  final length = bytes[at + 2] << 8 | bytes[at + 3];
  return bytes.sublist(at, at + 2 + length);
}

Future<String> _newPath(String extension) =>
    scanTemporaryFiles().newFilePath(extension);

/// Um papel claro que enche a foto inteira, com ou sem texto: não há folha
/// para recortar.
Future<String> _paper({required bool text}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  ui.Paint color(int value) => ui.Paint()..color = ui.Color(value);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, _width * 1.0, _height * 1.0),
    color(0xFFEDECEA),
  );
  if (text) {
    for (var i = 0; i < 24; i++) {
      canvas.drawRect(
        ui.Rect.fromLTWH(100, 120 + i * 58, 700 + (i * 137) % 300, 22),
        color(0xFF1A1A1A),
      );
    }
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(_width, _height);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  final path = await _newPath('png');
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
  return path;
}

/// Uma página de 1200 × 1600 desenhada por [draw], sem mesa em volta.
Future<String> _page(void Function(ui.Canvas canvas) draw) async {
  final recorder = ui.PictureRecorder();
  draw(ui.Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(_width, _height);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  final path = await _newPath('png');
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
  return path;
}

void _fill(
  ui.Canvas canvas,
  int color,
  double left,
  double top,
  double width,
  double height,
) => canvas.drawRect(
  ui.Rect.fromLTWH(left, top, width, height),
  ui.Paint()..color = ui.Color(color),
);

/// Uma linha de traços curtos, no lugar de um texto.
void _dashes(ui.Canvas canvas, int color, double left, double top) {
  for (var i = 0; i < 30; i++) {
    _fill(canvas, color, left + i * 26, top, 14, 12);
  }
}

/// A folha como foto JPEG, com os dados de uma câmera.
Future<String> _photo({
  bool sheet = true,
  int orientation = 1,
  int paper = 0xFFE0DEDA,
}) async {
  final png = File(await _newPath('png'))
    ..writeAsBytesSync(
      await _drawing(sheet: sheet, sideways: orientation == 6, paper: paper),
    );
  final clean = File(
    await ScannerPageTestApi().writePage(png.path, png.parent.path, 'scan_'),
  ).readAsBytesSync();
  final path = await _newPath('jpg');
  File(path).writeAsBytesSync([
    ...clean.take(2),
    ..._exif(orientation),
    ...clean.skip(2),
  ]);
  return path;
}

typedef _Pixels = ({
  int width,
  int height,
  List<int> Function(double, double) at,
});

Future<_Pixels> _decode(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final image = (await codec.getNextFrame()).image;
  final width = image.width;
  final height = image.height;
  final data = (await image.toByteData())!;
  image.dispose();
  codec.dispose();
  return (
    width: width,
    height: height,
    at: (x, y) {
      final at =
          (((height - 1) * y).round() * width + ((width - 1) * x).round()) * 4;
      return [for (var i = 0; i < 3; i++) data.getUint8(at + i)];
    },
  );
}

bool _isRed(List<int> p) => p[0] > 120 && p[1] < 80 && p[2] < 80;

double _luma(List<int> p) => 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2];

T _ok<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => throw StateError('Err inesperado: $failure'),
};

Object _err<T>(Result<T> result) => switch (result) {
  Ok() => throw StateError('Ok inesperado'),
  Err(:final failure) => failure,
};

final _corners = _ok(
  ScanCorners.validate(
    topLeft: ScanPoint(_sheet[0].$1, _sheet[0].$2),
    topRight: ScanPoint(_sheet[1].$1, _sheet[1].$2),
    bottomRight: ScanPoint(_sheet[2].$1, _sheet[2].$2),
    bottomLeft: ScanPoint(_sheet[3].$1, _sheet[3].$2),
  ),
);

void _expectNoPersonalData(Uint8List bytes) {
  final text = latin1.decode(bytes);
  // Os textos curtos podem aparecer por acaso nos dados comprimidos.
  for (final data in personalData.where((data) => data.length > 3)) {
    expect(text, isNot(contains(data)));
  }
  expect(text, isNot(contains(latin1.decode(gpsBytes))));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final files = scanTemporaryFiles();
  final processor = ApplePageProcessor(files: files);
  final exporter = AppleScanExporter(files: files);

  setUp(files.deleteAll);
  tearDownAll(files.deleteAll);

  testWidgets('acha os quatro cantos, na ordem, na foto deitada', (
    tester,
  ) async {
    final path = await _photo(orientation: 6);

    final size = _ok(await processor.inspect(path));
    expect((size.width, size.height), (_width, _height));

    final corners = _ok(await processor.detectCorners(path));
    for (final (i, (x, y)) in _sheet.indexed) {
      expect(corners.points[i].x, closeTo(x, 0.02), reason: 'canto $i');
      expect(corners.points[i].y, closeTo(y, 0.02), reason: 'canto $i');
    }
  });

  testWidgets('sem folha, o recorte é a imagem inteira', (tester) async {
    final path = await _photo(sheet: false);

    expect(_ok(await processor.detectCorners(path)), ScanCorners.full);
  });

  for (final (name, text) in [
    ('um documento que ocupa a foto inteira', true),
    ('um fundo liso claro', false),
  ]) {
    testWidgets('$name não é recortado', (tester) async {
      final path = await _paper(text: text);

      expect(_ok(await processor.detectCorners(path)), ScanCorners.full);
    });
  }

  testWidgets('a prévia recorta, gira, respeita o teto e não amplia', (
    tester,
  ) async {
    final path = await _photo();
    // Onde a marca vermelha fica a cada giro.
    for (final (turns, x, y) in [
      (0, 0.15, 0.1),
      (1, 0.9, 0.15),
      (2, 0.85, 0.9),
      (3, 0.1, 0.85),
    ]) {
      final image = await _decode(
        _ok(
          await processor.preview(
            ScanPage(id: 1, path: path, corners: _corners, quarterTurns: turns),
            maxSide: 400,
          ),
        ),
      );
      expect(max(image.width, image.height), closeTo(400, 2));
      expect(image.width < image.height, turns.isEven);
      expect(_isRed(image.at(x, y)), isTrue, reason: 'giro $turns');
    }

    final whole = await _decode(
      _ok(await processor.preview(ScanPage(id: 1, path: path), maxSide: 2048)),
    );
    expect((whole.width, whole.height), (_width, _height));
  });

  testWidgets('os filtros mudam a cor como prometido', (tester) async {
    final path = await _photo();
    Future<_Pixels> filtered(ScanFilter filter) async => _decode(
      _ok(
        await processor.preview(
          ScanPage(id: 1, path: path, corners: _corners, filter: filter),
          maxSide: 800,
        ),
      ),
    );
    // Papel do lado da sombra.
    const shade = (0.05, 0.5);

    final original = await filtered(ScanFilter.original);
    final vivid = await filtered(ScanFilter.vivid);
    expect(
      vivid.at(shade.$1, shade.$2)[0],
      greaterThan(original.at(shade.$1, shade.$2)[0] + 50),
    );

    final gray = await filtered(ScanFilter.grayscale);
    for (final point in [(0.15, 0.1), shade, (0.9, 0.9)]) {
      final p = gray.at(point.$1, point.$2);
      expect(p[0], closeTo(p[1], 3));
      expect(p[1], closeTo(p[2], 3));
    }

    final binary = await filtered(ScanFilter.blackAndWhite);
    expect(binary.at(shade.$1, shade.$2)[0], greaterThan(240));
    expect(binary.at(0.15, 0.1)[0], lessThan(20));
  });

  testWidgets('os filtros tiram a sombra do papel amarelado e mantêm o texto', (
    tester,
  ) async {
    final path = await _photo(paper: 0xFFE6D8B0);
    // Papel sem texto: do lado da sombra, no alto e embaixo, do lado claro.
    const blank = [(0.05, 0.5), (0.9, 0.05), (0.92, 0.95)];

    for (final filter in ScanFilter.values.skip(1)) {
      final image = await _decode(
        _ok(
          await processor.preview(
            ScanPage(id: 1, path: path, corners: _corners, filter: filter),
            maxSide: 800,
          ),
        ),
      );
      final paper = [for (final (x, y) in blank) _luma(image.at(x, y))];
      expect(paper, everyElement(greaterThan(235)), reason: filter.name);
      expect(
        paper.reduce(max) - paper.reduce(min),
        lessThan(12),
        reason: filter.name,
      );
      // O ponto mais escuro de uma descida pela coluna do texto.
      final ink = [
        for (var y = 0.35; y < 0.85; y += 0.002) _luma(image.at(0.3, y)),
      ].reduce(min);
      expect(
        paper.reduce(min) - ink,
        greaterThan(filter == ScanFilter.lighten ? 160 : 190),
        reason: filter.name,
      );
      // A marca vermelha continua vermelha, ou escura sem cor.
      final mark = image.at(0.15, 0.1);
      switch (filter) {
        case ScanFilter.vivid || ScanFilter.lighten:
          expect(_isRed(mark), isTrue, reason: filter.name);
        case _:
          expect(_luma(mark), lessThan(140), reason: filter.name);
      }
    }
  });

  Future<_Pixels> page(String path, ScanFilter filter) async => _decode(
    _ok(
      await processor.preview(
        ScanPage(id: 1, path: path, filter: filter),
        maxSide: 800,
      ),
    ),
  );

  testWidgets('os filtros não apagam caixas de cor nem fotos', (tester) async {
    final path = await _page((canvas) {
      _fill(canvas, 0xFFEDECE8, 0, 0, 1200, 1600);
      // Caixa verde com um traço branco, e caixa amarela clara.
      _fill(canvas, 0xFF5AA55A, 120, 300, 500, 240);
      _fill(canvas, 0xFFFFFFFF, 160, 400, 300, 30);
      _fill(canvas, 0xFFFFEB82, 680, 300, 400, 240);
      // Uma foto, com quase um terço da página.
      canvas.drawRect(
        const ui.Rect.fromLTWH(120, 700, 960, 640),
        ui.Paint()
          ..shader = ui.Gradient.linear(
            const ui.Offset(0, 700),
            const ui.Offset(0, 1340),
            const [ui.Color(0xFF1E4682), ui.Color(0xFF3C7832)],
          ),
      );
      for (var i = 0; i < 3; i++) {
        _fill(canvas, 0xFF1A1A1A, 120, 1400.0 + i * 50, 700, 18);
      }
    });

    for (final filter in ScanFilter.values.skip(1)) {
      final image = await page(path, filter);
      final reason = filter.name;
      expect(_luma(image.at(0.95, 0.95)), greaterThan(235), reason: reason);
      expect(
        _luma(image.at(0.25, 0.259)) - _luma(image.at(0.45, 0.2)),
        greaterThan(80),
        reason: reason,
      );
      if (filter == ScanFilter.blackAndWhite) continue;
      expect(_luma(image.at(0.3, 0.5)), lessThan(180), reason: reason);
      expect(_luma(image.at(0.7, 0.75)), lessThan(180), reason: reason);
      if (filter == ScanFilter.grayscale) continue;
      final green = image.at(0.45, 0.2);
      expect(green[1] - green[0], greaterThan(40), reason: reason);
      final yellow = image.at(0.75, 0.2);
      expect(yellow[0] - yellow[2], greaterThan(60), reason: reason);
      final sky = image.at(0.3, 0.47);
      expect(sky[2] - sky[0], greaterThan(40), reason: reason);
    }
  });

  testWidgets('a página escura continua escura, com o texto claro', (
    tester,
  ) async {
    final path = await _page((canvas) {
      _fill(canvas, 0xFF161926, 0, 0, 1200, 1600);
      for (var i = 0; i < 8; i++) {
        _fill(canvas, 0xFFBEBEBE, 120, 200.0 + i * 120, 700, 24);
      }
    });

    for (final filter in ScanFilter.values.skip(1)) {
      final image = await page(path, filter);
      expect(_luma(image.at(0.9, 0.9)), lessThan(40), reason: filter.name);
      expect(
        _luma(image.at(0.3, 212 / 1600)),
        greaterThan(150),
        reason: filter.name,
      );
    }
  });

  testWidgets('a sombra de borda dura sai, e o texto embaixo dela fica', (
    tester,
  ) async {
    final path = await _page((canvas) {
      _fill(canvas, 0xFFE8E6E0, 0, 0, 1200, 1600);
      for (var i = 0; i < 24; i++) {
        _fill(canvas, 0xFF1A1A1A, 120, 120.0 + i * 60, 700, 18);
      }
      _fill(canvas, 0x73000000, 0, 900, 1200, 700);
    });

    for (final filter in ScanFilter.values.skip(1)) {
      final image = await page(path, filter);
      final paper = _luma(image.at(0.9, 0.85));
      expect(paper, greaterThan(235), reason: filter.name);
      expect(
        paper - _luma(image.at(0.3, 1209 / 1600)),
        greaterThan(150),
        reason: filter.name,
      );
    }
  });

  testWidgets('a tarja cinza mantém o texto branco', (tester) async {
    final path = await _page((canvas) {
      _fill(canvas, 0xFFECECEC, 0, 0, 1200, 1600);
      for (var i = 0; i < 6; i++) {
        _dashes(canvas, 0xFF282828, 120, 150.0 + i * 70);
      }
      _fill(canvas, 0xFF737373, 0, 700, 1200, 90);
      _dashes(canvas, 0xFFF5F5F5, 120, 739);
    });

    for (final filter in ScanFilter.values.skip(1)) {
      final image = await page(path, filter);
      expect(
        _luma(image.at(126 / 1200, 745 / 1600)) -
            _luma(image.at(126 / 1200, 715 / 1600)),
        greaterThan(60),
        reason: filter.name,
      );
    }
  });

  testWidgets('a metade escura mantém o texto claro', (tester) async {
    final path = await _page((canvas) {
      _fill(canvas, 0xFFE8E8E8, 0, 0, 1200, 1600);
      for (var i = 0; i < 8; i++) {
        _dashes(canvas, 0xFF282828, 120, 120.0 + i * 70);
      }
      _fill(canvas, 0xFF505050, 0, 800, 1200, 800);
      for (var i = 0; i < 8; i++) {
        _dashes(canvas, 0xFFEBEBEB, 120, 920.0 + i * 70);
      }
    });

    for (final filter in ScanFilter.values.skip(1)) {
      final image = await page(path, filter);
      expect(
        _luma(image.at(126 / 1200, 1206 / 1600)) -
            _luma(image.at(126 / 1200, 1180 / 1600)),
        greaterThan(60),
        reason: filter.name,
      );
    }
  });

  testWidgets('a folha com pouca luz clareia, em vez de sair preta', (
    tester,
  ) async {
    // Papel branco com 30% de luz.
    final path = await _page((canvas) {
      _fill(canvas, 0xFF464543, 0, 0, 1200, 1600);
      for (var i = 0; i < 16; i++) {
        _dashes(canvas, 0xFF0C0C0C, 120, 200.0 + i * 70);
      }
    });

    for (final filter in ScanFilter.values.skip(1)) {
      final image = await page(path, filter);
      final paper = _luma(image.at(0.9, 0.9));
      expect(paper, greaterThan(190), reason: filter.name);
      expect(
        paper - _luma(image.at(126 / 1200, 486 / 1600)),
        greaterThan(100),
        reason: filter.name,
      );
    }
  });

  testWidgets('JPEG na resolução original e sem os dados da foto', (
    tester,
  ) async {
    final path = await _photo(orientation: 6);
    final session = _ok(
      const ScanSession().add([
        ScanInput(path, corners: _corners),
        ScanInput(path),
      ]),
    );

    final outputs = _ok(
      await exporter.export(
        ScanExportRequest(
          session,
          format: ScanFormat.jpeg,
          date: DateTime(2026, 12, 30),
        ),
      ),
    );

    expect(outputs, hasLength(2));
    final cropped = File(outputs[0].path).readAsBytesSync();
    final whole = File(outputs[1].path).readAsBytesSync();
    _expectNoPersonalData(cropped);
    _expectNoPersonalData(whole);
    final page = await _decode(cropped);
    // Os lados da folha: cerca de 0,49 da largura e 0,77 da altura.
    expect(page.width, closeTo(700, 100));
    expect(page.height, closeTo(1230, 100));
    final full = await _decode(whole);
    expect((full.width, full.height), (_width, _height));
  });

  for (final size in ScanPageSize.values) {
    testWidgets('PDF ${size.name}: páginas, tamanho e nenhum dado', (
      tester,
    ) async {
      final path = await _photo();
      final session = _ok(
        const ScanSession().add([ScanInput(path), ScanInput(path)]),
      ).rotate(2);

      final outputs = _ok(
        await exporter.export(
          ScanExportRequest(
            session,
            format: ScanFormat.pdf,
            pageSize: size,
            date: DateTime(2026, 12, 30),
          ),
        ),
      );

      final bytes = File(outputs.single.path).readAsBytesSync();
      _expectNoPersonalData(bytes);
      final text = latin1.decode(bytes);
      expect(text, isNot(contains('/Author')));
      expect(text, isNot(matches(RegExp(r'/Creator\b'))));
      expect(text, isNot(contains('xpacket')));
      // Só o dia: hora e fuso zerados.
      final dates = RegExp(r'/(?:CreationDate|ModDate)\s*\(D:\d{8}([^)]*)\)')
          .allMatches(text);
      expect(dates, isNotEmpty);
      for (final date in dates) {
        expect(date[1], isNot(matches(r'[1-9+-]')));
      }
      final boxes = [
        for (final match in RegExp(
          r'/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)',
        ).allMatches(text))
          (double.parse(match[1]!), double.parse(match[2]!)),
      ];
      final expected = switch (size) {
        ScanPageSize.a4 => [(595.28, 841.89), (841.89, 595.28)],
        ScanPageSize.image => [(1200.0, 1600.0), (1600.0, 1200.0)],
      };
      expect(boxes, hasLength(2));
      for (final (i, (width, height)) in expected.indexed) {
        expect(boxes[i].$1, closeTo(width, 0.1));
        expect(boxes[i].$2, closeTo(height, 0.1));
      }
      // Sobram a foto de trabalho, os arquivos usados para criá-la e o PDF.
      expect(
        File(path).parent.listSync().where((e) => e.path.endsWith('.jpg')),
        hasLength(2),
      );
    });
  }

  testWidgets('acima de 100 MP é recusada em tudo', (tester) async {
    final path = await _newPath('png');
    File(path).writeAsBytesSync(hugePng());
    Matcher tooLarge = isA<ScanImageRejected>().having(
      (f) => f.problem,
      'problem',
      ScanImageProblem.tooLarge,
    );

    expect(_err(await processor.inspect(path)), tooLarge);
    expect(_err(await processor.detectCorners(path)), tooLarge);
    expect(
      _err(await processor.preview(ScanPage(id: 1, path: path), maxSide: 100)),
      tooLarge,
    );
    final session = _ok(const ScanSession().add([ScanInput(path)]));
    expect(
      _err(
        await exporter.export(
          ScanExportRequest(
            session,
            format: ScanFormat.pdf,
            date: DateTime(2026, 12, 30),
          ),
        ),
      ),
      tooLarge,
    );
    expect(File(path).parent.listSync(), hasLength(1));
  });

  testWidgets('cancelar não deixa arquivo nem entrega a prévia', (
    tester,
  ) async {
    final path = await _photo();
    final folder = File(path).parent;
    final before = folder.listSync().length;
    final preview = ScanCancellation();
    final pending = processor.preview(
      ScanPage(id: 1, path: path),
      maxSide: 2048,
      cancellation: preview,
    );
    preview.cancel();
    expect(_err(await pending), isA<ScanCancelled>());

    final export = ScanCancellation();
    final session = _ok(
      const ScanSession().add([ScanInput(path), ScanInput(path)]),
    );
    final result = await exporter.export(
      ScanExportRequest(
        session,
        format: ScanFormat.pdf,
        date: DateTime(2026, 12, 30),
      ),
      onProgress: (progress) {
        if (progress case ScanProcessing(completed: 1)) export.cancel();
      },
      cancellation: export,
    );

    expect(_err(result), isA<ScanCancelled>());
    expect(folder.listSync(), hasLength(before));
  });
}
