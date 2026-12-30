import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/app/composition.dart';
import 'package:app/app/module_registry.dart';
import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/core/storage/backup_excluded_folder.dart';
import 'package:app/features/doc_scanner/data/camera/apple_document_camera.dart';
import 'package:app/features/doc_scanner/data/scanner.g.dart';
import 'package:app/features/doc_scanner/domain/document_camera.dart';
import 'package:app/features/doc_scanner/domain/scan_corners.dart';
import 'package:app/features/doc_scanner/presentation/crop/crop_editor.dart';
import 'package:app/features/doc_scanner/presentation/crop/crop_screen.dart';
import 'package:app/features/doc_scanner/presentation/review/review_screen.dart';
import 'package:app/features/doc_scanner/presentation/review/review_view_model.dart';
import 'package:app/features/pdf_tools/data/reader/apple_pdf_reader.dart';
import 'package:app/features/pdf_tools/domain/pdf_reader.dart';
import 'package:app/main.dart';
import 'package:app/shared/widgets/plate.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'pdf_image_fixtures.dart';

/// Precisa do simulador ou de um aparelho iOS. Usa as implementações de
/// verdade, menos o seletor de arquivos, a folha de compartilhamento e a câmera
/// da Apple, que um teste não tem como operar. As fotos são desenhadas aqui e
/// fictícias.

/// Se a imagem não tem cor, com folga para a compressão.
Future<bool> _isGray(List<int> jpeg) async {
  final codec = await ui.instantiateImageCodec(Uint8List.fromList(jpeg));
  final image = (await codec.getNextFrame()).image;
  final pixels = (await image.toByteData())!;
  image.dispose();
  codec.dispose();
  for (var at = 0; at < pixels.lengthInBytes; at += 4 * 97) {
    final r = pixels.getUint8(at);
    final g = pixels.getUint8(at + 1);
    final b = pixels.getUint8(at + 2);
    if ((r - g).abs() > 12 || (g - b).abs() > 12) return false;
  }
  return true;
}

/// Um JPEG de [png] com o bloco EXIF fictício, com câmera, data e localização.
Future<Uint8List> _withMetadata(Uint8List png) async {
  final files = scanTemporaryFiles();
  final source = await files.newFilePath('png');
  await File(source).writeAsBytes(png);
  final page = await ScannerPageTestApi().writePage(
    source,
    File(source).parent.path,
    files.prefix,
  );
  final clean = await File(page).readAsBytes();
  await File(source).delete();
  await File(page).delete();
  final dirty = jpegPhoto().dirty;
  final at = latin1.decode(dirty).indexOf('Exif\x00\x00') - 4;
  final length = dirty[at + 2] << 8 | dirty[at + 3];
  return Uint8List.fromList([
    ...clean.take(2),
    ...dirty.sublist(at, at + 2 + length),
    ...clean.skip(2),
  ]);
}

void _expectNoMetadata(List<int> bytes) {
  final text = latin1.decode(bytes);
  for (final data in ['CameraFicticia', '2001:02:03', 'GPS-FICTICIO']) {
    expect(text, isNot(contains(data)));
  }
  expect(text.contains(latin1.decode(gpsBytes)), isFalse, reason: 'GPS');
}

/// Entrega o que o teste mandar, e guarda o que foi recebido.
class _Sharer implements FileSharer {
  var outcome = ShareOutcome.completed;
  var shared = <List<int>>[];
  var calls = 0;

  @override
  Future<Result<ShareOutcome>> share(List<SharedFile> files) async {
    calls++;
    shared = [for (final file in files) await File(file.path).readAsBytes()];
    return Ok(outcome);
  }
}

/// A câmera do teste: grava a página pela ponte, como a de verdade faria. Sem
/// [photo], a pessoa desistiu.
class _Camera implements DocumentCamera {
  String? photo;

  @override
  Future<Result<List<String>>> scan() async {
    final source = photo;
    if (source == null) return const Ok([]);
    final files = scanTemporaryFiles();
    final path = await files.newFilePath('png');
    await File(source).copy(path);
    final page = await ScannerPageTestApi().writePage(
      path,
      File(path).parent.path,
      files.prefix,
    );
    await File(path).delete();
    return Ok([page]);
  }
}

/// Uma folha clara, em perspectiva, sobre uma mesa escura.
Future<Uint8List> _photo(int lines) async {
  const size = Size(1200, 1600);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = const Color(0xFF211C19))
    ..drawPath(
      Path()..addPolygon(const [
        Offset(300, 160),
        Offset(864, 256),
        Offset(960, 1472),
        Offset(216, 1376),
      ], true),
      Paint()..color = const Color(0xFFE0DEDA),
    )
    // Uma marca colorida, para o filtro cinza ter o que tirar.
    ..drawRect(
      const Rect.fromLTWH(390, 300, 200, 120),
      Paint()..color = const Color(0xFFE60000),
    );
  for (var i = 0; i < lines; i++) {
    canvas.drawRect(
      Rect.fromLTWH(390, 480 + i * 60, 360, 18),
      Paint()..color = const Color(0xFF1A1A1A),
    );
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(1200, 1600);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final name = 'scanner_flow_test_${DateTime.now().microsecondsSinceEpoch}';
  final sharer = _Sharer();
  final camera = _Camera();

  /// O que a próxima escolha devolve. Vazio: a pessoa desistiu.
  var next = <String>[];

  Future<List<XFile>> openDocuments({
    List<XTypeGroup> acceptedTypeGroups = const [],
  }) async => [for (final path in next) XFile(path)];

  /// Sem `pumpAndSettle`: atrás de uma folha há indicadores que não param.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 300 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsWidgets);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await pumpUntil(tester, finder);
    await tester.ensureVisible(finder.last);
    await settle(tester);
    await tester.tap(finder.last);
    await settle(tester);
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  Finder shortcut(String label) =>
      find.descendant(of: find.byType(Plate), matching: find.text(label));

  testWidgets('importar, ajustar, filtrar, exportar e cancelar, pelo menu', (
    tester,
  ) async {
    final privateFolder = BackupExcludedFolder(name: name);
    final composition = composeApp(
      databaseFactory: databaseFactory,
      privateFolder: privateFolder,
      registry: (database, folder) => registeredModules(
        database,
        folder,
        sharer: sharer,
        openDocuments: openDocuments,
        scanCamera: camera,
      ),
    );
    final folder = Directory((await privateFolder.path() as Ok<String>).value);
    // Fora da pasta temporária: são os "originais", que o app só lê.
    final originals = Directory(
      '${(await getApplicationSupportDirectory()).path}/${name}_originais',
    );
    await originals.create(recursive: true);
    addTearDown(() async {
      await composition.database.close();
      for (final directory in [folder, originals]) {
        if (await directory.exists()) await directory.delete(recursive: true);
      }
    });

    final withMetadata = await _withMetadata(await _photo(8));
    // A foto de entrada tem mesmo os dados que a saída não pode ter.
    expect(latin1.decode(withMetadata), contains('CameraFicticia'));
    final contents = {
      'recibo-padaria.jpg': withMetadata,
      'pedido-ficticio.png': await _photo(14),
    };
    for (final MapEntry(:key, :value) in contents.entries) {
      await File('${originals.path}/$key').writeAsBytes(value);
    }
    String original(String file) => '${originals.path}/$file';

    final generated = Directory('${Directory.systemTemp.path}/doc_scanner');
    List<FileSystemEntity> left() =>
        generated.existsSync() ? generated.listSync() : const [];

    await composition.cleanUp();
    await startApp(composition);
    await tester.pumpAndSettle();

    // Desistir da folha de origem e do seletor volta ao menu.
    await tap(tester, shortcut('Fotos'));
    await tap(tester, find.text('Cancelar'));
    expect(find.byType(ScannerReviewScreen), findsNothing);
    next = [];
    await tap(tester, shortcut('Fotos'));
    await tap(tester, find.text('Dos arquivos'));
    expect(find.byType(ScannerReviewScreen), findsNothing);

    // Importar.
    next = [for (final file in contents.keys) original(file)];
    await tap(tester, shortcut('Fotos'));
    await tap(tester, find.text('Dos arquivos'));
    await pumpUntil(tester, find.text('2 páginas'));

    // Ajustar os cantos: voltar sem usar e depois usar.
    await tap(tester, find.textContaining('1 · '));
    await tap(tester, find.text('Cantos'));
    await pumpUntil(
      tester,
      find.byKey(CropEditor.handleKey(ScanCorner.topLeft)),
    );
    await back(tester);
    expect(find.byType(CropScreen), findsNothing);
    await tap(tester, find.text('Cantos'));
    final handle = find.byKey(CropEditor.handleKey(ScanCorner.topLeft));
    await pumpUntil(tester, handle);
    final viewModel = tester
        .element(find.text('Cantos', skipOffstage: false))
        .read<ScannerViewModel>();
    final before = viewModel.pages.first.corners;
    await tester.drag(handle, const Offset(60, 60));
    await settle(tester);
    await tap(tester, find.text('Usar este recorte'));
    expect(find.byType(CropScreen), findsNothing);
    expect(viewModel.pages.first.corners.topLeft, isNot(before.topLeft));

    // Filtrar todas.
    await tap(tester, find.text('Todas as 2 páginas'));
    await tap(tester, find.text('Tons de cinza'));
    await back(tester);
    await pumpUntil(tester, find.text('2 · Tons de cinza'));
    expect(find.text('1 · Tons de cinza'), findsOneWidget);

    // Câmera: desistir não muda nada; depois entra mais uma página.
    await tap(tester, find.text('Fotografar mais'));
    expect(find.text('2 páginas'), findsOneWidget);
    camera.photo = original('pedido-ficticio.png');
    await tap(tester, find.text('Fotografar mais'));
    await pumpUntil(tester, find.text('3 páginas'));

    // Cancelar a saída mantém as páginas.
    await back(tester);
    await tap(tester, find.text('Continuar revisando'));
    expect(find.text('3 páginas'), findsOneWidget);

    // PDF. Cancelar a folha de compartilhamento não é erro.
    await tap(tester, find.text('Exportar'));
    await tap(tester, find.text('Criar PDF'));
    await pumpUntil(tester, find.text('Salvar ou compartilhar'));
    sharer.outcome = ShareOutcome.cancelled;
    await tap(tester, find.text('Salvar ou compartilhar'));
    expect(sharer.calls, 1);
    sharer.outcome = ShareOutcome.completed;
    await tap(tester, find.text('Salvar ou compartilhar'));
    expect(sharer.calls, 2);
    final check = File(original('conferencia.pdf'));
    await check.writeAsBytes(sharer.shared.single);
    final pdf = await ApplePdfReader().read(
      PickedFile(path: check.path, name: 'conferencia.pdf'),
    );
    expect((pdf as Ok<PdfSource>).value.pageCount, 3);
    _expectNoMetadata(sharer.shared.single);

    // JPEG: um arquivo por página. Voltar do "Pronto" leva à escolha do formato.
    await back(tester);
    await tap(tester, find.text('JPEG'));
    await tap(tester, find.text('Criar 3 imagens JPEG'));
    await pumpUntil(tester, find.text('Salvar ou compartilhar as 3'));
    await tap(tester, find.text('Salvar ou compartilhar as 3'));
    expect(sharer.shared, hasLength(3));
    for (final image in sharer.shared) {
      expect(image.take(2), [0xFF, 0xD8]);
      _expectNoMetadata(image);
    }
    // O filtro escolhido chegou aos arquivos das duas primeiras páginas.
    expect(await _isGray(sharer.shared[0]), isTrue);
    expect(await _isGray(sharer.shared[1]), isTrue);

    // Sair depois de compartilhar não pergunta mais.
    await back(tester); // à escolha do formato
    await back(tester); // à revisão
    await back(tester); // ao menu
    await pumpUntil(tester, find.text('Em breve'));

    // Os originais intactos.
    for (final MapEntry(:key, :value) in contents.entries) {
      expect(await File(original(key)).readAsBytes(), value, reason: key);
    }

    // Ficam só os 4 arquivos entregues, até o prazo ou a próxima abertura.
    for (var i = 0; i < 50 && left().whereType<File>().length > 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(left().whereType<File>(), hasLength(4));
    await composition.cleanUp();
    expect(left(), isEmpty);
  });
}
