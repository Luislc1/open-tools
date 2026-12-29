/// Verificação de domínio usada pelo link e pelo e-mail.
library;

final _label = RegExp(r'^[\p{L}\p{M}\p{Nd}_-]{1,63}$', unicode: true);
final _letter = RegExp(r'\p{L}', unicode: true);
// Sem zeros à esquerda: o navegador lê `010` como octal, que é 8.
final _ipv4 = RegExp(r'^(0|[1-9]\d{0,2})(\.(0|[1-9]\d{0,2})){3}$');
// Um domínio que termina assim é lido pelo navegador como endereço IP.
final _number = RegExp(r'^(\d+|0x[0-9a-f]*)$', caseSensitive: false);
// Não aparecem na tela (como U+3164 e U+FE0F) ou o navegador troca por outros,
// como as letras e os números de largura inteira.
final _misleading = RegExp(
  r'[\p{Default_Ignorable_Code_Point}\uFF01-\uFF5E]',
  unicode: true,
);
final _nonLatinLetter = RegExp(r'(?!\p{Script=Latin})\p{L}', unicode: true);

/// Se [host] tem letra de um alfabeto que não é o latino, que pode se passar
/// por outra.
bool hasNonLatinLetter(String host) => _nonLatinLetter.hasMatch(host);

bool isIpv4(String host) {
  if (!_ipv4.hasMatch(host)) return false;
  return host.split('.').every((part) => int.parse(part) <= 255);
}

/// Domínio com pelo menos um ponto e terminação com letras, com ou sem acento.
bool isPlausibleDomain(String host) {
  final name = host.endsWith('.') ? host.substring(0, host.length - 1) : host;
  if (name.length > 253 || _misleading.hasMatch(name)) return false;
  final labels = name.split('.');
  if (labels.length < 2) return false;
  final valid = labels.every(
    (label) =>
        _label.hasMatch(label) &&
        !label.startsWith('-') &&
        !label.endsWith('-'),
  );
  return valid &&
      labels.last.length >= 2 &&
      _letter.hasMatch(labels.last) &&
      !_number.hasMatch(labels.last);
}
