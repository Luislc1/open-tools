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

  /// No description provided for @qrCategory.
  ///
  /// In pt, this message translates to:
  /// **'Criação de códigos'**
  String get qrCategory;

  /// No description provided for @qrDescription.
  ///
  /// In pt, this message translates to:
  /// **'Para Wi-Fi, link, texto ou contato'**
  String get qrDescription;

  /// No description provided for @qrLogoNotLoaded.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para carregar o logo salvo. O código abre sem ele.'**
  String get qrLogoNotLoaded;

  /// No description provided for @toolQrCode.
  ///
  /// In pt, this message translates to:
  /// **'QR Code'**
  String get toolQrCode;

  /// No description provided for @createTitle.
  ///
  /// In pt, this message translates to:
  /// **'Criar: {type}'**
  String createTitle(String type);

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
  /// **'Seu nome, telefone e e-mail saem do Perfil e não dá para recuperar. Os códigos que estão no Histórico continuam lá.'**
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
  /// **'Os códigos do histórico, com o que você escreveu neles, a aparência e o logo, seu contato no Perfil, o tema e se o histórico está ligado. De uma rede Wi-Fi ficam o nome e o tipo de segurança: a senha não é guardada. O app pede ao iPhone para não incluir no backup os códigos, o logo e o contato, então não conte com eles ao trocar de aparelho. O tema e a opção do histórico entram no backup. No PDF e no Digitalizar, o app trabalha em cópias temporárias dos arquivos e das fotos, apagadas quando você sai da ferramenta. O arquivo gerado que você salva ou compartilha é apagado pouco depois. O que sobrar sai na próxima abertura.'**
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

  /// No description provided for @historyLoading.
  ///
  /// In pt, this message translates to:
  /// **'Carregando o histórico'**
  String get historyLoading;

  /// No description provided for @historyReadFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir o histórico. Nada foi apagado.'**
  String get historyReadFailed;

  /// No description provided for @historyRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get historyRetry;

  /// No description provided for @historyClearAll.
  ///
  /// In pt, this message translates to:
  /// **'Apagar tudo'**
  String get historyClearAll;

  /// No description provided for @historyToday.
  ///
  /// In pt, this message translates to:
  /// **'Hoje'**
  String get historyToday;

  /// No description provided for @historyYesterday.
  ///
  /// In pt, this message translates to:
  /// **'Ontem'**
  String get historyYesterday;

  /// No description provided for @historyLastDays.
  ///
  /// In pt, this message translates to:
  /// **'Últimos 7 dias'**
  String get historyLastDays;

  /// No description provided for @historyTypeLink.
  ///
  /// In pt, this message translates to:
  /// **'Link'**
  String get historyTypeLink;

  /// No description provided for @historyTypeText.
  ///
  /// In pt, this message translates to:
  /// **'Texto'**
  String get historyTypeText;

  /// No description provided for @historyTypeContact.
  ///
  /// In pt, this message translates to:
  /// **'Contato'**
  String get historyTypeContact;

  /// No description provided for @historyTypeWifi.
  ///
  /// In pt, this message translates to:
  /// **'Wi-Fi, senha não guardada'**
  String get historyTypeWifi;

  /// No description provided for @historyTypeWifiOpen.
  ///
  /// In pt, this message translates to:
  /// **'Wi-Fi, sem senha'**
  String get historyTypeWifiOpen;

  /// No description provided for @historyFooter.
  ///
  /// In pt, this message translates to:
  /// **'Fica só neste aparelho.'**
  String get historyFooter;

  /// No description provided for @historyDelete.
  ///
  /// In pt, this message translates to:
  /// **'Apagar'**
  String get historyDelete;

  /// No description provided for @historyDeleteFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para apagar. A lista foi atualizada.'**
  String get historyDeleteFailed;

  /// No description provided for @historyClearQuestion.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Apagar o código?} other{Apagar os {count} códigos?}}'**
  String historyClearQuestion(int count);

  /// No description provided for @historyClearAllQuestion.
  ///
  /// In pt, this message translates to:
  /// **'Apagar todos os códigos?'**
  String get historyClearAllQuestion;

  /// No description provided for @historyClearDetail.
  ///
  /// In pt, this message translates to:
  /// **'Eles saem deste aparelho e não dá para recuperar.'**
  String get historyClearDetail;

  /// No description provided for @historyKeep.
  ///
  /// In pt, this message translates to:
  /// **'Manter'**
  String get historyKeep;

  /// No description provided for @historyOffTitle.
  ///
  /// In pt, this message translates to:
  /// **'O histórico está desligado'**
  String get historyOffTitle;

  /// No description provided for @historyOffMessage.
  ///
  /// In pt, this message translates to:
  /// **'Os códigos que você exportar não ficam guardados. Você pode ligar quando quiser.'**
  String get historyOffMessage;

  /// No description provided for @historyTurnOn.
  ///
  /// In pt, this message translates to:
  /// **'Ligar histórico'**
  String get historyTurnOn;

  /// No description provided for @historyOffBanner.
  ///
  /// In pt, this message translates to:
  /// **'O histórico está desligado. Códigos novos não são guardados, e os que já estão aqui continuam.'**
  String get historyOffBanner;

  /// No description provided for @historyTurnOnShort.
  ///
  /// In pt, this message translates to:
  /// **'Ligar'**
  String get historyTurnOnShort;

  /// No description provided for @historyToggleFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para mudar a opção do histórico. Tente de novo.'**
  String get historyToggleFailed;

  /// No description provided for @historyMoreFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para carregar os códigos mais antigos.'**
  String get historyMoreFailed;

  /// No description provided for @historySection.
  ///
  /// In pt, this message translates to:
  /// **'Histórico'**
  String get historySection;

  /// No description provided for @historyKeepHere.
  ///
  /// In pt, this message translates to:
  /// **'Guardar neste aparelho'**
  String get historyKeepHere;

  /// No description provided for @historyOffKeeps.
  ///
  /// In pt, this message translates to:
  /// **'Desligar não apaga os códigos já guardados.'**
  String get historyOffKeeps;

  /// No description provided for @historyErase.
  ///
  /// In pt, this message translates to:
  /// **'Apagar histórico'**
  String get historyErase;

  /// No description provided for @historyEraseQuestion.
  ///
  /// In pt, this message translates to:
  /// **'Apagar o histórico?'**
  String get historyEraseQuestion;

  /// No description provided for @historyEraseDone.
  ///
  /// In pt, this message translates to:
  /// **'Histórico apagado.'**
  String get historyEraseDone;

  /// No description provided for @historyEraseFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para apagar. Tente de novo.'**
  String get historyEraseFailed;

  /// No description provided for @historySettingUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para ler a opção do histórico neste aparelho.'**
  String get historySettingUnavailable;

  /// No description provided for @exportTitle.
  ///
  /// In pt, this message translates to:
  /// **'Exportar'**
  String get exportTitle;

  /// No description provided for @exportFormat.
  ///
  /// In pt, this message translates to:
  /// **'Formato'**
  String get exportFormat;

  /// No description provided for @exportPng.
  ///
  /// In pt, this message translates to:
  /// **'PNG, para mensagens e documentos'**
  String get exportPng;

  /// No description provided for @exportSvg.
  ///
  /// In pt, this message translates to:
  /// **'SVG, para gráfica, em qualquer tamanho'**
  String get exportSvg;

  /// No description provided for @exportWidth.
  ///
  /// In pt, this message translates to:
  /// **'Largura'**
  String get exportWidth;

  /// No description provided for @exportWidthOption.
  ///
  /// In pt, this message translates to:
  /// **'{pixels} px'**
  String exportWidthOption(String pixels);

  /// No description provided for @exportPrintSize.
  ///
  /// In pt, this message translates to:
  /// **'até {cm} cm'**
  String exportPrintSize(int cm);

  /// No description provided for @exportPrintNote.
  ///
  /// In pt, this message translates to:
  /// **'Tamanho impresso com boa nitidez'**
  String get exportPrintNote;

  /// No description provided for @exportWifiWarning.
  ///
  /// In pt, this message translates to:
  /// **'Quem ler este código consegue ver a senha da rede.'**
  String get exportWifiWarning;

  /// No description provided for @exportShare.
  ///
  /// In pt, this message translates to:
  /// **'Salvar ou compartilhar'**
  String get exportShare;

  /// No description provided for @exportPreparing.
  ///
  /// In pt, this message translates to:
  /// **'Preparando o {format}'**
  String exportPreparing(String format);

  /// No description provided for @exportCancelNote.
  ///
  /// In pt, this message translates to:
  /// **'Se você voltar, a exportação é cancelada. Seus dados continuam aqui.'**
  String get exportCancelNote;

  /// No description provided for @exportDone.
  ///
  /// In pt, this message translates to:
  /// **'Pronto'**
  String get exportDone;

  /// No description provided for @exportRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get exportRetry;

  /// No description provided for @exportAnyway.
  ///
  /// In pt, this message translates to:
  /// **'Exportar mesmo assim'**
  String get exportAnyway;

  /// No description provided for @exportAdjust.
  ///
  /// In pt, this message translates to:
  /// **'Voltar e ajustar'**
  String get exportAdjust;

  /// No description provided for @exportOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para criar o arquivo porque falta espaço no aparelho. Libere espaço ou escolha uma largura menor.'**
  String get exportOutOfSpace;

  /// No description provided for @exportInvalidLogo.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para criar o arquivo com este logo. Volte e escolha outra imagem ou remova o logo.'**
  String get exportInvalidLogo;

  /// No description provided for @exportWriteFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para criar o arquivo. Tente de novo.'**
  String get exportWriteFailed;

  /// No description provided for @exportShareFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir o compartilhamento. Tente de novo.'**
  String get exportShareFailed;

  /// No description provided for @exportHistoryFailed.
  ///
  /// In pt, this message translates to:
  /// **'O arquivo foi exportado, mas não deu para guardar o código no histórico.'**
  String get exportHistoryFailed;

  /// No description provided for @exportKindWifi.
  ///
  /// In pt, this message translates to:
  /// **'Wi-Fi, {security}'**
  String exportKindWifi(String security);

  /// No description provided for @exportKindWifiOpen.
  ///
  /// In pt, this message translates to:
  /// **'Wi-Fi, sem senha'**
  String get exportKindWifiOpen;

  /// No description provided for @favoriteTool.
  ///
  /// In pt, this message translates to:
  /// **'Favoritar {name}'**
  String favoriteTool(String name);

  /// No description provided for @unfavoriteTool.
  ///
  /// In pt, this message translates to:
  /// **'Tirar {name} dos favoritos'**
  String unfavoriteTool(String name);

  /// No description provided for @favoriteAdded.
  ///
  /// In pt, this message translates to:
  /// **'{name} nos favoritos, no topo do menu'**
  String favoriteAdded(String name);

  /// No description provided for @favoriteRemoved.
  ///
  /// In pt, this message translates to:
  /// **'{name} fora dos favoritos'**
  String favoriteRemoved(String name);

  /// No description provided for @favoritesNotSaved.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para guardar os favoritos. Eles voltam ao anterior quando o app reabrir.'**
  String get favoritesNotSaved;

  /// No description provided for @pdfCategory.
  ///
  /// In pt, this message translates to:
  /// **'Documentos'**
  String get pdfCategory;

  /// No description provided for @pdfDescription.
  ///
  /// In pt, this message translates to:
  /// **'Para unir, dividir e organizar páginas'**
  String get pdfDescription;

  /// No description provided for @pdfShortcutMerge.
  ///
  /// In pt, this message translates to:
  /// **'Unir'**
  String get pdfShortcutMerge;

  /// No description provided for @pdfShortcutSplit.
  ///
  /// In pt, this message translates to:
  /// **'Dividir'**
  String get pdfShortcutSplit;

  /// No description provided for @pdfShortcutOrganize.
  ///
  /// In pt, this message translates to:
  /// **'Organizar'**
  String get pdfShortcutOrganize;

  /// No description provided for @pdfShortcutImages.
  ///
  /// In pt, this message translates to:
  /// **'Imagens'**
  String get pdfShortcutImages;

  /// No description provided for @pdfMergeTitle.
  ///
  /// In pt, this message translates to:
  /// **'Unir PDFs'**
  String get pdfMergeTitle;

  /// No description provided for @pdfMergeEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Escolha dois ou mais PDFs'**
  String get pdfMergeEmptyTitle;

  /// No description provided for @pdfMergeEmptyMessage.
  ///
  /// In pt, this message translates to:
  /// **'Eles viram um arquivo só, na ordem que você definir. Os originais não mudam.'**
  String get pdfMergeEmptyMessage;

  /// No description provided for @pdfMergeChoose.
  ///
  /// In pt, this message translates to:
  /// **'Escolher PDFs'**
  String get pdfMergeChoose;

  /// No description provided for @pdfMergeAdd.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar PDF'**
  String get pdfMergeAdd;

  /// No description provided for @pdfMergeCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 arquivo} other{{count} arquivos}}'**
  String pdfMergeCount(int count);

  /// No description provided for @pdfMergePages.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página} other{{count} páginas}}'**
  String pdfMergePages(int count);

  /// No description provided for @pdfMergeDetails.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página} other{{count} páginas}} · {size} MB'**
  String pdfMergeDetails(int count, double size);

  /// No description provided for @pdfMergeReadingFile.
  ///
  /// In pt, this message translates to:
  /// **'Lendo o arquivo'**
  String get pdfMergeReadingFile;

  /// No description provided for @pdfMergeReading.
  ///
  /// In pt, this message translates to:
  /// **'Lendo os arquivos'**
  String get pdfMergeReading;

  /// No description provided for @pdfMergeCopying.
  ///
  /// In pt, this message translates to:
  /// **'Copiando os arquivos'**
  String get pdfMergeCopying;

  /// No description provided for @pdfMergeSigned.
  ///
  /// In pt, this message translates to:
  /// **'Assinado'**
  String get pdfMergeSigned;

  /// No description provided for @pdfMergeForm.
  ///
  /// In pt, this message translates to:
  /// **'Formulário'**
  String get pdfMergeForm;

  /// No description provided for @pdfMergePosition.
  ///
  /// In pt, this message translates to:
  /// **'posição {position} de {total}'**
  String pdfMergePosition(int position, int total);

  /// No description provided for @pdfMergeHandle.
  ///
  /// In pt, this message translates to:
  /// **'Mover {name}. Arraste para mudar a ordem'**
  String pdfMergeHandle(String name);

  /// No description provided for @pdfMergeMoveUp.
  ///
  /// In pt, this message translates to:
  /// **'Mover para cima'**
  String get pdfMergeMoveUp;

  /// No description provided for @pdfMergeMoveDown.
  ///
  /// In pt, this message translates to:
  /// **'Mover para baixo'**
  String get pdfMergeMoveDown;

  /// No description provided for @pdfMergeMoved.
  ///
  /// In pt, this message translates to:
  /// **'{name}, posição {position} de {total}'**
  String pdfMergeMoved(String name, int position, int total);

  /// No description provided for @pdfMergeRemove.
  ///
  /// In pt, this message translates to:
  /// **'Tirar {name} da lista'**
  String pdfMergeRemove(String name);

  /// No description provided for @pdfMergeRemoved.
  ///
  /// In pt, this message translates to:
  /// **'{name} saiu da lista'**
  String pdfMergeRemoved(String name);

  /// No description provided for @pdfMergeOrderNote.
  ///
  /// In pt, this message translates to:
  /// **'O PDF sai na ordem da lista. Os originais não mudam.'**
  String get pdfMergeOrderNote;

  /// No description provided for @pdfMergeNeedTwo.
  ///
  /// In pt, this message translates to:
  /// **'Escolha pelo menos dois PDFs.'**
  String get pdfMergeNeedTwo;

  /// No description provided for @pdfMergeAction.
  ///
  /// In pt, this message translates to:
  /// **'Unir'**
  String get pdfMergeAction;

  /// No description provided for @pdfMergeActionCount.
  ///
  /// In pt, this message translates to:
  /// **'Unir {count} PDFs'**
  String pdfMergeActionCount(int count);

  /// No description provided for @pdfMergeBefore.
  ///
  /// In pt, this message translates to:
  /// **'Antes de unir'**
  String get pdfMergeBefore;

  /// No description provided for @pdfMergeLossSignature.
  ///
  /// In pt, this message translates to:
  /// **'Assinatura: a de {name} deixa de valer no arquivo novo.'**
  String pdfMergeLossSignature(String name);

  /// No description provided for @pdfMergeLossForm.
  ///
  /// In pt, this message translates to:
  /// **'Formulário: o que foi preenchido em {name} continua visível, mas os campos podem deixar de ser editáveis.'**
  String pdfMergeLossForm(String name);

  /// No description provided for @pdfMergeLossBookmarks.
  ///
  /// In pt, this message translates to:
  /// **'Marcadores: ficam só os do primeiro arquivo da lista. Os de {name} saem.'**
  String pdfMergeLossBookmarks(String name);

  /// No description provided for @pdfMergeRefusedTitle.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 arquivo não entrou.} other{{count} arquivos não entraram.}}'**
  String pdfMergeRefusedTitle(int count);

  /// No description provided for @pdfMergeRefusedTitleKept.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 arquivo não entrou. Os outros continuam na lista.} other{{count} arquivos não entraram. Os outros continuam na lista.}}'**
  String pdfMergeRefusedTitleKept(int count);

  /// No description provided for @pdfMergeRefusedPassword.
  ///
  /// In pt, this message translates to:
  /// **'{name} tem senha. O Open Tool não abre arquivos com senha.'**
  String pdfMergeRefusedPassword(String name);

  /// No description provided for @pdfMergeRefusedCorrupted.
  ///
  /// In pt, this message translates to:
  /// **'{name} está danificado e não abre.'**
  String pdfMergeRefusedCorrupted(String name);

  /// No description provided for @pdfMergeRefusedRestricted.
  ///
  /// In pt, this message translates to:
  /// **'{name} não permite alterações. Quem criou o arquivo bloqueou mudanças.'**
  String pdfMergeRefusedRestricted(String name);

  /// No description provided for @pdfMergeRefusedPages.
  ///
  /// In pt, this message translates to:
  /// **'{name} tem mais de {max} páginas. O Open Tool abre até {max}.'**
  String pdfMergeRefusedPages(String name, int max);

  /// No description provided for @pdfMergeRefusedMemory.
  ///
  /// In pt, this message translates to:
  /// **'{name} não abriu porque o aparelho ficou sem memória.'**
  String pdfMergeRefusedMemory(String name);

  /// No description provided for @pdfMergeRefusedOther.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir {name}.'**
  String pdfMergeRefusedOther(String name);

  /// No description provided for @pdfMergeDismiss.
  ///
  /// In pt, this message translates to:
  /// **'Entendi'**
  String get pdfMergeDismiss;

  /// No description provided for @pdfMergeMerging.
  ///
  /// In pt, this message translates to:
  /// **'Unindo os arquivos'**
  String get pdfMergeMerging;

  /// No description provided for @pdfMergeMergingCount.
  ///
  /// In pt, this message translates to:
  /// **'Unindo os arquivos: {done} de {total}'**
  String pdfMergeMergingCount(int done, int total);

  /// No description provided for @pdfMergePercent.
  ///
  /// In pt, this message translates to:
  /// **'{percent}%'**
  String pdfMergePercent(int percent);

  /// No description provided for @pdfMergeSaving.
  ///
  /// In pt, this message translates to:
  /// **'Gravando o arquivo'**
  String get pdfMergeSaving;

  /// No description provided for @pdfMergeCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get pdfMergeCancel;

  /// No description provided for @pdfMergeCancelNote.
  ///
  /// In pt, this message translates to:
  /// **'Se cancelar, nada é salvo. Os originais não mudam.'**
  String get pdfMergeCancelNote;

  /// No description provided for @pdfMergeCancelling.
  ///
  /// In pt, this message translates to:
  /// **'Cancelando.'**
  String get pdfMergeCancelling;

  /// No description provided for @pdfMergeCancellingSave.
  ///
  /// In pt, this message translates to:
  /// **'Cancelando. O arquivo é descartado assim que a gravação terminar.'**
  String get pdfMergeCancellingSave;

  /// No description provided for @pdfMergeCancelled.
  ///
  /// In pt, this message translates to:
  /// **'Cancelado. Nada foi salvo.'**
  String get pdfMergeCancelled;

  /// No description provided for @pdfMergeOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para criar o PDF porque falta espaço no aparelho. Libere uns {size} MB e tente de novo.'**
  String pdfMergeOutOfSpace(int size);

  /// No description provided for @pdfMergeCopyOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para copiar os arquivos porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get pdfMergeCopyOutOfSpace;

  /// No description provided for @pdfMergeOutOfMemory.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos páginas e tente de novo.'**
  String get pdfMergeOutOfMemory;

  /// No description provided for @pdfMergeFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para concluir. Os originais não mudaram. Tente de novo.'**
  String get pdfMergeFailed;

  /// No description provided for @pdfMergeRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get pdfMergeRetry;

  /// No description provided for @pdfMergeReady.
  ///
  /// In pt, this message translates to:
  /// **'PDF pronto'**
  String get pdfMergeReady;

  /// No description provided for @pdfMergeFileName.
  ///
  /// In pt, this message translates to:
  /// **'Nome do arquivo'**
  String get pdfMergeFileName;

  /// No description provided for @pdfMergeFileNameEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Escreva um nome para o arquivo.'**
  String get pdfMergeFileNameEmpty;

  /// No description provided for @pdfMergeNotKept.
  ///
  /// In pt, this message translates to:
  /// **'O Open Tool não guarda PDFs. Salve ou compartilhe antes de sair desta tela.'**
  String get pdfMergeNotKept;

  /// No description provided for @pdfMergeShare.
  ///
  /// In pt, this message translates to:
  /// **'Salvar ou compartilhar'**
  String get pdfMergeShare;

  /// No description provided for @pdfMergeDone.
  ///
  /// In pt, this message translates to:
  /// **'Pronto'**
  String get pdfMergeDone;

  /// No description provided for @pdfMergeShareFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir o compartilhamento. Tente de novo.'**
  String get pdfMergeShareFailed;

  /// No description provided for @pdfMergeShareOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para compartilhar porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get pdfMergeShareOutOfSpace;

  /// No description provided for @pdfSplitTitle.
  ///
  /// In pt, this message translates to:
  /// **'Dividir PDF'**
  String get pdfSplitTitle;

  /// No description provided for @pdfSplitEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Escolha um PDF'**
  String get pdfSplitEmptyTitle;

  /// No description provided for @pdfSplitEmptyMessage.
  ///
  /// In pt, this message translates to:
  /// **'Depois diga quais páginas vão para cada arquivo. O original não muda.'**
  String get pdfSplitEmptyMessage;

  /// No description provided for @pdfSplitChoose.
  ///
  /// In pt, this message translates to:
  /// **'Escolher PDF'**
  String get pdfSplitChoose;

  /// No description provided for @pdfSplitChange.
  ///
  /// In pt, this message translates to:
  /// **'Trocar'**
  String get pdfSplitChange;

  /// No description provided for @pdfSplitChangeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Trocar o PDF'**
  String get pdfSplitChangeLabel;

  /// No description provided for @pdfSplitOnlyFirst.
  ///
  /// In pt, this message translates to:
  /// **'Só dá para dividir um PDF por vez. Os outros que você escolheu ficaram de fora.'**
  String get pdfSplitOnlyFirst;

  /// No description provided for @pdfSplitDetails.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página} other{{count} páginas}} · {size} MB'**
  String pdfSplitDetails(int count, double size);

  /// No description provided for @pdfSplitChosen.
  ///
  /// In pt, this message translates to:
  /// **'{name}, {count, plural, =1{1 página} other{{count} páginas}}'**
  String pdfSplitChosen(String name, int count);

  /// No description provided for @pdfSplitReadingFile.
  ///
  /// In pt, this message translates to:
  /// **'Lendo o arquivo'**
  String get pdfSplitReadingFile;

  /// No description provided for @pdfSplitCopying.
  ///
  /// In pt, this message translates to:
  /// **'Copiando o arquivo'**
  String get pdfSplitCopying;

  /// No description provided for @pdfSplitSigned.
  ///
  /// In pt, this message translates to:
  /// **'Assinado'**
  String get pdfSplitSigned;

  /// No description provided for @pdfSplitForm.
  ///
  /// In pt, this message translates to:
  /// **'Formulário'**
  String get pdfSplitForm;

  /// No description provided for @pdfSplitMode.
  ///
  /// In pt, this message translates to:
  /// **'Como dividir'**
  String get pdfSplitMode;

  /// No description provided for @pdfSplitByRanges.
  ///
  /// In pt, this message translates to:
  /// **'Por intervalos de páginas'**
  String get pdfSplitByRanges;

  /// No description provided for @pdfSplitEveryPage.
  ///
  /// In pt, this message translates to:
  /// **'Uma página por arquivo'**
  String get pdfSplitEveryPage;

  /// No description provided for @pdfSplitRangesLabel.
  ///
  /// In pt, this message translates to:
  /// **'Páginas de cada arquivo'**
  String get pdfSplitRangesLabel;

  /// No description provided for @pdfSplitRangesHint.
  ///
  /// In pt, this message translates to:
  /// **'1-3, 5'**
  String get pdfSplitRangesHint;

  /// No description provided for @pdfSplitRangesHelp.
  ///
  /// In pt, this message translates to:
  /// **'{total, plural, =1{Hífen junta páginas e vírgula separa arquivos. O arquivo tem 1 página.} other{Hífen junta páginas e vírgula separa arquivos. O arquivo tem {total} páginas.}}'**
  String pdfSplitRangesHelp(int total);

  /// No description provided for @pdfSplitErrorEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Escreva as páginas de cada arquivo. Exemplo: 1-3, 5.'**
  String get pdfSplitErrorEmpty;

  /// No description provided for @pdfSplitErrorCharacters.
  ///
  /// In pt, this message translates to:
  /// **'Use só números, hífen e vírgula. Exemplo: 1-3, 5.'**
  String get pdfSplitErrorCharacters;

  /// No description provided for @pdfSplitErrorFormat.
  ///
  /// In pt, this message translates to:
  /// **'“{part}” não é um intervalo. Use o formato 1-3.'**
  String pdfSplitErrorFormat(String part);

  /// No description provided for @pdfSplitErrorZero.
  ///
  /// In pt, this message translates to:
  /// **'As páginas começam em 1.'**
  String get pdfSplitErrorZero;

  /// No description provided for @pdfSplitErrorOutside.
  ///
  /// In pt, this message translates to:
  /// **'{total, plural, =1{A página {page} não existe. O arquivo tem 1 página.} other{A página {page} não existe. O arquivo tem {total} páginas.}}'**
  String pdfSplitErrorOutside(String page, int total);

  /// No description provided for @pdfSplitErrorInverted.
  ///
  /// In pt, this message translates to:
  /// **'Escreva do menor para o maior: {last}-{first}, não {first}-{last}.'**
  String pdfSplitErrorInverted(String first, String last);

  /// No description provided for @pdfSplitErrorTooMany.
  ///
  /// In pt, this message translates to:
  /// **'{max, plural, =1{São {count} intervalos, e o arquivo tem 1 página. Faça no máximo 1 arquivo.} other{São {count} intervalos, e o arquivo tem {max} páginas. Faça no máximo {max} arquivos.}}'**
  String pdfSplitErrorTooMany(int count, int max);

  /// No description provided for @pdfSplitPreview.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Vai gerar 1 arquivo} other{Vai gerar {count} arquivos}}'**
  String pdfSplitPreview(int count);

  /// No description provided for @pdfSplitPreviewEveryPage.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Vai gerar 1 arquivo, um por página} other{Vai gerar {count} arquivos, um por página}}'**
  String pdfSplitPreviewEveryPage(int count);

  /// No description provided for @pdfSplitPages.
  ///
  /// In pt, this message translates to:
  /// **'Páginas {first} a {last}'**
  String pdfSplitPages(String first, String last);

  /// No description provided for @pdfSplitPage.
  ///
  /// In pt, this message translates to:
  /// **'Página {page}'**
  String pdfSplitPage(String page);

  /// No description provided for @pdfSplitMore.
  ///
  /// In pt, this message translates to:
  /// **'E mais {count}'**
  String pdfSplitMore(int count);

  /// No description provided for @pdfSplitMany.
  ///
  /// In pt, this message translates to:
  /// **'São {count} arquivos. Pode demorar. Dá para cancelar a qualquer momento.'**
  String pdfSplitMany(int count);

  /// No description provided for @pdfSplitBefore.
  ///
  /// In pt, this message translates to:
  /// **'Antes de dividir'**
  String get pdfSplitBefore;

  /// No description provided for @pdfSplitLossSignature.
  ///
  /// In pt, this message translates to:
  /// **'Assinatura: a de {name} deixa de valer nos arquivos novos.'**
  String pdfSplitLossSignature(String name);

  /// No description provided for @pdfSplitLossForm.
  ///
  /// In pt, this message translates to:
  /// **'Formulário: o que foi preenchido em {name} continua visível, mas os campos podem deixar de ser editáveis.'**
  String pdfSplitLossForm(String name);

  /// No description provided for @pdfSplitLossLinks.
  ///
  /// In pt, this message translates to:
  /// **'Links: os que levam a páginas de outro arquivo são retirados.'**
  String get pdfSplitLossLinks;

  /// No description provided for @pdfSplitLossBookmarks.
  ///
  /// In pt, this message translates to:
  /// **'Marcadores: os que levam a páginas de outro arquivo são retirados.'**
  String get pdfSplitLossBookmarks;

  /// No description provided for @pdfSplitRefusedTitle.
  ///
  /// In pt, this message translates to:
  /// **'O arquivo não entrou.'**
  String get pdfSplitRefusedTitle;

  /// No description provided for @pdfSplitRefusedTitleKept.
  ///
  /// In pt, this message translates to:
  /// **'O arquivo não entrou. O anterior continua aqui.'**
  String get pdfSplitRefusedTitleKept;

  /// No description provided for @pdfSplitRefusedPassword.
  ///
  /// In pt, this message translates to:
  /// **'{name} tem senha. O Open Tool não abre arquivos com senha.'**
  String pdfSplitRefusedPassword(String name);

  /// No description provided for @pdfSplitRefusedCorrupted.
  ///
  /// In pt, this message translates to:
  /// **'{name} está danificado e não abre.'**
  String pdfSplitRefusedCorrupted(String name);

  /// No description provided for @pdfSplitRefusedRestricted.
  ///
  /// In pt, this message translates to:
  /// **'{name} não permite alterações. Quem criou o arquivo bloqueou mudanças.'**
  String pdfSplitRefusedRestricted(String name);

  /// No description provided for @pdfSplitRefusedPages.
  ///
  /// In pt, this message translates to:
  /// **'{name} tem mais de {max} páginas. O Open Tool abre até {max}.'**
  String pdfSplitRefusedPages(String name, int max);

  /// No description provided for @pdfSplitRefusedMemory.
  ///
  /// In pt, this message translates to:
  /// **'{name} não abriu porque o aparelho ficou sem memória.'**
  String pdfSplitRefusedMemory(String name);

  /// No description provided for @pdfSplitRefusedOther.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir {name}.'**
  String pdfSplitRefusedOther(String name);

  /// No description provided for @pdfSplitDismiss.
  ///
  /// In pt, this message translates to:
  /// **'Entendi'**
  String get pdfSplitDismiss;

  /// No description provided for @pdfSplitAction.
  ///
  /// In pt, this message translates to:
  /// **'Dividir'**
  String get pdfSplitAction;

  /// No description provided for @pdfSplitActionOne.
  ///
  /// In pt, this message translates to:
  /// **'Criar 1 arquivo'**
  String get pdfSplitActionOne;

  /// No description provided for @pdfSplitActionCount.
  ///
  /// In pt, this message translates to:
  /// **'Dividir em {count} arquivos'**
  String pdfSplitActionCount(int count);

  /// No description provided for @pdfSplitSplitting.
  ///
  /// In pt, this message translates to:
  /// **'Dividindo o arquivo'**
  String get pdfSplitSplitting;

  /// No description provided for @pdfSplitSplittingCount.
  ///
  /// In pt, this message translates to:
  /// **'Dividindo o arquivo: {done} de {total}'**
  String pdfSplitSplittingCount(int done, int total);

  /// No description provided for @pdfSplitPercent.
  ///
  /// In pt, this message translates to:
  /// **'{percent}%'**
  String pdfSplitPercent(int percent);

  /// No description provided for @pdfSplitSaving.
  ///
  /// In pt, this message translates to:
  /// **'Gravando o arquivo'**
  String get pdfSplitSaving;

  /// No description provided for @pdfSplitCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get pdfSplitCancel;

  /// No description provided for @pdfSplitCancelNote.
  ///
  /// In pt, this message translates to:
  /// **'Se cancelar, nada é salvo. O original não muda.'**
  String get pdfSplitCancelNote;

  /// No description provided for @pdfSplitCancelling.
  ///
  /// In pt, this message translates to:
  /// **'Cancelando.'**
  String get pdfSplitCancelling;

  /// No description provided for @pdfSplitCancellingSave.
  ///
  /// In pt, this message translates to:
  /// **'Cancelando. Os arquivos são descartados assim que a gravação terminar.'**
  String get pdfSplitCancellingSave;

  /// No description provided for @pdfSplitCancelled.
  ///
  /// In pt, this message translates to:
  /// **'Cancelado. Nada foi salvo.'**
  String get pdfSplitCancelled;

  /// No description provided for @pdfSplitOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para criar os arquivos porque falta espaço no aparelho. Libere uns {size} MB e tente de novo.'**
  String pdfSplitOutOfSpace(int size);

  /// No description provided for @pdfSplitCopyOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para copiar o arquivo porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get pdfSplitCopyOutOfSpace;

  /// No description provided for @pdfSplitOutOfMemory.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos páginas e tente de novo.'**
  String get pdfSplitOutOfMemory;

  /// No description provided for @pdfSplitFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para concluir. O original não mudou. Tente de novo.'**
  String get pdfSplitFailed;

  /// No description provided for @pdfSplitRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get pdfSplitRetry;

  /// No description provided for @pdfSplitReady.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 PDF pronto} other{{count} PDFs prontos}}'**
  String pdfSplitReady(int count);

  /// No description provided for @pdfSplitFrom.
  ///
  /// In pt, this message translates to:
  /// **'De {name}'**
  String pdfSplitFrom(String name);

  /// No description provided for @pdfSplitFileName.
  ///
  /// In pt, this message translates to:
  /// **'Começo do nome'**
  String get pdfSplitFileName;

  /// No description provided for @pdfSplitFileNameEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Escreva o começo do nome.'**
  String get pdfSplitFileNameEmpty;

  /// No description provided for @pdfSplitNotKept.
  ///
  /// In pt, this message translates to:
  /// **'O Open Tool não guarda PDFs. Salve ou compartilhe antes de sair desta tela.'**
  String get pdfSplitNotKept;

  /// No description provided for @pdfSplitShare.
  ///
  /// In pt, this message translates to:
  /// **'Salvar ou compartilhar'**
  String get pdfSplitShare;

  /// No description provided for @pdfSplitShareCount.
  ///
  /// In pt, this message translates to:
  /// **'Salvar ou compartilhar os {count}'**
  String pdfSplitShareCount(int count);

  /// No description provided for @pdfSplitDone.
  ///
  /// In pt, this message translates to:
  /// **'Pronto'**
  String get pdfSplitDone;

  /// No description provided for @pdfSplitShareFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir o compartilhamento. Tente de novo.'**
  String get pdfSplitShareFailed;

  /// No description provided for @pdfSplitShareOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para compartilhar porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get pdfSplitShareOutOfSpace;

  /// No description provided for @pdfOrganizeTitle.
  ///
  /// In pt, this message translates to:
  /// **'Organizar páginas'**
  String get pdfOrganizeTitle;

  /// No description provided for @pdfOrganizeEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Escolha um PDF'**
  String get pdfOrganizeEmptyTitle;

  /// No description provided for @pdfOrganizeEmptyMessage.
  ///
  /// In pt, this message translates to:
  /// **'Você vai poder mudar a ordem, girar, excluir e extrair páginas. O original não muda.'**
  String get pdfOrganizeEmptyMessage;

  /// No description provided for @pdfOrganizeChoose.
  ///
  /// In pt, this message translates to:
  /// **'Escolher PDF'**
  String get pdfOrganizeChoose;

  /// No description provided for @pdfOrganizeChange.
  ///
  /// In pt, this message translates to:
  /// **'Trocar'**
  String get pdfOrganizeChange;

  /// No description provided for @pdfOrganizeChangeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Trocar o PDF'**
  String get pdfOrganizeChangeLabel;

  /// No description provided for @pdfOrganizeOnlyFirst.
  ///
  /// In pt, this message translates to:
  /// **'Só dá para organizar um PDF por vez. Os outros que você escolheu ficaram de fora.'**
  String get pdfOrganizeOnlyFirst;

  /// No description provided for @pdfOrganizeReadingFile.
  ///
  /// In pt, this message translates to:
  /// **'Lendo o arquivo'**
  String get pdfOrganizeReadingFile;

  /// No description provided for @pdfOrganizeCopying.
  ///
  /// In pt, this message translates to:
  /// **'Copiando o arquivo'**
  String get pdfOrganizeCopying;

  /// No description provided for @pdfOrganizeSigned.
  ///
  /// In pt, this message translates to:
  /// **'Assinado'**
  String get pdfOrganizeSigned;

  /// No description provided for @pdfOrganizeForm.
  ///
  /// In pt, this message translates to:
  /// **'Formulário'**
  String get pdfOrganizeForm;

  /// No description provided for @pdfOrganizeDetails.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página} other{{count} páginas}} · {size} MB'**
  String pdfOrganizeDetails(int count, double size);

  /// No description provided for @pdfOrganizeChosen.
  ///
  /// In pt, this message translates to:
  /// **'{name}, {count, plural, =1{1 página} other{{count} páginas}}'**
  String pdfOrganizeChosen(String name, int count);

  /// No description provided for @pdfOrganizeHint.
  ///
  /// In pt, this message translates to:
  /// **'Toque para escolher páginas. Segure e arraste para mudar a ordem.'**
  String get pdfOrganizeHint;

  /// No description provided for @pdfOrganizePages.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página} other{{count} páginas}}'**
  String pdfOrganizePages(int count);

  /// No description provided for @pdfOrganizeSelected.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 escolhida} other{{count} escolhidas}}'**
  String pdfOrganizeSelected(int count);

  /// No description provided for @pdfOrganizeClear.
  ///
  /// In pt, this message translates to:
  /// **'Limpar'**
  String get pdfOrganizeClear;

  /// No description provided for @pdfOrganizeUndo.
  ///
  /// In pt, this message translates to:
  /// **'Desfazer'**
  String get pdfOrganizeUndo;

  /// No description provided for @pdfOrganizeUndone.
  ///
  /// In pt, this message translates to:
  /// **'Desfeito'**
  String get pdfOrganizeUndone;

  /// No description provided for @pdfOrganizePage.
  ///
  /// In pt, this message translates to:
  /// **'Página {number}'**
  String pdfOrganizePage(int number);

  /// No description provided for @pdfOrganizePageRotated.
  ///
  /// In pt, this message translates to:
  /// **'{number}, girada'**
  String pdfOrganizePageRotated(int number);

  /// No description provided for @pdfOrganizeRotatedDegrees.
  ///
  /// In pt, this message translates to:
  /// **'girada {degrees} graus'**
  String pdfOrganizeRotatedDegrees(int degrees);

  /// No description provided for @pdfOrganizePosition.
  ///
  /// In pt, this message translates to:
  /// **'posição {position} de {count}'**
  String pdfOrganizePosition(int position, int count);

  /// No description provided for @pdfOrganizeTools.
  ///
  /// In pt, this message translates to:
  /// **'Páginas escolhidas'**
  String get pdfOrganizeTools;

  /// No description provided for @pdfOrganizeEarlier.
  ///
  /// In pt, this message translates to:
  /// **'Antes'**
  String get pdfOrganizeEarlier;

  /// No description provided for @pdfOrganizeLater.
  ///
  /// In pt, this message translates to:
  /// **'Depois'**
  String get pdfOrganizeLater;

  /// No description provided for @pdfOrganizeRotate.
  ///
  /// In pt, this message translates to:
  /// **'Girar'**
  String get pdfOrganizeRotate;

  /// No description provided for @pdfOrganizeDelete.
  ///
  /// In pt, this message translates to:
  /// **'Excluir'**
  String get pdfOrganizeDelete;

  /// No description provided for @pdfOrganizeExtract.
  ///
  /// In pt, this message translates to:
  /// **'Extrair'**
  String get pdfOrganizeExtract;

  /// No description provided for @pdfOrganizeMoveEarlier.
  ///
  /// In pt, this message translates to:
  /// **'Mover para antes'**
  String get pdfOrganizeMoveEarlier;

  /// No description provided for @pdfOrganizeMoveLater.
  ///
  /// In pt, this message translates to:
  /// **'Mover para depois'**
  String get pdfOrganizeMoveLater;

  /// No description provided for @pdfOrganizeRotateLeft.
  ///
  /// In pt, this message translates to:
  /// **'Girar à esquerda'**
  String get pdfOrganizeRotateLeft;

  /// No description provided for @pdfOrganizeRotateRight.
  ///
  /// In pt, this message translates to:
  /// **'Girar à direita'**
  String get pdfOrganizeRotateRight;

  /// No description provided for @pdfOrganizeMoveNeedsBlock.
  ///
  /// In pt, this message translates to:
  /// **'Para mover, escolha uma página ou páginas vizinhas.'**
  String get pdfOrganizeMoveNeedsBlock;

  /// No description provided for @pdfOrganizeMoved.
  ///
  /// In pt, this message translates to:
  /// **'Página {number} na posição {position} de {count}'**
  String pdfOrganizeMoved(int number, int position, int count);

  /// No description provided for @pdfOrganizeMovedMany.
  ///
  /// In pt, this message translates to:
  /// **'{pages} páginas movidas para a posição {position}'**
  String pdfOrganizeMovedMany(int pages, int position);

  /// No description provided for @pdfOrganizeTurnedRight.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Página girada à direita} other{{count} páginas giradas à direita}}'**
  String pdfOrganizeTurnedRight(int count);

  /// No description provided for @pdfOrganizeTurnedLeft.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Página girada à esquerda} other{{count} páginas giradas à esquerda}}'**
  String pdfOrganizeTurnedLeft(int count);

  /// No description provided for @pdfOrganizeDeleted.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página excluída. Dá para desfazer.} other{{count} páginas excluídas. Dá para desfazer.}}'**
  String pdfOrganizeDeleted(int count);

  /// No description provided for @pdfOrganizeAllSelected.
  ///
  /// In pt, this message translates to:
  /// **'Não dá para excluir todas. Deixe pelo menos uma página.'**
  String get pdfOrganizeAllSelected;

  /// No description provided for @pdfOrganizeBefore.
  ///
  /// In pt, this message translates to:
  /// **'Antes de gerar'**
  String get pdfOrganizeBefore;

  /// No description provided for @pdfOrganizeBeforeExtract.
  ///
  /// In pt, this message translates to:
  /// **'Antes de extrair. {losses} Toque em Extrair de novo para continuar.'**
  String pdfOrganizeBeforeExtract(String losses);

  /// No description provided for @pdfOrganizeLossSignature.
  ///
  /// In pt, this message translates to:
  /// **'Assinatura: a de {name} deixa de valer no arquivo novo.'**
  String pdfOrganizeLossSignature(String name);

  /// No description provided for @pdfOrganizeLossForm.
  ///
  /// In pt, this message translates to:
  /// **'Formulário: o que foi preenchido em {name} continua visível, mas os campos podem deixar de ser editáveis.'**
  String pdfOrganizeLossForm(String name);

  /// No description provided for @pdfOrganizeLossLinks.
  ///
  /// In pt, this message translates to:
  /// **'Links: os que levam a páginas que ficarem de fora são retirados.'**
  String get pdfOrganizeLossLinks;

  /// No description provided for @pdfOrganizeLossBookmarks.
  ///
  /// In pt, this message translates to:
  /// **'Marcadores: os que levam a páginas que ficarem de fora são retirados.'**
  String get pdfOrganizeLossBookmarks;

  /// No description provided for @pdfOrganizeRefusedTitle.
  ///
  /// In pt, this message translates to:
  /// **'O arquivo não entrou.'**
  String get pdfOrganizeRefusedTitle;

  /// No description provided for @pdfOrganizeRefusedTitleKept.
  ///
  /// In pt, this message translates to:
  /// **'O arquivo não entrou. O anterior continua aqui.'**
  String get pdfOrganizeRefusedTitleKept;

  /// No description provided for @pdfOrganizeRefusedPassword.
  ///
  /// In pt, this message translates to:
  /// **'{name} tem senha. O Open Tool não abre arquivos com senha.'**
  String pdfOrganizeRefusedPassword(String name);

  /// No description provided for @pdfOrganizeRefusedCorrupted.
  ///
  /// In pt, this message translates to:
  /// **'{name} está danificado e não abre.'**
  String pdfOrganizeRefusedCorrupted(String name);

  /// No description provided for @pdfOrganizeRefusedRestricted.
  ///
  /// In pt, this message translates to:
  /// **'{name} não permite alterações. Quem criou o arquivo bloqueou mudanças.'**
  String pdfOrganizeRefusedRestricted(String name);

  /// No description provided for @pdfOrganizeRefusedMemory.
  ///
  /// In pt, this message translates to:
  /// **'{name} não abriu porque o aparelho ficou sem memória.'**
  String pdfOrganizeRefusedMemory(String name);

  /// No description provided for @pdfOrganizeRefusedOther.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir {name}.'**
  String pdfOrganizeRefusedOther(String name);

  /// No description provided for @pdfOrganizeRefusedPages.
  ///
  /// In pt, this message translates to:
  /// **'{name} tem mais de {max} páginas. O Open Tool abre até {max}.'**
  String pdfOrganizeRefusedPages(String name, int max);

  /// No description provided for @pdfOrganizeDismiss.
  ///
  /// In pt, this message translates to:
  /// **'Entendi'**
  String get pdfOrganizeDismiss;

  /// No description provided for @pdfOrganizeAction.
  ///
  /// In pt, this message translates to:
  /// **'Gerar PDF'**
  String get pdfOrganizeAction;

  /// No description provided for @pdfOrganizeGenerating.
  ///
  /// In pt, this message translates to:
  /// **'Gerando o PDF'**
  String get pdfOrganizeGenerating;

  /// No description provided for @pdfOrganizeGeneratingCount.
  ///
  /// In pt, this message translates to:
  /// **'Gerando o PDF: {done} de {total}'**
  String pdfOrganizeGeneratingCount(int done, int total);

  /// No description provided for @pdfOrganizePercent.
  ///
  /// In pt, this message translates to:
  /// **'{percent}%'**
  String pdfOrganizePercent(int percent);

  /// No description provided for @pdfOrganizeSaving.
  ///
  /// In pt, this message translates to:
  /// **'Gravando o arquivo'**
  String get pdfOrganizeSaving;

  /// No description provided for @pdfOrganizeCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get pdfOrganizeCancel;

  /// No description provided for @pdfOrganizeCancelNote.
  ///
  /// In pt, this message translates to:
  /// **'Se cancelar, nada é salvo. O original não muda.'**
  String get pdfOrganizeCancelNote;

  /// No description provided for @pdfOrganizeCancelling.
  ///
  /// In pt, this message translates to:
  /// **'Cancelando.'**
  String get pdfOrganizeCancelling;

  /// No description provided for @pdfOrganizeCancellingSave.
  ///
  /// In pt, this message translates to:
  /// **'Cancelando. O arquivo é descartado assim que a gravação terminar.'**
  String get pdfOrganizeCancellingSave;

  /// No description provided for @pdfOrganizeCancelled.
  ///
  /// In pt, this message translates to:
  /// **'Cancelado. Nada foi salvo.'**
  String get pdfOrganizeCancelled;

  /// No description provided for @pdfOrganizeOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para criar o PDF porque falta espaço no aparelho. Libere uns {size} MB e tente de novo.'**
  String pdfOrganizeOutOfSpace(int size);

  /// No description provided for @pdfOrganizeCopyOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para copiar o arquivo porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get pdfOrganizeCopyOutOfSpace;

  /// No description provided for @pdfOrganizeOutOfMemory.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos páginas e tente de novo.'**
  String get pdfOrganizeOutOfMemory;

  /// No description provided for @pdfOrganizeFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para concluir. O original não mudou. Tente de novo.'**
  String get pdfOrganizeFailed;

  /// No description provided for @pdfOrganizeRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get pdfOrganizeRetry;

  /// No description provided for @pdfOrganizeFileName.
  ///
  /// In pt, this message translates to:
  /// **'Nome do arquivo'**
  String get pdfOrganizeFileName;

  /// No description provided for @pdfOrganizeFileNameEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Escreva um nome para o arquivo.'**
  String get pdfOrganizeFileNameEmpty;

  /// No description provided for @pdfOrganizeNotKept.
  ///
  /// In pt, this message translates to:
  /// **'O Open Tool não guarda PDFs. Salve ou compartilhe antes de sair desta tela.'**
  String get pdfOrganizeNotKept;

  /// No description provided for @pdfOrganizeShare.
  ///
  /// In pt, this message translates to:
  /// **'Salvar ou compartilhar'**
  String get pdfOrganizeShare;

  /// No description provided for @pdfOrganizeDone.
  ///
  /// In pt, this message translates to:
  /// **'Pronto'**
  String get pdfOrganizeDone;

  /// No description provided for @pdfOrganizeShareFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir o compartilhamento. Tente de novo.'**
  String get pdfOrganizeShareFailed;

  /// No description provided for @pdfOrganizeShareOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para compartilhar porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get pdfOrganizeShareOutOfSpace;

  /// No description provided for @pdfOrganizeReady.
  ///
  /// In pt, this message translates to:
  /// **'PDF pronto'**
  String get pdfOrganizeReady;

  /// No description provided for @pdfOrganizeExtracted.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página, extraída de {name}} other{{count} páginas, extraídas de {name}}}'**
  String pdfOrganizeExtracted(int count, String name);

  /// No description provided for @pdfImagesTitle.
  ///
  /// In pt, this message translates to:
  /// **'Imagens para PDF'**
  String get pdfImagesTitle;

  /// No description provided for @pdfImagesEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Escolha as imagens'**
  String get pdfImagesEmptyTitle;

  /// No description provided for @pdfImagesEmptyMessage.
  ///
  /// In pt, this message translates to:
  /// **'Cada imagem vira uma página. Pode ser JPEG, PNG ou HEIC.'**
  String get pdfImagesEmptyMessage;

  /// No description provided for @pdfImagesChooseGallery.
  ///
  /// In pt, this message translates to:
  /// **'Escolher na galeria'**
  String get pdfImagesChooseGallery;

  /// No description provided for @pdfImagesChooseFiles.
  ///
  /// In pt, this message translates to:
  /// **'Escolher nos arquivos'**
  String get pdfImagesChooseFiles;

  /// No description provided for @pdfImagesAddGallery.
  ///
  /// In pt, this message translates to:
  /// **'Da galeria'**
  String get pdfImagesAddGallery;

  /// No description provided for @pdfImagesAddFiles.
  ///
  /// In pt, this message translates to:
  /// **'Dos arquivos'**
  String get pdfImagesAddFiles;

  /// No description provided for @pdfImagesCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 imagem} other{{count} imagens}}'**
  String pdfImagesCount(int count);

  /// No description provided for @pdfImagesPages.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página} other{{count} páginas}}'**
  String pdfImagesPages(int count);

  /// No description provided for @pdfImagesDetails.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página} other{{count} páginas}} · {size} MB'**
  String pdfImagesDetails(int count, double size);

  /// No description provided for @pdfImagesSize.
  ///
  /// In pt, this message translates to:
  /// **'{size} MB'**
  String pdfImagesSize(double size);

  /// No description provided for @pdfImagesReadingFile.
  ///
  /// In pt, this message translates to:
  /// **'Lendo a imagem'**
  String get pdfImagesReadingFile;

  /// No description provided for @pdfImagesReading.
  ///
  /// In pt, this message translates to:
  /// **'Lendo as imagens'**
  String get pdfImagesReading;

  /// No description provided for @pdfImagesCopying.
  ///
  /// In pt, this message translates to:
  /// **'Copiando as imagens'**
  String get pdfImagesCopying;

  /// No description provided for @pdfImagesPosition.
  ///
  /// In pt, this message translates to:
  /// **'posição {position} de {total}'**
  String pdfImagesPosition(int position, int total);

  /// No description provided for @pdfImagesHandle.
  ///
  /// In pt, this message translates to:
  /// **'Mover {name}. Arraste para mudar a ordem'**
  String pdfImagesHandle(String name);

  /// No description provided for @pdfImagesMoveUp.
  ///
  /// In pt, this message translates to:
  /// **'Mover para cima'**
  String get pdfImagesMoveUp;

  /// No description provided for @pdfImagesMoveDown.
  ///
  /// In pt, this message translates to:
  /// **'Mover para baixo'**
  String get pdfImagesMoveDown;

  /// No description provided for @pdfImagesMoved.
  ///
  /// In pt, this message translates to:
  /// **'{name}, posição {position} de {total}'**
  String pdfImagesMoved(String name, int position, int total);

  /// No description provided for @pdfImagesRemove.
  ///
  /// In pt, this message translates to:
  /// **'Tirar {name} da lista'**
  String pdfImagesRemove(String name);

  /// No description provided for @pdfImagesRemoveAction.
  ///
  /// In pt, this message translates to:
  /// **'Tirar da lista'**
  String get pdfImagesRemoveAction;

  /// No description provided for @pdfImagesRemoved.
  ///
  /// In pt, this message translates to:
  /// **'{name} saiu da lista'**
  String pdfImagesRemoved(String name);

  /// No description provided for @pdfImagesOrderNote.
  ///
  /// In pt, this message translates to:
  /// **'Cada imagem vira uma página, na ordem da lista.'**
  String get pdfImagesOrderNote;

  /// No description provided for @pdfImagesPageSize.
  ///
  /// In pt, this message translates to:
  /// **'Tamanho da página'**
  String get pdfImagesPageSize;

  /// No description provided for @pdfImagesSizeA4.
  ///
  /// In pt, this message translates to:
  /// **'A4'**
  String get pdfImagesSizeA4;

  /// No description provided for @pdfImagesSizeA4Note.
  ///
  /// In pt, this message translates to:
  /// **'De pé ou deitada, como a imagem'**
  String get pdfImagesSizeA4Note;

  /// No description provided for @pdfImagesSizeImage.
  ///
  /// In pt, this message translates to:
  /// **'Da imagem'**
  String get pdfImagesSizeImage;

  /// No description provided for @pdfImagesSizeImageNote.
  ///
  /// In pt, this message translates to:
  /// **'A página fica do tamanho da foto'**
  String get pdfImagesSizeImageNote;

  /// No description provided for @pdfImagesMetadata.
  ///
  /// In pt, this message translates to:
  /// **'A localização, a data e outros dados das fotos não vão para o PDF.'**
  String get pdfImagesMetadata;

  /// No description provided for @pdfImagesAction.
  ///
  /// In pt, this message translates to:
  /// **'Criar PDF'**
  String get pdfImagesAction;

  /// No description provided for @pdfImagesActionCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Criar PDF com 1 imagem} other{Criar PDF com {count} imagens}}'**
  String pdfImagesActionCount(int count);

  /// No description provided for @pdfImagesRefusedTitle.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 imagem não entrou.} other{{count} imagens não entraram.}}'**
  String pdfImagesRefusedTitle(int count);

  /// No description provided for @pdfImagesRefusedTitleKept.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 imagem não entrou. As outras continuam na lista.} other{{count} imagens não entraram. As outras continuam na lista.}}'**
  String pdfImagesRefusedTitleKept(int count);

  /// No description provided for @pdfImagesRefusedTooLarge.
  ///
  /// In pt, this message translates to:
  /// **'{name} é grande demais para abrir neste aparelho. Use uma cópia menor da imagem.'**
  String pdfImagesRefusedTooLarge(String name);

  /// No description provided for @pdfImagesRefusedFormat.
  ///
  /// In pt, this message translates to:
  /// **'{name} não é JPEG, PNG nem HEIC.'**
  String pdfImagesRefusedFormat(String name);

  /// No description provided for @pdfImagesRefusedUnreadable.
  ///
  /// In pt, this message translates to:
  /// **'{name} não abriu. Escolha outra imagem.'**
  String pdfImagesRefusedUnreadable(String name);

  /// No description provided for @pdfImagesRefusedMemory.
  ///
  /// In pt, this message translates to:
  /// **'{name} não abriu porque o aparelho ficou sem memória.'**
  String pdfImagesRefusedMemory(String name);

  /// No description provided for @pdfImagesRefusedOther.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir {name}.'**
  String pdfImagesRefusedOther(String name);

  /// No description provided for @pdfImagesDismiss.
  ///
  /// In pt, this message translates to:
  /// **'Entendi'**
  String get pdfImagesDismiss;

  /// No description provided for @pdfImagesGenerating.
  ///
  /// In pt, this message translates to:
  /// **'Criando o PDF'**
  String get pdfImagesGenerating;

  /// No description provided for @pdfImagesGeneratingCount.
  ///
  /// In pt, this message translates to:
  /// **'Criando o PDF: {done} de {total}'**
  String pdfImagesGeneratingCount(int done, int total);

  /// No description provided for @pdfImagesPercent.
  ///
  /// In pt, this message translates to:
  /// **'{percent}%'**
  String pdfImagesPercent(int percent);

  /// No description provided for @pdfImagesSaving.
  ///
  /// In pt, this message translates to:
  /// **'Gravando o arquivo'**
  String get pdfImagesSaving;

  /// No description provided for @pdfImagesCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get pdfImagesCancel;

  /// No description provided for @pdfImagesCancelNote.
  ///
  /// In pt, this message translates to:
  /// **'Se cancelar, nada é salvo. Os originais não mudam.'**
  String get pdfImagesCancelNote;

  /// No description provided for @pdfImagesCancelling.
  ///
  /// In pt, this message translates to:
  /// **'Cancelando.'**
  String get pdfImagesCancelling;

  /// No description provided for @pdfImagesCancellingSave.
  ///
  /// In pt, this message translates to:
  /// **'Cancelando. O arquivo é descartado assim que a gravação terminar.'**
  String get pdfImagesCancellingSave;

  /// No description provided for @pdfImagesCancelled.
  ///
  /// In pt, this message translates to:
  /// **'Cancelado. Nada foi salvo.'**
  String get pdfImagesCancelled;

  /// No description provided for @pdfImagesOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para criar o PDF porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get pdfImagesOutOfSpace;

  /// No description provided for @pdfImagesCopyOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para copiar as imagens porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get pdfImagesCopyOutOfSpace;

  /// No description provided for @pdfImagesOutOfMemory.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos imagens e tente de novo.'**
  String get pdfImagesOutOfMemory;

  /// No description provided for @pdfImagesPermissionDenied.
  ///
  /// In pt, this message translates to:
  /// **'O aparelho não deixou o app abrir a galeria. Escolha nos arquivos ou confira as restrições do aparelho.'**
  String get pdfImagesPermissionDenied;

  /// No description provided for @pdfImagesBrokenWhileGenerating.
  ///
  /// In pt, this message translates to:
  /// **'{name} não abriu. Tire essa imagem da lista e crie o PDF de novo.'**
  String pdfImagesBrokenWhileGenerating(String name);

  /// No description provided for @pdfImagesFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para concluir. Os originais não mudaram. Tente de novo.'**
  String get pdfImagesFailed;

  /// No description provided for @pdfImagesRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get pdfImagesRetry;

  /// No description provided for @pdfImagesReady.
  ///
  /// In pt, this message translates to:
  /// **'PDF pronto'**
  String get pdfImagesReady;

  /// No description provided for @pdfImagesFileName.
  ///
  /// In pt, this message translates to:
  /// **'Nome do arquivo'**
  String get pdfImagesFileName;

  /// No description provided for @pdfImagesFileNameEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Escreva um nome para o arquivo.'**
  String get pdfImagesFileNameEmpty;

  /// No description provided for @pdfImagesNotKept.
  ///
  /// In pt, this message translates to:
  /// **'O Open Tool não guarda PDFs. Salve ou compartilhe antes de sair desta tela.'**
  String get pdfImagesNotKept;

  /// No description provided for @pdfImagesShare.
  ///
  /// In pt, this message translates to:
  /// **'Salvar ou compartilhar'**
  String get pdfImagesShare;

  /// No description provided for @pdfImagesDone.
  ///
  /// In pt, this message translates to:
  /// **'Pronto'**
  String get pdfImagesDone;

  /// No description provided for @pdfImagesShareFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir o compartilhamento. Tente de novo.'**
  String get pdfImagesShareFailed;

  /// No description provided for @pdfImagesShareOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para compartilhar porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get pdfImagesShareOutOfSpace;

  /// No description provided for @scannerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Digitalizar'**
  String get scannerTitle;

  /// No description provided for @scannerCategory.
  ///
  /// In pt, this message translates to:
  /// **'Documentos'**
  String get scannerCategory;

  /// No description provided for @scannerDescription.
  ///
  /// In pt, this message translates to:
  /// **'Para fotografar folhas e salvar em PDF ou JPEG'**
  String get scannerDescription;

  /// No description provided for @scannerShortcutCamera.
  ///
  /// In pt, this message translates to:
  /// **'Câmera'**
  String get scannerShortcutCamera;

  /// No description provided for @scannerShortcutCameraLabel.
  ///
  /// In pt, this message translates to:
  /// **'Fotografar com a câmera'**
  String get scannerShortcutCameraLabel;

  /// No description provided for @scannerShortcutPhotos.
  ///
  /// In pt, this message translates to:
  /// **'Fotos'**
  String get scannerShortcutPhotos;

  /// No description provided for @scannerShortcutPhotosLabel.
  ///
  /// In pt, this message translates to:
  /// **'Digitalizar fotos já tiradas, da galeria ou dos arquivos'**
  String get scannerShortcutPhotosLabel;

  /// No description provided for @scannerPageCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página} other{{count} páginas}}'**
  String scannerPageCount(int count);

  /// No description provided for @scannerUndo.
  ///
  /// In pt, this message translates to:
  /// **'Desfazer'**
  String get scannerUndo;

  /// No description provided for @scannerUndone.
  ///
  /// In pt, this message translates to:
  /// **'Desfeito'**
  String get scannerUndone;

  /// No description provided for @scannerReviewHint.
  ///
  /// In pt, this message translates to:
  /// **'Toque numa página para mudar o filtro, girar ou ajustar os cantos. Segure e arraste para mudar a ordem.'**
  String get scannerReviewHint;

  /// No description provided for @scannerPageLabel.
  ///
  /// In pt, this message translates to:
  /// **'Página {number} de {count}, {filter}'**
  String scannerPageLabel(int number, int count, String filter);

  /// No description provided for @scannerPageCaption.
  ///
  /// In pt, this message translates to:
  /// **'{number} · {filter}'**
  String scannerPageCaption(int number, String filter);

  /// No description provided for @scannerTapToEdit.
  ///
  /// In pt, this message translates to:
  /// **'Toque para editar'**
  String get scannerTapToEdit;

  /// No description provided for @scannerRotatedDegrees.
  ///
  /// In pt, this message translates to:
  /// **'{degrees, plural, =0{Na posição original} other{Girada {degrees} graus}}'**
  String scannerRotatedDegrees(int degrees);

  /// No description provided for @scannerSheetNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Folha não encontrada, ajuste os cantos'**
  String get scannerSheetNotFound;

  /// No description provided for @scannerAdjustTag.
  ///
  /// In pt, this message translates to:
  /// **'Ajustar'**
  String get scannerAdjustTag;

  /// No description provided for @scannerMoveEarlier.
  ///
  /// In pt, this message translates to:
  /// **'Mover para antes'**
  String get scannerMoveEarlier;

  /// No description provided for @scannerMoveLater.
  ///
  /// In pt, this message translates to:
  /// **'Mover para depois'**
  String get scannerMoveLater;

  /// No description provided for @scannerMoved.
  ///
  /// In pt, this message translates to:
  /// **'Página movida para a posição {position} de {count}'**
  String scannerMoved(int position, int count);

  /// No description provided for @scannerRotate.
  ///
  /// In pt, this message translates to:
  /// **'Girar'**
  String get scannerRotate;

  /// No description provided for @scannerCorners.
  ///
  /// In pt, this message translates to:
  /// **'Cantos'**
  String get scannerCorners;

  /// No description provided for @scannerAdjustCorners.
  ///
  /// In pt, this message translates to:
  /// **'Ajustar os cantos'**
  String get scannerAdjustCorners;

  /// No description provided for @scannerDelete.
  ///
  /// In pt, this message translates to:
  /// **'Excluir'**
  String get scannerDelete;

  /// No description provided for @scannerDeletePage.
  ///
  /// In pt, this message translates to:
  /// **'Excluir a página {number}'**
  String scannerDeletePage(int number);

  /// No description provided for @scannerDeleted.
  ///
  /// In pt, this message translates to:
  /// **'Página {number} excluída. Dá para desfazer.'**
  String scannerDeleted(int number);

  /// No description provided for @scannerCameraMore.
  ///
  /// In pt, this message translates to:
  /// **'Fotografar mais'**
  String get scannerCameraMore;

  /// No description provided for @scannerAddPhotos.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar fotos'**
  String get scannerAddPhotos;

  /// No description provided for @scannerTakePhoto.
  ///
  /// In pt, this message translates to:
  /// **'Fotografar'**
  String get scannerTakePhoto;

  /// No description provided for @scannerExport.
  ///
  /// In pt, this message translates to:
  /// **'Exportar'**
  String get scannerExport;

  /// No description provided for @scannerSavingPages.
  ///
  /// In pt, this message translates to:
  /// **'Gravando as páginas'**
  String get scannerSavingPages;

  /// No description provided for @scannerPhotosFromGallery.
  ///
  /// In pt, this message translates to:
  /// **'Fotos da galeria'**
  String get scannerPhotosFromGallery;

  /// No description provided for @scannerPhotosFromFiles.
  ///
  /// In pt, this message translates to:
  /// **'Fotos dos arquivos'**
  String get scannerPhotosFromFiles;

  /// No description provided for @scannerEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma página'**
  String get scannerEmptyTitle;

  /// No description provided for @scannerEmptyMessage.
  ///
  /// In pt, this message translates to:
  /// **'Fotografe uma folha ou escolha fotos já tiradas.'**
  String get scannerEmptyMessage;

  /// No description provided for @scannerDeletedAllMessage.
  ///
  /// In pt, this message translates to:
  /// **'Você excluiu todas as páginas. Fotografe uma folha ou escolha fotos já tiradas.'**
  String get scannerDeletedAllMessage;

  /// No description provided for @scannerNoPhotoTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma foto entrou'**
  String get scannerNoPhotoTitle;

  /// No description provided for @scannerNoPhotoMessage.
  ///
  /// In pt, this message translates to:
  /// **'As fotos escolhidas não dão para usar. Escolha outras ou fotografe uma folha.'**
  String get scannerNoPhotoMessage;

  /// No description provided for @scannerAllRefused.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{A foto não entrou.} other{Nenhuma das {count} fotos entrou.}}'**
  String scannerAllRefused(int count);

  /// No description provided for @scannerRefused.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 foto não entrou. As outras continuam aqui.} other{{count} fotos não entraram. As outras continuam aqui.}}'**
  String scannerRefused(int count);

  /// No description provided for @scannerOverLimit.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Cabem no máximo {max} páginas. 1 foto ficou de fora.} other{Cabem no máximo {max} páginas. {count} fotos ficaram de fora.}}'**
  String scannerOverLimit(int max, int count);

  /// No description provided for @scannerLimitReached.
  ///
  /// In pt, this message translates to:
  /// **'Você chegou a {max} páginas, o máximo de uma digitalização.'**
  String scannerLimitReached(int max);

  /// No description provided for @scannerAdded.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página nova entrou no fim.} other{{count} páginas novas entraram no fim.}}'**
  String scannerAdded(int count);

  /// No description provided for @scannerAddedFiltered.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página nova entrou no fim, com o filtro {filter}.} other{{count} páginas novas entraram no fim, com o filtro {filter}.}}'**
  String scannerAddedFiltered(int count, String filter);

  /// No description provided for @scannerNotFoundNotice.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Na página {number} a folha não foi encontrada, e a foto entrou inteira. Toque nela e ajuste os cantos.} other{Em {count} páginas a folha não foi encontrada, e a foto entrou inteira. Toque nelas e ajuste os cantos.}}'**
  String scannerNotFoundNotice(int count, int number);

  /// No description provided for @scannerLeaveQuestion.
  ///
  /// In pt, this message translates to:
  /// **'Sair sem exportar?'**
  String get scannerLeaveQuestion;

  /// No description provided for @scannerLeaveDetail.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{A página é descartada. O Open Tool não guarda digitalizações.} other{As {count} páginas são descartadas. O Open Tool não guarda digitalizações.}}'**
  String scannerLeaveDetail(int count);

  /// No description provided for @scannerLeaveDiscard.
  ///
  /// In pt, this message translates to:
  /// **'Descartar e sair'**
  String get scannerLeaveDiscard;

  /// No description provided for @scannerLeaveKeep.
  ///
  /// In pt, this message translates to:
  /// **'Continuar revisando'**
  String get scannerLeaveKeep;

  /// No description provided for @scannerUnavailableTitle.
  ///
  /// In pt, this message translates to:
  /// **'A câmera não está disponível'**
  String get scannerUnavailableTitle;

  /// No description provided for @scannerUnavailableMessage.
  ///
  /// In pt, this message translates to:
  /// **'Este aparelho não tem câmera, ou outro app está usando a câmera agora.'**
  String get scannerUnavailableMessage;

  /// No description provided for @scannerUsePhotos.
  ///
  /// In pt, this message translates to:
  /// **'Dá para digitalizar fotos que você já tirou.'**
  String get scannerUsePhotos;

  /// No description provided for @scannerDeniedTitle.
  ///
  /// In pt, this message translates to:
  /// **'O Open Tool não tem acesso à câmera'**
  String get scannerDeniedTitle;

  /// No description provided for @scannerDeniedMessage.
  ///
  /// In pt, this message translates to:
  /// **'Para fotografar documentos, permita a câmera nos Ajustes do iPhone. O Open Tool não envia as fotos para lugar nenhum.'**
  String get scannerDeniedMessage;

  /// No description provided for @scannerStepOpenSettings.
  ///
  /// In pt, this message translates to:
  /// **'Toque em Abrir os Ajustes.'**
  String get scannerStepOpenSettings;

  /// No description provided for @scannerStepSettingsByHand.
  ///
  /// In pt, this message translates to:
  /// **'Abra os Ajustes do iPhone e entre em Open Tool.'**
  String get scannerStepSettingsByHand;

  /// No description provided for @scannerStepEnableCamera.
  ///
  /// In pt, this message translates to:
  /// **'Ligue Câmera.'**
  String get scannerStepEnableCamera;

  /// No description provided for @scannerStepComeBack.
  ///
  /// In pt, this message translates to:
  /// **'Volte ao Open Tool.'**
  String get scannerStepComeBack;

  /// No description provided for @scannerMeanwhile.
  ///
  /// In pt, this message translates to:
  /// **'Enquanto isso, dá para digitalizar fotos que você já tirou.'**
  String get scannerMeanwhile;

  /// No description provided for @scannerOpenSettings.
  ///
  /// In pt, this message translates to:
  /// **'Abrir os Ajustes'**
  String get scannerOpenSettings;

  /// No description provided for @scannerChooseGallery.
  ///
  /// In pt, this message translates to:
  /// **'Escolher na galeria'**
  String get scannerChooseGallery;

  /// No description provided for @scannerChooseFiles.
  ///
  /// In pt, this message translates to:
  /// **'Escolher nos arquivos'**
  String get scannerChooseFiles;

  /// No description provided for @scannerPagesKept.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{A página continua na revisão. Voltar leva até ela.} other{As {count} páginas continuam na revisão. Voltar leva até elas.}}'**
  String scannerPagesKept(int count);

  /// No description provided for @scannerPagesAtRisk.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Se mudar a permissão, o iOS pode reiniciar o Open Tool, e a página não exportada se perde. Voltar leva até ela.} other{Se mudar a permissão, o iOS pode reiniciar o Open Tool, e as {count} páginas não exportadas se perdem. Voltar leva até elas.}}'**
  String scannerPagesAtRisk(int count);

  /// No description provided for @scannerSettingsQuestion.
  ///
  /// In pt, this message translates to:
  /// **'Abrir os Ajustes?'**
  String get scannerSettingsQuestion;

  /// No description provided for @scannerSettingsDetail.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Se você mudar a permissão da câmera, o iOS pode reiniciar o Open Tool, e a página não exportada se perde.} other{Se você mudar a permissão da câmera, o iOS pode reiniciar o Open Tool, e as {count} páginas não exportadas se perdem.}}'**
  String scannerSettingsDetail(int count);

  /// No description provided for @scannerCameraFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir a câmera. Tente de novo.'**
  String get scannerCameraFailed;

  /// No description provided for @scannerPhotosOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para guardar as fotos porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get scannerPhotosOutOfSpace;

  /// No description provided for @scannerPageTitle.
  ///
  /// In pt, this message translates to:
  /// **'Página {number} de {count}'**
  String scannerPageTitle(int number, int count);

  /// No description provided for @scannerPreviewOf.
  ///
  /// In pt, this message translates to:
  /// **'Prévia da página {number}'**
  String scannerPreviewOf(int number);

  /// No description provided for @scannerPreviewLoading.
  ///
  /// In pt, this message translates to:
  /// **'Preparando a prévia'**
  String get scannerPreviewLoading;

  /// No description provided for @scannerPreviewFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para mostrar a prévia.'**
  String get scannerPreviewFailed;

  /// No description provided for @scannerPreviewOutOfMemory.
  ///
  /// In pt, this message translates to:
  /// **'A prévia não coube na memória do aparelho. Feche outros apps e tente de novo.'**
  String get scannerPreviewOutOfMemory;

  /// No description provided for @scannerPrevious.
  ///
  /// In pt, this message translates to:
  /// **'Anterior'**
  String get scannerPrevious;

  /// No description provided for @scannerPreviousPage.
  ///
  /// In pt, this message translates to:
  /// **'Página anterior'**
  String get scannerPreviousPage;

  /// No description provided for @scannerNext.
  ///
  /// In pt, this message translates to:
  /// **'Próxima'**
  String get scannerNext;

  /// No description provided for @scannerNextPage.
  ///
  /// In pt, this message translates to:
  /// **'Próxima página'**
  String get scannerNextPage;

  /// No description provided for @scannerFilter.
  ///
  /// In pt, this message translates to:
  /// **'Filtro'**
  String get scannerFilter;

  /// No description provided for @scannerFilterOriginal.
  ///
  /// In pt, this message translates to:
  /// **'Original'**
  String get scannerFilterOriginal;

  /// No description provided for @scannerFilterVivid.
  ///
  /// In pt, this message translates to:
  /// **'Cores vivas'**
  String get scannerFilterVivid;

  /// No description provided for @scannerFilterLighten.
  ///
  /// In pt, this message translates to:
  /// **'Clarear'**
  String get scannerFilterLighten;

  /// No description provided for @scannerFilterGrayscale.
  ///
  /// In pt, this message translates to:
  /// **'Tons de cinza'**
  String get scannerFilterGrayscale;

  /// No description provided for @scannerFilterBlackAndWhite.
  ///
  /// In pt, this message translates to:
  /// **'Preto e branco'**
  String get scannerFilterBlackAndWhite;

  /// No description provided for @scannerFilterCount.
  ///
  /// In pt, this message translates to:
  /// **'{filter} em {count}'**
  String scannerFilterCount(String filter, int count);

  /// No description provided for @scannerFilterScope.
  ///
  /// In pt, this message translates to:
  /// **'Usar o filtro em'**
  String get scannerFilterScope;

  /// No description provided for @scannerScopeThis.
  ///
  /// In pt, this message translates to:
  /// **'Esta página'**
  String get scannerScopeThis;

  /// No description provided for @scannerScopeAll.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Todas (1 página)} other{Todas as {count} páginas}}'**
  String scannerScopeAll(int count);

  /// No description provided for @scannerFilterOnThis.
  ///
  /// In pt, this message translates to:
  /// **'{filter} nesta página'**
  String scannerFilterOnThis(String filter);

  /// No description provided for @scannerFilterOnAll.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{{filter} em todas (1 página)} other{{filter} em todas as {count} páginas}}'**
  String scannerFilterOnAll(String filter, int count);

  /// No description provided for @scannerFilterApplied.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{{filter} vale para a página.} other{{filter} vale para as {count} páginas.}}'**
  String scannerFilterApplied(String filter, int count);

  /// No description provided for @scannerOriginalKept.
  ///
  /// In pt, this message translates to:
  /// **'A foto original não muda. O filtro só é aplicado ao exportar.'**
  String get scannerOriginalKept;

  /// No description provided for @scannerFormat.
  ///
  /// In pt, this message translates to:
  /// **'Formato'**
  String get scannerFormat;

  /// No description provided for @scannerPdf.
  ///
  /// In pt, this message translates to:
  /// **'PDF'**
  String get scannerPdf;

  /// No description provided for @scannerPdfNote.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Um arquivo com a página} other{Um arquivo com as {count} páginas}}'**
  String scannerPdfNote(int count);

  /// No description provided for @scannerJpeg.
  ///
  /// In pt, this message translates to:
  /// **'JPEG'**
  String get scannerJpeg;

  /// No description provided for @scannerJpegNote.
  ///
  /// In pt, this message translates to:
  /// **'Uma imagem por página'**
  String get scannerJpegNote;

  /// No description provided for @scannerMetadata.
  ///
  /// In pt, this message translates to:
  /// **'A localização, a data e os outros dados das fotos não vão para o arquivo.'**
  String get scannerMetadata;

  /// No description provided for @scannerCreatePdf.
  ///
  /// In pt, this message translates to:
  /// **'Criar PDF'**
  String get scannerCreatePdf;

  /// No description provided for @scannerCreateJpeg.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Criar 1 imagem JPEG} other{Criar {count} imagens JPEG}}'**
  String scannerCreateJpeg(int count);

  /// No description provided for @scannerPreparing.
  ///
  /// In pt, this message translates to:
  /// **'Preparando as páginas'**
  String get scannerPreparing;

  /// No description provided for @scannerPreparingCount.
  ///
  /// In pt, this message translates to:
  /// **'Preparando as páginas: {done} de {total}'**
  String scannerPreparingCount(int done, int total);

  /// No description provided for @scannerSavingFile.
  ///
  /// In pt, this message translates to:
  /// **'Gravando o arquivo'**
  String get scannerSavingFile;

  /// No description provided for @scannerPercent.
  ///
  /// In pt, this message translates to:
  /// **'{percent}%'**
  String scannerPercent(int percent);

  /// No description provided for @scannerCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get scannerCancel;

  /// No description provided for @scannerCancelNote.
  ///
  /// In pt, this message translates to:
  /// **'Se cancelar, nada é salvo. As páginas continuam aqui.'**
  String get scannerCancelNote;

  /// No description provided for @scannerCancelling.
  ///
  /// In pt, this message translates to:
  /// **'Cancelando.'**
  String get scannerCancelling;

  /// No description provided for @scannerCancelled.
  ///
  /// In pt, this message translates to:
  /// **'Cancelado. Nada foi salvo.'**
  String get scannerCancelled;

  /// No description provided for @scannerPdfOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para criar o PDF porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get scannerPdfOutOfSpace;

  /// No description provided for @scannerJpegOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para criar as imagens porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get scannerJpegOutOfSpace;

  /// No description provided for @scannerOutOfMemory.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos páginas e tente de novo.'**
  String get scannerOutOfMemory;

  /// No description provided for @scannerPageRejected.
  ///
  /// In pt, this message translates to:
  /// **'A página {number} não abriu, e o arquivo não foi criado. Exclua essa página ou fotografe de novo e tente outra vez.'**
  String scannerPageRejected(int number);

  /// No description provided for @scannerExportFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para concluir. As páginas continuam aqui. Tente de novo.'**
  String get scannerExportFailed;

  /// No description provided for @scannerRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get scannerRetry;

  /// No description provided for @scannerBackToPages.
  ///
  /// In pt, this message translates to:
  /// **'Voltar às páginas'**
  String get scannerBackToPages;

  /// No description provided for @scannerReady.
  ///
  /// In pt, this message translates to:
  /// **'Arquivo pronto'**
  String get scannerReady;

  /// No description provided for @scannerPdfReady.
  ///
  /// In pt, this message translates to:
  /// **'PDF pronto'**
  String get scannerPdfReady;

  /// No description provided for @scannerImagesReady.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 imagem pronta} other{{count} imagens prontas}}'**
  String scannerImagesReady(int count);

  /// No description provided for @scannerPdfDetails.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 página · {size} MB} other{{count} páginas · {size} MB}}'**
  String scannerPdfDetails(int count, double size);

  /// No description provided for @scannerJpegDetails.
  ///
  /// In pt, this message translates to:
  /// **'JPEG · {size} MB no total'**
  String scannerJpegDetails(double size);

  /// No description provided for @scannerFileName.
  ///
  /// In pt, this message translates to:
  /// **'Nome do arquivo'**
  String get scannerFileName;

  /// No description provided for @scannerFileNameStart.
  ///
  /// In pt, this message translates to:
  /// **'Começo do nome'**
  String get scannerFileNameStart;

  /// No description provided for @scannerFileNameEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Escreva um nome para o arquivo.'**
  String get scannerFileNameEmpty;

  /// No description provided for @scannerPageNumber.
  ///
  /// In pt, this message translates to:
  /// **'Página {number}'**
  String scannerPageNumber(int number);

  /// No description provided for @scannerMoreFiles.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{E mais 1 arquivo.} other{E mais {count} arquivos.}}'**
  String scannerMoreFiles(int count);

  /// No description provided for @scannerNotKept.
  ///
  /// In pt, this message translates to:
  /// **'O Open Tool não guarda digitalizações. Salve ou compartilhe antes de sair desta tela.'**
  String get scannerNotKept;

  /// No description provided for @scannerShare.
  ///
  /// In pt, this message translates to:
  /// **'Salvar ou compartilhar'**
  String get scannerShare;

  /// No description provided for @scannerShareAll.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Salvar ou compartilhar} other{Salvar ou compartilhar as {count}}}'**
  String scannerShareAll(int count);

  /// No description provided for @scannerDone.
  ///
  /// In pt, this message translates to:
  /// **'Pronto'**
  String get scannerDone;

  /// No description provided for @scannerShareFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir o compartilhamento. Tente de novo.'**
  String get scannerShareFailed;

  /// No description provided for @scannerShareOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para compartilhar porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get scannerShareOutOfSpace;

  /// No description provided for @scannerPhotoTooLarge.
  ///
  /// In pt, this message translates to:
  /// **'Foto {number} é grande demais para abrir neste aparelho. Use uma cópia menor da imagem.'**
  String scannerPhotoTooLarge(int number);

  /// No description provided for @scannerPhotoFormat.
  ///
  /// In pt, this message translates to:
  /// **'Foto {number} não é JPEG, PNG nem HEIC.'**
  String scannerPhotoFormat(int number);

  /// No description provided for @scannerPhotoUnreadable.
  ///
  /// In pt, this message translates to:
  /// **'Foto {number} não abriu. Escolha outra imagem.'**
  String scannerPhotoUnreadable(int number);

  /// No description provided for @scannerPhotoMemory.
  ///
  /// In pt, this message translates to:
  /// **'Foto {number} não abriu porque o aparelho ficou sem memória.'**
  String scannerPhotoMemory(int number);

  /// No description provided for @scannerDismiss.
  ///
  /// In pt, this message translates to:
  /// **'Entendi'**
  String get scannerDismiss;

  /// No description provided for @scannerOtherFromGallery.
  ///
  /// In pt, this message translates to:
  /// **'Outras da galeria'**
  String get scannerOtherFromGallery;

  /// No description provided for @scannerOtherFromFiles.
  ///
  /// In pt, this message translates to:
  /// **'Outras dos arquivos'**
  String get scannerOtherFromFiles;

  /// No description provided for @scannerFromGallery.
  ///
  /// In pt, this message translates to:
  /// **'Da galeria'**
  String get scannerFromGallery;

  /// No description provided for @scannerFromFiles.
  ///
  /// In pt, this message translates to:
  /// **'Dos arquivos'**
  String get scannerFromFiles;

  /// No description provided for @scannerCameraSwitch.
  ///
  /// In pt, this message translates to:
  /// **'Câmera'**
  String get scannerCameraSwitch;

  /// No description provided for @scannerCropTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ajustar cantos'**
  String get scannerCropTitle;

  /// No description provided for @scannerCropPhoto.
  ///
  /// In pt, this message translates to:
  /// **'Foto da página'**
  String get scannerCropPhoto;

  /// No description provided for @scannerCropLoading.
  ///
  /// In pt, this message translates to:
  /// **'Abrindo a foto'**
  String get scannerCropLoading;

  /// No description provided for @scannerCropHint.
  ///
  /// In pt, this message translates to:
  /// **'Arraste cada canto até a ponta da folha. A página sai recortada e endireitada.'**
  String get scannerCropHint;

  /// No description provided for @scannerCropReset.
  ///
  /// In pt, this message translates to:
  /// **'Voltar ao recorte automático'**
  String get scannerCropReset;

  /// No description provided for @scannerCropResetDone.
  ///
  /// In pt, this message translates to:
  /// **'Voltou ao recorte automático'**
  String get scannerCropResetDone;

  /// No description provided for @scannerCropUse.
  ///
  /// In pt, this message translates to:
  /// **'Usar este recorte'**
  String get scannerCropUse;

  /// No description provided for @scannerCropCornerTopLeft.
  ///
  /// In pt, this message translates to:
  /// **'Canto de cima, à esquerda'**
  String get scannerCropCornerTopLeft;

  /// No description provided for @scannerCropCornerTopRight.
  ///
  /// In pt, this message translates to:
  /// **'Canto de cima, à direita'**
  String get scannerCropCornerTopRight;

  /// No description provided for @scannerCropCornerBottomRight.
  ///
  /// In pt, this message translates to:
  /// **'Canto de baixo, à direita'**
  String get scannerCropCornerBottomRight;

  /// No description provided for @scannerCropCornerBottomLeft.
  ///
  /// In pt, this message translates to:
  /// **'Canto de baixo, à esquerda'**
  String get scannerCropCornerBottomLeft;

  /// No description provided for @scannerCropPosition.
  ///
  /// In pt, this message translates to:
  /// **'a {x}% da esquerda e {y}% do alto'**
  String scannerCropPosition(int x, int y);

  /// No description provided for @scannerCropMoveLeft.
  ///
  /// In pt, this message translates to:
  /// **'Mover para a esquerda'**
  String get scannerCropMoveLeft;

  /// No description provided for @scannerCropMoveRight.
  ///
  /// In pt, this message translates to:
  /// **'Mover para a direita'**
  String get scannerCropMoveRight;

  /// No description provided for @scannerCropMoveUp.
  ///
  /// In pt, this message translates to:
  /// **'Mover para cima'**
  String get scannerCropMoveUp;

  /// No description provided for @scannerCropMoveDown.
  ///
  /// In pt, this message translates to:
  /// **'Mover para baixo'**
  String get scannerCropMoveDown;

  /// No description provided for @scannerCropNotConvex.
  ///
  /// In pt, this message translates to:
  /// **'Os cantos não formam uma folha. Arraste até as linhas não se cruzarem.'**
  String get scannerCropNotConvex;

  /// No description provided for @scannerCropTooSmall.
  ///
  /// In pt, this message translates to:
  /// **'A área ficou pequena demais. Afaste os cantos.'**
  String get scannerCropTooSmall;

  /// No description provided for @scannerCropOutside.
  ///
  /// In pt, this message translates to:
  /// **'Um canto ficou fora da foto. Traga o canto de volta para dentro.'**
  String get scannerCropOutside;

  /// No description provided for @scannerCropOutOfMemory.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir a foto porque o aparelho ficou sem memória. Feche outros apps e tente de novo.'**
  String get scannerCropOutOfMemory;

  /// No description provided for @scannerCropUnreadable.
  ///
  /// In pt, this message translates to:
  /// **'A foto não abriu. Exclua essa página e escolha ou fotografe de novo.'**
  String get scannerCropUnreadable;

  /// No description provided for @scannerCropFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir a foto. A página continua como estava. Tente de novo.'**
  String get scannerCropFailed;

  /// No description provided for @scannerCropRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get scannerCropRetry;

  /// No description provided for @scannerImportTitle.
  ///
  /// In pt, this message translates to:
  /// **'Digitalizar'**
  String get scannerImportTitle;

  /// No description provided for @scannerImportSourceTitle.
  ///
  /// In pt, this message translates to:
  /// **'De onde vêm as fotos?'**
  String get scannerImportSourceTitle;

  /// No description provided for @scannerImportSourceMessage.
  ///
  /// In pt, this message translates to:
  /// **'Cada foto vira uma página. Pode ser JPEG, PNG ou HEIC.'**
  String get scannerImportSourceMessage;

  /// No description provided for @scannerImportGallery.
  ///
  /// In pt, this message translates to:
  /// **'Da galeria'**
  String get scannerImportGallery;

  /// No description provided for @scannerImportFiles.
  ///
  /// In pt, this message translates to:
  /// **'Dos arquivos'**
  String get scannerImportFiles;

  /// No description provided for @scannerImportCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get scannerImportCancel;

  /// No description provided for @scannerImportCopying.
  ///
  /// In pt, this message translates to:
  /// **'Copiando as fotos'**
  String get scannerImportCopying;

  /// No description provided for @scannerImportReading.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Lendo 1 foto} other{Lendo {count} fotos}}'**
  String scannerImportReading(int count);

  /// No description provided for @scannerImportReadingNote.
  ///
  /// In pt, this message translates to:
  /// **'Procurando a folha em cada foto. A localização e a data das fotos não são usadas.'**
  String get scannerImportReadingNote;

  /// No description provided for @scannerImportPhotoLabel.
  ///
  /// In pt, this message translates to:
  /// **'Foto {number}, procurando a folha'**
  String scannerImportPhotoLabel(int number);

  /// No description provided for @scannerImportExport.
  ///
  /// In pt, this message translates to:
  /// **'Exportar'**
  String get scannerImportExport;

  /// No description provided for @scannerImportRefusedNone.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{A foto não entrou.} other{Nenhuma das {count} fotos entrou.}}'**
  String scannerImportRefusedNone(int count);

  /// No description provided for @scannerImportRefusedKept.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 foto não entrou. As outras continuam aqui.} other{{count} fotos não entraram. As outras continuam aqui.}}'**
  String scannerImportRefusedKept(int count);

  /// No description provided for @scannerImportRefusedTooLarge.
  ///
  /// In pt, this message translates to:
  /// **'A foto {number} é grande demais para abrir neste aparelho. Use uma cópia menor da imagem.'**
  String scannerImportRefusedTooLarge(int number);

  /// No description provided for @scannerImportRefusedFormat.
  ///
  /// In pt, this message translates to:
  /// **'A foto {number} não é JPEG, PNG nem HEIC.'**
  String scannerImportRefusedFormat(int number);

  /// No description provided for @scannerImportRefusedUnreadable.
  ///
  /// In pt, this message translates to:
  /// **'A foto {number} não abriu. Escolha outra imagem.'**
  String scannerImportRefusedUnreadable(int number);

  /// No description provided for @scannerImportRefusedMemory.
  ///
  /// In pt, this message translates to:
  /// **'A foto {number} não abriu porque o aparelho ficou sem memória.'**
  String scannerImportRefusedMemory(int number);

  /// No description provided for @scannerImportRefusedOther.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir a foto {number}.'**
  String scannerImportRefusedOther(int number);

  /// No description provided for @scannerImportDismiss.
  ///
  /// In pt, this message translates to:
  /// **'Entendi'**
  String get scannerImportDismiss;

  /// No description provided for @scannerImportOverLimit.
  ///
  /// In pt, this message translates to:
  /// **'Cada digitalização tem até {max} páginas, e {remaining, plural, =0{esta já está completa} =1{só cabe mais 1} other{só cabem mais {remaining}}}. Nenhuma foto entrou.'**
  String scannerImportOverLimit(int max, int remaining);

  /// No description provided for @scannerImportNoneTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma foto entrou'**
  String get scannerImportNoneTitle;

  /// No description provided for @scannerImportNoneMessage.
  ///
  /// In pt, this message translates to:
  /// **'As fotos escolhidas não dão para usar. Escolha outras ou fotografe uma folha.'**
  String get scannerImportNoneMessage;

  /// No description provided for @scannerImportOtherGallery.
  ///
  /// In pt, this message translates to:
  /// **'Outras da galeria'**
  String get scannerImportOtherGallery;

  /// No description provided for @scannerImportOtherFiles.
  ///
  /// In pt, this message translates to:
  /// **'Outras dos arquivos'**
  String get scannerImportOtherFiles;

  /// No description provided for @scannerImportTakePhoto.
  ///
  /// In pt, this message translates to:
  /// **'Fotografar'**
  String get scannerImportTakePhoto;

  /// No description provided for @scannerImportOutOfSpace.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para copiar as fotos porque falta espaço no aparelho. Libere espaço e tente de novo.'**
  String get scannerImportOutOfSpace;

  /// No description provided for @scannerImportFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para abrir as fotos. Tente de novo.'**
  String get scannerImportFailed;

  /// No description provided for @scannerImportRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get scannerImportRetry;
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
