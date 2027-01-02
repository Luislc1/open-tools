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
      'Os códigos do histórico, com o que você escreveu neles, a aparência e o logo, seu contato no Perfil, o tema e se o histórico está ligado. De uma rede Wi-Fi ficam o nome e o tipo de segurança: a senha não é guardada. O app pede ao iPhone para não incluir no backup os códigos, o logo e o contato, então não conte com eles ao trocar de aparelho. O tema e a opção do histórico entram no backup. No PDF e no Digitalizar, o app trabalha em cópias temporárias dos arquivos e das fotos, apagadas quando você sai da ferramenta. O arquivo gerado que você salva ou compartilha é apagado pouco depois. O que sobrar sai na próxima abertura.';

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

  @override
  String get pdfCategory => 'Documentos';

  @override
  String get pdfDescription => 'Para unir, dividir e organizar páginas';

  @override
  String get pdfShortcutMerge => 'Unir';

  @override
  String get pdfShortcutSplit => 'Dividir';

  @override
  String get pdfShortcutOrganize => 'Organizar';

  @override
  String get pdfShortcutImages => 'Imagens';

  @override
  String get pdfMergeTitle => 'Unir PDFs';

  @override
  String get pdfMergeEmptyTitle => 'Escolha dois ou mais PDFs';

  @override
  String get pdfMergeEmptyMessage =>
      'Eles viram um arquivo só, na ordem que você definir. Os originais não mudam.';

  @override
  String get pdfMergeChoose => 'Escolher PDFs';

  @override
  String get pdfMergeAdd => 'Adicionar PDF';

  @override
  String pdfMergeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos',
      one: '1 arquivo',
    );
    return '$_temp0';
  }

  @override
  String pdfMergePages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String pdfMergeDetails(int count, double size) {
    final intl.NumberFormat sizeNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String sizeString = sizeNumberFormat.format(size);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0 · $sizeString MB';
  }

  @override
  String get pdfMergeReadingFile => 'Lendo o arquivo';

  @override
  String get pdfMergeReading => 'Lendo os arquivos';

  @override
  String get pdfMergeCopying => 'Copiando os arquivos';

  @override
  String get pdfMergeSigned => 'Assinado';

  @override
  String get pdfMergeForm => 'Formulário';

  @override
  String pdfMergePosition(int position, int total) {
    return 'posição $position de $total';
  }

  @override
  String pdfMergeHandle(String name) {
    return 'Mover $name. Arraste para mudar a ordem';
  }

  @override
  String get pdfMergeMoveUp => 'Mover para cima';

  @override
  String get pdfMergeMoveDown => 'Mover para baixo';

  @override
  String pdfMergeMoved(String name, int position, int total) {
    return '$name, posição $position de $total';
  }

  @override
  String pdfMergeRemove(String name) {
    return 'Tirar $name da lista';
  }

  @override
  String pdfMergeRemoved(String name) {
    return '$name saiu da lista';
  }

  @override
  String get pdfMergeOrderNote =>
      'O PDF sai na ordem da lista. Os originais não mudam.';

  @override
  String get pdfMergeNeedTwo => 'Escolha pelo menos dois PDFs.';

  @override
  String get pdfMergeAction => 'Unir';

  @override
  String pdfMergeActionCount(int count) {
    return 'Unir $count PDFs';
  }

  @override
  String get pdfMergeBefore => 'Antes de unir';

  @override
  String pdfMergeLossSignature(String name) {
    return 'Assinatura: a de $name deixa de valer no arquivo novo.';
  }

  @override
  String pdfMergeLossForm(String name) {
    return 'Formulário: o que foi preenchido em $name continua visível, mas os campos podem deixar de ser editáveis.';
  }

  @override
  String pdfMergeLossBookmarks(String name) {
    return 'Marcadores: ficam só os do primeiro arquivo da lista. Os de $name saem.';
  }

  @override
  String pdfMergeRefusedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos não entraram.',
      one: '1 arquivo não entrou.',
    );
    return '$_temp0';
  }

  @override
  String pdfMergeRefusedTitleKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos não entraram. Os outros continuam na lista.',
      one: '1 arquivo não entrou. Os outros continuam na lista.',
    );
    return '$_temp0';
  }

  @override
  String pdfMergeRefusedPassword(String name) {
    return '$name tem senha. O Open Tool não abre arquivos com senha.';
  }

  @override
  String pdfMergeRefusedCorrupted(String name) {
    return '$name está danificado e não abre.';
  }

  @override
  String pdfMergeRefusedRestricted(String name) {
    return '$name não permite alterações. Quem criou o arquivo bloqueou mudanças.';
  }

  @override
  String pdfMergeRefusedPages(String name, int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return '$name tem mais de $maxString páginas. O Open Tool abre até $maxString.';
  }

  @override
  String pdfMergeRefusedMemory(String name) {
    return '$name não abriu porque o aparelho ficou sem memória.';
  }

  @override
  String pdfMergeRefusedOther(String name) {
    return 'Não deu para abrir $name.';
  }

  @override
  String get pdfMergeDismiss => 'Entendi';

  @override
  String get pdfMergeMerging => 'Unindo os arquivos';

  @override
  String pdfMergeMergingCount(int done, int total) {
    return 'Unindo os arquivos: $done de $total';
  }

  @override
  String pdfMergePercent(int percent) {
    return '$percent%';
  }

  @override
  String get pdfMergeSaving => 'Gravando o arquivo';

  @override
  String get pdfMergeCancel => 'Cancelar';

  @override
  String get pdfMergeCancelNote =>
      'Se cancelar, nada é salvo. Os originais não mudam.';

  @override
  String get pdfMergeCancelling => 'Cancelando.';

  @override
  String get pdfMergeCancellingSave =>
      'Cancelando. O arquivo é descartado assim que a gravação terminar.';

  @override
  String get pdfMergeCancelled => 'Cancelado. Nada foi salvo.';

  @override
  String pdfMergeOutOfSpace(int size) {
    return 'Não deu para criar o PDF porque falta espaço no aparelho. Libere uns $size MB e tente de novo.';
  }

  @override
  String get pdfMergeCopyOutOfSpace =>
      'Não deu para copiar os arquivos porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get pdfMergeOutOfMemory =>
      'Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos páginas e tente de novo.';

  @override
  String get pdfMergeFailed =>
      'Não deu para concluir. Os originais não mudaram. Tente de novo.';

  @override
  String get pdfMergeRetry => 'Tentar de novo';

  @override
  String get pdfMergeReady => 'PDF pronto';

  @override
  String get pdfMergeFileName => 'Nome do arquivo';

  @override
  String get pdfMergeFileNameEmpty => 'Escreva um nome para o arquivo.';

  @override
  String get pdfMergeNotKept =>
      'O Open Tool não guarda PDFs. Salve ou compartilhe antes de sair desta tela.';

  @override
  String get pdfMergeShare => 'Salvar ou compartilhar';

  @override
  String get pdfMergeDone => 'Pronto';

  @override
  String get pdfMergeShareFailed =>
      'Não deu para abrir o compartilhamento. Tente de novo.';

  @override
  String get pdfMergeShareOutOfSpace =>
      'Não deu para compartilhar porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get pdfSplitTitle => 'Dividir PDF';

  @override
  String get pdfSplitEmptyTitle => 'Escolha um PDF';

  @override
  String get pdfSplitEmptyMessage =>
      'Depois diga quais páginas vão para cada arquivo. O original não muda.';

  @override
  String get pdfSplitChoose => 'Escolher PDF';

  @override
  String get pdfSplitChange => 'Trocar';

  @override
  String get pdfSplitChangeLabel => 'Trocar o PDF';

  @override
  String get pdfSplitOnlyFirst =>
      'Só dá para dividir um PDF por vez. Os outros que você escolheu ficaram de fora.';

  @override
  String pdfSplitDetails(int count, double size) {
    final intl.NumberFormat sizeNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String sizeString = sizeNumberFormat.format(size);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0 · $sizeString MB';
  }

  @override
  String pdfSplitChosen(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$name, $_temp0';
  }

  @override
  String get pdfSplitReadingFile => 'Lendo o arquivo';

  @override
  String get pdfSplitCopying => 'Copiando o arquivo';

  @override
  String get pdfSplitSigned => 'Assinado';

  @override
  String get pdfSplitForm => 'Formulário';

  @override
  String get pdfSplitMode => 'Como dividir';

  @override
  String get pdfSplitByRanges => 'Por intervalos de páginas';

  @override
  String get pdfSplitEveryPage => 'Uma página por arquivo';

  @override
  String get pdfSplitRangesLabel => 'Páginas de cada arquivo';

  @override
  String get pdfSplitRangesHint => '1-3, 5';

  @override
  String pdfSplitRangesHelp(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other:
          'Hífen junta páginas e vírgula separa arquivos. O arquivo tem $total páginas.',
      one: 'Hífen junta páginas e vírgula separa arquivos. O arquivo tem 1 página.',
    );
    return '$_temp0';
  }

  @override
  String get pdfSplitErrorEmpty =>
      'Escreva as páginas de cada arquivo. Exemplo: 1-3, 5.';

  @override
  String get pdfSplitErrorCharacters =>
      'Use só números, hífen e vírgula. Exemplo: 1-3, 5.';

  @override
  String pdfSplitErrorFormat(String part) {
    return '“$part” não é um intervalo. Use o formato 1-3.';
  }

  @override
  String get pdfSplitErrorZero => 'As páginas começam em 1.';

  @override
  String pdfSplitErrorOutside(String page, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'A página $page não existe. O arquivo tem $total páginas.',
      one: 'A página $page não existe. O arquivo tem 1 página.',
    );
    return '$_temp0';
  }

  @override
  String pdfSplitErrorInverted(String first, String last) {
    return 'Escreva do menor para o maior: $last-$first, não $first-$last.';
  }

  @override
  String pdfSplitErrorTooMany(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other:
          'São $count intervalos, e o arquivo tem $max páginas. Faça no máximo $max arquivos.',
      one:
          'São $count intervalos, e o arquivo tem 1 página. Faça no máximo 1 arquivo.',
    );
    return '$_temp0';
  }

  @override
  String pdfSplitPreview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vai gerar $count arquivos',
      one: 'Vai gerar 1 arquivo',
    );
    return '$_temp0';
  }

  @override
  String pdfSplitPreviewEveryPage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vai gerar $count arquivos, um por página',
      one: 'Vai gerar 1 arquivo, um por página',
    );
    return '$_temp0';
  }

  @override
  String pdfSplitPages(String first, String last) {
    return 'Páginas $first a $last';
  }

  @override
  String pdfSplitPage(String page) {
    return 'Página $page';
  }

  @override
  String pdfSplitMore(int count) {
    return 'E mais $count';
  }

  @override
  String pdfSplitMany(int count) {
    return 'São $count arquivos. Pode demorar. Dá para cancelar a qualquer momento.';
  }

  @override
  String get pdfSplitBefore => 'Antes de dividir';

  @override
  String pdfSplitLossSignature(String name) {
    return 'Assinatura: a de $name deixa de valer nos arquivos novos.';
  }

  @override
  String pdfSplitLossForm(String name) {
    return 'Formulário: o que foi preenchido em $name continua visível, mas os campos podem deixar de ser editáveis.';
  }

  @override
  String get pdfSplitLossLinks =>
      'Links: os que levam a páginas de outro arquivo são retirados.';

  @override
  String get pdfSplitLossBookmarks =>
      'Marcadores: os que levam a páginas de outro arquivo são retirados.';

  @override
  String get pdfSplitRefusedTitle => 'O arquivo não entrou.';

  @override
  String get pdfSplitRefusedTitleKept =>
      'O arquivo não entrou. O anterior continua aqui.';

  @override
  String pdfSplitRefusedPassword(String name) {
    return '$name tem senha. O Open Tool não abre arquivos com senha.';
  }

  @override
  String pdfSplitRefusedCorrupted(String name) {
    return '$name está danificado e não abre.';
  }

  @override
  String pdfSplitRefusedRestricted(String name) {
    return '$name não permite alterações. Quem criou o arquivo bloqueou mudanças.';
  }

  @override
  String pdfSplitRefusedPages(String name, int max) {
    return '$name tem mais de $max páginas. O Open Tool abre até $max.';
  }

  @override
  String pdfSplitRefusedMemory(String name) {
    return '$name não abriu porque o aparelho ficou sem memória.';
  }

  @override
  String pdfSplitRefusedOther(String name) {
    return 'Não deu para abrir $name.';
  }

  @override
  String get pdfSplitDismiss => 'Entendi';

  @override
  String get pdfSplitAction => 'Dividir';

  @override
  String get pdfSplitActionOne => 'Criar 1 arquivo';

  @override
  String pdfSplitActionCount(int count) {
    return 'Dividir em $count arquivos';
  }

  @override
  String get pdfSplitSplitting => 'Dividindo o arquivo';

  @override
  String pdfSplitSplittingCount(int done, int total) {
    return 'Dividindo o arquivo: $done de $total';
  }

  @override
  String pdfSplitPercent(int percent) {
    return '$percent%';
  }

  @override
  String get pdfSplitSaving => 'Gravando o arquivo';

  @override
  String get pdfSplitCancel => 'Cancelar';

  @override
  String get pdfSplitCancelNote =>
      'Se cancelar, nada é salvo. O original não muda.';

  @override
  String get pdfSplitCancelling => 'Cancelando.';

  @override
  String get pdfSplitCancellingSave =>
      'Cancelando. Os arquivos são descartados assim que a gravação terminar.';

  @override
  String get pdfSplitCancelled => 'Cancelado. Nada foi salvo.';

  @override
  String pdfSplitOutOfSpace(int size) {
    return 'Não deu para criar os arquivos porque falta espaço no aparelho. Libere uns $size MB e tente de novo.';
  }

  @override
  String get pdfSplitCopyOutOfSpace =>
      'Não deu para copiar o arquivo porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get pdfSplitOutOfMemory =>
      'Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos páginas e tente de novo.';

  @override
  String get pdfSplitFailed =>
      'Não deu para concluir. O original não mudou. Tente de novo.';

  @override
  String get pdfSplitRetry => 'Tentar de novo';

  @override
  String pdfSplitReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count PDFs prontos',
      one: '1 PDF pronto',
    );
    return '$_temp0';
  }

  @override
  String pdfSplitFrom(String name) {
    return 'De $name';
  }

  @override
  String get pdfSplitFileName => 'Começo do nome';

  @override
  String get pdfSplitFileNameEmpty => 'Escreva o começo do nome.';

  @override
  String get pdfSplitNotKept =>
      'O Open Tool não guarda PDFs. Salve ou compartilhe antes de sair desta tela.';

  @override
  String get pdfSplitShare => 'Salvar ou compartilhar';

  @override
  String pdfSplitShareCount(int count) {
    return 'Salvar ou compartilhar os $count';
  }

  @override
  String get pdfSplitDone => 'Pronto';

  @override
  String get pdfSplitShareFailed =>
      'Não deu para abrir o compartilhamento. Tente de novo.';

  @override
  String get pdfSplitShareOutOfSpace =>
      'Não deu para compartilhar porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get pdfOrganizeTitle => 'Organizar páginas';

  @override
  String get pdfOrganizeEmptyTitle => 'Escolha um PDF';

  @override
  String get pdfOrganizeEmptyMessage =>
      'Você vai poder mudar a ordem, girar, excluir e extrair páginas. O original não muda.';

  @override
  String get pdfOrganizeChoose => 'Escolher PDF';

  @override
  String get pdfOrganizeChange => 'Trocar';

  @override
  String get pdfOrganizeChangeLabel => 'Trocar o PDF';

  @override
  String get pdfOrganizeOnlyFirst =>
      'Só dá para organizar um PDF por vez. Os outros que você escolheu ficaram de fora.';

  @override
  String get pdfOrganizeReadingFile => 'Lendo o arquivo';

  @override
  String get pdfOrganizeCopying => 'Copiando o arquivo';

  @override
  String get pdfOrganizeSigned => 'Assinado';

  @override
  String get pdfOrganizeForm => 'Formulário';

  @override
  String pdfOrganizeDetails(int count, double size) {
    final intl.NumberFormat sizeNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String sizeString = sizeNumberFormat.format(size);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0 · $sizeString MB';
  }

  @override
  String pdfOrganizeChosen(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$name, $_temp0';
  }

  @override
  String get pdfOrganizeHint =>
      'Toque para escolher páginas. Segure e arraste para mudar a ordem.';

  @override
  String pdfOrganizePages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String pdfOrganizeSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count escolhidas',
      one: '1 escolhida',
    );
    return '$_temp0';
  }

  @override
  String get pdfOrganizeClear => 'Limpar';

  @override
  String get pdfOrganizeUndo => 'Desfazer';

  @override
  String get pdfOrganizeUndone => 'Desfeito';

  @override
  String pdfOrganizePage(int number) {
    return 'Página $number';
  }

  @override
  String pdfOrganizePageRotated(int number) {
    return '$number, girada';
  }

  @override
  String pdfOrganizeRotatedDegrees(int degrees) {
    return 'girada $degrees graus';
  }

  @override
  String pdfOrganizePosition(int position, int count) {
    return 'posição $position de $count';
  }

  @override
  String get pdfOrganizeTools => 'Páginas escolhidas';

  @override
  String get pdfOrganizeEarlier => 'Antes';

  @override
  String get pdfOrganizeLater => 'Depois';

  @override
  String get pdfOrganizeRotate => 'Girar';

  @override
  String get pdfOrganizeDelete => 'Excluir';

  @override
  String get pdfOrganizeExtract => 'Extrair';

  @override
  String get pdfOrganizeMoveEarlier => 'Mover para antes';

  @override
  String get pdfOrganizeMoveLater => 'Mover para depois';

  @override
  String get pdfOrganizeRotateLeft => 'Girar à esquerda';

  @override
  String get pdfOrganizeRotateRight => 'Girar à direita';

  @override
  String get pdfOrganizeMoveNeedsBlock =>
      'Para mover, escolha uma página ou páginas vizinhas.';

  @override
  String pdfOrganizeMoved(int number, int position, int count) {
    return 'Página $number na posição $position de $count';
  }

  @override
  String pdfOrganizeMovedMany(int pages, int position) {
    return '$pages páginas movidas para a posição $position';
  }

  @override
  String pdfOrganizeTurnedRight(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas giradas à direita',
      one: 'Página girada à direita',
    );
    return '$_temp0';
  }

  @override
  String pdfOrganizeTurnedLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas giradas à esquerda',
      one: 'Página girada à esquerda',
    );
    return '$_temp0';
  }

  @override
  String pdfOrganizeDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas excluídas. Dá para desfazer.',
      one: '1 página excluída. Dá para desfazer.',
    );
    return '$_temp0';
  }

  @override
  String get pdfOrganizeAllSelected =>
      'Não dá para excluir todas. Deixe pelo menos uma página.';

  @override
  String get pdfOrganizeBefore => 'Antes de gerar';

  @override
  String pdfOrganizeBeforeExtract(String losses) {
    return 'Antes de extrair. $losses Toque em Extrair de novo para continuar.';
  }

  @override
  String pdfOrganizeLossSignature(String name) {
    return 'Assinatura: a de $name deixa de valer no arquivo novo.';
  }

  @override
  String pdfOrganizeLossForm(String name) {
    return 'Formulário: o que foi preenchido em $name continua visível, mas os campos podem deixar de ser editáveis.';
  }

  @override
  String get pdfOrganizeLossLinks =>
      'Links: os que levam a páginas que ficarem de fora são retirados.';

  @override
  String get pdfOrganizeLossBookmarks =>
      'Marcadores: os que levam a páginas que ficarem de fora são retirados.';

  @override
  String get pdfOrganizeRefusedTitle => 'O arquivo não entrou.';

  @override
  String get pdfOrganizeRefusedTitleKept =>
      'O arquivo não entrou. O anterior continua aqui.';

  @override
  String pdfOrganizeRefusedPassword(String name) {
    return '$name tem senha. O Open Tool não abre arquivos com senha.';
  }

  @override
  String pdfOrganizeRefusedCorrupted(String name) {
    return '$name está danificado e não abre.';
  }

  @override
  String pdfOrganizeRefusedRestricted(String name) {
    return '$name não permite alterações. Quem criou o arquivo bloqueou mudanças.';
  }

  @override
  String pdfOrganizeRefusedMemory(String name) {
    return '$name não abriu porque o aparelho ficou sem memória.';
  }

  @override
  String pdfOrganizeRefusedOther(String name) {
    return 'Não deu para abrir $name.';
  }

  @override
  String pdfOrganizeRefusedPages(String name, int max) {
    return '$name tem mais de $max páginas. O Open Tool abre até $max.';
  }

  @override
  String get pdfOrganizeDismiss => 'Entendi';

  @override
  String get pdfOrganizeAction => 'Gerar PDF';

  @override
  String get pdfOrganizeGenerating => 'Gerando o PDF';

  @override
  String pdfOrganizeGeneratingCount(int done, int total) {
    return 'Gerando o PDF: $done de $total';
  }

  @override
  String pdfOrganizePercent(int percent) {
    return '$percent%';
  }

  @override
  String get pdfOrganizeSaving => 'Gravando o arquivo';

  @override
  String get pdfOrganizeCancel => 'Cancelar';

  @override
  String get pdfOrganizeCancelNote =>
      'Se cancelar, nada é salvo. O original não muda.';

  @override
  String get pdfOrganizeCancelling => 'Cancelando.';

  @override
  String get pdfOrganizeCancellingSave =>
      'Cancelando. O arquivo é descartado assim que a gravação terminar.';

  @override
  String get pdfOrganizeCancelled => 'Cancelado. Nada foi salvo.';

  @override
  String pdfOrganizeOutOfSpace(int size) {
    return 'Não deu para criar o PDF porque falta espaço no aparelho. Libere uns $size MB e tente de novo.';
  }

  @override
  String get pdfOrganizeCopyOutOfSpace =>
      'Não deu para copiar o arquivo porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get pdfOrganizeOutOfMemory =>
      'Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos páginas e tente de novo.';

  @override
  String get pdfOrganizeFailed =>
      'Não deu para concluir. O original não mudou. Tente de novo.';

  @override
  String get pdfOrganizeRetry => 'Tentar de novo';

  @override
  String get pdfOrganizeFileName => 'Nome do arquivo';

  @override
  String get pdfOrganizeFileNameEmpty => 'Escreva um nome para o arquivo.';

  @override
  String get pdfOrganizeNotKept =>
      'O Open Tool não guarda PDFs. Salve ou compartilhe antes de sair desta tela.';

  @override
  String get pdfOrganizeShare => 'Salvar ou compartilhar';

  @override
  String get pdfOrganizeDone => 'Pronto';

  @override
  String get pdfOrganizeShareFailed =>
      'Não deu para abrir o compartilhamento. Tente de novo.';

  @override
  String get pdfOrganizeShareOutOfSpace =>
      'Não deu para compartilhar porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get pdfOrganizeReady => 'PDF pronto';

  @override
  String pdfOrganizeExtracted(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas, extraídas de $name',
      one: '1 página, extraída de $name',
    );
    return '$_temp0';
  }

  @override
  String get pdfImagesTitle => 'Imagens para PDF';

  @override
  String get pdfImagesEmptyTitle => 'Escolha as imagens';

  @override
  String get pdfImagesEmptyMessage =>
      'Cada imagem vira uma página. Pode ser JPEG, PNG ou HEIC.';

  @override
  String get pdfImagesChooseGallery => 'Escolher na galeria';

  @override
  String get pdfImagesChooseFiles => 'Escolher nos arquivos';

  @override
  String get pdfImagesAddGallery => 'Da galeria';

  @override
  String get pdfImagesAddFiles => 'Dos arquivos';

  @override
  String pdfImagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imagens',
      one: '1 imagem',
    );
    return '$_temp0';
  }

  @override
  String pdfImagesPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String pdfImagesDetails(int count, double size) {
    final intl.NumberFormat sizeNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String sizeString = sizeNumberFormat.format(size);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0 · $sizeString MB';
  }

  @override
  String pdfImagesSize(double size) {
    final intl.NumberFormat sizeNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String sizeString = sizeNumberFormat.format(size);

    return '$sizeString MB';
  }

  @override
  String get pdfImagesReadingFile => 'Lendo a imagem';

  @override
  String get pdfImagesReading => 'Lendo as imagens';

  @override
  String get pdfImagesCopying => 'Copiando as imagens';

  @override
  String pdfImagesPosition(int position, int total) {
    return 'posição $position de $total';
  }

  @override
  String pdfImagesHandle(String name) {
    return 'Mover $name. Arraste para mudar a ordem';
  }

  @override
  String get pdfImagesMoveUp => 'Mover para cima';

  @override
  String get pdfImagesMoveDown => 'Mover para baixo';

  @override
  String pdfImagesMoved(String name, int position, int total) {
    return '$name, posição $position de $total';
  }

  @override
  String pdfImagesRemove(String name) {
    return 'Tirar $name da lista';
  }

  @override
  String get pdfImagesRemoveAction => 'Tirar da lista';

  @override
  String pdfImagesRemoved(String name) {
    return '$name saiu da lista';
  }

  @override
  String get pdfImagesOrderNote =>
      'Cada imagem vira uma página, na ordem da lista.';

  @override
  String get pdfImagesPageSize => 'Tamanho da página';

  @override
  String get pdfImagesSizeA4 => 'A4';

  @override
  String get pdfImagesSizeA4Note => 'De pé ou deitada, como a imagem';

  @override
  String get pdfImagesSizeImage => 'Da imagem';

  @override
  String get pdfImagesSizeImageNote => 'A página fica do tamanho da foto';

  @override
  String get pdfImagesMetadata =>
      'A localização, a data e outros dados das fotos não vão para o PDF.';

  @override
  String get pdfImagesAction => 'Criar PDF';

  @override
  String pdfImagesActionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Criar PDF com $count imagens',
      one: 'Criar PDF com 1 imagem',
    );
    return '$_temp0';
  }

  @override
  String pdfImagesRefusedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imagens não entraram.',
      one: '1 imagem não entrou.',
    );
    return '$_temp0';
  }

  @override
  String pdfImagesRefusedTitleKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imagens não entraram. As outras continuam na lista.',
      one: '1 imagem não entrou. As outras continuam na lista.',
    );
    return '$_temp0';
  }

  @override
  String pdfImagesRefusedTooLarge(String name) {
    return '$name é grande demais para abrir neste aparelho. Use uma cópia menor da imagem.';
  }

  @override
  String pdfImagesRefusedFormat(String name) {
    return '$name não é JPEG, PNG nem HEIC.';
  }

  @override
  String pdfImagesRefusedUnreadable(String name) {
    return '$name não abriu. Escolha outra imagem.';
  }

  @override
  String pdfImagesRefusedMemory(String name) {
    return '$name não abriu porque o aparelho ficou sem memória.';
  }

  @override
  String pdfImagesRefusedOther(String name) {
    return 'Não deu para abrir $name.';
  }

  @override
  String get pdfImagesDismiss => 'Entendi';

  @override
  String get pdfImagesGenerating => 'Criando o PDF';

  @override
  String pdfImagesGeneratingCount(int done, int total) {
    return 'Criando o PDF: $done de $total';
  }

  @override
  String pdfImagesPercent(int percent) {
    return '$percent%';
  }

  @override
  String get pdfImagesSaving => 'Gravando o arquivo';

  @override
  String get pdfImagesCancel => 'Cancelar';

  @override
  String get pdfImagesCancelNote =>
      'Se cancelar, nada é salvo. Os originais não mudam.';

  @override
  String get pdfImagesCancelling => 'Cancelando.';

  @override
  String get pdfImagesCancellingSave =>
      'Cancelando. O arquivo é descartado assim que a gravação terminar.';

  @override
  String get pdfImagesCancelled => 'Cancelado. Nada foi salvo.';

  @override
  String get pdfImagesOutOfSpace =>
      'Não deu para criar o PDF porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get pdfImagesCopyOutOfSpace =>
      'Não deu para copiar as imagens porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get pdfImagesOutOfMemory =>
      'Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos imagens e tente de novo.';

  @override
  String get pdfImagesPermissionDenied =>
      'O aparelho não deixou o app abrir a galeria. Escolha nos arquivos ou confira as restrições do aparelho.';

  @override
  String pdfImagesBrokenWhileGenerating(String name) {
    return '$name não abriu. Tire essa imagem da lista e crie o PDF de novo.';
  }

  @override
  String get pdfImagesFailed =>
      'Não deu para concluir. Os originais não mudaram. Tente de novo.';

  @override
  String get pdfImagesRetry => 'Tentar de novo';

  @override
  String get pdfImagesReady => 'PDF pronto';

  @override
  String get pdfImagesFileName => 'Nome do arquivo';

  @override
  String get pdfImagesFileNameEmpty => 'Escreva um nome para o arquivo.';

  @override
  String get pdfImagesNotKept =>
      'O Open Tool não guarda PDFs. Salve ou compartilhe antes de sair desta tela.';

  @override
  String get pdfImagesShare => 'Salvar ou compartilhar';

  @override
  String get pdfImagesDone => 'Pronto';

  @override
  String get pdfImagesShareFailed =>
      'Não deu para abrir o compartilhamento. Tente de novo.';

  @override
  String get pdfImagesShareOutOfSpace =>
      'Não deu para compartilhar porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get scannerTitle => 'Digitalizar';

  @override
  String get scannerCategory => 'Documentos';

  @override
  String get scannerDescription =>
      'Para fotografar folhas e salvar em PDF ou JPEG';

  @override
  String get scannerShortcutCamera => 'Câmera';

  @override
  String get scannerShortcutCameraLabel => 'Fotografar com a câmera';

  @override
  String get scannerShortcutPhotos => 'Fotos';

  @override
  String get scannerShortcutPhotosLabel =>
      'Digitalizar fotos já tiradas, da galeria ou dos arquivos';

  @override
  String scannerPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String get scannerUndo => 'Desfazer';

  @override
  String get scannerUndone => 'Desfeito';

  @override
  String get scannerReviewHint =>
      'Toque numa página para mudar o filtro, girar ou ajustar os cantos. Segure e arraste para mudar a ordem.';

  @override
  String scannerPageLabel(int number, int count, String filter) {
    return 'Página $number de $count, $filter';
  }

  @override
  String scannerPageCaption(int number, String filter) {
    return '$number · $filter';
  }

  @override
  String get scannerTapToEdit => 'Toque para editar';

  @override
  String scannerRotatedDegrees(int degrees) {
    String _temp0 = intl.Intl.pluralLogic(
      degrees,
      locale: localeName,
      other: 'Girada $degrees graus',
      zero: 'Na posição original',
    );
    return '$_temp0';
  }

  @override
  String get scannerSheetNotFound => 'Folha não encontrada, ajuste os cantos';

  @override
  String get scannerAdjustTag => 'Ajustar';

  @override
  String get scannerMoveEarlier => 'Mover para antes';

  @override
  String get scannerMoveLater => 'Mover para depois';

  @override
  String scannerMoved(int position, int count) {
    return 'Página movida para a posição $position de $count';
  }

  @override
  String get scannerRotate => 'Girar';

  @override
  String get scannerCorners => 'Cantos';

  @override
  String get scannerAdjustCorners => 'Ajustar os cantos';

  @override
  String get scannerDelete => 'Excluir';

  @override
  String scannerDeletePage(int number) {
    return 'Excluir a página $number';
  }

  @override
  String scannerDeleted(int number) {
    return 'Página $number excluída. Dá para desfazer.';
  }

  @override
  String get scannerCameraMore => 'Fotografar mais';

  @override
  String get scannerAddPhotos => 'Adicionar fotos';

  @override
  String get scannerTakePhoto => 'Fotografar';

  @override
  String get scannerExport => 'Exportar';

  @override
  String get scannerSavingPages => 'Gravando as páginas';

  @override
  String get scannerPhotosFromGallery => 'Fotos da galeria';

  @override
  String get scannerPhotosFromFiles => 'Fotos dos arquivos';

  @override
  String get scannerEmptyTitle => 'Nenhuma página';

  @override
  String get scannerEmptyMessage =>
      'Fotografe uma folha ou escolha fotos já tiradas.';

  @override
  String get scannerDeletedAllMessage =>
      'Você excluiu todas as páginas. Fotografe uma folha ou escolha fotos já tiradas.';

  @override
  String get scannerNoPhotoTitle => 'Nenhuma foto entrou';

  @override
  String get scannerNoPhotoMessage =>
      'As fotos escolhidas não dão para usar. Escolha outras ou fotografe uma folha.';

  @override
  String scannerAllRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nenhuma das $count fotos entrou.',
      one: 'A foto não entrou.',
    );
    return '$_temp0';
  }

  @override
  String scannerRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos não entraram. As outras continuam aqui.',
      one: '1 foto não entrou. As outras continuam aqui.',
    );
    return '$_temp0';
  }

  @override
  String scannerOverLimit(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cabem no máximo $max páginas. $count fotos ficaram de fora.',
      one: 'Cabem no máximo $max páginas. 1 foto ficou de fora.',
    );
    return '$_temp0';
  }

  @override
  String scannerLimitReached(int max) {
    return 'Você chegou a $max páginas, o máximo de uma digitalização.';
  }

  @override
  String scannerAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas novas entraram no fim.',
      one: '1 página nova entrou no fim.',
    );
    return '$_temp0';
  }

  @override
  String scannerAddedFiltered(int count, String filter) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas novas entraram no fim, com o filtro $filter.',
      one: '1 página nova entrou no fim, com o filtro $filter.',
    );
    return '$_temp0';
  }

  @override
  String scannerNotFoundNotice(int count, int number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Em $count páginas a folha não foi encontrada, e a foto entrou inteira. Toque nelas e ajuste os cantos.',
      one:
          'Na página $number a folha não foi encontrada, e a foto entrou inteira. Toque nela e ajuste os cantos.',
    );
    return '$_temp0';
  }

  @override
  String get scannerLeaveQuestion => 'Sair sem exportar?';

  @override
  String scannerLeaveDetail(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'As $count páginas são descartadas. O Open Tool não guarda digitalizações.',
      one: 'A página é descartada. O Open Tool não guarda digitalizações.',
    );
    return '$_temp0';
  }

  @override
  String get scannerLeaveDiscard => 'Descartar e sair';

  @override
  String get scannerLeaveKeep => 'Continuar revisando';

  @override
  String get scannerUnavailableTitle => 'A câmera não está disponível';

  @override
  String get scannerUnavailableMessage =>
      'Este aparelho não tem câmera, ou outro app está usando a câmera agora.';

  @override
  String get scannerUsePhotos => 'Dá para digitalizar fotos que você já tirou.';

  @override
  String get scannerDeniedTitle => 'O Open Tool não tem acesso à câmera';

  @override
  String get scannerDeniedMessage =>
      'Para fotografar documentos, permita a câmera nos Ajustes do iPhone. O Open Tool não envia as fotos para lugar nenhum.';

  @override
  String get scannerStepOpenSettings => 'Toque em Abrir os Ajustes.';

  @override
  String get scannerStepSettingsByHand =>
      'Abra os Ajustes do iPhone e entre em Open Tool.';

  @override
  String get scannerStepEnableCamera => 'Ligue Câmera.';

  @override
  String get scannerStepComeBack => 'Volte ao Open Tool.';

  @override
  String get scannerMeanwhile =>
      'Enquanto isso, dá para digitalizar fotos que você já tirou.';

  @override
  String get scannerOpenSettings => 'Abrir os Ajustes';

  @override
  String get scannerChooseGallery => 'Escolher na galeria';

  @override
  String get scannerChooseFiles => 'Escolher nos arquivos';

  @override
  String scannerPagesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'As $count páginas continuam na revisão. Voltar leva até elas.',
      one: 'A página continua na revisão. Voltar leva até ela.',
    );
    return '$_temp0';
  }

  @override
  String scannerPagesAtRisk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se mudar a permissão, o iOS pode reiniciar o Open Tool, e as $count páginas não exportadas se perdem. Voltar leva até elas.',
      one: 'Se mudar a permissão, o iOS pode reiniciar o Open Tool, e a página não exportada se perde. Voltar leva até ela.',
    );
    return '$_temp0';
  }

  @override
  String get scannerSettingsQuestion => 'Abrir os Ajustes?';

  @override
  String scannerSettingsDetail(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se você mudar a permissão da câmera, o iOS pode reiniciar o Open Tool, e as $count páginas não exportadas se perdem.',
      one: 'Se você mudar a permissão da câmera, o iOS pode reiniciar o Open Tool, e a página não exportada se perde.',
    );
    return '$_temp0';
  }

  @override
  String get scannerCameraFailed =>
      'Não deu para abrir a câmera. Tente de novo.';

  @override
  String get scannerPhotosOutOfSpace =>
      'Não deu para guardar as fotos porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String scannerPageTitle(int number, int count) {
    return 'Página $number de $count';
  }

  @override
  String scannerPreviewOf(int number) {
    return 'Prévia da página $number';
  }

  @override
  String get scannerPreviewLoading => 'Preparando a prévia';

  @override
  String get scannerPreviewFailed => 'Não deu para mostrar a prévia.';

  @override
  String get scannerPreviewOutOfMemory =>
      'A prévia não coube na memória do aparelho. Feche outros apps e tente de novo.';

  @override
  String get scannerPrevious => 'Anterior';

  @override
  String get scannerPreviousPage => 'Página anterior';

  @override
  String get scannerNext => 'Próxima';

  @override
  String get scannerNextPage => 'Próxima página';

  @override
  String get scannerFilter => 'Filtro';

  @override
  String get scannerFilterOriginal => 'Original';

  @override
  String get scannerFilterVivid => 'Cores vivas';

  @override
  String get scannerFilterLighten => 'Clarear';

  @override
  String get scannerFilterGrayscale => 'Tons de cinza';

  @override
  String get scannerFilterBlackAndWhite => 'Preto e branco';

  @override
  String scannerFilterCount(String filter, int count) {
    return '$filter em $count';
  }

  @override
  String get scannerFilterScope => 'Usar o filtro em';

  @override
  String get scannerScopeThis => 'Esta página';

  @override
  String scannerScopeAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Todas as $count páginas',
      one: 'Todas (1 página)',
    );
    return '$_temp0';
  }

  @override
  String scannerFilterOnThis(String filter) {
    return '$filter nesta página';
  }

  @override
  String scannerFilterOnAll(String filter, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$filter em todas as $count páginas',
      one: '$filter em todas (1 página)',
    );
    return '$_temp0';
  }

  @override
  String scannerFilterApplied(String filter, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$filter vale para as $count páginas.',
      one: '$filter vale para a página.',
    );
    return '$_temp0';
  }

  @override
  String get scannerOriginalKept =>
      'A foto original não muda. O filtro só é aplicado ao exportar.';

  @override
  String get scannerFormat => 'Formato';

  @override
  String get scannerPdf => 'PDF';

  @override
  String scannerPdfNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Um arquivo com as $count páginas',
      one: 'Um arquivo com a página',
    );
    return '$_temp0';
  }

  @override
  String get scannerJpeg => 'JPEG';

  @override
  String get scannerJpegNote => 'Uma imagem por página';

  @override
  String get scannerMetadata =>
      'A localização, a data e os outros dados das fotos não vão para o arquivo.';

  @override
  String get scannerCreatePdf => 'Criar PDF';

  @override
  String scannerCreateJpeg(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Criar $count imagens JPEG',
      one: 'Criar 1 imagem JPEG',
    );
    return '$_temp0';
  }

  @override
  String get scannerPreparing => 'Preparando as páginas';

  @override
  String scannerPreparingCount(int done, int total) {
    return 'Preparando as páginas: $done de $total';
  }

  @override
  String get scannerSavingFile => 'Gravando o arquivo';

  @override
  String scannerPercent(int percent) {
    return '$percent%';
  }

  @override
  String get scannerCancel => 'Cancelar';

  @override
  String get scannerCancelNote =>
      'Se cancelar, nada é salvo. As páginas continuam aqui.';

  @override
  String get scannerCancelling => 'Cancelando.';

  @override
  String get scannerCancelled => 'Cancelado. Nada foi salvo.';

  @override
  String get scannerPdfOutOfSpace =>
      'Não deu para criar o PDF porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get scannerJpegOutOfSpace =>
      'Não deu para criar as imagens porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get scannerOutOfMemory =>
      'Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos páginas e tente de novo.';

  @override
  String scannerPageRejected(int number) {
    return 'A página $number não abriu, e o arquivo não foi criado. Exclua essa página ou fotografe de novo e tente outra vez.';
  }

  @override
  String get scannerExportFailed =>
      'Não deu para concluir. As páginas continuam aqui. Tente de novo.';

  @override
  String get scannerRetry => 'Tentar de novo';

  @override
  String get scannerBackToPages => 'Voltar às páginas';

  @override
  String get scannerReady => 'Arquivo pronto';

  @override
  String get scannerPdfReady => 'PDF pronto';

  @override
  String scannerImagesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imagens prontas',
      one: '1 imagem pronta',
    );
    return '$_temp0';
  }

  @override
  String scannerPdfDetails(int count, double size) {
    final intl.NumberFormat sizeNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String sizeString = sizeNumberFormat.format(size);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas · $sizeString MB',
      one: '1 página · $sizeString MB',
    );
    return '$_temp0';
  }

  @override
  String scannerJpegDetails(double size) {
    final intl.NumberFormat sizeNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String sizeString = sizeNumberFormat.format(size);

    return 'JPEG · $sizeString MB no total';
  }

  @override
  String get scannerFileName => 'Nome do arquivo';

  @override
  String get scannerFileNameStart => 'Começo do nome';

  @override
  String get scannerFileNameEmpty => 'Escreva um nome para o arquivo.';

  @override
  String scannerPageNumber(int number) {
    return 'Página $number';
  }

  @override
  String scannerMoreFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'E mais $count arquivos.',
      one: 'E mais 1 arquivo.',
    );
    return '$_temp0';
  }

  @override
  String get scannerNotKept =>
      'O Open Tool não guarda digitalizações. Salve ou compartilhe antes de sair desta tela.';

  @override
  String get scannerShare => 'Salvar ou compartilhar';

  @override
  String scannerShareAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Salvar ou compartilhar as $count',
      one: 'Salvar ou compartilhar',
    );
    return '$_temp0';
  }

  @override
  String get scannerDone => 'Pronto';

  @override
  String get scannerShareFailed =>
      'Não deu para abrir o compartilhamento. Tente de novo.';

  @override
  String get scannerShareOutOfSpace =>
      'Não deu para compartilhar porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String scannerPhotoTooLarge(int number) {
    return 'Foto $number é grande demais para abrir neste aparelho. Use uma cópia menor da imagem.';
  }

  @override
  String scannerPhotoFormat(int number) {
    return 'Foto $number não é JPEG, PNG nem HEIC.';
  }

  @override
  String scannerPhotoUnreadable(int number) {
    return 'Foto $number não abriu. Escolha outra imagem.';
  }

  @override
  String scannerPhotoMemory(int number) {
    return 'Foto $number não abriu porque o aparelho ficou sem memória.';
  }

  @override
  String get scannerDismiss => 'Entendi';

  @override
  String get scannerOtherFromGallery => 'Outras da galeria';

  @override
  String get scannerOtherFromFiles => 'Outras dos arquivos';

  @override
  String get scannerFromGallery => 'Da galeria';

  @override
  String get scannerFromFiles => 'Dos arquivos';

  @override
  String get scannerCameraSwitch => 'Câmera';

  @override
  String get scannerCropTitle => 'Ajustar cantos';

  @override
  String get scannerCropPhoto => 'Foto da página';

  @override
  String get scannerCropLoading => 'Abrindo a foto';

  @override
  String get scannerCropHint =>
      'Arraste cada canto até a ponta da folha. A página sai recortada e endireitada.';

  @override
  String get scannerCropReset => 'Voltar ao recorte automático';

  @override
  String get scannerCropResetDone => 'Voltou ao recorte automático';

  @override
  String get scannerCropUse => 'Usar este recorte';

  @override
  String get scannerCropCornerTopLeft => 'Canto de cima, à esquerda';

  @override
  String get scannerCropCornerTopRight => 'Canto de cima, à direita';

  @override
  String get scannerCropCornerBottomRight => 'Canto de baixo, à direita';

  @override
  String get scannerCropCornerBottomLeft => 'Canto de baixo, à esquerda';

  @override
  String scannerCropPosition(int x, int y) {
    return 'a $x% da esquerda e $y% do alto';
  }

  @override
  String get scannerCropMoveLeft => 'Mover para a esquerda';

  @override
  String get scannerCropMoveRight => 'Mover para a direita';

  @override
  String get scannerCropMoveUp => 'Mover para cima';

  @override
  String get scannerCropMoveDown => 'Mover para baixo';

  @override
  String get scannerCropNotConvex =>
      'Os cantos não formam uma folha. Arraste até as linhas não se cruzarem.';

  @override
  String get scannerCropTooSmall =>
      'A área ficou pequena demais. Afaste os cantos.';

  @override
  String get scannerCropOutside =>
      'Um canto ficou fora da foto. Traga o canto de volta para dentro.';

  @override
  String get scannerCropOutOfMemory =>
      'Não deu para abrir a foto porque o aparelho ficou sem memória. Feche outros apps e tente de novo.';

  @override
  String get scannerCropUnreadable =>
      'A foto não abriu. Exclua essa página e escolha ou fotografe de novo.';

  @override
  String get scannerCropFailed =>
      'Não deu para abrir a foto. A página continua como estava. Tente de novo.';

  @override
  String get scannerCropRetry => 'Tentar de novo';

  @override
  String get scannerImportTitle => 'Digitalizar';

  @override
  String get scannerImportSourceTitle => 'De onde vêm as fotos?';

  @override
  String get scannerImportSourceMessage =>
      'Cada foto vira uma página. Pode ser JPEG, PNG ou HEIC.';

  @override
  String get scannerImportGallery => 'Da galeria';

  @override
  String get scannerImportFiles => 'Dos arquivos';

  @override
  String get scannerImportCancel => 'Cancelar';

  @override
  String get scannerImportCopying => 'Copiando as fotos';

  @override
  String scannerImportReading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lendo $count fotos',
      one: 'Lendo 1 foto',
    );
    return '$_temp0';
  }

  @override
  String get scannerImportReadingNote =>
      'Procurando a folha em cada foto. A localização e a data das fotos não são usadas.';

  @override
  String scannerImportPhotoLabel(int number) {
    return 'Foto $number, procurando a folha';
  }

  @override
  String get scannerImportExport => 'Exportar';

  @override
  String scannerImportRefusedNone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nenhuma das $count fotos entrou.',
      one: 'A foto não entrou.',
    );
    return '$_temp0';
  }

  @override
  String scannerImportRefusedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos não entraram. As outras continuam aqui.',
      one: '1 foto não entrou. As outras continuam aqui.',
    );
    return '$_temp0';
  }

  @override
  String scannerImportRefusedTooLarge(int number) {
    return 'A foto $number é grande demais para abrir neste aparelho. Use uma cópia menor da imagem.';
  }

  @override
  String scannerImportRefusedFormat(int number) {
    return 'A foto $number não é JPEG, PNG nem HEIC.';
  }

  @override
  String scannerImportRefusedUnreadable(int number) {
    return 'A foto $number não abriu. Escolha outra imagem.';
  }

  @override
  String scannerImportRefusedMemory(int number) {
    return 'A foto $number não abriu porque o aparelho ficou sem memória.';
  }

  @override
  String scannerImportRefusedOther(int number) {
    return 'Não deu para abrir a foto $number.';
  }

  @override
  String get scannerImportDismiss => 'Entendi';

  @override
  String scannerImportOverLimit(int max, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: 'só cabem mais $remaining',
      one: 'só cabe mais 1',
      zero: 'esta já está completa',
    );
    return 'Cada digitalização tem até $max páginas, e $_temp0. Nenhuma foto entrou.';
  }

  @override
  String get scannerImportNoneTitle => 'Nenhuma foto entrou';

  @override
  String get scannerImportNoneMessage =>
      'As fotos escolhidas não dão para usar. Escolha outras ou fotografe uma folha.';

  @override
  String get scannerImportOtherGallery => 'Outras da galeria';

  @override
  String get scannerImportOtherFiles => 'Outras dos arquivos';

  @override
  String get scannerImportTakePhoto => 'Fotografar';

  @override
  String get scannerImportOutOfSpace =>
      'Não deu para copiar as fotos porque falta espaço no aparelho. Libere espaço e tente de novo.';

  @override
  String get scannerImportFailed =>
      'Não deu para abrir as fotos. Tente de novo.';

  @override
  String get scannerImportRetry => 'Tentar de novo';
}
