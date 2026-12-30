import 'dart:io';

import 'package:app/app/module_registry.dart';
import 'package:app/core/database/app_database.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/core/storage/private_folder.dart';
import 'package:app/features/pdf_tools/data/files/pdf_temporary_files.dart';
import 'package:app/features/pdf_tools/data/reader/pdf.g.dart';
import 'package:app/features/pdf_tools/domain/image_pdf_builder.dart';
import 'package:app/features/pdf_tools/domain/pdf_writer.dart';
import 'package:app/features/pdf_tools/presentation/images/images_screen.dart';
import 'package:app/features/pdf_tools/presentation/merge/merge_screen.dart';
import 'package:app/features/pdf_tools/presentation/organize/organize_screen.dart';
import 'package:app/features/pdf_tools/presentation/split/split_screen.dart';
import 'package:app/shared/widgets/plate.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/pump_app.dart';

class _NoFolder implements PrivateFolder {
  @override
  Future<Result<String>> path() async => const Err(StorageFailure());
}

class _Sharer implements FileSharer {
  @override
  Future<Result<ShareOutcome>> share(List<SharedFile> files) async =>
      const Ok(ShareOutcome.completed);
}

/// Responde pelo lado nativo e guarda o caminho em que se pediu para gravar.
List<String> _fakeNative(WidgetTester tester) {
  final paths = <String>[];
  const codec = PdfWriterApi.pigeonChannelCodec;
  for (final (method, pathAt) in [
    ('PdfWriterApi.load', null),
    ('PdfWriterApi.append', null),
    ('PdfWriterApi.save', 1),
    ('PdfImageApi.begin', 1),
    ('PdfImageApi.addImage', null),
    ('PdfImageApi.finish', null),
  ]) {
    final channel = 'dev.flutter.pigeon.app.$method';
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(channel, (
      message,
    ) async {
      if (pathAt != null) {
        final arguments = codec.decodeMessage(message)! as List<Object?>;
        paths.add(arguments[pathAt]! as String);
      }
      return codec.encodeMessage(<Object?>[null]);
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        channel,
        null,
      ),
    );
  }
  return paths;
}

void main() {
  setUpAll(loadAppFont);

  testWidgets('o registro entrega as mesmas instâncias às quatro telas', (
    tester,
  ) async {
    final root = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('pdf_composition_'),
    ))!;
    addTearDown(() => root.deleteSync(recursive: true));
    final chosen = File('${root.path}/exemplo.pdf')..writeAsStringSync('x');
    final files = PdfTemporaryFiles(temporary: root);
    final sharer = _Sharer();
    useScreen(tester);
    await pumpApp(
      tester,
      modules: registeredModules(
        AppDatabase(
          factory: databaseFactoryFfi,
          path: () async => const Err(StorageFailure()),
          migrations: () => const [],
        ),
        _NoFolder(),
        sharer: sharer,
        pdfFiles: files,
        openDocuments: ({acceptedTypeGroups = const <XTypeGroup>[]}) async => [
          XFile(chosen.path),
        ],
      ),
    );

    Future<T> open<T extends Widget>(String label) async {
      final shortcut = find.descendant(
        of: find.byType(Plate),
        matching: find.text(label),
      );
      await tester.ensureVisible(shortcut);
      await tester.pumpAndSettle();
      await tester.tap(shortcut);
      await tester.pumpAndSettle();
      final screen = tester.widget<T>(find.byType(T));
      await tester.tap(find.bySemanticsLabel('Voltar'));
      await tester.pumpAndSettle();
      return screen;
    }

    final merge = await open<MergeScreen>('Unir');
    final split = await open<SplitScreen>('Dividir');
    final organize = await open<OrganizeScreen>('Organizar');
    final images = await open<ImagesScreen>('Imagens');

    for (final used in [
      merge.files,
      split.files,
      organize.files,
      images.files,
    ]) {
      expect(used, same(files));
    }
    for (final used in [
      merge.sharer,
      split.sharer,
      organize.sharer,
      images.sharer,
    ]) {
      expect(used, same(sharer));
    }
    for (final used in [split.picker, organize.picker, images.picker]) {
      expect(used, same(merge.picker));
    }
    expect(split.writer, same(merge.writer));
    expect(organize.writer, same(merge.writer));

    // O gravador, o gerador e o seletor não mostram a pasta que receberam:
    // confere-se onde cada um grava.
    final folder = '${root.path}/${PdfTemporaryFiles.folderName}';
    final written = _fakeNative(tester);
    final (picked, merged, built) = (await tester.runAsync(() async {
      const file = PickedFile(path: 'origem', name: 'exemplo.pdf');
      final source = PdfSource(file: file, pageCount: 1, sizeInBytes: 1);
      return (
        await merge.picker.pickPdfs(),
        await merge.writer.merge([source, source], name: 'unido'),
        await images.builder.build([
          ImagePageLayout.of(
            PdfImage(file: file, pixelWidth: 1, pixelHeight: 1),
            ImagePageSize.a4,
          ),
        ], name: 'imagens'),
      );
    }))!;

    expect(merged, isA<Ok<PdfOutput>>());
    expect(built, isA<Ok<PdfOutput>>());
    expect(
      File((picked as Ok<List<PickedFile>>).value.single.path).parent.path,
      folder,
    );
    expect(
      [for (final path in written) File(path).parent.path],
      [folder, folder],
    );
  });
}
