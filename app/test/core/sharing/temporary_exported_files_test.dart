import 'dart:io';

import 'package:app/core/sharing/named_copies.dart';
import 'package:app/core/sharing/temporary_exported_files.dart';
import 'package:flutter_test/flutter_test.dart';

/// O descarte de um arquivo de outro módulo, como um PDF gerado.
void main() {
  late Directory root;
  late DateTime now;
  late TemporaryExportedFiles files;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('temporary_');
    now = DateTime(2026);
    files = TemporaryExportedFiles(
      directory: () async => root,
      owns: (name) => name.endsWith('.pdf'),
      now: () => now,
    );
  });
  tearDown(() => root.delete(recursive: true));

  /// O arquivo e uma cópia com o nome sugerido.
  String create(String name) {
    final path = '${root.path}/$name';
    File(path).writeAsStringSync('x');
    File('${namedCopiesPath(path)}/a/contrato.pdf')
      ..createSync(recursive: true)
      ..writeAsStringSync('x');
    return path;
  }

  List<String> names() =>
      [for (final entry in root.listSync()) entry.path.split('/').last]..sort();

  test('descarta o arquivo e as cópias dele, e só dele', () async {
    final first = create('1.pdf');
    create('2.pdf');

    await files.discard(first);

    expect(names(), ['2.pdf', '2.pdf.share']);
  });

  test('o entregue sai com as cópias no prazo, e não antes', () async {
    final path = create('1.pdf');

    files.discardLater(path);
    // Voltar na tela não apaga o que o destino ainda pode estar lendo.
    await files.discard(path);
    now = now.add(const Duration(minutes: 9));
    await files.deleteExpiredFiles();
    expect(names(), ['1.pdf', '1.pdf.share']);

    now = now.add(const Duration(minutes: 1));
    await files.deleteExpiredFiles();
    expect(names(), isEmpty);
  });

  test('entregue de novo, vale o prazo mais novo', () async {
    final quick = TemporaryExportedFiles(
      directory: () async => root,
      owns: (name) => name.endsWith('.pdf'),
      sharedFileGrace: const Duration(milliseconds: 500),
    );
    final path = create('1.pdf');

    quick.discardLater(path);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    quick.discardLater(path);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(names(), isNotEmpty);

    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(names(), isEmpty);
  });

  test('a limpeza da pasta leva as cópias e poupa o que é de fora', () async {
    create('1.pdf');
    File('${root.path}/foto.png').writeAsStringSync('x');
    Directory('${root.path}/outra.share').createSync();

    expect(await files.deleteAll(), isTrue);

    expect(names(), ['foto.png', 'outra.share']);
  });
}
