import 'dart:convert';

import '../../../core/result.dart';
import 'host_name.dart';
import 'qr_content_failure.dart';

export 'qr_content_failure.dart';

/// Conteúdo de um QR Code. Só existe se for válido: cada tipo é criado pelo
/// seu `create`, que devolve `Err` com um [QrContentFailure].
sealed class QrContent {
  const QrContent();

  /// Texto gravado dentro do código.
  String get payload;

  /// Título do item no histórico.
  String get title;
}

final class LinkContent extends QrContent {
  const LinkContent._(this.address);

  /// Endereço completo, com esquema, como a pessoa digitou.
  final String address;

  static final _space = RegExp(r'[\s\x00-\x1F\x7F]');
  // `exemplo.com:8080` é endereço com porta, não um esquema.
  static final _scheme = RegExp(
    r'^([a-z][a-z0-9+.-]*):(?!\d+(?:[/?#]|$))',
    caseSensitive: false,
  );
  static final _webScheme = RegExp(r'^https?://', caseSensitive: false);
  static final _authorityEnd = RegExp(r'[/?#]');
  static final _port = RegExp(r':(\d{1,5})$');

  /// Completa com `https://` quando falta o esquema. Espaços nas pontas são
  /// descartados; no meio, recusados. Nada mais é alterado nem codificado.
  static Result<LinkContent> create(String input) {
    final typed = input.trim();
    if (typed.isEmpty) return const Err(LinkEmpty());

    final space = typed.indexOf(_space);
    if (space >= 0) {
      return Err(
        LinkHasSpace(typed.substring(0, space).replaceFirst(_webScheme, '')),
      );
    }

    final scheme = _scheme.firstMatch(typed)?[1]?.toLowerCase();
    if (scheme != null && scheme != 'http' && scheme != 'https') {
      return Err(LinkUnsupportedScheme(scheme));
    }
    final address = scheme == null ? 'https://$typed' : typed;
    final prefix = _webScheme.firstMatch(address);
    if (prefix == null) return const Err(LinkInvalidDomain());

    final authority = address.substring(prefix.end).split(_authorityEnd).first;
    final at = authority.lastIndexOf('@');
    // Sem esquema digitado, `nome@exemplo.com` é um e-mail, não um site.
    if (at >= 0 && scheme == null) return const Err(LinkInvalidDomain());
    if (!_isPlausibleHost(authority.substring(at + 1))) {
      return const Err(LinkInvalidDomain());
    }
    return Ok(LinkContent._(address));
  }

  static bool _isPlausibleHost(String hostAndPort) {
    var host = hostAndPort;
    final port = _port.firstMatch(host);
    if (port != null) {
      if (int.parse(port[1]!) > 65535) return false;
      host = host.substring(0, port.start);
    }
    if (host.startsWith('[') && host.endsWith(']')) {
      try {
        Uri.parseIPv6Address(host.substring(1, host.length - 1));
        return true;
      } on FormatException {
        return false;
      }
    }
    return isIpv4(host) || isPlausibleDomain(host);
  }

  @override
  String get payload => address;

  @override
  String get title => address
      .replaceFirst(_webScheme, '')
      .replaceFirst(RegExp(r'^www\.', caseSensitive: false), '');

  @override
  String toString() => 'LinkContent';
}

final class TextContent extends QrContent {
  const TextContent._(this.text);

  /// Exatamente como foi digitado.
  final String text;

  /// Um texto só com espaços e quebras de linha conta como vazio.
  static Result<TextContent> create(String text) {
    if (text.trim().isEmpty) return const Err(TextEmpty());
    return Ok(TextContent._(text));
  }

  @override
  String get payload => text;

  /// Primeira linha com algum caractere visível.
  @override
  String get title => const LineSplitter()
      .convert(text)
      .firstWhere((line) => line.trim().isNotEmpty)
      .trim();

  @override
  String toString() => 'TextContent';
}

enum WifiSecurity { wpa, wep, open }

/// Rede Wi-Fi no formato `WIFI:`, documentado pelo ZXing e lido pela câmera do
/// iPhone: https://github.com/zxing/zxing/wiki/Barcode-Contents
///
/// O ZXing sugere aspas em valores que pareçam hexadecimais. Elas não são
/// postas, porque há relato de leitores que as tomam como parte do nome.
final class WifiContent extends QrContent {
  const WifiContent._(this.ssid, this.security, this.password);

  final String ssid;
  final WifiSecurity security;

  /// Vazia em rede aberta.
  final String password;

  static const maxSsidBytes = 32;
  static const minWpaLength = 8;
  static const maxWpaLength = 63;
  static const wpaKeyLength = 64;

  static final _hexadecimal = RegExp(r'^[0-9a-fA-F]+$');
  static final _special = RegExp(r'[\\;,:"]');

  /// Nome e senha não são aparados: espaços fazem parte deles. Em rede aberta,
  /// [password] é ignorada.
  static Result<WifiContent> create({
    required String ssid,
    required WifiSecurity security,
    String password = '',
  }) {
    final nameFailure = checkSsid(ssid);
    if (nameFailure != null) return Err(nameFailure);
    if (security == WifiSecurity.open) {
      return Ok(WifiContent._(ssid, security, ''));
    }
    if (password.isEmpty) return const Err(WifiPasswordEmpty());
    if (security == WifiSecurity.wpa) {
      final length = password.runes.length;
      if (length < minWpaLength) {
        return Err(
          WpaPasswordTooShort(length: length, minLength: minWpaLength),
        );
      }
      if (length == wpaKeyLength) {
        if (!_hexadecimal.hasMatch(password)) {
          return const Err(WpaKeyNotHexadecimal());
        }
      } else if (length > maxWpaLength) {
        return Err(WpaPasswordTooLong(length: length, maxLength: maxWpaLength));
      }
    }
    return Ok(WifiContent._(ssid, security, password));
  }

  /// Regra do nome da rede, usada também pelo histórico.
  static QrContentFailure? checkSsid(String ssid) {
    if (ssid.isEmpty) return const WifiNameEmpty();
    final bytes = utf8.encode(ssid).length;
    if (bytes > maxSsidBytes) {
      return WifiNameTooLong(bytes: bytes, maxBytes: maxSsidBytes);
    }
    return null;
  }

  @override
  String get payload {
    final type = switch (security) {
      WifiSecurity.wpa => 'WPA',
      WifiSecurity.wep => 'WEP',
      WifiSecurity.open => 'nopass',
    };
    final secret = security == WifiSecurity.open
        ? ''
        : 'P:${_escape(password)};';
    return 'WIFI:T:$type;S:${_escape(ssid)};$secret;';
  }

  static String _escape(String value) =>
      value.replaceAllMapped(_special, (match) => '\\${match[0]}');

  @override
  String get title => ssid;

  @override
  String toString() => 'WifiContent';
}

/// Contato em vCard 3.0 (RFC 2426).
final class ContactContent extends QrContent {
  const ContactContent._(this.name, this.phone, this.email);

  final String name;

  /// Vazio quando não informado.
  final String phone;

  /// Vazio quando não informado.
  final String email;

  // Marcas invisíveis de direção, comuns em números copiados dos Contatos.
  static final _invisible = RegExp(r'[\u200E\u200F\u202A-\u202E\u2066-\u2069]');
  static final _phone = RegExp(
    r'^\+?[0-9 \u00A0\u2007\u202F()./*#\u2010-\u2015-]+'
    r'(?:(?:ramal|ext\.?|r\.|x) ?[0-9]+)?$',
    caseSensitive: false,
  );
  static final _extension = RegExp(r'[a-z].*$', caseSensitive: false);
  static final _digit = RegExp(r'[0-9]');
  static final _emailLocal = RegExp(r'^[^\s\x00-\x1F\x7F@<>()\[\]\\,;:"]+$');
  static final _lineBreak = RegExp(r'\r\n|\r|\n');

  static const minPhoneDigits = 3;
  static const maxPhoneDigits = 20;

  /// Espaços nas pontas dos três campos são descartados.
  static Result<ContactContent> create({
    required String name,
    String phone = '',
    String email = '',
  }) {
    final cleanName = name.trim();
    final cleanPhone = phone.replaceAll(_invisible, '').trim();
    final cleanEmail = email.trim();
    if (cleanName.isEmpty) return const Err(ContactNameEmpty());
    if (cleanPhone.isEmpty && cleanEmail.isEmpty) {
      return const Err(ContactWithoutPhoneOrEmail());
    }
    if (cleanPhone.isNotEmpty && !_isPhone(cleanPhone)) {
      return const Err(ContactInvalidPhone());
    }
    if (cleanEmail.isNotEmpty && !_isEmail(cleanEmail)) {
      return const Err(ContactInvalidEmail());
    }
    return Ok(ContactContent._(cleanName, cleanPhone, cleanEmail));
  }

  static bool _isPhone(String value) {
    if (!_phone.hasMatch(value)) return false;
    final digits = _digit.allMatches(value.replaceFirst(_extension, '')).length;
    return digits >= minPhoneDigits && digits <= maxPhoneDigits;
  }

  static bool _isEmail(String value) {
    final at = value.lastIndexOf('@');
    return at > 0 &&
        _emailLocal.hasMatch(value.substring(0, at)) &&
        isPlausibleDomain(value.substring(at + 1));
  }

  /// O nome inteiro vai como primeiro nome em `N`, sem adivinhar sobrenome.
  @override
  String get payload => [
    'BEGIN:VCARD',
    'VERSION:3.0',
    'N:;${_escape(name)};;;',
    'FN:${_escape(name)}',
    if (phone.isNotEmpty) 'TEL:${_escape(phone)}',
    if (email.isNotEmpty) 'EMAIL:${_escape(email)}',
    'END:VCARD',
    '',
  ].join('\r\n');

  static String _escape(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll(';', r'\;')
      .replaceAll(',', r'\,')
      .replaceAll(_lineBreak, r'\n');

  @override
  String get title => name.replaceAll(_lineBreak, ' ');

  @override
  String toString() => 'ContactContent';
}
