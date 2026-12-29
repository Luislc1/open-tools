import 'package:app/app/navigation/plate_route.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/core/result.dart';
import 'package:app/core/storage/private_folder.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/database/app_database.dart';
import 'package:app/features/qr_generator/data/encoding/qr_package_encoder.dart';
import 'package:app/features/qr_generator/data/history/sqlite_history_repository.dart';
import 'package:app/features/qr_generator/domain/history_repository.dart';
import 'package:app/features/qr_generator/presentation/export/export_screen.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_screen.dart';
import 'package:app/features/qr_generator/presentation/privacy_cover.dart';
import 'package:app/features/qr_generator/presentation/style/qr_style_screen.dart';
import 'package:app/features/qr_generator/qr_generator_module.dart';
import 'package:app/shared/widgets/tool_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/pump_app.dart';
import 'presentation/history_support.dart';
import 'presentation/support.dart';
import 'support/fakes.dart';

class _NoFolder implements PrivateFolder {
  @override
  Future<Result<String>> path() async => const Err(StorageFailure());
}

/// Como o repositório de verdade: desligado, não guarda e não é falha.
class _RespectingRepository extends FlakyHistoryRepository {
  _RespectingRepository(this.preference);

  final FakeHistoryPreference preference;
  var saves = 0;

  @override
  Future<Result<HistoryEntry?>> save({
    required HistoryContent content,
    required QrStyle style,
  }) async {
    saves++;
    if (!preference.enabled) return const Ok(null);
    return super.save(content: content, style: style);
  }
}

void main() {
  setUpAll(loadAppFont);

  late FakeQrExporter exporter;
  late FakeQrReadabilityChecker checker;
  late FakeFileSharer sharer;
  late FlakyHistoryRepository history;
  late FakeHistoryPreference preference;
  late int cleanUps;
  late int resumes;

  setUp(() {
    exporter = FakeQrExporter();
    checker = FakeQrReadabilityChecker();
    sharer = FakeFileSharer();
    history = FlakyHistoryRepository();
    preference = FakeHistoryPreference();
    cleanUps = 0;
    resumes = 0;
  });

  QrGeneratorModule build({HistoryRepository? repository}) => QrGeneratorModule(
    encoder: const QrPackageEncoder(),
    exporter: exporter,
    files: FakeExportedFiles(),
    checker: checker,
    appearance: FakeQrAppearanceCheck(),
    sharer: sharer,
    picker: FakeLogoPicker(),
    history: repository ?? history,
    preference: preference,
    migrations: const [],
    cleanUp: () async => cleanUps++,
    resume: () async => resumes++,
  );

  Future<void> open(
    WidgetTester tester, {
    HistoryRepository? repository,
  }) async {
    useScreen(tester, size: const Size(390, 1600));
    await pumpApp(tester, modules: [build(repository: repository)]);
  }

  GoRouter router(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Scaffold).last));

  Future<void> go(WidgetTester tester, String location, {Object? extra}) async {
    router(tester).push<void>(location, extra: extra).ignore();
    await tester.pumpAndSettle();
  }

  String header(WidgetTester tester) =>
      tester.widget<ToolHeader>(find.byType(ToolHeader).last).title;

  String text(WidgetTester tester, String label) =>
      field(tester, label).controller!.text;

  Future<void> exportCurrent(WidgetTester tester) async {
    await tester.tap(find.text('Exportar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar ou compartilhar'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  testWidgets('cada atalho abre a criação do seu tipo', (tester) async {
    for (final (label, title) in [
      ('Wi-Fi', 'Criar: Wi-Fi'),
      ('Link', 'Criar: Link'),
      ('Texto', 'Criar: Texto'),
      ('Contato', 'Criar: Contato'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(header(tester), title);
    }
  });

  group('rota do contato', () {
    testWidgets('abre preenchida com o contato recebido', (tester) async {
      await open(tester);
      await go(
        tester,
        '/qr/contact',
        extra: const ContactData(name: 'Ana Lima', phone: '+55 11 5550-1234'),
      );

      expect(header(tester), 'Criar: Contato');
      expect(text(tester, 'Nome'), 'Ana Lima');
      expect(text(tester, 'Telefone'), '+55 11 5550-1234');
      expect(text(tester, 'E-mail'), '');
    });

    testWidgets('revalida o que chega: tamanho e quebras de linha', (
      tester,
    ) async {
      await open(tester);
      await go(
        tester,
        '/qr/contact',
        extra: ContactData(name: 'Ana\nLima\u0000', phone: '1' * 9000),
      );

      expect(text(tester, 'Nome'), 'Ana Lima ');
      expect(text(tester, 'Telefone'), hasLength(4096));
    });

    for (final (name, extra) in <(String, Object?)>[
      ('nada', null),
      (
        'a entrada da placa',
        PlateEntry(
          rect: const Rect.fromLTWH(16, 200, 358, 160),
          face: (_) => const SizedBox(),
          title: 'Criar: Contato',
          reduced: false,
        ),
      ),
      ('outro tipo', 'Ana Lima'),
    ]) {
      testWidgets('sem contato ($name) abre vazia', (tester) async {
        await open(tester);
        await go(tester, '/qr/contact', extra: extra);

        expect(tester.takeException(), isNull);
        expect(header(tester), 'Criar: Contato');
        expect(text(tester, 'Nome'), '');
        expect(text(tester, 'Telefone'), '');
        expect(text(tester, 'E-mail'), '');
      });
    }
  });

  testWidgets('aparência e exportar sem o pedido voltam à criação', (
    tester,
  ) async {
    for (final location in ['/qr/style', '/qr/export']) {
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      await go(tester, location, extra: 'outro');

      expect(tester.takeException(), isNull);
      expect(find.byType(QrFormScreen), findsOneWidget);
      expect(find.byType(ExportScreen), findsNothing);
      expect(find.byType(QrStyleScreen), findsNothing);
    }
  });

  group('histórico', () {
    testWidgets('o exportado aparece no histórico e reabre', (tester) async {
      await open(tester);
      // A aba já montada tem de se atualizar.
      await tester.tap(tab('Histórico'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Criar QR Code'));
      await tester.pumpAndSettle();
      await selectTab(tester, 'Link');
      await enter(tester, 'Endereço', 'padaria.example');
      await tester.pumpAndSettle();

      await exportCurrent(tester);
      expect(history.entries, hasLength(1));
      router(tester).pop();
      await tester.pumpAndSettle();
      router(tester).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('padaria'));
      await tester.pumpAndSettle();
      expect(header(tester), 'Criar: Link');
      expect(text(tester, 'Endereço'), 'https://padaria.example');
    });

    testWidgets('a rede é guardada sem a senha, e reabre pedindo por ela', (
      tester,
    ) async {
      await open(tester);
      await go(tester, '/qr?tipo=wifi');
      await enter(tester, 'Nome da rede', 'Padaria');
      await enter(tester, 'Senha', 'senha da padaria');
      await tester.pumpAndSettle();
      await exportCurrent(tester);

      final saved = history.entries.single.content as HistoryWifi;
      expect(saved.ssid, 'Padaria');
      router(tester).pop();
      await tester.pumpAndSettle();
      router(tester).pop();
      await tester.pumpAndSettle();
      await tester.tap(tab('Histórico'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Padaria'));
      await tester.pumpAndSettle();

      expect(text(tester, 'Nome da rede'), 'Padaria');
      expect(text(tester, 'Senha'), '');
    });

    testWidgets('um texto que leva a senha de uma rede sai e não é guardado', (
      tester,
    ) async {
      final repository = FlakyHistoryRepository();
      await open(tester, repository: repository);
      await go(tester, '/qr?tipo=text');
      await enter(tester, 'Mensagem', 'rede WIFI:S:a;P:senha da padaria;;');
      await tester.pumpAndSettle();
      await exportCurrent(tester);

      expect(sharer.shared, hasLength(1));
      expect(repository.entries, isEmpty);
      expect(find.textContaining('não deu para guardar'), findsNothing);
    });

    testWidgets('com o histórico desligado, exporta e não guarda', (
      tester,
    ) async {
      preference.enabled = false;
      final repository = _RespectingRepository(preference);
      await open(tester, repository: repository);
      await go(tester, '/qr?tipo=text');
      await enter(tester, 'Mensagem', 'Volto às 14h');
      await tester.pumpAndSettle();
      await exportCurrent(tester);

      expect(sharer.shared, hasLength(1));
      expect(repository.saves, 1);
      expect(repository.entries, isEmpty);
      expect(find.textContaining('não deu para guardar'), findsNothing);
    });

    testWidgets('logo que não pôde ser lido é avisado ao reabrir', (
      tester,
    ) async {
      seed(history, link('padaria.example'));
      history.logoFails = true;
      await open(tester);
      await tester.tap(tab('Histórico'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('padaria'));
      await tester.pumpAndSettle();

      expect(find.textContaining('carregar o logo'), findsOneWidget);
    });

    testWidgets('sem a pasta privada, avisa e continua exportando', (
      tester,
    ) async {
      final folder = _NoFolder();
      final repository = SqliteHistoryRepository(
        database: AppDatabase(
          factory: databaseFactoryFfi,
          path: () async => const Err(StorageFailure()),
          migrations: () => const [],
        ),
        folder: folder,
        preference: preference,
      );
      await open(tester, repository: repository);
      await tester.tap(tab('Histórico'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Não deu para abrir'), findsOneWidget);

      await tester.tap(tab('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Link'));
      await tester.pumpAndSettle();
      await enter(tester, 'Endereço', 'padaria.example');
      await tester.pumpAndSettle();
      await exportCurrent(tester);

      expect(sharer.shared, hasLength(1));
      expect(find.textContaining('não deu para guardar'), findsOneWidget);
    });
  });

  group('em segundo plano', () {
    final cover = find.byKey(PrivacyCover.coverKey);

    Future<void> leave(WidgetTester tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
    }

    Future<void> back(WidgetTester tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    }

    testWidgets('a rede Wi-Fi é coberta na criação, na aparência e na '
        'exportação', (tester) async {
      await open(tester);
      await go(tester, '/qr?tipo=wifi');
      await leave(tester);
      expect(cover, findsNothing, reason: 'ainda não há o que esconder');
      await back(tester);

      await enter(tester, 'Nome da rede', 'Padaria');
      await enter(tester, 'Senha', 'senha da padaria');
      await tester.pumpAndSettle();
      for (final open in [null, 'Código', 'Exportar']) {
        if (open != null) {
          await tester.tap(find.text(open));
          await tester.pumpAndSettle();
        }
        await leave(tester);
        expect(cover, findsOneWidget, reason: open ?? 'criação');
        expect(
          tester.getSize(cover),
          tester.view.physicalSize / tester.view.devicePixelRatio,
        );
        await back(tester);
        expect(cover, findsNothing);
        if (open == 'Código') {
          router(tester).pop();
          await tester.pumpAndSettle();
        }
      }
    });

    testWidgets('um link não é coberto', (tester) async {
      await open(tester);
      await go(tester, '/qr?tipo=link');
      await enter(tester, 'Endereço', 'padaria.example');
      await tester.pumpAndSettle();
      await leave(tester);
      expect(cover, findsNothing);
      await back(tester);
    });
  });

  testWidgets('voltar ao app avisa o módulo', (tester) async {
    await open(tester);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
    expect(resumes, 1);
  });

  testWidgets('um texto que leva a senha de uma rede é coberto', (
    tester,
  ) async {
    final cover = find.byKey(PrivacyCover.coverKey);
    Future<void> expectCovered(String where) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(cover, findsOneWidget, reason: where);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(cover, findsNothing);
    }

    const secret = 'WIFI:S:Padaria;P:senha da padaria;;';
    for (final (type, label) in [('text', 'Mensagem'), ('link', 'Endereço')]) {
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      await go(tester, '/qr?tipo=$type');
      // Mesmo recusado como endereço, o que está escrito conta.
      await enter(tester, label, secret);
      await tester.pumpAndSettle();
      await expectCovered('criação: $type');
    }

    await tester.pumpWidget(const SizedBox());
    await open(tester);
    await go(tester, '/qr?tipo=text');
    await enter(tester, 'Mensagem', secret);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Código'));
    await tester.pumpAndSettle();
    await expectCovered('aparência');
    router(tester).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exportar'));
    await tester.pumpAndSettle();
    await expectCovered('exportação');
  });

  test('a limpeza da abertura é a recebida de app/', () async {
    await build().cleanUpAtStartup();
    expect(cleanUps, 1);
  });
}
