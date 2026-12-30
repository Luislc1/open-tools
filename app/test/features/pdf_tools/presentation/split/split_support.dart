import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/result.dart';
import 'package:app/core/sharing/exported_files.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/pdf_tools/presentation/split/split_screen.dart';
import 'package:app/features/pdf_tools/presentation/split/split_view_model.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

class FakeSharer implements FileSharer {
  Result<ShareOutcome> result = const Ok(ShareOutcome.completed);
  Completer<void>? gate;
  final shared = <SharedFile>[];

  @override
  Future<Result<ShareOutcome>> share(List<SharedFile> files) async {
    shared.addAll(files);
    await gate?.future;
    return result;
  }
}

class FakeFiles implements ExportedFiles {
  final discarded = <String>[];
  final later = <String>[];

  @override
  Future<void> discard(String path) async => discarded.add(path);

  @override
  void discardLater(String path) => later.add(path);
}

/// Os motores falsos de uma tela de dividir.
class SplitFakes {
  FakePdfFilePicker picker = FakePdfFilePicker()
    ..picked = [fakeFile('contrato-padaria.pdf')];
  final reader = FakePdfReader()..pageCount = 12;
  FakePdfWriter writer = FakePdfWriter();
  final sharer = FakeSharer();
  final files = FakeFiles();
  DateTime clock = DateTime(2026, 12, 30, 12);

  SplitViewModel viewModel() => SplitViewModel(
    picker: picker,
    reader: reader,
    writer: writer,
    sharer: sharer,
    files: files,
    now: () => clock,
  );

  Widget screen() => SplitScreen(
    picker: picker,
    reader: reader,
    writer: writer,
    sharer: sharer,
    files: files,
    now: () => clock,
  );
}

Future<void> pumpSplit(
  WidgetTester tester,
  SplitFakes fakes, {
  Brightness brightness = Brightness.light,
}) => tester.pumpWidget(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(brightness),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: const [Locale('pt', 'BR')],
    locale: const Locale('pt', 'BR'),
    home: fakes.screen(),
  ),
);
