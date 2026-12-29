// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Open Tool';

  @override
  String get tabMenu => 'Menu';

  @override
  String get tabHistory => 'Histórico';

  @override
  String get tabProfile => 'Perfil';

  @override
  String get comingSoon => 'Em breve';

  @override
  String get menuFooter => 'Tudo é feito no seu aparelho.';

  @override
  String get historyEmptyTitle => 'Nenhum código ainda';

  @override
  String get historyEmptyMessage =>
      'Cada código que você exportar aparece aqui, para usar de novo.';

  @override
  String get createQrCode => 'Criar QR Code';

  @override
  String get profileCardTitle => 'Seu contato em um código';

  @override
  String get profileCardMessage =>
      'Preencha uma vez e gere seu QR Code com um toque. Tudo é opcional.';

  @override
  String get profilePrivacyNote =>
      'Sem conta. Seus dados ficam só neste aparelho.';

  @override
  String get pageNotFound => 'Página não encontrada.';

  @override
  String get backToMenu => 'Voltar ao menu';

  @override
  String get toolQrCode => 'QR Code';

  @override
  String get toolPdf => 'PDF';

  @override
  String get toolScanner => 'Digitalizar';

  @override
  String get toolImage => 'Imagens';

  @override
  String get toolConverter => 'Converter arquivos';

  @override
  String get toolMedia => 'Áudio e vídeo';

  @override
  String get toolText => 'Textos';

  @override
  String get toolCalculators => 'Calculadoras';

  @override
  String get qrTypeWifi => 'Wi-Fi';

  @override
  String get qrTypeLink => 'Link';

  @override
  String get qrTypeText => 'Texto';

  @override
  String get qrTypeContact => 'Contato';

  @override
  String get qrFieldNetwork => 'Rede';

  @override
  String get qrFieldNetworkHint => 'Nome da rede';

  @override
  String get qrFieldPassword => 'Senha';

  @override
  String get qrFieldPasswordHint => 'Senha da rede';

  @override
  String get qrFieldSecurity => 'Segurança';

  @override
  String get qrSecurityWpa => 'WPA';

  @override
  String get qrSecurityWep => 'WEP';

  @override
  String get qrSecurityOpen => 'Sem senha';

  @override
  String get qrShowPassword => 'Mostrar';

  @override
  String get qrShowPasswordLabel => 'Mostrar senha';

  @override
  String get qrHidePassword => 'Ocultar';

  @override
  String get qrHidePasswordLabel => 'Ocultar senha';

  @override
  String get qrFieldAddress => 'Endereço';

  @override
  String get qrFieldMessage => 'Mensagem';

  @override
  String get qrFieldName => 'Nome';

  @override
  String get qrFieldPhone => 'Telefone';

  @override
  String get qrFieldEmail => 'E-mail';

  @override
  String get qrFieldOptional => 'Opcional';

  @override
  String get qrExport => 'Exportar';

  @override
  String get qrColorCode => 'Código';

  @override
  String get qrColorBackground => 'Fundo';

  @override
  String get qrLogo => 'Logo';

  @override
  String get qrPreviewNone => 'Sem prévia';

  @override
  String get qrPreviewLink => 'QR Code do link';

  @override
  String get qrPreviewText => 'QR Code da mensagem';

  @override
  String get qrPreviewContact => 'QR Code do contato';

  @override
  String qrPreviewWifi(String name) {
    return 'QR Code da rede $name';
  }

  @override
  String get qrGuideWifi =>
      'Escreva o nome da rede e a senha para gerar o código.';

  @override
  String get qrGuideWifiOpen => 'Escreva o nome da rede para gerar o código.';

  @override
  String get qrGuideWifiReopened =>
      'A senha não fica guardada. Escreva a senha para gerar o código.';

  @override
  String get qrGuideLink => 'Escreva o endereço para gerar o código.';

  @override
  String get qrGuideText => 'Escreva a mensagem para gerar o código.';

  @override
  String get qrGuideContact =>
      'Escreva o nome e um telefone ou e-mail para gerar o código.';

  @override
  String get qrErrorLinkEmpty => 'Escreva o endereço para gerar o código.';

  @override
  String qrErrorLinkSpaceAfter(String text) {
    return 'O endereço tem um espaço. Tire o espaço depois de “$text” para gerar o código.';
  }

  @override
  String get qrErrorLinkSpace =>
      'O endereço tem um espaço. Tire o espaço para gerar o código.';

  @override
  String get qrErrorLinkHidden =>
      'O endereço tem um caractere que não aparece. Apague e escreva o endereço de novo.';

  @override
  String get qrErrorLinkUserInfo =>
      'O endereço tem um usuário antes do @. Tire o usuário e o @ para gerar o código.';

  @override
  String get qrErrorLinkScheme =>
      'O código de link só aceita endereços http ou https. Troque o começo do endereço.';

  @override
  String get qrErrorLinkDomain =>
      'O endereço não parece certo. Confira o domínio, como em exemplo.com.';

  @override
  String get qrErrorTextEmpty => 'Escreva a mensagem para gerar o código.';

  @override
  String get qrErrorWifiNameEmpty => 'Escreva o nome da rede.';

  @override
  String qrErrorWifiNameTooLong(int max) {
    return 'O nome da rede passa de $max caracteres. Acentos e emojis contam mais. Confira o nome.';
  }

  @override
  String get qrErrorWifiPasswordEmpty => 'Escreva a senha da rede.';

  @override
  String qrErrorWpaTooShort(int min) {
    return 'A senha WPA tem pelo menos $min caracteres. Confira a senha.';
  }

  @override
  String qrErrorWpaTooLong(int max) {
    return 'A senha WPA tem no máximo $max caracteres. Acentos e emojis contam mais.';
  }

  @override
  String get qrErrorWpaKey =>
      'Com 64 caracteres, a senha só aceita números e letras de A a F.';

  @override
  String get qrErrorContactName => 'Escreva o nome do contato.';

  @override
  String get qrErrorContactWithoutPhoneOrEmail =>
      'Escreva um telefone ou um e-mail.';

  @override
  String qrErrorContactPhone(int min, int max) {
    return 'Confira o telefone. Use de $min a $max dígitos; +, espaços, traços e parênteses são aceitos.';
  }

  @override
  String get qrErrorContactEmail =>
      'Confira o e-mail, como em nome@exemplo.com.';

  @override
  String get qrTooLongText =>
      'O texto não cabe em um QR Code. Reduza o texto para gerar o código.';

  @override
  String get qrTooLongLink =>
      'O endereço não cabe em um QR Code. Use um endereço menor para gerar o código.';

  @override
  String get qrTooLongContact =>
      'O contato não cabe em um QR Code. Reduza os dados para gerar o código.';

  @override
  String get qrTooLongWifi =>
      'Os dados da rede não cabem em um QR Code. Confira o nome e a senha.';

  @override
  String qrLinkOpens(String host) {
    return 'O código abre $host';
  }

  @override
  String get qrLinkOtherAlphabet =>
      'O endereço usa letras de outro alfabeto. Confira antes de usar.';

  @override
  String get qrLinkUnencrypted => 'Com http://, a conexão não é criptografada.';
}
