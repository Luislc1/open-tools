import '../../domain/history_entry.dart';

/// Os tipos de conteúdo, na ordem das abas.
enum QrFormType { wifi, link, text, contact }

/// Com o que o formulário abre. Não há onde colocar uma senha de Wi-Fi.
final class QrFormValues {
  const QrFormValues({
    this.type = QrFormType.wifi,
    this.link = '',
    this.text = '',
    this.ssid = '',
    this.security = WifiSecurity.wpa,
    this.contactName = '',
    this.phone = '',
    this.email = '',
    this.passwordNotStored = false,
  });

  /// O contato preenchido a partir do Perfil.
  const QrFormValues.contact({
    String name = '',
    String phone = '',
    String email = '',
  }) : this(
         type: QrFormType.contact,
         contactName: name,
         phone: phone,
         email: email,
       );

  /// Um item do histórico, para reabrir.
  factory QrFormValues.fromHistory(HistoryContent content) => switch (content) {
    HistoryLink(:final content) => QrFormValues(
      type: QrFormType.link,
      link: content.address,
    ),
    HistoryText(:final content) => QrFormValues(
      type: QrFormType.text,
      text: content.text,
    ),
    HistoryContact(:final content) => QrFormValues.contact(
      name: content.name,
      phone: content.phone,
      email: content.email,
    ),
    HistoryWifi(:final ssid, :final security, :final needsPassword) =>
      QrFormValues(
        ssid: ssid,
        security: security,
        passwordNotStored: needsPassword,
      ),
  };

  final QrFormType type;
  final String link;
  final String text;
  final String ssid;
  final WifiSecurity security;
  final String contactName;
  final String phone;
  final String email;

  /// A rede veio do histórico e precisa da senha de novo.
  final bool passwordNotStored;

  // Sem os valores: nada digitado vai para log.
  @override
  String toString() => 'QrFormValues';
}
