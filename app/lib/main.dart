import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import 'app/composition.dart';
import 'app/open_tool_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final composition = composeApp(databaseFactory: databaseFactory);
  // Aplica as migrações já na abertura, sem segurar a primeira tela. Se
  // falhar, quem usar o banco recebe a falha e uma nova tentativa é feita.
  unawaited(composition.database.open());
  runApp(OpenToolApp(composition: composition));
}
