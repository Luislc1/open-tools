import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/photos/photo_picker.dart';
import '../../../../core/result.dart';
import '../../domain/page_processor.dart';
import 'import_result.dart';

sealed class ImportState {
  const ImportState();
}

/// O seletor do iOS está aberto ou ainda está copiando.
final class ImportPicking extends ImportState {
  const ImportPicking({this.copied});

  /// De 0 a 1, quando as fotos já estão sendo copiadas.
  final double? copied;
}

/// Procurando a folha em cada foto.
final class ImportReading extends ImportState {
  const ImportReading(this.count);

  final int count;
}

/// O seletor falhou.
final class ImportFailed extends ImportState {
  const ImportFailed(this.failure);

  final PickFailure failure;
}

/// Nenhuma foto entrou e não há páginas para onde voltar.
final class ImportNothing extends ImportState {
  const ImportNothing({this.refusals = const [], this.remainingAtLimit});

  final List<ImportRefusal> refusals;
  final int? remainingAtLimit;
}

/// A tela deve fechar com o que [ImportViewModel.takeResult] devolver.
final class ImportDone extends ImportState {
  const ImportDone();
}

/// Escolhe fotos, confere cada uma e procura a folha.
class ImportViewModel extends ChangeNotifier {
  ImportViewModel({
    required this._picker,
    required this._processor,
    required this.pageCount,
  });

  final PhotoPicker _picker;
  final PageProcessor _processor;

  /// Quantas páginas a sessão já tem.
  final int pageCount;

  ImportState _state = const ImportPicking();
  ImportResult? _result;
  PhotoSource? _lastSource;

  /// A tela "Nenhuma foto entrou", para onde se volta ao desistir do seletor
  /// aberto a partir dela.
  ImportNothing? _nothing;
  final _cancellation = ScanCancellation();
  bool _running = false;
  bool _disposed = false;

  ImportState get state => _state;

  /// Entrega o resultado de [ImportDone]: a partir daqui as cópias são de quem
  /// chamou. Sem valor, a pessoa desistiu.
  ImportResult? takeResult() {
    final result = _result;
    _result = null;
    return result;
  }

  /// Repete a última origem tentada.
  Future<void> retry() async {
    if (_lastSource case final source?) await run(source);
  }

  Future<void> run(PhotoSource source) async {
    if (_running || _disposed) return;
    _running = true;
    _lastSource = source;
    try {
      await _run(source);
    } finally {
      _running = false;
    }
  }

  Future<void> _run(PhotoSource source) async {
    final remaining = ScanSession.maxPages - pageCount;
    if (remaining <= 0) return _end(remainingAtLimit: 0);
    _set(const ImportPicking());
    final picked = await _picker.pickImages(
      source,
      onProgress: (completed, total) =>
          _set(ImportPicking(copied: completed / total)),
      cancellation: PickCancellation(
        isCancelled: () => _cancellation.isCancelled,
        whenCancelled: _cancellation.whenCancelled,
      ),
    );
    final List<PickedCopy> copies;
    switch (picked) {
      case Ok(:final value):
        copies = value;
      case Err(:final failure):
        final pick = failure is PickFailure ? failure : const PickFailed();
        // Desistir não é erro.
        return pick is PickCancelled ? _giveUp() : _set(ImportFailed(pick));
    }
    // Só os caminhos: o nome do arquivo não é usado.
    final paths = [for (final copy in copies) copy.path];
    if (_disposed) return _picker.discard(paths);
    if (paths.isEmpty) return _giveUp();
    if (paths.length > remaining) {
      await _picker.discard(paths);
      return _end(remainingAtLimit: remaining);
    }
    _set(ImportReading(paths.length));
    final photos = <ImportedPhoto>[];
    final refusals = <ImportRefusal>[];
    for (final (index, path) in paths.indexed) {
      final read = await _read(path);
      // A pessoa saiu: nenhuma cópia fica, nem as já aceitas.
      if (_disposed) return _picker.discard(paths);
      switch (read) {
        case Ok(:final value):
          photos.add(ImportedPhoto(value));
        case Err(:final failure):
          refusals.add(
            ImportRefusal(
              photoNumber: index + 1,
              failure: failure is ScanFailure
                  ? failure
                  : const ScanOperationFailed(),
            ),
          );
          await _picker.discard([path]);
          if (_disposed) return _picker.discard(paths);
      }
    }
    _end(photos: photos, refusals: refusals);
  }

  /// Só a desistência da primeira escolha fecha a tela.
  void _giveUp() => _set(_nothing ?? const ImportDone());

  /// Confere a foto e procura a folha.
  Future<Result<ScanInput>> _read(String path) async {
    if (await _processor.inspect(path) case Err(:final failure)) {
      return Err(failure);
    }
    if (_disposed) return const Err(ScanCancelled());
    final detected = await _processor.detectCorners(
      path,
      cancellation: _cancellation,
    );
    return switch (detected) {
      Ok(:final value) => Ok(ScanInput(path, corners: value)),
      // A foto abre, só a procura falhou: ela entra inteira, para a pessoa
      // ajustar os cantos.
      Err(failure: ScanOperationFailed()) => Ok(ScanInput(path)),
      Err(:final failure) => Err(failure),
    };
  }

  void _end({
    List<ImportedPhoto> photos = const [],
    List<ImportRefusal> refusals = const [],
    int? remainingAtLimit,
  }) {
    if (_disposed) return;
    if (photos.isEmpty && pageCount == 0) {
      return _set(
        _nothing = ImportNothing(
          refusals: List.unmodifiable(refusals),
          remainingAtLimit: remainingAtLimit,
        ),
      );
    }
    _result = ImportResult(
      photos: List.unmodifiable(photos),
      refusals: List.unmodifiable(refusals),
      remainingAtLimit: remainingAtLimit,
    );
    _set(const ImportDone());
  }

  /// Na tela "Nenhuma foto entrou", a pessoa escolheu fotografar.
  void takePhotoInstead() {
    if (_state case ImportNothing(:final refusals)) {
      _result = ImportResult(refusals: refusals, takePhoto: true);
      _set(const ImportDone());
    }
  }

  void _set(ImportState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancellation.cancel();
    final abandoned = _result?.photos;
    if (abandoned != null && abandoned.isNotEmpty) {
      unawaited(
        _picker.discard([for (final photo in abandoned) photo.input.path]),
      );
    }
    super.dispose();
  }
}
