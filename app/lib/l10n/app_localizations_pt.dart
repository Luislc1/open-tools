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
}
