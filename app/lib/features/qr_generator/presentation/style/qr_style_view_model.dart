import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../domain/logo_picker.dart';
import '../../domain/qr_style.dart';
import '../preview/appearance_actions.dart';

/// Os campos em que se escreve uma cor. Os três canais seguem a ordem de
/// [RgbChannel].
enum ColorField {
  hex,
  red,
  green,
  blue;

  /// `null` no HEX.
  RgbChannel? get channel => this == hex ? null : RgbChannel.values[index - 1];

  static ColorField of(RgbChannel channel) => values[channel.index + 1];
}

sealed class LogoState {
  const LogoState();
}

/// O logo, se houver, é o da aparência.
final class LogoIdle extends LogoState {
  const LogoIdle();
}

final class LogoPicking extends LogoState {
  const LogoPicking();
}

final class LogoDenied extends LogoState {
  const LogoDenied();
}

/// A imagem escolhida não serve. O logo anterior, se houver, continua.
final class LogoRejected extends LogoState {
  const LogoRejected();
}

class QrStyleViewModel extends ChangeNotifier {
  QrStyleViewModel(this._picker, {required this._style, required this._target});

  final LogoPicker _picker;

  QrStyle _style;
  QrStyleTarget _target;
  LogoState _logo = const LogoIdle();
  bool _disposed = false;

  /// O que a pessoa escreveu nos campos em que está mexendo, válido ou não.
  final _typed = <ColorField, String>{};

  /// Os campos inválidos de onde ela já saiu.
  final _left = <ColorField>{};

  QrStyle get style => _style;
  QrStyleTarget get target => _target;
  LogoState get logo => _logo;

  /// A cor em edição. Na aba Logo não há campo de cor.
  QrColor get color => _target == QrStyleTarget.background
      ? _style.backgroundColor
      : _style.codeColor;

  /// O que o campo deve mostrar.
  String text(ColorField field) =>
      _typed[field] ??
      switch (field) {
        ColorField.hex => color.hex,
        ColorField.red => '${color.red}',
        ColorField.green => '${color.green}',
        ColorField.blue => '${color.blue}',
      };

  /// O campo cujo erro deve ser mostrado agora. Um valor que mais digitação não
  /// conserta aparece na hora; os outros, quando a pessoa sai do campo.
  ColorField? get invalidField {
    for (final field in ColorField.values) {
      final typed = _typed[field];
      if (typed == null || _parse(field, typed) is Ok) continue;
      if (_left.contains(field) || !_isIncomplete(field, typed)) return field;
    }
    return null;
  }

  /// A cor que resulta de escrever [text] em [field].
  Result<QrColor> _parse(ColorField field, String typed) {
    final text = typed.trim();
    final channel = field.channel;
    if (channel == null) return QrColor.fromHex(text);
    final channels = ['${color.red}', '${color.green}', '${color.blue}'];
    channels[channel.index] = text;
    return QrColor.parseRgb(channels[0], channels[1], channels[2]);
  }

  /// Se ainda dá para completar o que foi escrito.
  bool _isIncomplete(ColorField field, String typed) {
    final text = typed.trim();
    if (field != ColorField.hex) return text.isEmpty;
    final digits = text.startsWith('#') ? text.substring(1) : text;
    return digits.length < 6 && QrColor.fromHex(digits.padRight(6, '0')) is Ok;
  }

  void select(QrStyleTarget target) {
    if (_disposed || target == _target) return;
    _target = target;
    _typed.clear();
    _left.clear();
    notifyListeners();
  }

  /// Só um valor válido muda a cor.
  void type(ColorField field, String text) {
    if (_disposed || text == this.text(field)) return;
    _typed[field] = text;
    if (_parse(field, text) case Ok(:final value)) {
      _apply(value);
      _left.remove(field);
      // O HEX válido vale pelos três canais, e um canal, pelo HEX.
      if (field == ColorField.hex) {
        _typed.removeWhere((other, _) => other != field);
        _left.clear();
      } else {
        _discard(ColorField.hex);
      }
    }
    notifyListeners();
  }

  /// A pessoa saiu do campo. Um valor válido passa ao formato padrão.
  void leave(ColorField field) {
    final typed = _typed[field];
    if (_disposed || typed == null) return;
    if (_parse(field, typed) is Ok) {
      _typed.remove(field);
    } else {
      _left.add(field);
    }
    notifyListeners();
  }

  /// O cursor de um canal.
  void slide(RgbChannel channel, int value) {
    if (_disposed) return;
    final channels = [color.red, color.green, color.blue];
    channels[channel.index] = value;
    if (QrColor.fromRgb(channels[0], channels[1], channels[2]) case Ok(
      value: final next,
    )) {
      _apply(next);
      _discard(ColorField.hex);
      _discard(ColorField.of(channel));
      notifyListeners();
    }
  }

  void _discard(ColorField field) {
    _typed.remove(field);
    _left.remove(field);
  }

  void _apply(QrColor value) {
    _style = _target == QrStyleTarget.background
        ? _style.withColors(background: value)
        : _style.withColors(code: value);
  }

  /// Abre a galeria. Ignora um segundo toque enquanto a primeira não termina.
  Future<void> pickLogo() async {
    if (_disposed || _logo is LogoPicking) return;
    _setLogo(const LogoPicking());
    var next = const LogoIdle() as LogoState;
    try {
      final result = await _picker.pick();
      if (_disposed) return;
      switch (result) {
        case Ok(value: LogoPicked(:final image)):
          final width = _style.logo?.widthFraction ?? QrLogo.maxWidthFraction;
          if (QrLogo.create(image, widthFraction: width) case Ok(
            :final value,
          )) {
            _style = _style.withLogo(value);
          }
        case Ok(value: LogoPickCancelled()):
          break;
        case Err(failure: LogoPermissionDenied()):
          next = const LogoDenied();
        case Err():
          next = const LogoRejected();
      }
    } finally {
      _setLogo(next);
    }
  }

  void removeLogo() {
    if (_disposed || _logo is LogoPicking) return;
    _style = _style.withLogo(null);
    _setLogo(const LogoIdle());
  }

  void _setLogo(LogoState state) {
    if (_disposed) return;
    _logo = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
