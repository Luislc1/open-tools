import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../../../core/sharing/exported_files.dart';
import '../../../../core/sharing/file_sharer.dart';
import '../../../../shared/theme/tokens.dart';
import '../../domain/qr_appearance_check.dart';
import '../../domain/qr_exporter.dart';
import '../../domain/qr_readability_checker.dart';
import '../form/qr_form_view_model.dart';

/// As larguras oferecidas, em pixels, e o maior tamanho impresso nítido, em cm.
const exportWidths = {512: 4, 1024: 8, 2048: 17, 4096: 34};

enum ExportFailure { outOfSpace, invalidLogo, write, share }

sealed class ExportState {
  const ExportState();
}

final class ExportIdle extends ExportState {
  const ExportIdle();
}

/// Criando e conferindo o arquivo. [slow] depois de 300 ms, para o andamento
/// não piscar.
final class ExportPreparing extends ExportState {
  const ExportPreparing({this.slow = false});

  final bool slow;
}

/// A conferência não leu o arquivo: só segue com uma escolha explícita.
final class ExportUnreadable extends ExportState {
  const ExportUnreadable(this.file);

  final ExportedFile file;
}

/// A folha do iOS está aberta.
final class ExportSharing extends ExportState {
  const ExportSharing();
}

final class ExportDone extends ExportState {
  const ExportDone();
}

final class ExportFailed extends ExportState {
  const ExportFailed(this.failure);

  final ExportFailure failure;
}

class ExportViewModel extends ChangeNotifier {
  ExportViewModel({
    required this.data,
    required this._exporter,
    required this._checker,
    required this._appearance,
    required this._sharer,
    required this._files,
    this._onExported,
  });

  /// Antes disso, nenhum andamento aparece.
  static const progressDelay = Duration(milliseconds: 300);

  /// Pode trazer a senha do Wi-Fi: nunca vai para log.
  final QrFormResult data;

  final QrExporter _exporter;
  final QrReadabilityChecker _checker;
  final QrAppearanceCheck _appearance;
  final FileSharer _sharer;
  final ExportedFiles _files;
  final Future<bool> Function()? _onExported;

  QrExportFormat _format = QrExportFormat.png;
  int _width = 1024;
  ExportState _state = const ExportIdle();
  bool _readingUnavailable = false;
  bool _historyFailed = false;
  bool _disposed = false;
  Timer? _progress;
  Timer? _done;

  QrExportFormat get format => _format;
  int get width => _width;
  ExportState get state => _state;

  /// Não deu para conferir a leitura do último arquivo.
  bool get readingUnavailable => _readingUnavailable;

  /// O arquivo saiu, mas o código não ficou no histórico.
  bool get historyFailed => _historyFailed;

  bool get busy => _state is ExportPreparing || _state is ExportSharing;

  void selectFormat(QrExportFormat format) {
    if (busy || format == _format) return;
    _format = format;
    _reset();
  }

  void selectWidth(int width) {
    if (busy || width == _width) return;
    _width = width;
    _reset();
  }

  /// Uma escolha nova descarta o arquivo que esperava a decisão e o aviso.
  void _reset() {
    final state = _state;
    if (state is ExportUnreadable) unawaited(_files.discard(state.file.path));
    _done?.cancel();
    _readingUnavailable = false;
    _historyFailed = false;
    _set(const ExportIdle());
  }

  Future<void> export() async {
    if (_disposed || busy || _state is ExportDone) return;
    final previous = _state;
    if (previous is ExportUnreadable) return;
    _readingUnavailable = false;
    _historyFailed = false;
    _set(const ExportPreparing());
    _progress = Timer(progressDelay, () {
      if (_state is ExportPreparing) _set(const ExportPreparing(slow: true));
    });

    final file = await _create();
    if (file == null) return;
    try {
      // Voltar cancela: o estado fica em preparação, e o `finally` apaga.
      if (_disposed) return;

      final readable = await _read(file);
      if (_disposed) return;
      switch (readable) {
        case Ok(value: false):
          _progress?.cancel();
          _set(ExportUnreadable(file));
        case Ok():
          await _share(file);
        case Err():
          _readingUnavailable = true;
          await _share(file);
      }
    } finally {
      // Voltou, ou algo lançou no meio: o arquivo não sobra, e a tela, se ainda
      // existir, não fica presa.
      if (_state is ExportPreparing) {
        _fail(ExportFailure.write);
        await _files.discard(file.path);
      }
    }
  }

  /// O arquivo novo, ou `null` se não deu para criar.
  Future<ExportedFile?> _create() async {
    Result<ExportedFile>? exported;
    try {
      exported = await _exporter.export(
        matrix: data.matrix,
        style: data.style,
        format: _format,
        width: _width,
      );
    } finally {
      if (exported == null) _fail(ExportFailure.write);
    }
    switch (exported) {
      case Ok(:final value):
        return value;
      case Err(:final failure):
        _fail(switch (failure as QrExportFailure) {
          ExportOutOfSpace() => ExportFailure.outOfSpace,
          ExportInvalidLogo() => ExportFailure.invalidLogo,
          ExportWriteFailed() => ExportFailure.write,
        });
        return null;
    }
  }

  /// O detector só lê PNG: para o SVG, confere um PNG com a mesma aparência.
  Future<Result<bool>> _read(ExportedFile file) => switch (file.format) {
    QrExportFormat.png => _checker.check(
      image: file,
      expectedText: data.content.payload,
    ),
    QrExportFormat.svg => _appearance.check(
      matrix: data.matrix,
      style: data.style,
      expectedText: data.content.payload,
    ),
  };

  /// A escolha explícita de exportar um código que a conferência não leu.
  Future<void> exportAnyway() async {
    final state = _state;
    if (_disposed || state is! ExportUnreadable) return;
    await _share(state.file);
  }

  Future<void> _share(ExportedFile file) async {
    _progress?.cancel();
    _set(const ExportSharing());
    Result<ShareOutcome>? shared;
    try {
      shared = await _sharer.share([
        SharedFile(
          path: file.path,
          mimeType: switch (file.format) {
            QrExportFormat.png => 'image/png',
            QrExportFormat.svg => 'image/svg+xml',
          },
        ),
      ]);
    } finally {
      // Também se o compartilhamento lançar. A tela muda antes de apagar, e o
      // arquivo só é apagado agora: com a folha aberta, ele está em uso.
      switch (shared) {
        case Ok(value: ShareOutcome.completed):
          _set(const ExportDone());
          if (!_disposed) {
            _done = Timer(AppMotion.doneHold, () => _set(const ExportIdle()));
          }
          _files.discardLater(file.path);
        case Ok(value: ShareOutcome.cancelled):
          _set(const ExportIdle());
          await _files.discard(file.path);
        case Err() || null:
          _fail(ExportFailure.share);
          await _files.discard(file.path);
      }
    }
    if (shared case Ok(value: ShareOutcome.completed)) {
      // Falhar aqui não desfaz a exportação.
      final saved = await _onExported?.call();
      if (saved == false && !_disposed) {
        _historyFailed = true;
        notifyListeners();
      }
    }
  }

  void _fail(ExportFailure failure) {
    _progress?.cancel();
    _set(ExportFailed(failure));
  }

  void _set(ExportState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    final state = _state;
    if (state is ExportUnreadable) unawaited(_files.discard(state.file.path));
    _disposed = true;
    _progress?.cancel();
    _done?.cancel();
    super.dispose();
  }
}
