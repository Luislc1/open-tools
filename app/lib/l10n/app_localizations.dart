// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('pt')];

  /// No description provided for @appTitle.
  ///
  /// In pt, this message translates to:
  /// **'Open Tool'**
  String get appTitle;

  /// No description provided for @tabMenu.
  ///
  /// In pt, this message translates to:
  /// **'Menu'**
  String get tabMenu;

  /// No description provided for @tabHistory.
  ///
  /// In pt, this message translates to:
  /// **'Histórico'**
  String get tabHistory;

  /// No description provided for @tabProfile.
  ///
  /// In pt, this message translates to:
  /// **'Perfil'**
  String get tabProfile;

  /// No description provided for @comingSoon.
  ///
  /// In pt, this message translates to:
  /// **'Em breve'**
  String get comingSoon;

  /// No description provided for @menuFooter.
  ///
  /// In pt, this message translates to:
  /// **'Tudo é feito no seu aparelho.'**
  String get menuFooter;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum código ainda'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyMessage.
  ///
  /// In pt, this message translates to:
  /// **'Cada código que você exportar aparece aqui, para usar de novo.'**
  String get historyEmptyMessage;

  /// No description provided for @createQrCode.
  ///
  /// In pt, this message translates to:
  /// **'Criar QR Code'**
  String get createQrCode;

  /// No description provided for @profileCardTitle.
  ///
  /// In pt, this message translates to:
  /// **'Seu contato em um código'**
  String get profileCardTitle;

  /// No description provided for @profileCardMessage.
  ///
  /// In pt, this message translates to:
  /// **'Preencha uma vez e gere seu QR Code com um toque. Tudo é opcional.'**
  String get profileCardMessage;

  /// No description provided for @profilePrivacyNote.
  ///
  /// In pt, this message translates to:
  /// **'Sem conta. Seus dados ficam só neste aparelho.'**
  String get profilePrivacyNote;

  /// No description provided for @pageNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Página não encontrada.'**
  String get pageNotFound;

  /// No description provided for @backToMenu.
  ///
  /// In pt, this message translates to:
  /// **'Voltar ao menu'**
  String get backToMenu;

  /// No description provided for @toolQrCode.
  ///
  /// In pt, this message translates to:
  /// **'QR Code'**
  String get toolQrCode;

  /// No description provided for @toolPdf.
  ///
  /// In pt, this message translates to:
  /// **'PDF'**
  String get toolPdf;

  /// No description provided for @toolScanner.
  ///
  /// In pt, this message translates to:
  /// **'Digitalizar'**
  String get toolScanner;

  /// No description provided for @toolImage.
  ///
  /// In pt, this message translates to:
  /// **'Imagens'**
  String get toolImage;

  /// No description provided for @toolConverter.
  ///
  /// In pt, this message translates to:
  /// **'Converter arquivos'**
  String get toolConverter;

  /// No description provided for @toolMedia.
  ///
  /// In pt, this message translates to:
  /// **'Áudio e vídeo'**
  String get toolMedia;

  /// No description provided for @toolText.
  ///
  /// In pt, this message translates to:
  /// **'Textos'**
  String get toolText;

  /// No description provided for @toolCalculators.
  ///
  /// In pt, this message translates to:
  /// **'Calculadoras'**
  String get toolCalculators;

  /// No description provided for @qrTypeWifi.
  ///
  /// In pt, this message translates to:
  /// **'Wi-Fi'**
  String get qrTypeWifi;

  /// No description provided for @qrTypeLink.
  ///
  /// In pt, this message translates to:
  /// **'Link'**
  String get qrTypeLink;

  /// No description provided for @qrTypeText.
  ///
  /// In pt, this message translates to:
  /// **'Texto'**
  String get qrTypeText;

  /// No description provided for @qrTypeContact.
  ///
  /// In pt, this message translates to:
  /// **'Contato'**
  String get qrTypeContact;

  /// No description provided for @qrFieldNetwork.
  ///
  /// In pt, this message translates to:
  /// **'Nome da rede'**
  String get qrFieldNetwork;

  /// No description provided for @qrFieldPassword.
  ///
  /// In pt, this message translates to:
  /// **'Senha'**
  String get qrFieldPassword;

  /// No description provided for @qrFieldPasswordHint.
  ///
  /// In pt, this message translates to:
  /// **'Senha da rede'**
  String get qrFieldPasswordHint;

  /// No description provided for @qrFieldSecurity.
  ///
  /// In pt, this message translates to:
  /// **'Segurança'**
  String get qrFieldSecurity;

  /// No description provided for @qrSecurityWpa.
  ///
  /// In pt, this message translates to:
  /// **'WPA'**
  String get qrSecurityWpa;

  /// No description provided for @qrSecurityWep.
  ///
  /// In pt, this message translates to:
  /// **'WEP'**
  String get qrSecurityWep;

  /// No description provided for @qrSecurityOpen.
  ///
  /// In pt, this message translates to:
  /// **'Sem senha'**
  String get qrSecurityOpen;

  /// No description provided for @qrShowPassword.
  ///
  /// In pt, this message translates to:
  /// **'Mostrar'**
  String get qrShowPassword;

  /// No description provided for @qrShowPasswordLabel.
  ///
  /// In pt, this message translates to:
  /// **'Mostrar senha'**
  String get qrShowPasswordLabel;

  /// No description provided for @qrHidePassword.
  ///
  /// In pt, this message translates to:
  /// **'Ocultar'**
  String get qrHidePassword;

  /// No description provided for @qrHidePasswordLabel.
  ///
  /// In pt, this message translates to:
  /// **'Ocultar senha'**
  String get qrHidePasswordLabel;

  /// No description provided for @qrFieldAddress.
  ///
  /// In pt, this message translates to:
  /// **'Endereço'**
  String get qrFieldAddress;

  /// No description provided for @qrFieldMessage.
  ///
  /// In pt, this message translates to:
  /// **'Mensagem'**
  String get qrFieldMessage;

  /// No description provided for @qrFieldName.
  ///
  /// In pt, this message translates to:
  /// **'Nome'**
  String get qrFieldName;

  /// No description provided for @qrFieldPhone.
  ///
  /// In pt, this message translates to:
  /// **'Telefone'**
  String get qrFieldPhone;

  /// No description provided for @qrFieldEmail.
  ///
  /// In pt, this message translates to:
  /// **'E-mail'**
  String get qrFieldEmail;

  /// No description provided for @qrFieldOptional.
  ///
  /// In pt, this message translates to:
  /// **'Opcional'**
  String get qrFieldOptional;

  /// No description provided for @qrExport.
  ///
  /// In pt, this message translates to:
  /// **'Exportar'**
  String get qrExport;

  /// No description provided for @qrColorCode.
  ///
  /// In pt, this message translates to:
  /// **'Código'**
  String get qrColorCode;

  /// No description provided for @qrColorBackground.
  ///
  /// In pt, this message translates to:
  /// **'Fundo'**
  String get qrColorBackground;

  /// No description provided for @qrLogo.
  ///
  /// In pt, this message translates to:
  /// **'Logo'**
  String get qrLogo;

  /// No description provided for @qrPreviewNone.
  ///
  /// In pt, this message translates to:
  /// **'Sem prévia'**
  String get qrPreviewNone;

  /// No description provided for @qrPreviewEmpty.
  ///
  /// In pt, this message translates to:
  /// **'O código aparece aqui'**
  String get qrPreviewEmpty;

  /// No description provided for @qrPreviewLink.
  ///
  /// In pt, this message translates to:
  /// **'QR Code do link'**
  String get qrPreviewLink;

  /// No description provided for @qrPreviewText.
  ///
  /// In pt, this message translates to:
  /// **'QR Code da mensagem'**
  String get qrPreviewText;

  /// No description provided for @qrPreviewContact.
  ///
  /// In pt, this message translates to:
  /// **'QR Code do contato'**
  String get qrPreviewContact;

  /// No description provided for @qrPreviewWifi.
  ///
  /// In pt, this message translates to:
  /// **'QR Code da rede {name}'**
  String qrPreviewWifi(String name);

  /// No description provided for @qrGuideWifi.
  ///
  /// In pt, this message translates to:
  /// **'Escreva o nome da rede e a senha para gerar o código.'**
  String get qrGuideWifi;

  /// No description provided for @qrGuideWifiOpen.
  ///
  /// In pt, this message translates to:
  /// **'Escreva o nome da rede para gerar o código.'**
  String get qrGuideWifiOpen;

  /// No description provided for @qrGuideWifiReopened.
  ///
  /// In pt, this message translates to:
  /// **'A senha não fica guardada. Escreva a senha para gerar o código.'**
  String get qrGuideWifiReopened;

  /// No description provided for @qrGuideLink.
  ///
  /// In pt, this message translates to:
  /// **'Escreva o endereço para gerar o código.'**
  String get qrGuideLink;

  /// No description provided for @qrGuideText.
  ///
  /// In pt, this message translates to:
  /// **'Escreva a mensagem para gerar o código.'**
  String get qrGuideText;

  /// No description provided for @qrGuideContact.
  ///
  /// In pt, this message translates to:
  /// **'Escreva o nome e um telefone ou e-mail para gerar o código.'**
  String get qrGuideContact;

  /// No description provided for @qrErrorLinkEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Escreva o endereço para gerar o código.'**
  String get qrErrorLinkEmpty;

  /// No description provided for @qrErrorLinkSpaceAfter.
  ///
  /// In pt, this message translates to:
  /// **'O endereço tem um espaço. Tire o espaço depois de “{text}” para gerar o código.'**
  String qrErrorLinkSpaceAfter(String text);

  /// No description provided for @qrErrorLinkSpace.
  ///
  /// In pt, this message translates to:
  /// **'O endereço tem um espaço. Tire o espaço para gerar o código.'**
  String get qrErrorLinkSpace;

  /// No description provided for @qrErrorLinkHidden.
  ///
  /// In pt, this message translates to:
  /// **'O endereço tem um caractere que não aparece. Apague e escreva o endereço de novo.'**
  String get qrErrorLinkHidden;

  /// No description provided for @qrErrorLinkUserInfo.
  ///
  /// In pt, this message translates to:
  /// **'O endereço tem um usuário antes do @. Tire o usuário e o @ para gerar o código.'**
  String get qrErrorLinkUserInfo;

  /// No description provided for @qrErrorLinkScheme.
  ///
  /// In pt, this message translates to:
  /// **'O código de link só aceita endereços http ou https. Troque o começo do endereço.'**
  String get qrErrorLinkScheme;

  /// No description provided for @qrErrorLinkDomain.
  ///
  /// In pt, this message translates to:
  /// **'O endereço não parece certo. Confira o domínio, como em exemplo.com.'**
  String get qrErrorLinkDomain;

  /// No description provided for @qrErrorTextEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Escreva a mensagem para gerar o código.'**
  String get qrErrorTextEmpty;

  /// No description provided for @qrErrorWifiNameEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Escreva o nome da rede.'**
  String get qrErrorWifiNameEmpty;

  /// No description provided for @qrErrorWifiNameTooLong.
  ///
  /// In pt, this message translates to:
  /// **'O nome da rede passa de {max} caracteres. Acentos e emojis contam mais. Confira o nome.'**
  String qrErrorWifiNameTooLong(int max);

  /// No description provided for @qrErrorWifiPasswordEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Escreva a senha da rede.'**
  String get qrErrorWifiPasswordEmpty;

  /// No description provided for @qrErrorWpaTooShort.
  ///
  /// In pt, this message translates to:
  /// **'A senha WPA tem pelo menos {min} caracteres. Confira a senha.'**
  String qrErrorWpaTooShort(int min);

  /// No description provided for @qrErrorWpaTooLong.
  ///
  /// In pt, this message translates to:
  /// **'A senha WPA tem no máximo {max} caracteres. Acentos e emojis contam mais.'**
  String qrErrorWpaTooLong(int max);

  /// No description provided for @qrErrorWpaKey.
  ///
  /// In pt, this message translates to:
  /// **'Com 64 caracteres, a senha só aceita números e letras de A a F.'**
  String get qrErrorWpaKey;

  /// No description provided for @qrErrorContactName.
  ///
  /// In pt, this message translates to:
  /// **'Escreva o nome do contato.'**
  String get qrErrorContactName;

  /// No description provided for @qrErrorContactWithoutPhoneOrEmail.
  ///
  /// In pt, this message translates to:
  /// **'Escreva um telefone ou um e-mail.'**
  String get qrErrorContactWithoutPhoneOrEmail;

  /// No description provided for @qrErrorContactPhone.
  ///
  /// In pt, this message translates to:
  /// **'Confira o telefone. Use de {min} a {max} dígitos; +, espaços, traços e parênteses são aceitos.'**
  String qrErrorContactPhone(int min, int max);

  /// No description provided for @qrErrorContactEmail.
  ///
  /// In pt, this message translates to:
  /// **'Confira o e-mail, como em nome@exemplo.com.'**
  String get qrErrorContactEmail;

  /// No description provided for @qrTooLongText.
  ///
  /// In pt, this message translates to:
  /// **'O texto não cabe em um QR Code. Reduza o texto para gerar o código.'**
  String get qrTooLongText;

  /// No description provided for @qrTooLongLink.
  ///
  /// In pt, this message translates to:
  /// **'O endereço não cabe em um QR Code. Use um endereço menor para gerar o código.'**
  String get qrTooLongLink;

  /// No description provided for @qrTooLongContact.
  ///
  /// In pt, this message translates to:
  /// **'O contato não cabe em um QR Code. Reduza os dados para gerar o código.'**
  String get qrTooLongContact;

  /// No description provided for @qrTooLongWifi.
  ///
  /// In pt, this message translates to:
  /// **'Os dados da rede não cabem em um QR Code. Confira o nome e a senha.'**
  String get qrTooLongWifi;

  /// No description provided for @qrLinkOpens.
  ///
  /// In pt, this message translates to:
  /// **'O código abre {host}'**
  String qrLinkOpens(String host);

  /// No description provided for @qrLinkOtherAlphabet.
  ///
  /// In pt, this message translates to:
  /// **'O endereço usa letras de outro alfabeto. Confira antes de usar.'**
  String get qrLinkOtherAlphabet;

  /// No description provided for @qrLinkUnencrypted.
  ///
  /// In pt, this message translates to:
  /// **'Com http://, a conexão não é criptografada.'**
  String get qrLinkUnencrypted;

  /// No description provided for @qrStyleTitle.
  ///
  /// In pt, this message translates to:
  /// **'Aparência'**
  String get qrStyleTitle;

  /// No description provided for @qrStyleUse.
  ///
  /// In pt, this message translates to:
  /// **'Usar esta aparência'**
  String get qrStyleUse;

  /// No description provided for @qrStylePreview.
  ///
  /// In pt, this message translates to:
  /// **'Prévia do QR Code'**
  String get qrStylePreview;

  /// No description provided for @qrStyleHex.
  ///
  /// In pt, this message translates to:
  /// **'HEX'**
  String get qrStyleHex;

  /// No description provided for @qrStyleRedLetter.
  ///
  /// In pt, this message translates to:
  /// **'R'**
  String get qrStyleRedLetter;

  /// No description provided for @qrStyleGreenLetter.
  ///
  /// In pt, this message translates to:
  /// **'G'**
  String get qrStyleGreenLetter;

  /// No description provided for @qrStyleBlueLetter.
  ///
  /// In pt, this message translates to:
  /// **'B'**
  String get qrStyleBlueLetter;

  /// No description provided for @qrStyleRed.
  ///
  /// In pt, this message translates to:
  /// **'Vermelho'**
  String get qrStyleRed;

  /// No description provided for @qrStyleGreen.
  ///
  /// In pt, this message translates to:
  /// **'Verde'**
  String get qrStyleGreen;

  /// No description provided for @qrStyleBlue.
  ///
  /// In pt, this message translates to:
  /// **'Azul'**
  String get qrStyleBlue;

  /// No description provided for @qrStyleCodeSwatch.
  ///
  /// In pt, this message translates to:
  /// **'Cor atual do código: {hex}'**
  String qrStyleCodeSwatch(String hex);

  /// No description provided for @qrStyleBackgroundSwatch.
  ///
  /// In pt, this message translates to:
  /// **'Cor atual do fundo: {hex}'**
  String qrStyleBackgroundSwatch(String hex);

  /// No description provided for @qrStyleHexError.
  ///
  /// In pt, this message translates to:
  /// **'Use # e 6 caracteres, de 0 a 9 e de A a F. A cor continua {color}.'**
  String qrStyleHexError(String color);

  /// No description provided for @qrStyleChannelError.
  ///
  /// In pt, this message translates to:
  /// **'Use um número de 0 a 255. A cor continua {color}.'**
  String qrStyleChannelError(String color);

  /// No description provided for @qrContrastGood.
  ///
  /// In pt, this message translates to:
  /// **'Contraste de {ratio} para 1, bom para leitura'**
  String qrContrastGood(double ratio);

  /// No description provided for @qrContrastLow.
  ///
  /// In pt, this message translates to:
  /// **'Contraste de {ratio} para 1, pode não ser lido'**
  String qrContrastLow(double ratio);

  /// No description provided for @qrContrastNotDarker.
  ///
  /// In pt, this message translates to:
  /// **'O código precisa ser mais escuro que o fundo'**
  String get qrContrastNotDarker;

  /// No description provided for @qrLogoNone.
  ///
  /// In pt, this message translates to:
  /// **'Sem logo'**
  String get qrLogoNone;

  /// No description provided for @qrLogoChosen.
  ///
  /// In pt, this message translates to:
  /// **'Seu logo'**
  String get qrLogoChosen;

  /// No description provided for @qrLogoChoose.
  ///
  /// In pt, this message translates to:
  /// **'Escolher imagem'**
  String get qrLogoChoose;

  /// No description provided for @qrLogoReplace.
  ///
  /// In pt, this message translates to:
  /// **'Trocar imagem'**
  String get qrLogoReplace;

  /// No description provided for @qrLogoRemove.
  ///
  /// In pt, this message translates to:
  /// **'Remover'**
  String get qrLogoRemove;

  /// No description provided for @qrLogoRemoveLabel.
  ///
  /// In pt, this message translates to:
  /// **'Remover logo'**
  String get qrLogoRemoveLabel;

  /// No description provided for @qrLogoDeniedTitle.
  ///
  /// In pt, this message translates to:
  /// **'O Open Tool não tem acesso às fotos'**
  String get qrLogoDeniedTitle;

  /// No description provided for @qrLogoDeniedMessage.
  ///
  /// In pt, this message translates to:
  /// **'Para usar um logo, abra os Ajustes do iPhone, entre em Open Tool e permita Fotos. Sem logo, o código funciona do mesmo jeito.'**
  String get qrLogoDeniedMessage;

  /// No description provided for @qrLogoRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get qrLogoRetry;

  /// No description provided for @qrLogoInvalidTitle.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para usar esta imagem'**
  String get qrLogoInvalidTitle;

  /// No description provided for @qrLogoInvalidMessage.
  ///
  /// In pt, this message translates to:
  /// **'O arquivo pode ser grande demais, estar com defeito ou em um formato que o app não lê. Escolha outra imagem.'**
  String get qrLogoInvalidMessage;

  /// No description provided for @qrReadingOk.
  ///
  /// In pt, this message translates to:
  /// **'Leitura conferida neste aparelho'**
  String get qrReadingOk;

  /// No description provided for @qrReadingFailed.
  ///
  /// In pt, this message translates to:
  /// **'Este código pode não ser lido. Aumente o contraste ou tire o logo.'**
  String get qrReadingFailed;

  /// No description provided for @qrReadingUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para conferir a leitura neste aparelho. Teste com a câmera antes de imprimir.'**
  String get qrReadingUnavailable;

  /// No description provided for @profileEdit.
  ///
  /// In pt, this message translates to:
  /// **'Editar'**
  String get profileEdit;

  /// No description provided for @profileFill.
  ///
  /// In pt, this message translates to:
  /// **'Preencher contato'**
  String get profileFill;

  /// No description provided for @profileCreateQrCode.
  ///
  /// In pt, this message translates to:
  /// **'Criar meu QR Code'**
  String get profileCreateQrCode;

  /// No description provided for @profileCardLabel.
  ///
  /// In pt, this message translates to:
  /// **'Seu contato'**
  String get profileCardLabel;

  /// No description provided for @profileMine.
  ///
  /// In pt, this message translates to:
  /// **'Meu contato'**
  String get profileMine;

  /// No description provided for @profileName.
  ///
  /// In pt, this message translates to:
  /// **'Nome'**
  String get profileName;

  /// No description provided for @profilePhone.
  ///
  /// In pt, this message translates to:
  /// **'Telefone'**
  String get profilePhone;

  /// No description provided for @profileEmail.
  ///
  /// In pt, this message translates to:
  /// **'E-mail'**
  String get profileEmail;

  /// No description provided for @profileOptional.
  ///
  /// In pt, this message translates to:
  /// **'Opcional'**
  String get profileOptional;

  /// No description provided for @profileUse.
  ///
  /// In pt, this message translates to:
  /// **'Usado só para preencher o seu QR Code de contato. Fica neste aparelho.'**
  String get profileUse;

  /// No description provided for @profileSave.
  ///
  /// In pt, this message translates to:
  /// **'Salvar'**
  String get profileSave;

  /// No description provided for @profileDelete.
  ///
  /// In pt, this message translates to:
  /// **'Apagar meus dados'**
  String get profileDelete;

  /// No description provided for @profileDeleteQuestion.
  ///
  /// In pt, this message translates to:
  /// **'Apagar seus dados?'**
  String get profileDeleteQuestion;

  /// No description provided for @profileDeleteDetail.
  ///
  /// In pt, this message translates to:
  /// **'Seu nome, telefone e e-mail saem deste aparelho e não dá para recuperar.'**
  String get profileDeleteDetail;

  /// No description provided for @profileDeleteConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Apagar'**
  String get profileDeleteConfirm;

  /// No description provided for @profileKeep.
  ///
  /// In pt, this message translates to:
  /// **'Manter'**
  String get profileKeep;

  /// No description provided for @profilePhoneError.
  ///
  /// In pt, this message translates to:
  /// **'Confira o telefone. Use de {min} a {max} dígitos; +, espaços, traços e parênteses são aceitos.'**
  String profilePhoneError(int min, int max);

  /// No description provided for @profileEmailError.
  ///
  /// In pt, this message translates to:
  /// **'Confira o e-mail, como em nome@exemplo.com.'**
  String get profileEmailError;

  /// No description provided for @profileNotSaved.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para guardar. Nada foi gravado. Tente de novo.'**
  String get profileNotSaved;

  /// No description provided for @profileNotDeleted.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para apagar. Tente de novo.'**
  String get profileNotDeleted;

  /// No description provided for @profileUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir seu contato neste aparelho. Nada foi alterado.'**
  String get profileUnavailable;

  /// No description provided for @profileRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get profileRetry;

  /// No description provided for @profileTheme.
  ///
  /// In pt, this message translates to:
  /// **'Tema'**
  String get profileTheme;

  /// No description provided for @themeSystem.
  ///
  /// In pt, this message translates to:
  /// **'Sistema'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In pt, this message translates to:
  /// **'Branco'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In pt, this message translates to:
  /// **'Preto'**
  String get themeDark;

  /// No description provided for @themeNotSaved.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para guardar o tema. Ele volta ao anterior quando o app reabrir.'**
  String get themeNotSaved;

  /// No description provided for @profileAbout.
  ///
  /// In pt, this message translates to:
  /// **'Sobre'**
  String get profileAbout;

  /// No description provided for @aboutVersion.
  ///
  /// In pt, this message translates to:
  /// **'Versão'**
  String get aboutVersion;

  /// No description provided for @aboutLicense.
  ///
  /// In pt, this message translates to:
  /// **'Licença'**
  String get aboutLicense;

  /// No description provided for @aboutThirdParty.
  ///
  /// In pt, this message translates to:
  /// **'Licenças de terceiros'**
  String get aboutThirdParty;

  /// No description provided for @aboutPrivacy.
  ///
  /// In pt, this message translates to:
  /// **'Privacidade'**
  String get aboutPrivacy;

  /// No description provided for @privacyCollectTitle.
  ///
  /// In pt, this message translates to:
  /// **'O Open Tool não coleta nada'**
  String get privacyCollectTitle;

  /// No description provided for @privacyCollectText.
  ///
  /// In pt, this message translates to:
  /// **'O app não tem conta, anúncios nem rastreamento e não envia seus dados para nenhum servidor.'**
  String get privacyCollectText;

  /// No description provided for @privacyStoredTitle.
  ///
  /// In pt, this message translates to:
  /// **'O que fica no aparelho'**
  String get privacyStoredTitle;

  /// No description provided for @privacyStoredText.
  ///
  /// In pt, this message translates to:
  /// **'Os códigos do histórico, o logo que você escolher, seu contato no Perfil e o tema. A senha de Wi-Fi não é guardada. O app pede ao iPhone para não incluir no backup os códigos, o logo e o contato, então não conte com eles ao trocar de aparelho. O tema entra no backup.'**
  String get privacyStoredText;

  /// No description provided for @privacyDeleteTitle.
  ///
  /// In pt, this message translates to:
  /// **'Como apagar'**
  String get privacyDeleteTitle;

  /// No description provided for @privacyDeleteText.
  ///
  /// In pt, this message translates to:
  /// **'Apague um código ou todos no Histórico e seu contato no Perfil. Remover o app apaga tudo do aparelho.'**
  String get privacyDeleteText;

  /// No description provided for @privacyShareTitle.
  ///
  /// In pt, this message translates to:
  /// **'Quando algo sai do aparelho'**
  String get privacyShareTitle;

  /// No description provided for @privacyShareText.
  ///
  /// In pt, this message translates to:
  /// **'Só quando você compartilha ou salva um arquivo.'**
  String get privacyShareText;

  /// No description provided for @privacySourceTitle.
  ///
  /// In pt, this message translates to:
  /// **'Código aberto'**
  String get privacySourceTitle;

  /// No description provided for @privacySourceText.
  ///
  /// In pt, this message translates to:
  /// **'Qualquer pessoa pode conferir como o app funciona em github.com/Luislc1/open-tools.'**
  String get privacySourceText;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
