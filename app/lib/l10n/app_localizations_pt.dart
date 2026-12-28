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
  String get historyEmpty => 'Nada no histórico ainda.';

  @override
  String get profileEmpty => 'Seu perfil ainda está vazio.';

  @override
  String get pageNotFound => 'Página não encontrada.';

  @override
  String get backToMenu => 'Voltar ao menu';

  @override
  String get toolQrCode => 'QR Code';

  @override
  String get toolPdf => 'Ferramentas de PDF';

  @override
  String get toolScanner => 'Digitalizador de documentos';

  @override
  String get toolImage => 'Ferramentas de imagem';

  @override
  String get toolText => 'Ferramentas de texto';

  @override
  String get toolCalculators => 'Calculadoras';

  @override
  String get toolUnits => 'Conversor de unidades';

  @override
  String get toolGenerators => 'Geradores';

  @override
  String get toolDeveloper => 'Utilitários para desenvolvedores';
}
