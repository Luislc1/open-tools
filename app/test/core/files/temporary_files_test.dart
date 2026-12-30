import 'dart:io';

import 'package:app/core/files/temporary_files.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temporary;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('temporary_files_test');
  });

  tearDown(() => temporary.delete(recursive: true));

  TemporaryFiles folder(String name, String prefix) =>
      TemporaryFiles(name, prefix: prefix, temporary: temporary);

  Future<String> create(TemporaryFiles files) async {
    final path = await files.newFilePath('jpg');
    await File(path).writeAsString('fictício');
    return path;
  }

  test('cada módulo grava e limpa só a própria pasta', () async {
    final scanner = folder('doc_scanner', 'scan_');
    final pdf = folder('pdf_tools', 'pdf_');
    final page = await create(scanner);
    final document = await create(pdf);

    expect(page, startsWith('${temporary.path}/doc_scanner/scan_'));
    expect(await scanner.contains(page), isTrue);
    expect(await scanner.contains(document), isFalse);

    await scanner.discard(document);
    expect(await scanner.deleteAll(), isTrue);

    expect(File(page).existsSync(), isFalse);
    expect(File(document).existsSync(), isTrue);
  });
}
