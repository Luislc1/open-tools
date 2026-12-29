/// Verificação de domínio usada pelo link e pelo e-mail.
library;

final _label = RegExp(r'^[\p{L}\p{M}\p{N}_-]{1,63}$', unicode: true);
final _letter = RegExp(r'\p{L}', unicode: true);
final _ipv4 = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$');

bool isIpv4(String host) {
  final match = _ipv4.firstMatch(host);
  if (match == null) return false;
  return [1, 2, 3, 4].every((group) => int.parse(match[group]!) <= 255);
}

/// Domínio com pelo menos um ponto e terminação com letras, com ou sem acento.
bool isPlausibleDomain(String host) {
  final name = host.endsWith('.') ? host.substring(0, host.length - 1) : host;
  if (name.length > 253) return false;
  final labels = name.split('.');
  if (labels.length < 2) return false;
  final valid = labels.every(
    (label) =>
        _label.hasMatch(label) &&
        !label.startsWith('-') &&
        !label.endsWith('-'),
  );
  return valid && labels.last.length >= 2 && _letter.hasMatch(labels.last);
}
