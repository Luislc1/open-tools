import 'dart:async';
import 'dart:ui' as ui;

import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/result.dart';
import 'package:app/core/sharing/exported_files.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/pdf_tools/domain/image_pdf_builder.dart';
import 'package:app/features/pdf_tools/presentation/images/images_screen.dart';
import 'package:app/features/pdf_tools/presentation/images/images_view_model.dart';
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

ui.Image testImage([int width = 4, int height = 3]) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(const Color(0xFF5E8F52), BlendMode.src);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(width, height);
  picture.dispose();
  return image;
}

/// Miniaturas feitas na hora, com o que foi pedido e entregue.
class FakeThumbnails {
  final asked = <String>[];
  final made = <ui.Image>[];
  Completer<void>? gate;

  Future<ui.Image?> load(PdfImage image, int maxSide) async {
    asked.add(image.file.name);
    await gate?.future;
    final thumbnail = testImage();
    made.add(thumbnail);
    return thumbnail;
  }
}

/// Os motores falsos da tela de imagens.
class ImagesFakes {
  ImagesFakes({FakeImagePdfBuilder? builder})
    : builder = builder ?? FakeImagePdfBuilder();

  FakePdfFilePicker picker = FakePdfFilePicker()
    ..picked = [fakeFile('quadro-aula.jpg'), fakeFile('vista.png')];
  final FakeImagePdfBuilder builder;
  final sharer = FakeSharer();
  final files = FakeFiles();
  final thumbnails = FakeThumbnails();
  DateTime clock = DateTime(2026, 12, 9, 12);

  ImagesViewModel viewModel() => ImagesViewModel(
    picker: picker,
    builder: builder,
    sharer: sharer,
    files: files,
    loadThumbnail: thumbnails.load,
    sizeOf: (_) async => 1900000,
    now: () => clock,
  );

  Widget screen() => ImagesScreen(
    picker: picker,
    builder: builder,
    sharer: sharer,
    files: files,
    loadThumbnail: thumbnails.load,
    sizeOf: (_) async => 1900000,
    now: () => clock,
  );
}

Future<void> pumpImages(
  WidgetTester tester,
  ImagesFakes fakes, {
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
