/// Implementações em memória das interfaces do QR Code.
///
/// Cada uma guarda o que recebeu. Defina `failure` para a próxima chamada
/// devolver `Err` e, nas assíncronas, `gate` para segurar a resposta e testar
/// carregamento, toque duplo e `dispose`.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/domain/exported_files.dart';
import 'package:app/features/qr_generator/domain/file_sharer.dart';
import 'package:app/features/qr_generator/domain/history_repository.dart';
import 'package:app/features/qr_generator/domain/logo_picker.dart';
import 'package:app/features/qr_generator/domain/qr_appearance_check.dart';
import 'package:app/features/qr_generator/domain/qr_encoder.dart';
import 'package:app/features/qr_generator/domain/qr_exporter.dart';
import 'package:app/features/qr_generator/domain/qr_matrix.dart';
import 'package:app/features/qr_generator/domain/qr_readability_checker.dart';

/// Um padrão xadrez, que não é um QR Code de verdade.
QrMatrix fakeMatrix([int size = 21]) => QrMatrix(
  size: size,
  modules: [for (var i = 0; i < size * size; i++) i.isEven],
);

LogoImage fakeLogoImage() =>
    LogoImage(bytes: Uint8List.fromList([1, 2, 3]), format: LogoFormat.png);

class FakeQrEncoder implements QrEncoder {
  QrEncodingFailure? failure;
  final encoded = <QrContent>[];

  @override
  Result<QrMatrix> encode(QrContent content) {
    encoded.add(content);
    final failure = this.failure;
    return failure != null ? Err(failure) : Ok(fakeMatrix());
  }
}

typedef ExportRequest = ({
  QrMatrix matrix,
  QrStyle style,
  QrExportFormat format,
  int width,
});

class FakeQrExporter implements QrExporter {
  QrExportFailure? failure;
  Completer<void>? gate;
  Object? thrown;
  final requests = <ExportRequest>[];

  @override
  Future<Result<ExportedFile>> export({
    required QrMatrix matrix,
    required QrStyle style,
    required QrExportFormat format,
    required int width,
  }) async {
    requests.add((matrix: matrix, style: style, format: format, width: width));
    await gate?.future;
    if (thrown case final thrown?) throw thrown;
    final failure = this.failure;
    if (failure != null) return Err(failure);
    return Ok(
      ExportedFile(path: '/temporario/qr.${format.name}', format: format),
    );
  }
}

class FakeQrReadabilityChecker implements QrReadabilityChecker {
  bool readable = true;
  QrReadabilityFailure? failure;
  Completer<void>? gate;
  Object? thrown;
  final expectedTexts = <String>[];

  @override
  Future<Result<bool>> check({
    required ExportedFile image,
    required String expectedText,
  }) async {
    expectedTexts.add(expectedText);
    await gate?.future;
    if (thrown case final thrown?) throw thrown;
    final failure = this.failure;
    return failure != null ? Err(failure) : Ok(readable);
  }
}

class FakeLogoPicker implements LogoPicker {
  /// O que a pessoa "escolhe". `null` é desistir.
  LogoImage? image = fakeLogoImage();
  LogoPickFailure? failure;
  Completer<void>? gate;
  var calls = 0;

  @override
  Future<Result<LogoPick>> pick() async {
    calls++;
    await gate?.future;
    final failure = this.failure;
    if (failure != null) return Err(failure);
    final image = this.image;
    return Ok(image == null ? const LogoPickCancelled() : LogoPicked(image));
  }
}

class FakeExportedFiles implements ExportedFiles {
  /// Apagados na hora.
  final discarded = <String>[];

  /// Entregues a outro app, a apagar depois.
  final later = <String>[];

  @override
  Future<void> discard(ExportedFile file) async => discarded.add(file.path);

  @override
  void discardLater(ExportedFile file) => later.add(file.path);
}

class FakeFileSharer implements FileSharer {
  /// Lançado no lugar da resposta.
  Object? thrown;
  ShareOutcome outcome = ShareOutcome.completed;
  FileShareFailure? failure;
  Completer<void>? gate;
  final shared = <ExportedFile>[];

  @override
  Future<Result<ShareOutcome>> share(ExportedFile file) async {
    shared.add(file);
    await gate?.future;
    if (thrown case final thrown?) throw thrown;
    final failure = this.failure;
    return failure != null ? Err(failure) : Ok(outcome);
  }
}

class FakeHistoryRepository implements HistoryRepository {
  FakeHistoryRepository({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  /// Do mais novo para o mais antigo.
  final entries = <HistoryEntry>[];

  /// Devolvida por qualquer operação enquanto não for `null`.
  HistoryFailure? failure;
  Completer<void>? gate;
  var _nextId = 1;

  Future<Result<T>> _run<T>(T Function() action) async {
    await gate?.future;
    final failure = this.failure;
    return failure != null ? Err(failure) : Ok(action());
  }

  @override
  Future<Result<List<HistoryEntry>>> list({
    int limit = HistoryRepository.maxPageSize,
    HistoryEntry? after,
  }) {
    RangeError.checkValueInInterval(
      limit,
      1,
      HistoryRepository.maxPageSize,
      'limit',
    );
    // Como o contrato pede, os itens saem sem o logo.
    List<HistoryEntry> older() {
      if (after == null) return entries;
      final at = entries.indexWhere((entry) => entry.id == after.id);
      if (at >= 0) return entries.sublist(at + 1);
      return [
        for (final entry in entries)
          if (entry.createdAt.isBefore(after.createdAt)) entry,
      ];
    }

    return _run(
      () => List.unmodifiable([
        for (final entry in older().take(limit))
          HistoryEntry(
            id: entry.id,
            createdAt: entry.createdAt,
            content: entry.content,
            style: entry.style.withLogo(null),
          ),
      ]),
    );
  }

  @override
  Future<Result<QrLogo?>> loadLogo(String id) => _run(
    () => entries.where((entry) => entry.id == id).firstOrNull?.style.logo,
  );

  @override
  Future<Result<HistoryEntry?>> save({
    required HistoryContent content,
    required QrStyle style,
  }) => _run(() {
    final entry = HistoryEntry(
      id: '${_nextId++}',
      createdAt: _now(),
      content: content,
      style: style,
    );
    entries.insert(0, entry);
    return entry;
  });

  @override
  Future<Result<void>> delete(String id) =>
      _run(() => entries.removeWhere((entry) => entry.id == id));

  @override
  Future<Result<void>> clear() => _run(entries.clear);
}

class FakeQrAppearanceCheck implements QrAppearanceCheck {
  bool readable = true;
  bool unavailable = false;
  Completer<void>? gate;
  final requests = <({QrMatrix matrix, QrStyle style, String expectedText})>[];

  /// Quantas estão em andamento ao mesmo tempo, no máximo.
  var maxRunning = 0;
  var _running = 0;

  @override
  Future<Result<bool>> check({
    required QrMatrix matrix,
    required QrStyle style,
    required String expectedText,
  }) async {
    requests.add((matrix: matrix, style: style, expectedText: expectedText));
    final answer = readable;
    final failed = unavailable;
    _running++;
    if (_running > maxRunning) maxRunning = _running;
    await gate?.future;
    _running--;
    return failed ? const Err(ReadabilityUnavailable()) : Ok(answer);
  }
}
