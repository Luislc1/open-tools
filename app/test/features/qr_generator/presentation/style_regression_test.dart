import 'package:app/features/qr_generator/data/export/qr_layout.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:app/features/qr_generator/presentation/preview/qr_preview.dart';
import 'package:app/features/qr_generator/presentation/preview/reading_notices.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/shared/widgets/notice.dart';
import 'package:app/features/qr_generator/presentation/preview/appearance_actions.dart';
import 'package:app/features/qr_generator/presentation/preview/reading_check.dart';
import 'package:app/features/qr_generator/presentation/style/qr_style_view_model.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/results.dart';

void main() {
  testWidgets('mudar só o fundo ou só o logo confere de novo', (tester) async {
    final check = FakeQrAppearanceCheck();
    final reading = ReadingCheck(check, () {});
    final matrix = fakeMatrix();
    ReadingRequest request(QrStyle style) =>
        ReadingRequest(payload: 'texto', matrix: matrix, style: style);
    Future<void> watch(QrStyle style) async {
      reading.watch(request(style));
      expect(reading.reading, QrReading.none);
      await tester.pump(ReadingCheck.delay);
      await tester.pump();
    }

    const plain = QrStyle();
    final yellow = plain.withColors(background: ok(QrColor.fromHex('#FFF4CC')));
    final logo = yellow.withLogo(ok(QrLogo.create(fakeLogoImage())));
    final other = yellow.withLogo(ok(QrLogo.create(fakeLogoImage())));

    for (final style in [plain, yellow, logo, other, yellow]) {
      await watch(style);
    }

    expect(check.requests, hasLength(5));
    reading.dispose();
  });

  test('o pedido de conferência não expõe o conteúdo', () {
    final request = ReadingRequest(
      payload: 'WIFI:S:casa;P:senha-ficticia;;',
      matrix: fakeMatrix(),
      style: const QrStyle(),
    );

    expect('$request', 'ReadingRequest');
  });

  test('o logo da prévia usa a área do arquivo exportado', () {
    for (var size = 21; size <= 177; size += 4) {
      for (var fraction = 0.01; fraction <= 0.25; fraction += 0.01) {
        expect(
          logoAreaModules(size, fraction),
          LogoArea(size, fraction).side,
          reason: '$size módulos, $fraction',
        );
      }
    }
  });

  test('o resultado da conferência é anunciado quando aparece', () {
    final l10n = lookupAppLocalizations(const Locale('pt'));
    for (final reading in [QrReading.readable, QrReading.unavailable]) {
      final notice = readingNotices(
        l10n,
        const QrStyle(),
        reading,
      ).whereType<Notice>().single;
      expect(notice.live, isTrue, reason: '$reading');
    }
  });

  test('o cursor desfaz o HEX que ficou inválido', () {
    final model = QrStyleViewModel(
      FakeLogoPicker(),
      style: const QrStyle(),
      target: QrStyleTarget.code,
    )..type(ColorField.hex, 'XY');

    model.slide(RgbChannel.red, 16);

    expect(model.invalidField, isNull);
    expect(model.text(ColorField.hex), '#100000');
    model.dispose();
  });
}
