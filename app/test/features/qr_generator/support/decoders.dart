/// Leitores escritos à parte do código do app, para os testes de ida e volta.
library;

/// Campos de um texto `WIFI:`, já sem escape.
Map<String, String> decodeWifi(String payload) {
  if (!payload.startsWith('WIFI:') || !payload.endsWith(';;')) {
    throw FormatException('Não é um texto WIFI:', payload);
  }
  final fields = <String, String>{};
  for (final part in _split(payload.substring(5, payload.length - 1), ';')) {
    if (part.isEmpty) continue;
    final colon = part.indexOf(':');
    fields[part.substring(0, colon)] = _unescape(part.substring(colon + 1));
  }
  return fields;
}

/// Propriedades de um vCard, cada uma com os componentes sem escape.
Map<String, List<String>> decodeVCard(String payload) {
  final lines = payload.split('\r\n');
  if (lines.removeLast() != '' ||
      lines.any((line) => line.contains('\r') || line.contains('\n'))) {
    throw const FormatException('As linhas precisam terminar em CRLF');
  }
  return {
    for (final line in lines)
      line.substring(0, line.indexOf(':')): _split(
        line.substring(line.indexOf(':') + 1),
        ';',
      ).map(_unescape).toList(),
  };
}

/// Separa nos [separator] que não têm escape, mantendo os escapes.
List<String> _split(String value, String separator) {
  final parts = <String>[''];
  for (var i = 0; i < value.length; i++) {
    if (value[i] == r'\') {
      parts.last += value.substring(i, i + 2);
      i++;
    } else if (value[i] == separator) {
      parts.add('');
    } else {
      parts.last += value[i];
    }
  }
  return parts;
}

String _unescape(String value) => value.replaceAllMapped(
  RegExp(r'\\([\s\S])'),
  (match) => match[1] == 'n' ? '\n' : match[1]!,
);
