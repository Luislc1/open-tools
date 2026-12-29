import 'dart:async';

import 'package:app/app/composition.dart';
import 'package:app/app/settings/theme_preference.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/result.dart';
import 'package:app/core/storage/private_folder.dart';
import 'package:app/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/fake_profile.dart';
import '../support/fake_tool_module.dart';

class _NoFolder implements PrivateFolder {
  @override
  Future<Result<String>> path() async => const Err(StorageFailure());
}

/// A leitura do tema só termina quando o teste mandar.
class _SlowPreference extends FakeThemePreference {
  _SlowPreference() : super(ThemeChoice.dark);

  final read = Completer<void>();

  @override
  Future<Result<ThemeChoice>> load() async {
    await read.future;
    return super.load();
  }
}

/// Uma limpeza que não termina.
class _SlowCleanUp extends FakeToolModule {
  _SlowCleanUp();

  var asked = 0;

  @override
  Future<void> cleanUpAtStartup() {
    asked++;
    return Completer<void>().future;
  }
}

void main() {
  testWidgets('limpa na abertura, sem segurar a primeira tela', (tester) async {
    final module = _SlowCleanUp();

    // Sem esperar: se a abertura aguardar a limpeza, a tela não aparece.
    unawaited(
      startApp(
        composeApp(
          databaseFactory: databaseFactoryFfi,
          registry: (_, _) => [module],
          privateFolder: _NoFolder(),
          profileRepository: FakeProfileRepository(),
          themePreference: FakeThemePreference(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(module.asked, 1);
  });

  testWidgets('a primeira tela espera o tema guardado', (tester) async {
    final preference = _SlowPreference();
    final composition = composeApp(
      databaseFactory: databaseFactoryFfi,
      registry: (_, _) => const [],
      privateFolder: _NoFolder(),
      profileRepository: FakeProfileRepository(),
      themePreference: preference,
    );

    final started = startApp(composition);
    await tester.pump();
    expect(find.byType(MaterialApp), findsNothing);

    preference.read.complete();
    await started;
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });
}
