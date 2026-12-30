import 'dart:io';

import 'package:app/features/pdf_tools/data/files/pdf_temporary_files.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temporary;
  late DateTime now;
  late PdfTemporaryFiles files;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('pdf_files_test');
    now = DateTime(2026);
    files = PdfTemporaryFiles(temporary: temporary, now: () => now);
  });

  tearDown(() => temporary.delete(recursive: true));

  Future<String> create(String extension) async {
    final path = await files.newFilePath(extension);
    await File(path).writeAsString('fictício');
    return path;
  }

  test('os caminhos novos são únicos e ficam na pasta do PDF', () async {
    final first = await files.newFilePath('pdf');
    final second = await files.newFilePath('pdf');
    final bare = await files.newFilePath('');

    expect(first, isNot(second));
    expect(first, startsWith('${temporary.path}/pdf_tools/pdf_'));
    expect(first, endsWith('.pdf'));
    expect(bare.split('/').last, isNot(contains('.')));
    expect(await files.contains(first), isTrue);
    expect(await files.contains('${temporary.path}/pdf_fora.pdf'), isFalse);
  });

  test('a limpeza da abertura apaga tudo o que o módulo criou', () async {
    final path = await create('pdf');
    final outside = await File('${temporary.path}/outro.pdf').create();

    expect(await files.deleteAll(), isTrue);

    expect(File(path).existsSync(), isFalse);
    expect(outside.existsSync(), isTrue);
  });

  test('a limpeza não toca no que o módulo não criou', () async {
    await create('pdf');
    final other = await File('${temporary.path}/pdf_tools/alheio.pdf').create();

    await files.deleteAll();

    expect(other.existsSync(), isTrue);
  });

  test('um caminho pedido durante a limpeza espera ela terminar', () async {
    for (var i = 0; i < 20; i++) {
      await create('pdf');
    }
    var cleaned = false;
    final cleaning = files.deleteAll().then((_) => cleaned = true);

    await files.newFilePath('pdf');

    expect(cleaned, isTrue);
    await cleaning;
  });

  test('ao voltar, só o entregue e vencido é apagado', () async {
    final shared = await create('pdf');
    final working = await create('pdf');
    files.discardLater(shared);

    await files.deleteExpiredFiles();
    expect(File(shared).existsSync(), isTrue);

    now = now.add(const Duration(minutes: 11));
    await files.deleteExpiredFiles();
    expect(File(shared).existsSync(), isFalse);
    expect(File(working).existsSync(), isTrue);
  });
}
