import 'package:app/app/composition.dart';
import 'package:app/app/navigation/glass_bar.dart';
import 'package:app/app/open_tool_app.dart';
import 'package:app/app/profile/profile.dart';
import 'package:app/app/settings/theme_preference.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_profile.dart';

/// Carrega a fonte do app. Sem isso os testes desenham com a fonte de teste.
Future<void> loadAppFont() async {
  for (final (family, files) in [
    (AppText.family, ['Barlow-Regular', 'Barlow-SemiBold']),
    (AppText.condensed, ['BarlowCondensed-Bold']),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
    }
    await loader.load();
  }
}

/// Ajusta a tela simulada e desfaz no fim do teste.
void useScreen(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  bool highContrast = false,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  tester.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(highContrast: highContrast);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

Future<void> pumpApp(
  WidgetTester tester, {
  List<ToolModule> modules = const [],
  ProfileRepository? profile,
  ThemePreference? theme,
}) async {
  final composition = composeApp(
    databaseFactory: databaseFactoryFfi,
    registry: (_, _) => modules,
    // O banco e os plugins reais não respondem dentro de um teste de tela.
    profileRepository: profile ?? FakeProfileRepository(),
    themePreference: theme ?? FakeThemePreference(),
  );
  await composition.theme.load();
  await tester.pumpWidget(OpenToolApp(composition: composition));
  await tester.pumpAndSettle();
}

/// Um componente solto, com o tema do app.
Future<void> pumpThemed(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.light,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(brightness),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('pt', 'BR')],
      locale: const Locale('pt', 'BR'),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

Finder tab(String label) =>
    find.descendant(of: find.byType(GlassBar), matching: find.text(label));

int selectedTab(WidgetTester tester) =>
    tester.widget<GlassBar>(find.byType(GlassBar)).selected;
