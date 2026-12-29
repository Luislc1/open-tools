import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../domain/qr_content.dart';
import '../../domain/qr_encoder.dart';
import '../../domain/qr_matrix.dart';
import '../../domain/qr_style.dart';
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
    this._encoder, {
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

  /// Espera a digitação parar antes de gerar o código.
  static const previewDelay = Duration(milliseconds: 200);

  final QrEncoder _encoder;
  final Map<QrInput, String> _values;
  final _edited = <QrInput>{};
  final _left = <QrInput>{};
  final bool _passwordNotStored;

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

  String value(QrInput input) => _values[input]!;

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
    final failure = content.failure as QrContentFailure;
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
    return immediate || inputs.any(_left.contains) ? failure : null;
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
    _evaluate(now: true);
    notifyListeners();
  }

  void selectSecurity(WifiSecurity security) {
    if (_disposed || security == _security) return;
    _security = security;
    _evaluate(now: true);
    notifyListeners();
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

  /// Conteúdo inválido tira o código na hora. O válido é gerado depois de
  /// [previewDelay], ou já, se [now].
  void _evaluate({required bool now}) {
    _timer?.cancel();
    _content = _build();
    switch (_content) {
      case Err():
        _preview = const QrPreviewNone();
      case Ok(:final value):
        if (now) {
          _encode(value);
        } else {
          _timer = Timer(previewDelay, () {
            _encode(value);
            notifyListeners();
          });
        }
    }
  }

  void _flush() {
    final content = _content;
    if (!(_timer?.isActive ?? false) || content is! Ok<QrContent>) return;
    _timer!.cancel();
    _encode(content.value);
    notifyListeners();
  }

  void _encode(QrContent content) {
    _preview = switch (_encoder.encode(content)) {
      Ok(:final value) => QrPreviewReady(content, value),
      Err(:final failure) => switch (failure as QrEncodingFailure) {
        QrCapacityExceeded() => const QrPreviewOverCapacity(),
      },
    };
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
