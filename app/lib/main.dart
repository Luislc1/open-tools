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

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicense();
  final composition = composeApp(databaseFactory: databaseFactory);
  // Aplica as migrações já na abertura, sem segurar a primeira tela. Se
  // falhar, quem usar o banco recebe a falha e uma nova tentativa é feita.
  unawaited(composition.database.open());
  runApp(OpenToolApp(composition: composition));
}
