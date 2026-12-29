import 'dart:convert';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import 'qr_content.dart';
import 'qr_style.dart';
import 'visible_text.dart';

export 'qr_content.dart';
export 'qr_style.dart';

/// O conteúdo pode trazer a senha de uma rede Wi-Fi: não é guardado.
final class TextNotStorable extends Failure {
  const TextNotStorable();
}

/// Se a tela que mostra [content] deve ser coberta quando o app sai da frente:
/// toda rede Wi-Fi e o que o histórico recusa por poder levar a senha de uma.
bool isSensitive(QrContent content) =>
    content is WifiContent || HistoryContent.from(content) == null;

/// O mesmo para um texto que ainda não é um conteúdo válido, como um endereço
/// recusado.
bool carriesWifiPassword(String text) => _carriesWifiPassword(text);

/// O que o histórico guarda. Não há onde colocar uma senha de Wi-Fi: para
/// reabrir uma rede, o app pede a senha de novo.
sealed class HistoryContent {
  const HistoryContent();

  /// `null` quando o conteúdo não se guarda: um texto livre que começa com
  /// `WIFI:`, ou um texto, link ou contato que traga uma rede com senha.
  static HistoryContent? from(QrContent content) => switch (content) {
    LinkContent() =>
      _carriesWifiPassword(content.address) ? null : HistoryLink._(content),
    TextContent() => HistoryText._of(content),
    ContactContent() =>
      _carriesWifiPassword(
            [content.name, content.phone, content.email].join('\n'),
          )
          ? null
          : HistoryContact._(content),
    WifiContent(:final ssid, :final security) => HistoryWifi._(ssid, security),
  };

  String get title;
}

// Reconhece a rede no formato `WIFI:`, em qualquer posição, quando há um campo
// `P:` depois. Limite: uma senha escrita em texto livre, como `senha: 1234`,
// não tem formato e nenhum filtro a reconhece; ela é guardada como digitada.
final _wifiMark = RegExp(r'wifi\s*:', caseSensitive: false);
final _passwordField = RegExp(
  r'(?:^|[^\p{L}\p{N}])p\s*:',
  caseSensitive: false,
  unicode: true,
);
// Invisíveis no meio das letras. Tabulação e quebra de linha separam campos.
final _invisible = RegExp(
  r'(?![\t\n\r])[\p{Cc}\p{Cf}\p{Default_Ignorable_Code_Point}\u2800]',
  unicode: true,
);
final _fullWidth = RegExp(r'[\uFF01-\uFF5E]');
final _percentBytes = RegExp('(?:%[0-9a-fA-F]{2})+');

/// Um link pode levar os dois pontos como `%3A`, e ser codificado de novo,
/// como em `%253A`. Três rodadas bastam para o que se vê na prática.
String _decodePercent(String text) {
  var decoded = text;
  for (var round = 0; round < 3; round++) {
    final next = decoded.replaceAllMapped(_percentBytes, (match) {
      // Lido uma vez: cada `match[0]` copia o trecho inteiro.
      final run = match[0]!;
      return utf8.decode([
        for (var i = 1; i < run.length; i += 3)
          int.parse(run.substring(i, i + 2), radix: 16),
      ], allowMalformed: true);
    });
    if (next == decoded) break;
    decoded = next;
  }
  return decoded;
}

bool _carriesWifiPassword(String text) {
  final plain = _decodePercent(text)
      .replaceAll(_invisible, '')
      // Letras e sinais de largura total viram os comuns.
      .replaceAllMapped(
        _fullWidth,
        (match) => String.fromCharCode(match[0]!.codeUnitAt(0) - 0xFEE0),
      );
  final mark = _wifiMark.firstMatch(plain);
  return mark != null && _passwordField.hasMatch(plain.substring(mark.end));
}

final class HistoryLink extends HistoryContent {
  const HistoryLink._(this.content);

  final LinkContent content;

  @override
  String get title => content.title;
}

final class HistoryText extends HistoryContent {
  const HistoryText._(this.content);

  final TextContent content;

  static final _wifi = RegExp('^WIFI:', caseSensitive: false);

  static HistoryText? _of(TextContent content) =>
      _wifi.hasMatch(trimUnseenStart(content.text)) ||
          _carriesWifiPassword(content.text)
      ? null
      : HistoryText._(content);

  /// Recria o item lido do aparelho. Falhas: [TextEmpty] e [TextNotStorable].
  static Result<HistoryText> restore(String text) {
    switch (TextContent.create(text)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        final saved = _of(value);
        return saved == null ? const Err(TextNotStorable()) : Ok(saved);
    }
  }

  @override
  String get title => content.title;
}

final class HistoryContact extends HistoryContent {
  const HistoryContact._(this.content);

  final ContactContent content;

  @override
  String get title => content.title;
}

final class HistoryWifi extends HistoryContent {
  const HistoryWifi._(this.ssid, this.security);

  final String ssid;
  final WifiSecurity security;

  /// Recria o item lido do aparelho.
  static Result<HistoryWifi> restore({
    required String ssid,
    required WifiSecurity security,
  }) {
    final failure = WifiContent.checkSsid(ssid);
    if (failure != null) return Err(failure);
    return Ok(HistoryWifi._(ssid, security));
  }

  bool get needsPassword => security != WifiSecurity.open;

  Result<WifiContent> reopen({String password = ''}) =>
      WifiContent.create(ssid: ssid, security: security, password: password);

  @override
  String get title => ssid;
}

/// Um item do histórico.
final class HistoryEntry {
  HistoryEntry({
    required this.id,
    required DateTime createdAt,
    required this.content,
    required this.style,
  }) : createdAt = createdAt.toUtc();

  final String id;

  /// Sempre em UTC. Os grupos por dia usam o fuso do aparelho.
  final DateTime createdAt;

  final HistoryContent content;
  final QrStyle style;
}
