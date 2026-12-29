/// Conversão entre [HistoryEntry] e as colunas de `qr_history`.
///
/// Nada do que vem do banco é aceito sem passar pelas validações do domínio.
/// O que não passar vira `null`, para a lista seguir sem o item.
library;

import 'dart:convert';

import '../../../../core/result.dart';
import '../../domain/history_entry.dart';

/// O maior instante que um [DateTime] aceita, em milissegundos.
const _maxMillis = 8640000000000000;

/// Lê uma coluna de texto como bytes. O banco não confere o UTF-8, e um texto
/// inválido em uma linha derrubaria a consulta inteira.
String historyText(String column) =>
    "CASE WHEN typeof($column) = 'text' THEN CAST($column AS BLOB) END "
    'AS $column';

/// O texto de uma coluna lida com [historyText], ou `null` se não for válido.
String? historyString(Object? bytes) {
  if (bytes is! List<int>) return null;
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return null;
  }
}

/// As colunas que [historyEntryFromRow] espera.
final historyColumns = [
  historyText('id'),
  // Um texto inválido aqui também derrubaria a consulta.
  "CASE WHEN typeof(created_at) = 'integer' THEN created_at END "
      'AS created_at',
  historyText('type'),
  historyText('content'),
  historyText('style'),
];

/// As colunas do item, sem o logo, que fica em arquivo.
Map<String, Object?> historyRow(HistoryEntry entry) {
  final (type, content) = switch (entry.content) {
    HistoryLink(:final content) => ('link', {'address': content.address}),
    HistoryText(:final content) => ('text', {'text': content.text}),
    // Não há senha aqui: o domínio não deixa o histórico recebê-la.
    HistoryWifi(:final ssid, :final security) => (
      'wifi',
      {'ssid': ssid, 'security': security.name},
    ),
    HistoryContact(:final content) => (
      'contact',
      {'name': content.name, 'phone': content.phone, 'email': content.email},
    ),
  };
  final style = entry.style;
  return {
    'id': entry.id,
    'created_at': entry.createdAt.millisecondsSinceEpoch,
    'type': type,
    'content': jsonEncode(content),
    'style': jsonEncode({
      'code': style.codeColor.hex,
      'background': style.backgroundColor.hex,
      'logoWidth': ?style.logo?.widthFraction,
    }),
  };
}

/// O item da linha, sem o logo.
HistoryEntry? historyEntryFromRow(Map<String, Object?> row) {
  final id = historyString(row['id']);
  final createdAt = row['created_at'];
  if (id == null ||
      createdAt is! int ||
      createdAt < -_maxMillis ||
      createdAt > _maxMillis) {
    return null;
  }
  final content = _content(
    historyString(row['type']),
    _object(historyString(row['content'])),
  );
  final style = _style(_object(historyString(row['style'])));
  if (content == null || style == null) return null;
  return HistoryEntry(
    id: id,
    createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt, isUtc: true),
    content: content,
    style: style,
  );
}

/// A largura do logo gravada no estilo, ainda sem validar.
double? historyLogoWidth(Object? style) =>
    switch (_object(historyString(style))) {
      {'logoWidth': final num width} => width.toDouble(),
      _ => null,
    };

Map<String, Object?>? _object(Object? json) {
  if (json is! String) return null;
  try {
    final value = jsonDecode(json);
    return value is Map<String, Object?> ? value : null;
  } on FormatException {
    return null;
  }
}

HistoryContent? _content(Object? type, Map<String, Object?>? json) {
  switch ((type, json)) {
    case ('link', {'address': final String address}):
      return switch (LinkContent.create(address)) {
        Ok(:final value) => HistoryContent.from(value),
        Err() => null,
      };
    case ('text', {'text': final String text}):
      return switch (HistoryText.restore(text)) {
        Ok(:final value) => value,
        Err() => null,
      };
    case ('wifi', {'ssid': final String ssid, 'security': final String name}):
      final security = WifiSecurity.values.asNameMap()[name];
      if (security == null) return null;
      return switch (HistoryWifi.restore(ssid: ssid, security: security)) {
        Ok(:final value) => value,
        Err() => null,
      };
    case (
      'contact',
      {
        'name': final String name,
        'phone': final String phone,
        'email': final String email,
      },
    ):
      return switch (ContactContent.create(
        name: name,
        phone: phone,
        email: email,
      )) {
        Ok(:final value) => HistoryContent.from(value),
        Err() => null,
      };
    default:
      return null;
  }
}

QrStyle? _style(Map<String, Object?>? json) {
  if (json case {
    'code': final String code,
    'background': final String background,
  }) {
    if ((QrColor.fromHex(code), QrColor.fromHex(background)) case (
      Ok(value: final codeColor),
      Ok(value: final backgroundColor),
    )) {
      return QrStyle(codeColor: codeColor, backgroundColor: backgroundColor);
    }
  }
  return null;
}
