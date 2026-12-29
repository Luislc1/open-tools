import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:app/core/database/app_database.dart';
import 'package:app/core/database/migration.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/result.dart';
import 'package:app/core/storage/private_folder.dart';
import 'package:app/features/qr_generator/data/export/logo_decoder.dart';
import 'package:app/features/qr_generator/data/export/png_writer.dart';
import 'package:app/features/qr_generator/data/history/history_migrations.dart';
import 'package:app/features/qr_generator/data/history/sqlite_history_repository.dart';
import 'package:app/features/qr_generator/domain/history_preference.dart';
import 'package:app/features/qr_generator/domain/history_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/results.dart';

class _Folder implements PrivateFolder {
  _Folder(this.directory);

  final String directory;
  var broken = false;
  Error? error;

  @override
  Future<Result<String>> path() async {
    if (error case final error?) throw error;
    return broken ? const Err(StorageFailure()) : Ok(directory);
  }
}

class _Preference implements HistoryPreference {
  var enabled = true;
  var broken = false;

  @override
  Future<Result<bool>> isEnabled() async =>
      broken ? const Err(HistoryReadFailed()) : Ok(enabled);

  @override
  Future<Result<void>> setEnabled(bool value) async {
    enabled = value;
    return const Ok(null);
  }
}

/// Um PNG liso. Com [comment], leva um bloco `tEXt`, como um metadado.
Uint8List _png({int side = 8, int red = 200, String? comment}) {
  final line = Uint8List.fromList([
    for (var i = 0; i < side; i++) ...[red, 30, 40],
  ]);
  final png = writePng(width: side, height: side, row: (_) => line);
  if (comment == null) return png;
  final chunk = [...latin1.encode('tEXtComment'), 0, ...latin1.encode(comment)];
  var crc = 0xFFFFFFFF;
  for (final byte in chunk) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = crc.isOdd ? 0xEDB88320 ^ (crc >> 1) : crc >> 1;
    }
  }
  Uint8List word(int value) =>
      Uint8List(4)..buffer.asByteData().setUint32(0, value);
  // Depois da assinatura (8 bytes) e do IHDR (25).
  return Uint8List.fromList([
    ...png.take(33),
    ...word(chunk.length - 4),
    ...chunk,
    ...word(crc ^ 0xFFFFFFFF),
    ...png.skip(33),
  ]);
}

QrStyle _withLogo({Uint8List? bytes, double width = 0.2}) => QrStyle(
  logo: ok(
    QrLogo.create(
      LogoImage(bytes: bytes ?? _png(), format: LogoFormat.png),
      widthFraction: width,
    ),
  ),
);

HistoryContent _text(String text) =>
    HistoryContent.from(ok(TextContent.create(text)))!;

void main() {
  late Directory root;
  late Directory private;
  late _Folder folder;
  late _Preference preference;
  late AppDatabase appDatabase;
  late DateTime clock;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('historico');
    private = await Directory('${root.path}/private_data').create();
    folder = _Folder(private.path);
    preference = _Preference();
    clock = DateTime.utc(2026, 12, 29, 12);
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      path: () async => Ok('${private.path}/open_tool.db'),
      migrations: () => const [
        MigrationSet('qr_generator', qrHistoryMigrations),
      ],
    );
  });
  tearDown(() async {
    await appDatabase.close();
    await root.delete(recursive: true);
  });

  SqliteHistoryRepository build() => SqliteHistoryRepository(
    database: appDatabase,
    folder: folder,
    preference: preference,
    now: () => clock,
  );

  Future<Database> raw() async => ok(await appDatabase.open());

  Future<HistoryEntry> save(
    HistoryRepository history,
    HistoryContent content, [
    QrStyle style = const QrStyle(),
  ]) async {
    clock = clock.add(const Duration(seconds: 1));
    final saved = ok(await history.save(content: content, style: style));
    return saved!;
  }

  Future<List<String>> titles(
    HistoryRepository history, {
    int limit = 100,
    HistoryEntry? after,
  }) async => [
    for (final entry in ok(await history.list(limit: limit, after: after)))
      entry.content.title,
  ];

  /// Todas as páginas, cada uma a partir do último item da anterior.
  Future<List<String>> allPages(HistoryRepository history, int size) async {
    final seen = <HistoryEntry>[];
    while (true) {
      final page = ok(await history.list(limit: size, after: seen.lastOrNull));
      seen.addAll(page);
      if (page.length < size) break;
    }
    return [for (final entry in seen) entry.content.title];
  }

  List<String> logoFiles() {
    final logos = Directory('${private.path}/logos');
    if (!logos.existsSync()) return [];
    return [for (final file in logos.listSync()) file.uri.pathSegments.last]
      ..sort();
  }

  /// Se [text] aparece nos bytes de algum arquivo da pasta privada.
  bool onDisk(String text) {
    final wanted = latin1.decode(utf8.encode(text));
    return private
        .listSync(recursive: true)
        .whereType<File>()
        .any((file) => latin1.decode(file.readAsBytesSync()).contains(wanted));
  }

  test('a migração 1 cria a tabela e o índice, e os dados persistem', () async {
    await save(build(), _text('oi'));
    var database = await raw();

    final columns = await database.rawQuery('PRAGMA table_info(qr_history)');
    expect(columns.map((column) => column['name']), [
      'id',
      'created_at',
      'type',
      'content',
      'style',
      'logo_path',
    ]);
    final indexed = await database.rawQuery(
      'PRAGMA index_info(qr_history_created_at)',
    );
    expect(indexed.single['name'], 'created_at');

    await appDatabase.close();
    database = await raw();
    expect(await database.query('schema_migrations'), hasLength(1));
    expect(await titles(build()), ['oi']);
  });

  test('os quatro tipos voltam com estilo, com e sem logo', () async {
    final history = build();
    final style = QrStyle(
      codeColor: ok(QrColor.fromHex('#102030')),
      backgroundColor: ok(QrColor.fromHex('#F0F1F2')),
    );
    final contents = <QrContent>[
      ok(LinkContent.create('exemplo.com/a?b=1')),
      ok(TextContent.create(' linha 1\nlinha "2" ')),
      ok(
        WifiContent.create(
          ssid: 'Rede;Casa',
          security: WifiSecurity.wep,
          password: 'ficticia',
        ),
      ),
      ok(
        ContactContent.create(
          name: 'Ana Teste',
          phone: '190',
          email: 'ana@exemplo.com',
        ),
      ),
    ];

    for (final content in contents) {
      for (final logo in [false, true]) {
        final saved = await save(
          history,
          HistoryContent.from(content)!,
          logo ? style.withLogo(_withLogo().logo) : style,
        );
        final entry = ok(await history.list()).first;

        expect(entry.id, saved.id);
        expect(entry.createdAt, clock);
        expect(entry.createdAt.isUtc, isTrue);
        expect(entry.style.codeColor, style.codeColor);
        expect(entry.style.backgroundColor, style.backgroundColor);
        expect(entry.style.logo, isNull);
        switch (entry.content) {
          case HistoryLink(content: final link):
            expect(link.payload, content.payload);
          case HistoryText(content: final text):
            expect(text.payload, content.payload);
          case HistoryContact(content: final contact):
            expect(contact.payload, content.payload);
          case HistoryWifi(:final ssid, :final security):
            expect((ssid, security), ('Rede;Casa', WifiSecurity.wep));
        }
        expect(entry.content.runtimeType, saved.content.runtimeType);

        final loaded = ok(await history.loadLogo(entry.id));
        if (logo) {
          expect(loaded!.widthFraction, 0.2);
          expect(loaded.image.format, LogoFormat.png);
          expect(loaded.image.bytes, saved.style.logo!.image.bytes);
        } else {
          expect(loaded, isNull);
        }
      }
    }
    expect(logoFiles(), hasLength(4));
  });

  test('o logo gravado é um PNG sem metadados, com caminho relativo', () async {
    const comment = 'gps-ficticio-123';
    final entry = await save(
      build(),
      _text('oi'),
      _withLogo(bytes: _png(comment: comment)),
    );

    final row = (await (await raw()).query('qr_history')).single;
    expect(row['logo_path'], 'logos/${entry.id}.png');
    expect(logoFiles(), ['${entry.id}.png']);
    expect(onDisk(comment), isFalse);
  });

  test('um logo que não é imagem não grava nada', () async {
    final history = build();

    final result = await history.save(
      content: _text('oi'),
      style: _withLogo(bytes: Uint8List.fromList([1, 2, 3])),
    );

    expect(err(result), isA<HistoryWriteFailed>());
    expect(await titles(history), isEmpty);
    expect(logoFiles(), isEmpty);
  });

  test('lista do mais novo ao mais antigo, em páginas', () async {
    final history = build();
    for (final text in ['um', 'dois', 'três', 'quatro']) {
      await save(history, _text(text));
    }

    expect(await titles(history), ['quatro', 'três', 'dois', 'um']);
    expect(await titles(history, limit: 3), ['quatro', 'três', 'dois']);
    expect(await allPages(history, 3), ['quatro', 'três', 'dois', 'um']);
    expect(() => history.list(limit: 0), throwsRangeError);
    expect(() => history.list(limit: 101), throwsRangeError);
  });

  test('salvar ou apagar entre páginas não repete nem pula', () async {
    final history = build();
    for (var i = 0; i < 6; i++) {
      await save(history, _text('i$i'));
    }
    final first = ok(await history.list(limit: 2));

    await save(history, _text('novo'));
    final second = ok(await history.list(limit: 2, after: first.last));
    expect([for (final e in second) e.content.title], ['i3', 'i2']);

    // O próprio item usado como cursor é apagado.
    ok(await history.delete(second.last.id));
    ok(await history.delete(first.first.id));
    expect(await titles(history, after: second.last), ['i1', 'i0']);
  });

  test('no mesmo milissegundo, o desempate é estável', () async {
    final history = build();
    for (var i = 0; i < 7; i++) {
      ok(await history.save(content: _text('i$i'), style: const QrStyle()));
    }

    final all = await titles(history);

    expect(all.toSet(), hasLength(7));
    for (final size in [1, 2, 3]) {
      expect(await allPages(history, size), all);
    }
  });

  test('a data com fração de milissegundo volta igual à salva', () async {
    clock = DateTime.utc(2026, 12, 29, 12, 0, 0, 5, 678);
    final history = build();
    final saved = ok(
      await history.save(content: _text('um'), style: const QrStyle()),
    )!;
    ok(await history.save(content: _text('dois'), style: const QrStyle()));

    final entries = ok(await history.list());

    expect(saved.createdAt, DateTime.utc(2026, 12, 29, 12, 0, 0, 5));
    expect(entries.map((e) => e.createdAt).toSet(), {saved.createdAt});
    expect(await allPages(history, 1), hasLength(2));
  });

  test('ida e volta fiel, inclusive Unicode', () async {
    final history = build();
    for (final text in [
      'ação çãõ R\$ 1.234,56 👨‍👩‍👧 \u0000 fim',
      'a\r\nb\rc\u2028d',
      '\uFEFFcom marca no começo',
      'z' * 200000,
    ]) {
      await save(history, _text(text));
      final entry = ok(await history.list(limit: 1)).single;
      expect((entry.content as HistoryText).content.text, text);
    }
    final contact = ok(
      ContactContent.create(
        name: 'João\nD\u2028;,\\',
        phone: '+55 (11) 90000-0000 ramal 2',
        email: 'jo@exemplo.com.br',
      ),
    );
    await save(history, HistoryContent.from(contact)!);
    final entry = ok(await history.list(limit: 1)).single;
    expect((entry.content as HistoryContact).content.payload, contact.payload);
  });

  for (final mode in ['DELETE', 'WAL']) {
    group('journal $mode', () {
      setUp(() async {
        await (await raw()).rawQuery('PRAGMA journal_mode = $mode');
      });

      test('a senha de Wi-Fi não está em nenhum arquivo', () async {
        const password = 'senha da padaria';
        final history = build();
        final wifi = ok(
          WifiContent.create(
            ssid: 'RedeVisivel',
            security: WifiSecurity.wpa,
            password: password,
          ),
        );

        await save(history, HistoryContent.from(wifi)!, _withLogo());

        expect(onDisk('RedeVisivel'), isTrue);
        expect(onDisk(password), isFalse);
        await appDatabase.close();
        expect(onDisk(password), isFalse);
      });

      test('o texto apagado sai dos bytes dos arquivos', () async {
        final history = build();
        final kept = await save(history, _text('fica-aqui-7h2'));
        final gone = await save(history, _text('apagado-um-4k1' * 500));
        await save(history, _text('apagado-todos-8m5'));
        expect(onDisk('apagado-um-4k1'), isTrue);

        ok(await history.delete(gone.id));
        expect(onDisk('apagado-um-4k1'), isFalse);
        expect(onDisk('fica-aqui-7h2'), isTrue);

        ok(await history.delete(kept.id));
        ok(await history.clear());
        expect(onDisk('fica-aqui-7h2'), isFalse);
        expect(onDisk('apagado-todos-8m5'), isFalse);
      });
    });
  }

  for (final mode in ['DELETE', 'WAL']) {
    test(
      'apagados somem sob carga aleatória ($mode)',
      () async {
        await (await raw()).rawQuery('PRAGMA journal_mode = $mode');
        final history = build();
        final random = Random(1);
        final live = <String, String>{};
        final dead = <String>[];
        // Perto de 300 itens salvos, alguns grandes, com exclusões no meio.
        for (var i = 0; i < 500; i++) {
          if (live.isNotEmpty && random.nextInt(5) < 2) {
            final id = live.keys.elementAt(random.nextInt(live.length));
            dead.add(live.remove(id)!);
            ok(await history.delete(id));
          } else {
            final mark = 'Qm${i}qZ';
            final times = random.nextInt(10) == 0
                ? 900
                : 1 + random.nextInt(60);
            live[(await save(history, _text(mark * times))).id] = mark;
          }
        }
        String bytes() => private
            .listSync()
            .whereType<File>()
            .map((file) => latin1.decode(file.readAsBytesSync()))
            .join('\u0001');

        final before = bytes();
        expect(dead, isNotEmpty);
        expect(dead.where(before.contains), isEmpty);
        ok(await history.clear());
        expect(RegExp(r'Qm\d+qZ').hasMatch(bytes()), isFalse);
      },
      // São 500 gravações em disco, uma de cada vez: com a máquina ocupada,
      // passam dos 30 segundos padrão.
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }

  test('sem secure_delete o texto ficaria no arquivo', () async {
    // Mostra que o teste acima enxerga o que sobra.
    await save(build(), _text('sobra-2x9'));
    final database = await raw();
    await database.rawQuery('PRAGMA secure_delete = OFF');

    await database.delete('qr_history');

    expect(onDisk('sobra-2x9'), isTrue);
  });

  test('apagar um item apaga só o logo dele', () async {
    final history = build();
    final first = await save(history, _text('um'), _withLogo());
    final second = await save(history, _text('dois'), _withLogo());

    ok(await history.delete(first.id));
    ok(await history.delete('não existe'));
    ok(await history.delete("' OR 1=1 --"));

    expect(await titles(history), ['dois']);
    expect(logoFiles(), ['${second.id}.png']);
  });

  test('apagar tudo mantém a pasta privada e o banco', () async {
    final history = build();
    await save(history, _text('um'), _withLogo());
    await save(history, _text('dois'));
    File('${private.path}/logos/sobra.tmp').writeAsStringSync('x');
    File('${private.path}/outro_modulo.bin').writeAsStringSync('x');

    ok(await history.clear());

    expect(await titles(history), isEmpty);
    expect(logoFiles(), isEmpty);
    expect(File('${private.path}/open_tool.db').existsSync(), isTrue);
    expect(File('${private.path}/outro_modulo.bin').existsSync(), isTrue);
  });

  test('limpa logos órfãos na primeira listagem', () async {
    final entry = await save(build(), _text('um'), _withLogo());
    File('${private.path}/logos/orfao.png').writeAsBytesSync(_png());

    await titles(build());

    expect(logoFiles(), ['${entry.id}.png']);
  });

  test('gravações, leituras e exclusões ao mesmo tempo', () async {
    final history = build();
    final old = await save(history, _text('antigo'), _withLogo());

    final results = await Future.wait<Result<Object?>>([
      for (var i = 0; i < 8; i++)
        history.save(content: _text('item $i'), style: _withLogo()),
      history.list(),
      history.delete(old.id),
      history.save(content: _text('último'), style: _withLogo()),
    ]);

    results.forEach(ok);
    final entries = ok(await history.list());
    expect(entries, hasLength(9));
    expect(entries.map((entry) => entry.id).toSet(), hasLength(9));
    expect(logoFiles(), [for (final e in entries) '${e.id}.png']..sort());
    for (final entry in entries) {
      expect(ok(await history.loadLogo(entry.id)), isNotNull);
    }
  });

  test('desativado não grava, e o que existe continua', () async {
    final history = build();
    await save(history, _text('antes'), _withLogo());
    preference.enabled = false;

    final result = await history.save(
      content: _text('depois'),
      style: _withLogo(),
    );

    expect(ok(result), isNull);
    expect(await titles(history), ['antes']);
    expect(logoFiles(), hasLength(1));
    expect(onDisk('depois'), isFalse);
  });

  test('sem saber a preferência, não grava', () async {
    final history = build();
    preference.broken = true;

    final result = await history.save(
      content: _text('oi'),
      style: const QrStyle(),
    );

    expect(err(result), isA<HistoryWriteFailed>());
    expect(await titles(history), isEmpty);
  });

  test('sem a pasta privada, nada é gravado e a falha é informada', () async {
    folder.broken = true;
    final history = build();

    expect(
      err(await history.save(content: _text('oi'), style: _withLogo())),
      isA<HistoryWriteFailed>(),
    );
    expect(err(await history.list()), isA<HistoryReadFailed>());
    expect(err(await history.loadLogo('x')), isA<HistoryReadFailed>());
    expect(err(await history.delete('x')), isA<HistoryWriteFailed>());
    expect(err(await history.clear()), isA<HistoryWriteFailed>());
    expect(private.listSync(), isEmpty);
  });

  group('falha no meio', () {
    Future<void> block(String operation) async => (await raw()).execute(
      'CREATE TRIGGER block BEFORE $operation ON qr_history '
      "BEGIN SELECT RAISE(ABORT, 'falha de teste'); END",
    );

    test('a linha não entra: o logo não fica para trás', () async {
      final history = build();
      await block('INSERT');

      final result = await history.save(
        content: _text('oi'),
        style: _withLogo(),
      );

      expect(err(result), isA<HistoryWriteFailed>());
      expect(logoFiles(), isEmpty);
    });

    test('o logo não grava: a linha não entra', () async {
      File('${private.path}/logos').writeAsStringSync('no lugar da pasta');
      final history = build();

      final result = await history.save(
        content: _text('oi'),
        style: _withLogo(),
      );

      expect(err(result), isA<HistoryWriteFailed>());
      expect(await titles(history), isEmpty);
    });

    test('a linha não sai: o logo fica', () async {
      final history = build();
      final entry = await save(history, _text('oi'), _withLogo());
      await block('DELETE');

      expect(err(await history.delete(entry.id)), isA<HistoryWriteFailed>());
      expect(err(await history.clear()), isA<HistoryWriteFailed>());

      expect(logoFiles(), ['${entry.id}.png']);
      expect(ok(await history.loadLogo(entry.id)), isNotNull);
    });

    test('o logo não sai: a falha aparece e a repetição resolve', () async {
      final history = build();
      final entry = await save(history, _text('oi'), _withLogo());
      final logos = '${private.path}/logos';
      Process.runSync('chmod', ['500', logos]);
      addTearDown(() => Process.runSync('chmod', ['700', logos]));

      expect(err(await history.delete(entry.id)), isA<HistoryWriteFailed>());
      expect(err(await history.clear()), isA<HistoryWriteFailed>());
      expect(await titles(history), isEmpty);
      expect(logoFiles(), hasLength(1));

      Process.runSync('chmod', ['700', logos]);
      ok(await history.delete(entry.id));
      expect(logoFiles(), isEmpty);
    });
  });

  test('linhas corrompidas são puladas e não contam na página', () async {
    final history = build();
    await save(history, _text('bom antigo'));
    final database = await raw();
    const style = '{"code":"#000000","background":"#FFFFFF"}';
    var id = 0;
    Future<void> insert(Map<String, Object?> change) =>
        database.insert('qr_history', {
          'id': 'ruim${id++}',
          'created_at': clock.millisecondsSinceEpoch + 500,
          'type': 'text',
          'content': '{"text":"ruim"}',
          'style': style,
          ...change,
        });
    for (final change in <Map<String, Object?>>[
      {'type': 'pix'},
      {'type': 7},
      {'content': 'não é JSON'},
      {'content': '[1]'},
      {
        'content': Uint8List.fromList([1, 2]),
      },
      {'content': '{"text":1}'},
      {'content': '{"text":"   "}'},
      {'content': '{"text":"WIFI:T:WPA;S:a;P:ficticia;;"}'},
      {'type': 'link', 'content': '{"address":"javascript:x"}'},
      {'type': 'wifi', 'content': '{"ssid":"a","security":"wpa9"}'},
      {'type': 'wifi', 'content': '{"ssid":"","security":"open"}'},
      {'type': 'contact', 'content': '{"name":"a","phone":"","email":""}'},
      {'style': '{}'},
      {'style': '{"code":"preto","background":"#FFFFFF"}'},
      {'created_at': 'ontem'},
      {'created_at': 9000000000000000},
    ]) {
      await insert(change);
    }
    // Mais de um bloco de linhas ruins antes dos itens antigos.
    for (var i = 0; i < 120; i++) {
      await insert({'type': 'pix'});
    }
    await save(history, _text('bom novo'));

    expect(await titles(history), ['bom novo', 'bom antigo']);
    expect(await allPages(history, 1), ['bom novo', 'bom antigo']);
    ok(await history.clear());
    expect(await database.query('qr_history'), isEmpty);
  });

  test('UTF-8 inválido em uma coluna não derruba a lista', () async {
    final history = build();
    final kept = await save(history, _text('bom'), _withLogo());
    final database = await raw();
    const bad = "CAST(x'7B2274657874223A22FF227D' AS TEXT)";
    const type = "'text'";
    const content = "'{\"text\":\"ruim\"}'";
    const style = "'{\"code\":\"#000000\",\"background\":\"#FFFFFF\"}'";
    for (final values in [
      "$bad, 1, $type, $content, $style, NULL",
      "'r1', $bad, $type, $content, $style, NULL",
      "'r2', 1, $bad, $content, $style, NULL",
      "'r3', 1, $type, $bad, $style, NULL",
      "'r4', 1, $type, $content, $bad, NULL",
      "'r5', 1, $type, $content, $style, $bad",
    ]) {
      await database.execute('INSERT INTO qr_history VALUES ($values)');
    }

    // Só o logo_path é ruim na última: o item aparece, sem logo.
    expect(await titles(history), ['bom', 'ruim']);
    expect(ok(await history.loadLogo('r5')), isNull);
    expect(ok(await history.loadLogo('r4')), isNull);
    ok(await history.delete('r3'));
    expect(logoFiles(), ['${kept.id}.png']);
  });

  test('paginação com linhas ruins intercaladas', () async {
    final history = build();
    final random = Random(1);
    final good = <String>[];
    final database = await raw();
    for (var i = 0; i < 330; i++) {
      if (random.nextBool()) {
        await save(history, _text('g$i'));
        good.insert(0, 'g$i');
      } else {
        clock = clock.add(const Duration(seconds: 1));
        await database.insert('qr_history', {
          'id': 'ruim$i',
          'created_at': clock.millisecondsSinceEpoch,
          'type': 'x',
          'content': '{}',
          'style': '{}',
        });
      }
    }

    for (final size in [1, 7, 99, 100]) {
      expect(await allPages(history, size), good, reason: '$size');
    }
  });

  test('uma rede com senha gravada por fora não volta na lista', () async {
    final history = build();
    await save(history, _text('bom'));
    await (await raw()).insert('qr_history', {
      'id': 'x',
      'created_at': 1,
      'type': 'link',
      'content': '{"address":"exemplo.com/WIFI:P:x"}',
      'style': '{"code":"#000000","background":"#FFFFFF"}',
    });

    expect(await titles(history), ['bom']);
  });

  test('uma exceção não trava a fila', () async {
    final history = build();
    folder.error = StateError('x');
    await expectLater(history.list(), throwsStateError);
    folder.error = null;

    await save(history, _text('depois'));

    expect(await titles(history), ['depois']);
  });

  test('banco corrompido vira Failure em todas as operações', () async {
    final history = build();
    await save(history, _text('pão de queijo'), _withLogo());
    await appDatabase.close();
    File('${private.path}/open_tool.db').writeAsBytesSync(List.filled(8192, 7));

    for (final result in <Result<Object?>>[
      await history.list(),
      await history.loadLogo('x'),
      await history.save(content: _text('oi'), style: _withLogo()),
      await history.delete('x'),
      await history.clear(),
    ]) {
      expect(err(result), isA<HistoryFailure>());
    }
  });

  test('apagar tudo e salvar ao mesmo tempo seguem a ordem', () async {
    final history = build();

    await Future.wait<Result<Object?>>([
      history.save(content: _text('antes'), style: _withLogo()),
      history.clear(),
      history.save(content: _text('depois'), style: _withLogo()),
      history.clear(),
      history.save(content: _text('fim'), style: _withLogo()),
    ]);

    expect(await titles(history), ['fim']);
    expect(logoFiles(), hasLength(1));
  });

  test('o logo grande é reduzido para 1024', () async {
    final history = build();
    final entry = await save(
      history,
      _text('oi'),
      _withLogo(bytes: _png(side: 2000)),
    );

    final png = ok(await history.loadLogo(entry.id))!.image.bytes;
    final header = ByteData.sublistView(png);
    expect((header.getUint32(16), header.getUint32(20)), (1024, 1024));
  });

  test('a limpeza que falhou é tentada na listagem seguinte', () async {
    await save(build(), _text('um'), _withLogo());
    final orphan = File('${private.path}/logos/orfao.png')
      ..writeAsBytesSync(_png());
    final history = build();
    final logos = '${private.path}/logos';
    Process.runSync('chmod', ['500', logos]);
    addTearDown(() => Process.runSync('chmod', ['700', logos]));

    ok(await history.list());
    expect(orphan.existsSync(), isTrue);
    Process.runSync('chmod', ['700', logos]);
    ok(await history.list());

    expect(orphan.existsSync(), isFalse);
  });

  group('logo ausente ou adulterado', () {
    late HistoryRepository history;
    late HistoryEntry entry;

    setUp(() async {
      history = build();
      entry = await save(history, _text('oi'), _withLogo());
    });

    Future<void> expectItemWithoutLogo() async {
      expect(await titles(history), ['oi']);
      expect(ok(await history.loadLogo(entry.id)), isNull);
    }

    String file() => '${private.path}/logos/${entry.id}.png';

    Future<void> setColumn(String column, Object? value) async =>
        (await raw()).update('qr_history', {column: value});

    test('arquivo que sumiu', () async {
      File(file()).deleteSync();
      await expectItemWithoutLogo();
    });

    test('arquivo que não é imagem', () async {
      File(file()).writeAsStringSync('lixo');
      await expectItemWithoutLogo();
    });

    test('largura acima do limite', () async {
      await setColumn(
        'style',
        '{"code":"#000000","background":"#FFFFFF","logoWidth":0.9}',
      );
      await expectItemWithoutLogo();
    });

    test('caminho que sai de logos/', () async {
      // Imagens válidas, para a recusa ser só pelo caminho.
      final outside = File('${root.path}/fora.png')..writeAsBytesSync(_png());
      final sibling = File('${private.path}/irma.png')
        ..writeAsBytesSync(_png());

      for (final path in [
        '../fora.png',
        'logos/../../fora.png',
        'logos/../irma.png',
        'irma.png',
        outside.path,
        'logos/..',
        7,
        null,
      ]) {
        await setColumn('logo_path', path);
        expect(ok(await history.loadLogo(entry.id)), isNull, reason: '$path');
      }
      ok(await history.delete(entry.id));

      expect(outside.existsSync(), isTrue);
      expect(sibling.existsSync(), isTrue);
    });

    test('atalho no lugar do arquivo não é seguido', () async {
      final outside = File('${root.path}/fora.png')..writeAsBytesSync(_png());
      File(file()).deleteSync();
      Link(file()).createSync(outside.path);

      await expectItemWithoutLogo();
      ok(await history.delete(entry.id));

      expect(outside.existsSync(), isTrue);
      expect(logoFiles(), isEmpty);
    });

    test('atalho no lugar da pasta não lê, não grava e não apaga', () async {
      final outside = await Directory('${root.path}/fora').create();
      final other = File('${outside.path}/${entry.id}.png')
        ..writeAsBytesSync(_png());
      final logos = '${private.path}/logos';
      void replaceByLink() {
        Directory(logos).deleteSync(recursive: true);
        Link(logos).createSync(outside.path);
      }

      replaceByLink();
      // Antes de qualquer listagem, que já removeria o atalho.
      expect(ok(await history.loadLogo(entry.id)), isNull);
      expect(FileSystemEntity.isLinkSync(logos), isTrue);

      await save(history, _text('novo'), _withLogo());
      expect(FileSystemEntity.isLinkSync(logos), isFalse);
      expect(outside.listSync(), hasLength(1));

      replaceByLink();
      ok(await history.clear());
      expect(other.existsSync(), isTrue);
    });

    test('atalhos dentro de logos/ saem sem apagar o alvo', () async {
      final outside = await Directory('${root.path}/fora').create();
      final target = File('${outside.path}/f.png')..writeAsBytesSync(_png());
      final logos = '${private.path}/logos';
      Link('$logos/pasta').createSync(outside.path);
      Link('$logos/arquivo.png').createSync(target.path);
      Link('$logos/quebrado').createSync('${root.path}/nada');
      Directory('$logos/sub').createSync();
      Link('$logos/sub/pasta').createSync(outside.path);

      ok(await history.clear());

      expect(target.existsSync(), isTrue);
      expect(logoFiles(), isEmpty);
    });

    test('arquivo enorme ou pasta no lugar do arquivo', () async {
      File(file()).writeAsBytesSync([..._png(), ...Uint8List(maxLogoBytes)]);
      await expectItemWithoutLogo();
      File(file()).deleteSync();
      Directory(file()).createSync();
      await expectItemWithoutLogo();

      ok(await history.delete(entry.id));
      expect(Directory(file()).existsSync(), isFalse);
    });

    test('arquivo sem permissão de leitura: sem logo, sem falha', () async {
      Process.runSync('chmod', ['000', file()]);
      await expectItemWithoutLogo();
    });
  });
}
