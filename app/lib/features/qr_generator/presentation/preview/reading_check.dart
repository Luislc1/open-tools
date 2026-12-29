import 'dart:async';

import '../../../../core/result.dart';
import '../../domain/qr_appearance_check.dart';
import '../../domain/qr_matrix.dart';
import '../../domain/qr_style.dart';

/// O resultado da conferência do código que está na tela.
enum QrReading {
  /// Não há código, ou o resultado dele ainda não saiu.
  none,
  readable,
  unreadable,
  unavailable,
}

/// O código a conferir.
typedef ReadingRequest = ({String payload, QrMatrix matrix, QrStyle style});

/// Confere o código depois de uma pausa nas mudanças, uma conferência por vez,
/// e descarta o resultado de um código que já mudou.
class ReadingCheck {
  ReadingCheck(this._check, this._onResult);

  static const delay = Duration(milliseconds: 500);

  final QrAppearanceCheck _check;
  final void Function() _onResult;

  QrReading _reading = QrReading.none;
  ReadingRequest? _request;
  Timer? _timer;
  bool _running = false;
  bool _disposed = false;

  QrReading get reading => _reading;

  /// Informa o código que está na tela; `null` se não houver. Repetir o mesmo
  /// não faz nada. Ao mudar, o resultado anterior deixa de valer na hora.
  void watch(ReadingRequest? request) {
    if (_disposed || _isSame(request, _request)) return;
    _request = request;
    _reading = QrReading.none;
    _timer?.cancel();
    if (request != null) _timer = Timer(delay, _run);
  }

  static bool _isSame(ReadingRequest? a, ReadingRequest? b) {
    if (a == null || b == null) return a == b;
    return a.payload == b.payload &&
        a.style.codeColor == b.style.codeColor &&
        a.style.backgroundColor == b.style.backgroundColor &&
        identical(a.style.logo, b.style.logo);
  }

  Future<void> _run() async {
    final request = _request;
    // Com outra em andamento, o fim dela chama esta.
    if (_running || request == null) return;
    _running = true;
    final Result<bool> result;
    try {
      result = await _check.check(
        matrix: request.matrix,
        style: request.style,
        expectedText: request.payload,
      );
    } finally {
      _running = false;
    }
    if (_disposed) return;
    if (!identical(request, _request)) {
      // Se a pausa da mudança nova ainda corre, ela mesma dispara.
      if (!(_timer?.isActive ?? false)) unawaited(_run());
      return;
    }
    _reading = switch (result) {
      Ok(value: true) => QrReading.readable,
      Ok(value: false) => QrReading.unreadable,
      Err() => QrReading.unavailable,
    };
    _onResult();
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }
}
