import '../../../core/failure.dart';

/// Campo do formulário a que uma recusa se refere.
enum QrField {
  linkAddress,
  text,
  wifiName,
  wifiPassword,
  contactName,

  /// Telefone e e-mail juntos, quando nenhum dos dois foi informado.
  contactPhoneOrEmail,
  contactPhone,
  contactEmail,
}

/// Motivo de um conteúdo ter sido recusado. A tela monta a mensagem.
///
/// Nenhum motivo guarda senha nem dado de contato. A exceção a dados digitados é
/// [LinkHasSpace.textBeforeSpace], que não pode ir para log.
sealed class QrContentFailure extends Failure {
  const QrContentFailure(this.field);

  final QrField field;
}

final class LinkEmpty extends QrContentFailure {
  const LinkEmpty() : super(QrField.linkAddress);
}

final class LinkHasSpace extends QrContentFailure {
  const LinkHasSpace(this.textBeforeSpace) : super(QrField.linkAddress);

  /// O que vem antes do primeiro espaço, sem o esquema. Em `open tools.com`
  /// é `open`.
  ///
  /// É texto da pessoa, que pode ter dado pessoal ou segredo: serve só para a
  /// mensagem na tela e nunca vai para log.
  final String textBeforeSpace;
}

/// Há um caractere de controle, invisível ou de direção, que mudaria o
/// endereço sem aparecer.
final class LinkHasHiddenCharacter extends QrContentFailure {
  const LinkHasHiddenCharacter() : super(QrField.linkAddress);
}

/// Há um `usuario@` ou `usuario:senha@` antes do domínio. Engana quem lê e
/// guardaria a senha no histórico.
final class LinkHasUserInfo extends QrContentFailure {
  const LinkHasUserInfo() : super(QrField.linkAddress);
}

/// O esquema digitado não é `http` nem `https`.
final class LinkUnsupportedScheme extends QrContentFailure {
  const LinkUnsupportedScheme(this.scheme) : super(QrField.linkAddress);

  /// Em minúsculas e sem os dois pontos.
  final String scheme;
}

final class LinkInvalidDomain extends QrContentFailure {
  const LinkInvalidDomain() : super(QrField.linkAddress);
}

final class TextEmpty extends QrContentFailure {
  const TextEmpty() : super(QrField.text);
}

final class WifiNameEmpty extends QrContentFailure {
  const WifiNameEmpty() : super(QrField.wifiName);
}

final class WifiNameTooLong extends QrContentFailure {
  const WifiNameTooLong({required this.bytes, required this.maxBytes})
    : super(QrField.wifiName);

  /// Tamanho em UTF-8: letras com acento e emojis ocupam mais de um byte.
  final int bytes;
  final int maxBytes;
}

final class WifiPasswordEmpty extends QrContentFailure {
  const WifiPasswordEmpty() : super(QrField.wifiPassword);
}

final class WpaPasswordTooShort extends QrContentFailure {
  const WpaPasswordTooShort({required this.bytes, required this.minBytes})
    : super(QrField.wifiPassword);

  /// Tamanho em UTF-8: letras com acento e emojis ocupam mais de um byte.
  final int bytes;
  final int minBytes;
}

final class WpaPasswordTooLong extends QrContentFailure {
  const WpaPasswordTooLong({required this.bytes, required this.maxBytes})
    : super(QrField.wifiPassword);

  /// Tamanho em UTF-8.
  final int bytes;
  final int maxBytes;
}

/// Com 64 bytes, a senha WPA é uma chave e só aceita 0 a 9 e A a F.
final class WpaKeyNotHexadecimal extends QrContentFailure {
  const WpaKeyNotHexadecimal() : super(QrField.wifiPassword);
}

final class ContactNameEmpty extends QrContentFailure {
  const ContactNameEmpty() : super(QrField.contactName);
}

final class ContactWithoutPhoneOrEmail extends QrContentFailure {
  const ContactWithoutPhoneOrEmail() : super(QrField.contactPhoneOrEmail);
}

final class ContactInvalidPhone extends QrContentFailure {
  const ContactInvalidPhone() : super(QrField.contactPhone);
}

final class ContactInvalidEmail extends QrContentFailure {
  const ContactInvalidEmail() : super(QrField.contactEmail);
}
