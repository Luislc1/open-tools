import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../domain/history_entry.dart';
import '../../domain/qr_appearance_check.dart';
import '../../domain/qr_encoder.dart';
import '../../domain/qr_matrix.dart';
import '../preview/reading_check.dart';
import 'qr_form_values.dart';

/// Os campos de texto do formulário.
enum QrInput { ssid, password, link, text, contactName, phone, email }

sealed class QrPreviewState {
  const QrPreviewState();
}

/// Não há código: o conteúdo ainda não é válido.
final class QrPreviewNone extends QrPreviewState {
  const QrPreviewNone();
}

final class QrPreviewReady extends QrPreviewState {
  const QrPreviewReady(this.content, this.matrix);

  final QrContent content;
  final QrMatrix matrix;
}

/// O conteúdo é válido, mas não cabe em um código.
final class QrPreviewOverCapacity extends QrPreviewState {
  const QrPreviewOverCapacity();
}

/// O que o formulário entrega a quem o usa.
final class QrFormResult {
  const QrFormResult(this.content, this.matrix, this.style);

  final QrContent content;
  final QrMatrix matrix;
  final QrStyle style;
}

class QrFormViewModel extends ChangeNotifier {
  QrFormViewModel(
    this._encoder,
    QrAppearanceCheck check, {
    QrFormValues initialValues = const QrFormValues(),
    QrStyle initialStyle = const QrStyle(),
  }) : _type = initialValues.type,
       _security = initialValues.security,
       _passwordNotStored = initialValues.passwordNotStored,
       _style = initialStyle,
       _values = {
         QrInput.ssid: initialValues.ssid,
         QrInput.password: '',
         QrInput.link: initialValues.link,
         QrInput.text: initialValues.text,
         QrInput.contactName: initialValues.contactName,
         QrInput.phone: initialValues.phone,
         QrInput.email: initialValues.email,
       } {
    _reading = ReadingCheck(check, notifyListeners);
    // O que já vem preenchido é conferido como se a pessoa tivesse passado por
    // ali.
    for (final MapEntry(:key, :value) in _values.entries) {
      if (value.isNotEmpty) {
        _edited.add(key);
        _left.add(key);
      }
    }
    _evaluate(now: true);
  }

  /// Espera antes de gerar o código. Conta da primeira letra ainda não gerada e
  /// não recomeça a cada tecla, para a prévia não parar durante a digitação.
  static const previewDelay = Duration(milliseconds: 200);

  final QrEncoder _encoder;
  final Map<QrInput, String> _values;
  final _edited = <QrInput>{};
  final _left = <QrInput>{};
  final bool _passwordNotStored;
  late final ReadingCheck _reading;

  QrFormType _type;
  WifiSecurity _security;
  QrStyle _style;
  late Result<QrContent> _content;
  QrPreviewState _preview = const QrPreviewNone();
  Timer? _timer;
  bool _busy = false;
  bool _disposed = false;

  QrFormType get type => _type;
  WifiSecurity get security => _security;
  QrStyle get style => _style;
  QrPreviewState get preview => _preview;
  bool get passwordNotStored => _passwordNotStored;

  /// A conferência de leitura do código que está na tela.
  QrReading get reading => _reading.reading;

  String value(QrInput input) => _values[input]!;

  /// O que está na tela leva, ou pode levar, a senha de uma rede.
  bool get sensitive {
    // A senha digitada conta mesmo antes de haver um código.
    if (_type == QrFormType.wifi) {
      return result != null || value(QrInput.password).isNotEmpty;
    }
    return switch (_content) {
      Ok(:final value) => isSensitive(value),
      // Recusado, mas escrito nos campos.
      Err() => carriesWifiPassword(
        switch (_type) {
          QrFormType.link => [QrInput.link],
          QrFormType.text => [QrInput.text],
          QrFormType.contact => [
            QrInput.contactName,
            QrInput.phone,
            QrInput.email,
          ],
          QrFormType.wifi => <QrInput>[],
        }.map(value).join('\n'),
      ),
    };
  }

  QrFormResult? get result => switch (_preview) {
    QrPreviewReady(:final content, :final matrix) => QrFormResult(
      content,
      matrix,
      _style,
    ),
    QrPreviewNone() || QrPreviewOverCapacity() => null,
  };

  /// A recusa que a tela deve explicar agora. Um erro que mais digitação não
  /// resolve aparece na hora; os outros, quando a pessoa sai do campo.
  QrContentFailure? get visibleFailure {
    final content = _content;
    if (content is! Err<QrContent>) return null;
    for (final failure in [
      content.failure as QrContentFailure,
      ..._failuresOfSingleFields(),
    ]) {
      if (_isVisible(failure)) return failure;
    }
    return null;
  }

  /// O domínio aponta só a primeira recusa. Para um campo ainda em digitação
  /// não esconder o erro de outro, cada um é conferido também sozinho, com os
  /// demais preenchidos por um valor válido.
  Iterable<QrContentFailure> _failuresOfSingleFields() sync* {
    switch (_type) {
      case QrFormType.contact:
        if (ContactContent.create(name: 'x', phone: value(QrInput.phone))
            case Err(failure: final ContactInvalidPhone failure)) {
          yield failure;
        }
        if (ContactContent.create(name: 'x', email: value(QrInput.email))
            case Err(failure: final ContactInvalidEmail failure)) {
          yield failure;
        }
      case QrFormType.wifi:
        if (WifiContent.create(
              ssid: 'x',
              security: _security,
              password: value(QrInput.password),
            )
            case Err(:final failure)) {
          yield failure as QrContentFailure;
        }
      case QrFormType.link || QrFormType.text:
        break;
    }
  }

  bool _isVisible(QrContentFailure failure) {
    final immediate = switch (failure) {
      LinkHasSpace() ||
      LinkHasHiddenCharacter() ||
      LinkHasUserInfo() ||
      LinkUnsupportedScheme() ||
      WifiNameTooLong() ||
      WpaPasswordTooLong() ||
      WpaKeyNotHexadecimal() => true,
      LinkEmpty() ||
      LinkInvalidDomain() ||
      TextEmpty() ||
      WifiNameEmpty() ||
      WifiPasswordEmpty() ||
      WpaPasswordTooShort() ||
      ContactNameEmpty() ||
      ContactWithoutPhoneOrEmail() ||
      ContactInvalidPhone() ||
      ContactInvalidEmail() => false,
    };
    final inputs = switch (failure.field) {
      QrField.linkAddress => const [QrInput.link],
      QrField.text => const [QrInput.text],
      QrField.wifiName => const [QrInput.ssid],
      QrField.wifiPassword => const [QrInput.password],
      QrField.contactName => const [QrInput.contactName],
      QrField.contactPhoneOrEmail => const [QrInput.phone, QrInput.email],
      QrField.contactPhone => const [QrInput.phone],
      QrField.contactEmail => const [QrInput.email],
    };
    return immediate || inputs.any(_left.contains);
  }

  void edit(QrInput input, String value) {
    if (_disposed || _values[input] == value) return;
    _values[input] = value;
    _edited.add(input);
    _evaluate(now: false);
    notifyListeners();
  }

  /// A pessoa saiu do campo. Sem ter escrito nada nele, não há o que acusar.
  void leave(QrInput input) {
    if (_disposed || !_edited.contains(input) || !_left.add(input)) return;
    notifyListeners();
  }

  void selectType(QrFormType type) {
    if (_disposed || type == _type) return;
    _type = type;
    try {
      _evaluate(now: true);
    } finally {
      notifyListeners();
    }
  }

  void selectSecurity(WifiSecurity security) {
    if (_disposed || security == _security) return;
    _security = security;
    try {
      _evaluate(now: true);
    } finally {
      notifyListeners();
    }
  }

  /// Entrega o código do que está escrito agora. Ignora um segundo toque
  /// enquanto [action] não termina.
  Future<void> export(Future<void> Function(QrFormResult) action) async {
    if (_busy || _disposed) return;
    _flush();
    final current = result;
    if (current == null) return;
    _busy = true;
    try {
      await action(current);
    } finally {
      _busy = false;
    }
  }

  /// Aplica a aparência que [action] devolver.
  Future<void> customize(
    Future<QrStyle?> Function(QrStyle, QrFormResult?) action,
  ) async {
    if (_busy || _disposed) return;
    _flush();
    _busy = true;
    try {
      final style = await action(_style, result);
      if (style == null || _disposed) return;
      _style = style;
      _watchReading();
      notifyListeners();
    } finally {
      _busy = false;
    }
  }

  Result<QrContent> _build() => switch (_type) {
    QrFormType.wifi => WifiContent.create(
      ssid: value(QrInput.ssid),
      security: _security,
      password: value(QrInput.password),
    ),
    QrFormType.link => LinkContent.create(value(QrInput.link)),
    QrFormType.text => TextContent.create(value(QrInput.text)),
    QrFormType.contact => ContactContent.create(
      name: value(QrInput.contactName),
      phone: value(QrInput.phone),
      email: value(QrInput.email),
    ),
  };

  /// Conteúdo inválido tira o código na hora. O válido é gerado em até
  /// [previewDelay], ou já, se [now].
  void _evaluate({required bool now}) {
    _content = _build();
    switch (_content) {
      case Err():
        _timer?.cancel();
        _preview = const QrPreviewNone();
        _watchReading();
      case Ok():
        if (now) {
          _encodeCurrent();
        } else if (!(_timer?.isActive ?? false)) {
          _timer = Timer(previewDelay, () {
            try {
              _encodeCurrent();
            } finally {
              notifyListeners();
            }
          });
        }
    }
  }

  /// Gera já o código que estiver esperando o prazo.
  void _flush() {
    if (!(_timer?.isActive ?? false)) return;
    try {
      _encodeCurrent();
    } finally {
      notifyListeners();
    }
  }

  void _encodeCurrent() {
    _timer?.cancel();
    // Sai antes de codificar: se isso falhar, o código antigo não fica para ser
    // exportado.
    _preview = const QrPreviewNone();
    final content = _content;
    if (content is! Ok<QrContent>) return;
    _preview = switch (_encoder.encode(content.value)) {
      Ok(:final value) => QrPreviewReady(content.value, value),
      Err(:final failure) => switch (failure as QrEncodingFailure) {
        QrCapacityExceeded() => const QrPreviewOverCapacity(),
      },
    };
    _watchReading();
  }

  void _watchReading() => _reading.watch(switch (_preview) {
    QrPreviewReady(:final content, :final matrix) => ReadingRequest(
      payload: content.payload,
      matrix: matrix,
      style: _style,
    ),
    QrPreviewNone() || QrPreviewOverCapacity() => null,
  });

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _reading.dispose();
    super.dispose();
  }
}
