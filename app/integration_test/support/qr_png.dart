import 'dart:io';
import 'dart:ui' as ui;

import 'package:qr/qr.dart';

/// Desenha o QR Code de [text], com margem de 4 módulos, sem depender da
/// exportação do app. [logo] cobre o centro com 25% da largura do código.
Future<void> writeQrPng(
  File file,
  String text, {
  ui.Color code = const ui.Color(0xFF000000),
  ui.Color background = const ui.Color(0xFFFFFFFF),
  bool logo = false,
}) async {
  final matrix = QrImage(
    QrCode(
      payload: QrPayload.fromString(text),
      errorCorrectLevel: QrErrorCorrectLevel.high,
    ),
  );
  const module = 10.0;
  const margin = 4 * module;
  final codeSide = matrix.moduleCount * module;
  final side = codeSide + 2 * margin;

  await _writePng(file, side.round(), (canvas) {
    canvas.drawColor(background, ui.BlendMode.src);
    final paint = ui.Paint()
      ..color = code
      ..isAntiAlias = false;
    for (var row = 0; row < matrix.moduleCount; row++) {
      for (var column = 0; column < matrix.moduleCount; column++) {
        if (!matrix.isDark(row, column)) continue;
        canvas.drawRect(
          ui.Rect.fromLTWH(
            margin + column * module,
            margin + row * module,
            module,
            module,
          ),
          paint,
        );
      }
    }
    if (!logo) return;
    final center = ui.Offset(side / 2, side / 2);
    final logoSide = codeSide * 0.25;
    canvas
      ..drawRect(
        ui.Rect.fromCenter(center: center, width: logoSide, height: logoSide),
        ui.Paint()..color = const ui.Color(0xFFD32F2F),
      )
      ..drawCircle(
        center,
        logoSide / 3,
        ui.Paint()..color = const ui.Color(0xFFFFC107),
      );
  });
}

/// Uma imagem válida, sem nenhum código.
Future<void> writeBlankPng(File file, {int side = 400}) =>
    _writePng(file, side, (canvas) {
      canvas.drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
    });

Future<void> _writePng(
  File file,
  int side,
  void Function(ui.Canvas canvas) draw,
) async {
  final recorder = ui.PictureRecorder();
  draw(ui.Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(side, side);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  await file.writeAsBytes(data!.buffer.asUint8List(), flush: true);
}
