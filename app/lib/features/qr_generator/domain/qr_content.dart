import 'dart:convert';

import '../../../core/result.dart';
import 'host_name.dart';
import 'qr_content_failure.dart';
import 'visible_text.dart';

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
  const LinkContent._(this.address, this.host);

  /// Endereço completo, com esquema, como a pessoa digitou.
  final String address;

  /// O domínio ou IP de [address], sem porta, para a tela destacar. O IPv6 vem
  /// entre colchetes.
  final String host;

  // Controles que não são espaço, invisíveis e marcas de direção. U+200C e
  // U+200D ficam de fora porque fazem parte de escritas e de emojis.
  static final _hidden = RegExp(
    r'[\x00-\x08\x0E-\x1F\x7F-\x9F'
    r'\u200B\u200E\u200F\u202A-\u202E\u2060\u2066-\u2069\uFEFF]',
  );
  static final _space = RegExp(r'\s');
  // Sem ponto no nome: `exemplo.com:8080` é endereço com porta, não esquema.
  static final _scheme = RegExp(r'^([a-z][a-z0-9+-]*):', caseSensitive: false);
  static final _webScheme = RegExp(r'^https?://', caseSensitive: false);
  static final _authorityEnd = RegExp(r'[/?#]');
  static final _port = RegExp(r':(\d{1,5})$');

  /// Esquemas em que um `@` não é nome de usuário digitado antes de um site.
  static const _schemesWithAt = {
    'data',
    'file',
    'javascript',
    'mailto',
    'sip',
    'sips',
    'sms',
    'tel',
    'xmpp',
  };

  /// Completa com `https://` quando falta o esquema. Espaços nas pontas são
  /// descartados; no meio, recusados. Nada mais é alterado nem codificado.
  static Result<LinkContent> create(String input) {
    // Antes de aparar, porque `trim` apagaria alguns deles sem avisar.
    if (_hidden.hasMatch(input)) return const Err(LinkHasHiddenCharacter());
    final typed = input.trim();
    if (typed.isEmpty) return const Err(LinkEmpty());

    final space = typed.indexOf(_space);
    if (space >= 0) {
      return Err(
        LinkHasSpace(typed.substring(0, space).replaceFirst(_webScheme, '')),
      );
    }

    var scheme = _scheme.firstMatch(typed)?[1]?.toLowerCase();
    // `localhost:8080` é um endereço, mesmo sem ponto.
    if (scheme == 'localhost') scheme = null;
    if (scheme != null && scheme != 'http' && scheme != 'https') {
      // `usuario:senha@exemplo.com` tem a forma de um esquema.
      final userInfo =
          !_schemesWithAt.contains(scheme) &&
          !typed.substring(scheme.length + 1).startsWith('//') &&
          typed.split(_authorityEnd).first.contains('@');
      return Err(
        userInfo ? const LinkHasUserInfo() : LinkUnsupportedScheme(scheme),
      );
    }
    final address = scheme == null ? 'https://$typed' : typed;
    final prefix = _webScheme.firstMatch(address);
    if (prefix == null) return const Err(LinkInvalidDomain());

    final authority = address.substring(prefix.end).split(_authorityEnd).first;
    // Leitores tratam `\` como `/`, e o domínio real passaria a ser outro.
    if (authority.contains(r'\')) return const Err(LinkInvalidDomain());
    if (authority.contains('@')) return const Err(LinkHasUserInfo());
    final host = _hostOf(authority);
    if (host == null) return const Err(LinkInvalidDomain());
    return Ok(LinkContent._(address, host));
  }

  /// O domínio ou IP de `dominio:porta`, ou `null` se não for plausível.
  static String? _hostOf(String hostAndPort) {
    var host = hostAndPort;
    final port = _port.firstMatch(host);
    if (port != null) {
      if (int.parse(port[1]!) > 65535) return null;
      host = host.substring(0, port.start);
    }
    if (host.startsWith('[') && host.endsWith(']')) {
      try {
        Uri.parseIPv6Address(host.substring(1, host.length - 1));
        return host;
      } on FormatException {
        return null;
      }
    }
    return isIpv4(host) || isPlausibleDomain(host) ? host : null;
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

  /// Um texto só com espaços ou caracteres invisíveis conta como vazio.
  static Result<TextContent> create(String text) {
    if (isBlank(text)) return const Err(TextEmpty());
    return Ok(TextContent._(text));
  }

  @override
  String get payload => text;

  /// Primeira linha com algum caractere visível.
  @override
  String get title => const LineSplitter()
      .convert(text)
      .firstWhere((line) => !isBlank(line))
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
  static const minWpaBytes = 8;
  static const maxWpaBytes = 63;
  static const wpaKeyBytes = 64;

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
      final bytes = utf8.encode(password).length;
      if (bytes < minWpaBytes) {
        return Err(WpaPasswordTooShort(bytes: bytes, minBytes: minWpaBytes));
      }
      if (bytes == wpaKeyBytes) {
        if (!_hexadecimal.hasMatch(password)) {
          return const Err(WpaKeyNotHexadecimal());
        }
      } else if (bytes > maxWpaBytes) {
        return Err(WpaPasswordTooLong(bytes: bytes, maxBytes: maxWpaBytes));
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
  static final _emailLocal = RegExp(
    r'^[^\s\x00-\x1F\x7F\u0085@<>()\[\]\\,;:"]+$',
  );
  static final _lineBreak = RegExp(r'\r\n|\r|\n');
  // Separadores que alguns leitores tratam como fim de linha.
  static final _otherBreaks = RegExp(r'[\x0B\x0C\u0085\u2028\u2029]');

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
    if (isBlank(cleanName)) return const Err(ContactNameEmpty());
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
    'N:;${_escape(_name)};;;',
    'FN:${_escape(_name)}',
    if (phone.isNotEmpty) 'TEL:${_escape(phone)}',
    if (email.isNotEmpty) 'EMAIL:${_escape(email)}',
    'END:VCARD',
    '',
  ].join('\r\n');

  String get _name => name.replaceAll(_otherBreaks, ' ');

  static String _escape(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll(';', r'\;')
      .replaceAll(',', r'\,')
      .replaceAll(_lineBreak, r'\n');

  @override
  String get title => _name.replaceAll(_lineBreak, ' ');

  @override
  String toString() => 'ContactContent';
}
