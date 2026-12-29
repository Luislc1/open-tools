import '../../../core/failure.dart';
import '../../../core/result.dart';

enum RgbChannel { red, green, blue }

sealed class QrColorFailure extends Failure {
  const QrColorFailure();
}

final class InvalidHexColor extends QrColorFailure {
  const InvalidHexColor();
}

/// Canal vazio, com algo que não é número ou fora de 0 a 255.
final class InvalidRgbChannel extends QrColorFailure {
  const InvalidRgbChannel(this.channel);

  /// O primeiro canal com problema.
  final RgbChannel channel;
}

/// Cor opaca do código ou do fundo.
final class QrColor {
  const QrColor._(this.value);

  static const black = QrColor._(0x000000);
  static const white = QrColor._(0xFFFFFF);

  /// `0xRRGGBB`.
  final int value;

  int get red => value >> 16;
  int get green => (value >> 8) & 0xFF;
  int get blue => value & 0xFF;

  /// `#RRGGBB`, em maiúsculas.
  String get hex => '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// Os três canais, como `26, 63, 212`.
  String get rgb => '$red, $green, $blue';

  static final _hex = RegExp(r'^#?([0-9a-fA-F]{6})$');
  static final _channel = RegExp(r'^[0-9]{1,3}$');

  /// `#RRGGBB`, com ou sem `#`, em qualquer caixa. Nada é corrigido.
  static Result<QrColor> fromHex(String input) {
    final match = _hex.firstMatch(input);
    if (match == null) return const Err(InvalidHexColor());
    return Ok(QrColor._(int.parse(match[1]!, radix: 16)));
  }

  /// A partir do que foi digitado nos campos R, G e B.
  static Result<QrColor> parseRgb(String red, String green, String blue) {
    int read(String text) => _channel.hasMatch(text) ? int.parse(text) : -1;
    return fromRgb(read(red), read(green), read(blue));
  }

  static Result<QrColor> fromRgb(int red, int green, int blue) {
    final channels = [red, green, blue];
    for (final channel in RgbChannel.values) {
      final level = channels[channel.index];
      if (level < 0 || level > 255) return Err(InvalidRgbChannel(channel));
    }
    return Ok(QrColor._(red << 16 | green << 8 | blue));
  }

  @override
  bool operator ==(Object other) => other is QrColor && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'QrColor($hex)';
}
