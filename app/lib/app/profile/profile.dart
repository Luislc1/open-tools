/// O Perfil: nome e contato de quem usa, todos opcionais. Dart puro.
library;

import '../../core/failure.dart';
import '../../core/result.dart';

/// Nunca vai para log, rota ou `shared_preferences`.
final class Profile {
  const Profile({this.name = '', this.phone = '', this.email = ''});

  final String name;
  final String phone;
  final String email;

  static const empty = Profile();

  bool get isEmpty => name.isEmpty && phone.isEmpty && email.isEmpty;

  /// Arruma e confere o que foi digitado. Falha: [InvalidProfile].
  ///
  /// As regras repetem as do contato do QR Code (`ContactContent`), porque
  /// `app/` não importa o que é de um módulo. Um teste compara as duas. A
  /// diferença é que aqui nada é obrigatório.
  static Result<Profile> create({
    String name = '',
    String phone = '',
    String email = '',
  }) {
    final cleanName = name.trim();
    final cleanPhone = phone.replaceAll(_direction, '').trim();
    final cleanEmail = email.trim();
    final invalid = {
      if (cleanPhone.isNotEmpty && !_isPhone(cleanPhone)) ProfileField.phone,
      if (cleanEmail.isNotEmpty && !_isEmail(cleanEmail)) ProfileField.email,
    };
    if (invalid.isNotEmpty) return Err(InvalidProfile(invalid));
    return Ok(
      Profile(
        name: _blank.hasMatch(cleanName) ? '' : cleanName,
        phone: cleanPhone,
        email: cleanEmail,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Profile &&
      other.name == name &&
      other.phone == phone &&
      other.email == email;

  @override
  int get hashCode => Object.hash(name, phone, email);

  @override
  String toString() => 'Profile';
}

enum ProfileField { phone, email }

/// Campos com formato recusado. Não guarda o que foi digitado.
final class InvalidProfile extends Failure {
  const InvalidProfile(this.fields);

  final Set<ProfileField> fields;
}

abstract interface class ProfileRepository {
  /// [Profile.empty] se nada foi guardado. Falhas: [StorageFailure].
  Future<Result<Profile>> load();

  /// Um Perfil vazio apaga o que houver. Falhas: [StorageFailure].
  Future<Result<void>> save(Profile profile);

  /// Falhas: [StorageFailure].
  Future<Result<void>> delete();
}

const minPhoneDigits = 3;
const maxPhoneDigits = 20;

// Só com espaços ou caracteres que não aparecem.
final _blank = RegExp(
  r'^[\s\p{Cc}\p{Cf}\p{Default_Ignorable_Code_Point}\u2800]*$',
  unicode: true,
);
// Marcas invisíveis de direção, comuns em números copiados dos Contatos.
final _direction = RegExp(r'[\u200E\u200F\u202A-\u202E\u2066-\u2069]');
final _phone = RegExp(
  r'^\+?[0-9 \u00A0\u2007\u202F()./*#\u2010-\u2015-]+'
  r'(?:(?:ramal|ext\.?|r\.|x) ?[0-9]+)?$',
  caseSensitive: false,
);
final _extension = RegExp(r'[a-z].*$', caseSensitive: false);
final _digit = RegExp(r'[0-9]');
final _emailLocal = RegExp(r'^[^\s\x00-\x1F\x7F\u0085@<>()\[\]\\,;:"]+$');

final _label = RegExp(r'^[\p{L}\p{M}\p{Nd}_-]{1,63}$', unicode: true);
final _letter = RegExp(r'\p{L}', unicode: true);
final _number = RegExp(r'^(\d+|0x[0-9a-f]*)$', caseSensitive: false);
final _misleading = RegExp(
  r'[\p{Default_Ignorable_Code_Point}\uFF01-\uFF5E]',
  unicode: true,
);

bool _isPhone(String value) {
  if (!_phone.hasMatch(value)) return false;
  final digits = _digit.allMatches(value.replaceFirst(_extension, '')).length;
  return digits >= minPhoneDigits && digits <= maxPhoneDigits;
}

bool _isEmail(String value) {
  final at = value.lastIndexOf('@');
  return at > 0 &&
      _emailLocal.hasMatch(value.substring(0, at)) &&
      _isDomain(value.substring(at + 1));
}

/// Domínio com pelo menos um ponto e terminação com letras.
bool _isDomain(String host) {
  final name = host.endsWith('.') ? host.substring(0, host.length - 1) : host;
  if (name.length > 253 || _misleading.hasMatch(name)) return false;
  final labels = name.split('.');
  return labels.length >= 2 &&
      labels.every(
        (label) =>
            _label.hasMatch(label) &&
            !label.startsWith('-') &&
            !label.endsWith('-'),
      ) &&
      labels.last.length >= 2 &&
      _letter.hasMatch(labels.last) &&
      !_number.hasMatch(labels.last);
}
