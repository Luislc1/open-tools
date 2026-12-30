import 'dart:io';

import 'package:app/app/composition.dart';
import 'package:app/app/module_registry.dart';
import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/core/storage/backup_excluded_folder.dart';
import 'package:app/features/pdf_tools/data/files/pdf_temporary_files.dart';
import 'package:app/features/pdf_tools/data/reader/apple_pdf_reader.dart';
import 'package:app/features/pdf_tools/domain/pdf_reader.dart';
import 'package:app/main.dart';
import 'package:app/shared/widgets/plate.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'pdf_fixtures.dart';
import 'pdf_image_fixtures.dart';

/// Precisa do simulador ou de um aparelho iOS. Usa as implementações de
/// verdade, menos o seletor de arquivos e a folha de compartilhamento, que um
/// teste não tem como operar. Os arquivos são gerados aqui e fictícios.
///
/// Com `--dart-define=CAPTURAS=true`, para nas telas do README e avisa, para a
/// captura ser feita de fora.
const _capturing = bool.fromEnvironment('CAPTURAS');

/// Entrega o que o teste mandar, e guarda o que foi recebido.
class _Sharer implements FileSharer {
  var outcome = ShareOutcome.completed;

  /// O conteúdo de cada arquivo da última entrega.
  var shared = <List<int>>[];
  var calls = 0;

  /// O que outro app recebeu: fica no aparelho por 10 minutos.
  final delivered = <List<int>>[];

  @override
  Future<Result<ShareOutcome>> share(List<SharedFile> files) async {
    calls++;
    shared = [for (final file in files) await File(file.path).readAsBytes()];
    if (outcome == ShareOutcome.completed) delivered.addAll(shared);
    return Ok(outcome);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final name = 'pdf_flow_test_${DateTime.now().microsecondsSinceEpoch}';
  final sharer = _Sharer();

  /// O que a próxima escolha devolve. Vazio: a pessoa desistiu.
  var next = <String>[];

  Future<List<XFile>> openDocuments({
    List<XTypeGroup> acceptedTypeGroups = const [],
  }) async => [for (final path in next) XFile(path)];

  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 300 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsWidgets);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await pumpUntil(tester, finder);
    await tester.ensureVisible(finder.last);
    await tester.pumpAndSettle();
    await tester.tap(finder.last);
    await tester.pumpAndSettle();
  }

  Finder shortcut(String label) =>
      find.descendant(of: find.byType(Plate), matching: find.text(label));

  /// Volta até o menu: do "Pronto" à lista, e dela ao início.
  Future<void> home(WidgetTester tester) async {
    final menu = find.text('Em breve').hitTestable();
    for (var i = 0; i < 3 && menu.evaluate().isEmpty; i++) {
      await tap(
        tester,
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Voltar',
        ),
      );
    }
    expect(menu, findsOneWidget);
  }

  /// Cancela a folha, sem erro, e depois entrega.
  Future<void> cancelAndShare(WidgetTester tester, String action) async {
    sharer.outcome = ShareOutcome.cancelled;
    var calls = sharer.calls;
    await tap(tester, find.text(action));
    expect(sharer.calls, calls + 1);
    expect(find.textContaining('Não deu para'), findsNothing);
    expect(find.text(action), findsOneWidget);

    sharer.outcome = ShareOutcome.completed;
    calls = sharer.calls;
    await tester.tap(find.text(action));
    await pumpUntil(tester, find.text('Pronto'));
    expect(sharer.calls, calls + 1);
  }

  Future<void> capture(WidgetTester tester, String screen) async {
    if (!_capturing) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    debugPrint('CAPTURAR:$screen');
    await Future<void>.delayed(const Duration(seconds: 5));
  }

  testWidgets('unir, dividir, organizar e imagens, pelo menu', (tester) async {
    final privateFolder = BackupExcludedFolder(name: name);
    final composition = composeApp(
      databaseFactory: databaseFactory,
      privateFolder: privateFolder,
      registry: (database, folder) => registeredModules(
        database,
        folder,
        sharer: sharer,
        openDocuments: openDocuments,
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

    final contents = {
      'cardapio-verao.pdf': buildPdf(pages: 2),
      'contrato-padaria.pdf': buildPdf(pages: 3),
      'quadro-aula.png': pngPhoto(),
      'vista.heic': heicPhoto(),
    };
    for (final MapEntry(:key, :value) in contents.entries) {
      await File('${originals.path}/$key').writeAsBytes(value);
    }
    String original(String file) => '${originals.path}/$file';

    final generated = Directory(
      '${Directory.systemTemp.path}/${PdfTemporaryFiles.folderName}',
    );

    /// As páginas de um PDF entregue, lidas pelo motor do app.
    Future<int> pages(List<int> bytes) async {
      final file = File('${originals.path}/conferencia.pdf');
      await file.writeAsBytes(bytes);
      final result = await ApplePdfReader().read(
        PickedFile(path: file.path, name: 'conferencia.pdf'),
      );
      await file.delete();
      return (result as Ok<PdfSource>).value.pageCount;
    }

    await composition.cleanUp();
    await startApp(composition);
    await tester.pumpAndSettle();
    await pumpUntil(tester, shortcut('Unir'));
    await capture(tester, 'menu');

    // Unir. Desistir da escolha não muda nada.
    await tap(tester, shortcut('Unir'));
    next = [];
    await tap(tester, find.text('Escolher PDFs'));
    expect(find.text('Escolha dois ou mais PDFs'), findsOneWidget);
    next = [original('cardapio-verao.pdf'), original('contrato-padaria.pdf')];
    await tap(tester, find.text('Escolher PDFs'));
    await pumpUntil(tester, find.textContaining('3 páginas'));
    await capture(tester, 'unir');
    await tap(tester, find.text('Unir 2 PDFs'));
    await pumpUntil(tester, find.text('Salvar ou compartilhar'));
    await cancelAndShare(tester, 'Salvar ou compartilhar');
    expect(sharer.shared, hasLength(1));
    expect(await pages(sharer.shared.single), 5);
    await home(tester);

    // Dividir, uma página por arquivo.
    await tap(tester, shortcut('Dividir'));
    next = [original('contrato-padaria.pdf')];
    await tap(tester, find.text('Escolher PDF'));
    await tap(tester, find.text('Uma página por arquivo'));
    await tap(tester, find.text('Dividir em 3 arquivos'));
    await pumpUntil(tester, find.text('Salvar ou compartilhar os 3'));
    await cancelAndShare(tester, 'Salvar ou compartilhar os 3');
    expect(sharer.shared, hasLength(3));
    for (final part in sharer.shared) {
      expect(await pages(part), 1);
    }
    await home(tester);

    // Organizar: excluir a primeira página.
    await tap(tester, shortcut('Organizar'));
    next = [original('contrato-padaria.pdf')];
    await tap(tester, find.text('Escolher PDF'));
    final first = find.byWidgetPredicate(
      (w) =>
          w is Semantics &&
          (w.properties.label?.startsWith('Página 1,') ?? false),
    );
    await pumpUntil(tester, first);
    // A miniatura chega depois da grade.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tap(
      tester,
      find.descendant(of: first, matching: find.byType(InkWell)),
    );
    await capture(tester, 'organizar');
    await tap(tester, find.text('Excluir'));
    await tap(tester, find.text('Gerar PDF'));
    await pumpUntil(tester, find.text('Salvar ou compartilhar'));
    await cancelAndShare(tester, 'Salvar ou compartilhar');
    expect(await pages(sharer.shared.single), 2);
    await home(tester);

    // Imagens: uma por página, sem os dados das fotos.
    await tap(tester, shortcut('Imagens'));
    next = [original('quadro-aula.png'), original('vista.heic')];
    await tap(tester, find.text('Escolher nos arquivos'));
    await tap(tester, find.text('Criar PDF com 2 imagens'));
    await pumpUntil(tester, find.text('Salvar ou compartilhar'));
    await cancelAndShare(tester, 'Salvar ou compartilhar');
    final images = sharer.shared.single;
    expect(await pages(images), 2);
    final text = String.fromCharCodes(images);
    for (final data in ['CameraFicticia', '2001:02:03', 'GPS-FICTICIO']) {
      expect(text, isNot(contains(data)));
    }
    await home(tester);

    // Os originais intactos.
    for (final MapEntry(:key, :value) in contents.entries) {
      expect(await File(original(key)).readAsBytes(), value, reason: key);
    }

    // Antes da limpeza, só o que foi entregue: as cópias da escolha já saíram.
    // Sair da tela as apaga sem que ninguém espere.
    expect(sharer.delivered, hasLength(6));
    List<FileSystemEntity> left() => generated.listSync();
    for (var i = 0; i < 50 && left().length > sharer.delivered.length; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(left(), hasLength(sharer.delivered.length));
    expect([
      for (final entry in left()) await File(entry.path).readAsBytes(),
    ], unorderedEquals(sharer.delivered));

    // Na abertura seguinte, nada.
    await composition.cleanUp();
    expect(left(), isEmpty, reason: 'sobrou temporário do PDF');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
