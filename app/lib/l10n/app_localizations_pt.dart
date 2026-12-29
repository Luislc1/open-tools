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
  String get qrCategory => 'Criação de códigos';

  @override
  String get qrDescription => 'Para Wi-Fi, link, texto ou contato';

  @override
  String get qrLogoNotLoaded =>
      'Não deu para carregar o logo salvo. O código abre sem ele.';

  @override
  String get toolQrCode => 'QR Code';

  @override
  String createTitle(String type) {
    return 'Criar: $type';
  }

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
  String get qrFieldNetwork => 'Nome da rede';

  @override
  String get qrFieldPassword => 'Senha';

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
  String get qrPreviewEmpty => 'O código aparece aqui';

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

  @override
  String get qrStyleTitle => 'Aparência';

  @override
  String get qrStyleUse => 'Usar esta aparência';

  @override
  String get qrStylePreview => 'Prévia do QR Code';

  @override
  String get qrStyleHex => 'HEX';

  @override
  String get qrStyleRedLetter => 'R';

  @override
  String get qrStyleGreenLetter => 'G';

  @override
  String get qrStyleBlueLetter => 'B';

  @override
  String get qrStyleRed => 'Vermelho';

  @override
  String get qrStyleGreen => 'Verde';

  @override
  String get qrStyleBlue => 'Azul';

  @override
  String qrStyleCodeSwatch(String hex) {
    return 'Cor atual do código: $hex';
  }

  @override
  String qrStyleBackgroundSwatch(String hex) {
    return 'Cor atual do fundo: $hex';
  }

  @override
  String qrStyleHexError(String color) {
    return 'Use # e 6 caracteres, de 0 a 9 e de A a F. A cor continua $color.';
  }

  @override
  String qrStyleChannelError(String color) {
    return 'Use um número de 0 a 255. A cor continua $color.';
  }

  @override
  String qrContrastGood(double ratio) {
    final intl.NumberFormat ratioNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String ratioString = ratioNumberFormat.format(ratio);

    return 'Contraste de $ratioString para 1, bom para leitura';
  }

  @override
  String qrContrastLow(double ratio) {
    final intl.NumberFormat ratioNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String ratioString = ratioNumberFormat.format(ratio);

    return 'Contraste de $ratioString para 1, pode não ser lido';
  }

  @override
  String get qrContrastNotDarker =>
      'O código precisa ser mais escuro que o fundo';

  @override
  String get qrLogoNone => 'Sem logo';

  @override
  String get qrLogoChosen => 'Seu logo';

  @override
  String get qrLogoChoose => 'Escolher imagem';

  @override
  String get qrLogoReplace => 'Trocar imagem';

  @override
  String get qrLogoRemove => 'Remover';

  @override
  String get qrLogoRemoveLabel => 'Remover logo';

  @override
  String get qrLogoDeniedTitle => 'O Open Tool não tem acesso às fotos';

  @override
  String get qrLogoDeniedMessage =>
      'Para usar um logo, abra os Ajustes do iPhone, entre em Open Tool e permita Fotos. Sem logo, o código funciona do mesmo jeito.';

  @override
  String get qrLogoRetry => 'Tentar de novo';

  @override
  String get qrLogoInvalidTitle => 'Não deu para usar esta imagem';

  @override
  String get qrLogoInvalidMessage =>
      'O arquivo pode ser grande demais, estar com defeito ou em um formato que o app não lê. Escolha outra imagem.';

  @override
  String get qrReadingOk => 'Leitura conferida neste aparelho';

  @override
  String get qrReadingFailed =>
      'Este código pode não ser lido. Aumente o contraste ou tire o logo.';

  @override
  String get qrReadingUnavailable =>
      'Não deu para conferir a leitura neste aparelho. Teste com a câmera antes de imprimir.';

  @override
  String get profileEdit => 'Editar';

  @override
  String get profileFill => 'Preencher contato';

  @override
  String get profileCreateQrCode => 'Criar meu QR Code';

  @override
  String get profileCardLabel => 'Seu contato';

  @override
  String get profileMine => 'Meu contato';

  @override
  String get profileName => 'Nome';

  @override
  String get profilePhone => 'Telefone';

  @override
  String get profileEmail => 'E-mail';

  @override
  String get profileOptional => 'Opcional';

  @override
  String get profileUse =>
      'Usado só para preencher o seu QR Code de contato. Fica neste aparelho.';

  @override
  String get profileSave => 'Salvar';

  @override
  String get profileDelete => 'Apagar meus dados';

  @override
  String get profileDeleteQuestion => 'Apagar seus dados?';

  @override
  String get profileDeleteDetail =>
      'Seu nome, telefone e e-mail saem do Perfil e não dá para recuperar. Os códigos que estão no Histórico continuam lá.';

  @override
  String get profileDeleteConfirm => 'Apagar';

  @override
  String get profileKeep => 'Manter';

  @override
  String profilePhoneError(int min, int max) {
    return 'Confira o telefone. Use de $min a $max dígitos; +, espaços, traços e parênteses são aceitos.';
  }

  @override
  String get profileEmailError => 'Confira o e-mail, como em nome@exemplo.com.';

  @override
  String get profileNotSaved =>
      'Não deu para guardar. Nada foi gravado. Tente de novo.';

  @override
  String get profileNotDeleted => 'Não deu para apagar. Tente de novo.';

  @override
  String get profileUnavailable =>
      'Não deu para abrir seu contato neste aparelho. Nada foi alterado.';

  @override
  String get profileRetry => 'Tentar de novo';

  @override
  String get profileTheme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Branco';

  @override
  String get themeDark => 'Preto';

  @override
  String get themeNotSaved =>
      'Não deu para guardar o tema. Ele volta ao anterior quando o app reabrir.';

  @override
  String get profileAbout => 'Sobre';

  @override
  String get aboutVersion => 'Versão';

  @override
  String get aboutLicense => 'Licença';

  @override
  String get aboutThirdParty => 'Licenças de terceiros';

  @override
  String get aboutPrivacy => 'Privacidade';

  @override
  String get privacyCollectTitle => 'O Open Tool não coleta nada';

  @override
  String get privacyCollectText =>
      'O app não tem conta, anúncios nem rastreamento e não envia seus dados para nenhum servidor.';

  @override
  String get privacyStoredTitle => 'O que fica no aparelho';

  @override
  String get privacyStoredText =>
      'Os códigos do histórico, com o que você escreveu neles, a aparência e o logo, seu contato no Perfil, o tema e se o histórico está ligado. De uma rede Wi-Fi ficam o nome e o tipo de segurança: a senha não é guardada. O app pede ao iPhone para não incluir no backup os códigos, o logo e o contato, então não conte com eles ao trocar de aparelho. O tema e a opção do histórico entram no backup.';

  @override
  String get privacyDeleteTitle => 'Como apagar';

  @override
  String get privacyDeleteText =>
      'Apague um código ou todos no Histórico e seu contato no Perfil. Remover o app apaga tudo do aparelho.';

  @override
  String get privacyShareTitle => 'Quando algo sai do aparelho';

  @override
  String get privacyShareText =>
      'Só quando você compartilha ou salva um arquivo.';

  @override
  String get privacySourceTitle => 'Código aberto';

  @override
  String get privacySourceText =>
      'Qualquer pessoa pode conferir como o app funciona em github.com/Luislc1/open-tools.';

  @override
  String get historyLoading => 'Carregando o histórico';

  @override
  String get historyReadFailed =>
      'Não deu para abrir o histórico. Nada foi apagado.';

  @override
  String get historyRetry => 'Tentar de novo';

  @override
  String get historyClearAll => 'Apagar tudo';

  @override
  String get historyToday => 'Hoje';

  @override
  String get historyYesterday => 'Ontem';

  @override
  String get historyLastDays => 'Últimos 7 dias';

  @override
  String get historyTypeLink => 'Link';

  @override
  String get historyTypeText => 'Texto';

  @override
  String get historyTypeContact => 'Contato';

  @override
  String get historyTypeWifi => 'Wi-Fi, senha não guardada';

  @override
  String get historyTypeWifiOpen => 'Wi-Fi, sem senha';

  @override
  String get historyFooter => 'Fica só neste aparelho.';

  @override
  String get historyDelete => 'Apagar';

  @override
  String get historyDeleteFailed =>
      'Não deu para apagar. A lista foi atualizada.';

  @override
  String historyClearQuestion(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apagar os $count códigos?',
      one: 'Apagar o código?',
    );
    return '$_temp0';
  }

  @override
  String get historyClearAllQuestion => 'Apagar todos os códigos?';

  @override
  String get historyClearDetail =>
      'Eles saem deste aparelho e não dá para recuperar.';

  @override
  String get historyKeep => 'Manter';

  @override
  String get historyOffTitle => 'O histórico está desligado';

  @override
  String get historyOffMessage =>
      'Os códigos que você exportar não ficam guardados. Você pode ligar quando quiser.';

  @override
  String get historyTurnOn => 'Ligar histórico';

  @override
  String get historyOffBanner =>
      'O histórico está desligado. Códigos novos não são guardados, e os que já estão aqui continuam.';

  @override
  String get historyTurnOnShort => 'Ligar';

  @override
  String get historyToggleFailed =>
      'Não deu para mudar a opção do histórico. Tente de novo.';

  @override
  String get historyMoreFailed =>
      'Não deu para carregar os códigos mais antigos.';

  @override
  String get historySection => 'Histórico';

  @override
  String get historyKeepHere => 'Guardar neste aparelho';

  @override
  String get historyOffKeeps => 'Desligar não apaga os códigos já guardados.';

  @override
  String get historyErase => 'Apagar histórico';

  @override
  String get historyEraseQuestion => 'Apagar o histórico?';

  @override
  String get historyEraseDone => 'Histórico apagado.';

  @override
  String get historyEraseFailed => 'Não deu para apagar. Tente de novo.';

  @override
  String get historySettingUnavailable =>
      'Não deu para ler a opção do histórico neste aparelho.';

  @override
  String get exportTitle => 'Exportar';

  @override
  String get exportFormat => 'Formato';

  @override
  String get exportPng => 'PNG, para mensagens e documentos';

  @override
  String get exportSvg => 'SVG, para gráfica, em qualquer tamanho';

  @override
  String get exportWidth => 'Largura';

  @override
  String exportWidthOption(String pixels) {
    return '$pixels px';
  }

  @override
  String exportPrintSize(int cm) {
    return 'até $cm cm';
  }

  @override
  String get exportPrintNote => 'Tamanho impresso com boa nitidez';

  @override
  String get exportWifiWarning =>
      'Quem ler este código consegue ver a senha da rede.';

  @override
  String get exportShare => 'Salvar ou compartilhar';

  @override
  String exportPreparing(String format) {
    return 'Preparando o $format';
  }

  @override
  String get exportCancelNote =>
      'Se você voltar, a exportação é cancelada. Seus dados continuam aqui.';

  @override
  String get exportDone => 'Pronto';

  @override
  String get exportRetry => 'Tentar de novo';

  @override
  String get exportAnyway => 'Exportar mesmo assim';

  @override
  String get exportAdjust => 'Voltar e ajustar';

  @override
  String get exportOutOfSpace =>
      'Não deu para criar o arquivo porque falta espaço no aparelho. Libere espaço ou escolha uma largura menor.';

  @override
  String get exportInvalidLogo =>
      'Não deu para criar o arquivo com este logo. Volte e escolha outra imagem ou remova o logo.';

  @override
  String get exportWriteFailed =>
      'Não deu para criar o arquivo. Tente de novo.';

  @override
  String get exportShareFailed =>
      'Não deu para abrir o compartilhamento. Tente de novo.';

  @override
  String get exportHistoryFailed =>
      'O arquivo foi exportado, mas não deu para guardar o código no histórico.';

  @override
  String exportKindWifi(String security) {
    return 'Wi-Fi, $security';
  }

  @override
  String get exportKindWifiOpen => 'Wi-Fi, sem senha';

  @override
  String favoriteTool(String name) {
    return 'Favoritar $name';
  }

  @override
  String unfavoriteTool(String name) {
    return 'Tirar $name dos favoritos';
  }

  @override
  String favoriteAdded(String name) {
    return '$name nos favoritos, no topo do menu';
  }

  @override
  String favoriteRemoved(String name) {
    return '$name fora dos favoritos';
  }

  @override
  String get favoritesNotSaved =>
      'Não deu para guardar os favoritos. Eles voltam ao anterior quando o app reabrir.';
}
