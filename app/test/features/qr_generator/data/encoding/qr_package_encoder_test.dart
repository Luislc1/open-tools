import 'dart:convert';

import 'package:app/features/qr_generator/data/encoding/qr_package_encoder.dart';
import 'package:app/features/qr_generator/domain/qr_content.dart';
import 'package:app/features/qr_generator/domain/qr_encoder.dart';
import 'package:app/features/qr_generator/domain/qr_matrix.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/results.dart';
import 'small_qr_reader.dart';

void main() {
  const encoder = QrPackageEncoder();

  QrContent text(String value) => ok(TextContent.create(value));
  QrMatrix encode(String value) => ok(encoder.encode(text(value)));

  group('matriz conferida por um leitor próprio do teste', () {
    test('versão 1: correção alta, bytes UTF-8 e sem ECI', () {
      final read = readSmallQr(encode('é😀'));

      expect(read.errorCorrection, ecHigh);
      expect(read.mode, modeByte);
      expect(read.data, utf8.encode('é😀'));
    });

    test('acento Latin-1 também vai em UTF-8', () {
      final read = readSmallQr(encode('ação'));

      expect(read.mode, modeByte);
      expect(read.data, utf8.encode('ação'));
    });

    test('versão 2', () {
      final read = readSmallQr(encode('olá, mundo!'));

      expect(read.version, 2);
      expect(read.errorCorrection, ecHigh);
      expect(utf8.decode(read.data), 'olá, mundo!');
    });

    test('só dígitos e alfanumérico usam os modos compactos', () {
      expect(readSmallQr(encode('0123456789')).mode, modeNumeric);
      expect(readSmallQr(encode('OPEN TOOL')).mode, modeAlphanumeric);
    });
  });

  test('tem os três localizadores', () {
    final matrix = encode('open tool');

    final end = matrix.size - 7;
    for (final (row, column) in [(0, 0), (0, end), (end, 0)]) {
      for (var y = 0; y < 7; y++) {
        for (var x = 0; x < 7; x++) {
          final ring = [x, y, 6 - x, 6 - y].reduce((a, b) => a < b ? a : b);
          expect(matrix.isDark(row + y, column + x), ring != 1);
        }
      }
    }
  });

  test('usa a menor versão em que cabe', () {
    expect(encode('a' * 7).size, 21);
    expect(encode('a' * 8).size, 25);
  });

  group('capacidade da versão 40 com correção alta', () {
    for (final (name, fits, over) in [
      ('bytes', 'a' * 1273, 'a' * 1274),
      ('dígitos', '7' * 3057, '7' * 3058),
      ('alfanumérico', 'A' * 1852, 'A' * 1853),
      ('acentos, 2 bytes cada', '${'é' * 636}a', 'é' * 637),
      ('emojis, 4 bytes cada', '${'😀' * 318}a', '${'😀' * 318}ab'),
    ]) {
      test(name, () {
        expect(encode(fits).size, 177);
        expect(err(encoder.encode(text(over))), isA<QrCapacityExceeded>());
      });
    }

    test('texto enorme é recusado sem ser convertido', () {
      final huge = text('a' * 20000000);
      final watch = Stopwatch()..start();

      expect(err(encoder.encode(huge)), isA<QrCapacityExceeded>());
      expect(watch.elapsedMilliseconds, lessThan(50));
    });
  });
}
