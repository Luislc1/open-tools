import '../../../core/result.dart';
import 'qr_content.dart';
import 'qr_style.dart';

export 'qr_content.dart';
export 'qr_style.dart';

/// O que o histórico guarda. Não há onde colocar uma senha de Wi-Fi: para
/// reabrir uma rede, o app pede a senha de novo.
sealed class HistoryContent {
  const HistoryContent();

  factory HistoryContent.from(QrContent content) => switch (content) {
    LinkContent() => HistoryLink(content),
    TextContent() => HistoryText(content),
    ContactContent() => HistoryContact(content),
    WifiContent(:final ssid, :final security) => HistoryWifi._(ssid, security),
  };

  String get title;
}

final class HistoryLink extends HistoryContent {
  const HistoryLink(this.content);

  final LinkContent content;

  @override
  String get title => content.title;
}

final class HistoryText extends HistoryContent {
  const HistoryText(this.content);

  final TextContent content;

  @override
  String get title => content.title;
}

final class HistoryContact extends HistoryContent {
  const HistoryContact(this.content);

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
