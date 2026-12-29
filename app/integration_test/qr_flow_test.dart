import 'dart:convert';
import 'dart:io';

import 'package:app/app/composition.dart';
import 'package:app/app/module_registry.dart';
import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/core/storage/backup_excluded_folder.dart';
import 'package:app/features/qr_generator/presentation/history/history_screen.dart';
import 'package:app/features/qr_generator/presentation/style/qr_style_screen.dart';
import 'package:app/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/features/qr_generator/presentation/support.dart';

/// Precisa do simulador ou de um aparelho iOS. Usa as implementações de
/// verdade, menos a folha de compartilhamento, que um teste não tem como
/// fechar. O banco fica em uma pasta de teste, apagada no fim, e só há dados
/// fictícios.
class _KeepingSharer implements FileSharer {
  /// O tipo e o conteúdo de cada arquivo entregue.
  final shared = <(String, List<int>)>[];

  @override
  Future<Result<ShareOutcome>> share(List<SharedFile> files) async {
    for (final file in files) {
      shared.add((file.mimeType, await File(file.path).readAsBytes()));
    }
    return const Ok(ShareOutcome.completed);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const password = 'senha da padaria';
  const network = 'Rede da padaria';
  final name = 'qr_flow_test_${DateTime.now().microsecondsSinceEpoch}';
  final sharer = _KeepingSharer();

  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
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

  /// O voltar do cabeçalho das ferramentas.
  Future<void> back(WidgetTester tester) => tap(
    tester,
    find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == 'Voltar',
    ),
  );

  /// Os arquivos de [folder] que têm [password] escrita.
  Future<List<String>> withPassword(Directory folder) async {
    final bytes = utf8.encode(password);
    bool contains(List<int> content) {
      for (var i = 0; i + bytes.length <= content.length; i++) {
        var j = 0;
        while (j < bytes.length && content[i + j] == bytes[j]) {
          j++;
        }
        if (j == bytes.length) return true;
      }
      return false;
    }

    return [
      await for (final entry in folder.list(recursive: true))
        if (entry is File && contains(await entry.readAsBytes())) entry.path,
    ];
  }

  testWidgets('criar, personalizar, exportar, reabrir e apagar', (
    tester,
  ) async {
    final privateFolder = BackupExcludedFolder(name: name);
    final composition = composeApp(
      databaseFactory: databaseFactory,
      privateFolder: privateFolder,
      registry: (database, folder) =>
          registeredModules(database, folder, sharer: sharer),
    );
    final folder = Directory((await privateFolder.path() as Ok<String>).value);
    addTearDown(() async {
      await composition.database.close();
      if (await folder.exists()) await folder.delete(recursive: true);
    });
    await startApp(composition);
    await tester.pumpAndSettle();

    // Criar.
    await tap(tester, find.text('Wi-Fi'));
    await enter(tester, 'Nome da rede', network);
    await enter(tester, 'Senha', password);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    // Personalizar.
    await tap(tester, find.text('Código'));
    // O HEX é o primeiro campo da aparência.
    await pumpUntil(tester, find.byType(QrStyleScreen));
    final hex = find.descendant(
      of: find.byType(QrStyleScreen),
      matching: find.byType(TextField),
    );
    await tester.ensureVisible(hex.first);
    await tester.enterText(hex.first, '#0047AB');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Usar esta aparência'));

    // Conferir e exportar, nos dois formatos.
    await tap(tester, find.text('Exportar'));
    for (final format in [
      'PNG, para mensagens e documentos',
      'SVG, para gráfica, em qualquer tamanho',
    ]) {
      final before = sharer.shared.length;
      await tap(tester, find.text(format));
      await tap(tester, find.text('Salvar ou compartilhar'));
      await pumpUntil(tester, find.text('Pronto'));
      expect(sharer.shared, hasLength(before + 1), reason: format);
    }
    final (pngFormat, png) = sharer.shared[0];
    final (svgFormat, svg) = sharer.shared[1];
    expect(pngFormat, 'image/png');
    expect(png.take(4), [0x89, 0x50, 0x4E, 0x47]);
    expect(svgFormat, 'image/svg+xml');
    expect(utf8.decode(svg).toUpperCase(), contains('#0047AB'));
    expect(utf8.decode(svg), isNot(contains(password)));

    // Aparecer no histórico.
    await back(tester);
    await back(tester);
    await tap(tester, find.text('Histórico'));
    final item = find.descendant(
      of: find.byType(QrHistoryScreen),
      matching: find.text(network),
    );
    await pumpUntil(tester, item);

    // A senha fora do banco e dos temporários. O código exportado a leva, por
    // isso os temporários são olhados depois da limpeza da abertura.
    await composition.cleanUp();
    final temporary = await getTemporaryDirectory();
    final exported = Directory('${temporary.path}/qr_export');
    expect(!exported.existsSync() || exported.listSync().isEmpty, isTrue);
    expect(await withPassword(temporary), isEmpty);
    expect(await withPassword(folder), isEmpty);

    // Reabrir: volta a rede, sem a senha.
    await tap(tester, item);
    expect(field(tester, 'Nome da rede').controller!.text, network);
    expect(field(tester, 'Senha').controller!.text, '');
    await back(tester);

    // Apagar. Os dois formatos guardaram dois itens.
    for (var left = item.evaluate().length; left > 0; left--) {
      await tester.drag(item.first, const Offset(-200, 0));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Apagar'));
    }
    await pumpUntil(tester, find.text('Nenhum código ainda'));
    expect(await withPassword(folder), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
