import 'package:app/features/doc_scanner/domain/scan_export.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/results.dart';

void main() {
  final date = DateTime(2030, 3, 5);

  List<String> names(ScanFormat format, int count) =>
      scanFileNames(format, date: date, pageCount: count);

  test('o PDF tem um nome com a data', () {
    expect(names(ScanFormat.pdf, 1), ['documento-05-03-2030.pdf']);
    expect(names(ScanFormat.pdf, 100), ['documento-05-03-2030.pdf']);
  });

  test('o JPEG numera a partir de 01', () {
    expect(names(ScanFormat.jpeg, 1), ['documento-05-03-2030-01.jpg']);
    final ten = names(ScanFormat.jpeg, 10);
    expect(ten.first, 'documento-05-03-2030-01.jpg');
    expect(ten.last, 'documento-05-03-2030-10.jpg');
  });

  test('com 100 páginas, o número ganha um algarismo', () {
    final all = names(ScanFormat.jpeg, 100);
    expect(all.first, 'documento-05-03-2030-001.jpg');
    expect(all.last, 'documento-05-03-2030-100.jpg');
  });

  test('os nomes recusam quantidade fora do limite', () {
    expect(() => names(ScanFormat.jpeg, 0), throwsRangeError);
    expect(() => names(ScanFormat.pdf, 101), throwsRangeError);
  });

  test('sessão vazia não vira pedido de exportação', () {
    expect(
      () => ScanExportRequest(
        const ScanSession(),
        format: ScanFormat.pdf,
        date: date,
      ),
      throwsArgumentError,
    );
  });

  test('o pedido guarda o tamanho de página escolhido', () {
    final session = ok(
      const ScanSession().add(const [ScanInput('/temporario/a.jpg')]),
    );
    final request = ScanExportRequest(
      session,
      format: ScanFormat.pdf,
      date: date,
      pageSize: ScanPageSize.image,
    );
    expect(request.pageSize, ScanPageSize.image);
  });

  test('o pedido leva as páginas da tela e usa A4 por padrão', () {
    final session = ok(
      const ScanSession().add(const [
        ScanInput('/temporario/a.jpg'),
        ScanInput('/temporario/b.jpg'),
      ]),
    ).move(1, 0);

    final request = ScanExportRequest(
      session,
      format: ScanFormat.jpeg,
      date: date,
    );

    expect(request.pages, session.pages);
    expect(request.pageSize, ScanPageSize.a4);
    expect(request.fileNames, names(ScanFormat.jpeg, 2));
    expect(() => request.fileNames.clear(), throwsUnsupportedError);
  });
}
