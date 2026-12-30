import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/result.dart';
import 'package:app/core/sharing/exported_files.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/pdf_tools/domain/pdf_reader.dart';
import 'package:app/features/pdf_tools/presentation/organize/organize_screen.dart';
import 'package:app/features/pdf_tools/presentation/organize/organize_view_model.dart';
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

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8/5+hHgAHggJ/'
  'PchI7wAAAABJRU5ErkJggg==',
);

/// Guarda as miniaturas pedidas. Com [thumbnailGate], a resposta espera.
class ThumbnailReader extends FakePdfReader {
  final requested = <int>[];
  Completer<void>? thumbnailGate;
  int running = 0;
  int mostRunning = 0;

  @override
  Future<Result<Uint8List>> thumbnail(
    PdfSource source, {
    required int pageNumber,
    required int maxSide,
  }) async {
    requested.add(pageNumber);
    running++;
    if (running > mostRunning) mostRunning = running;
    await thumbnailGate?.future;
    running--;
    // Uma cópia por chamada: o cache de imagens distingue pela lista.
    return Ok(Uint8List.fromList(_png));
  }
}

/// Os motores falsos de uma tela de organizar.
class OrganizeFakes {
  FakePdfFilePicker picker = FakePdfFilePicker()
    ..picked = [fakeFile('apostila-pao.pdf')];
  final reader = ThumbnailReader()..pageCount = 8;
  FakePdfWriter writer = FakePdfWriter();
  final sharer = FakeSharer();
  final files = FakeFiles();
  DateTime clock = DateTime(2026, 12, 30, 12);

  OrganizeViewModel viewModel() => OrganizeViewModel(
    picker: picker,
    reader: reader,
    writer: writer,
    sharer: sharer,
    files: files,
    now: () => clock,
  );

  Widget screen() => OrganizeScreen(
    picker: picker,
    reader: reader,
    writer: writer,
    sharer: sharer,
    files: files,
    now: () => clock,
  );
}

Future<void> pumpOrganize(
  WidgetTester tester,
  OrganizeFakes fakes, {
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
