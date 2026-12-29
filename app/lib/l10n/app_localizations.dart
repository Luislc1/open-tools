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
