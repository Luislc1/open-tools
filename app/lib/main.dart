import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import 'app/composition.dart';
import 'app/open_tool_app.dart';
import 'shared/theme/tokens.dart';

/// Faz a licença das fontes aparecer em "Licenças de terceiros".
void registerFontLicense() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      AppText.family,
      AppText.condensed,
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicense();
  await startApp(composeApp(databaseFactory: databaseFactory));
}

/// Abre o banco e mostra a primeira tela.
Future<void> startApp(AppComposition composition) async {
  // Aplica as migrações já na abertura, sem segurar a primeira tela. Se
  // falhar, quem usar o banco recebe a falha e uma nova tentativa é feita.
  unawaited(composition.database.open());
  // Lido antes da primeira tela, para ela não sair no tema errado. Até lá o
  // iPhone mostra a tela de abertura.
  await composition.theme.load();
  runApp(OpenToolApp(composition: composition));
  // Depois da primeira tela, sem a segurar.
  unawaited(composition.cleanUp());
}
