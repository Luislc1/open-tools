import 'package:app/features/doc_scanner/domain/scan_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/results.dart';

ScanSession sessionWith(int count) => ok(
  const ScanSession().add([
    for (var i = 1; i <= count; i++) ScanInput('/temporario/$i.jpg'),
  ]),
);

List<int> ids(ScanSession session) => [for (final p in session.pages) p.id];

void main() {
  const crop = ScanPoint(0.1, 0.1);

  test('a sessão vazia não pode ser exportada', () {
    const session = ScanSession();
    expect(session.isEmpty, isTrue);
    expect(session.canExport, isFalse);
    expect(session.remainingPages, ScanSession.maxPages);
    expect(session.pageById(1), isNull);
    expect(session.applyFilterToAll(ScanFilter.enhance), same(session));
  });

  test('a sessão vazia recusa posição e id', () {
    const session = ScanSession();
    expect(() => session.move(0, 0), throwsRangeError);
    expect(() => session.rotate(1), throwsArgumentError);
    expect(() => session.remove(1), throwsArgumentError);
  });

  test('acrescentar mantém a ordem e o recorte automático', () {
    final detected = ok(ScanCorners.full.move(ScanCorner.topLeft, crop));
    final session = ok(
      sessionWith(1).add([ScanInput('/temporario/2.jpg', corners: detected)]),
    );

    expect(ids(session), [1, 2]);
    expect(session.canExport, isTrue);
    expect(session.pages.first.corners, ScanCorners.full);
    expect(session.pages.last.corners, detected);
    expect(session.pages.last.automaticCorners, detected);
    expect(session.pages.last.filter, ScanFilter.original);
    expect(session.pages.last.quarterTurns, 0);
  });

  test('acrescentar nada devolve a mesma sessão', () {
    final session = sessionWith(1);
    expect(ok(session.add([])), same(session));
  });

  test('a lista de páginas não pode ser alterada', () {
    expect(() => sessionWith(1).pages.clear(), throwsUnsupportedError);
  });

  test('cabem exatamente 100 páginas', () {
    final session = sessionWith(100);
    expect(session.remainingPages, 0);
    final failure = err(session.add([const ScanInput('/temporario/x.jpg')]));
    expect((failure as ScanPageLimitReached).maxPages, 100);
  });

  test('passando do limite, nenhuma página entra', () {
    final session = sessionWith(99);
    final result = session.add(const [
      ScanInput('/temporario/a.jpg'),
      ScanInput('/temporario/b.jpg'),
    ]);
    expect(err(result), isA<ScanPageLimitReached>());
    expect(session.pages, hasLength(99));
  });

  test('reordenar leva a página para a posição pedida', () {
    final session = sessionWith(3);
    expect(ids(session.move(0, 2)), [2, 3, 1]);
    expect(ids(session.move(2, 0)), [3, 1, 2]);
    expect(session.move(1, 1), same(session));
    expect(ids(session), [1, 2, 3]);
    expect(() => session.move(0, 3), throwsRangeError);
  });

  test('girar anda de 90 em 90 graus, nos dois sentidos', () {
    final session = sessionWith(2);
    expect(session.rotate(1).pages.first.degrees, 90);
    expect(session.rotate(1, quarterTurns: -1).pages.first.degrees, 270);
    expect(session.rotate(1, quarterTurns: 5).pages.first.degrees, 90);
    expect(session.rotate(1, quarterTurns: 4), same(session));
    expect(session.rotate(1).pages.last.degrees, 0);
  });

  test('excluir tira só a página e não reaproveita o id', () {
    final session = sessionWith(3).remove(3);
    expect(ids(session), [1, 2]);
    final next = ok(session.add([const ScanInput('/temporario/n.jpg')]));
    expect(ids(next), [1, 2, 4]);
  });

  test('excluir a última deixa a sessão vazia', () {
    expect(sessionWith(1).remove(1).canExport, isFalse);
  });

  test('o filtro vale para uma página ou para todas', () {
    final one = sessionWith(3).applyFilter(2, ScanFilter.blackAndWhite);
    expect(one.pages.map((p) => p.filter), [
      ScanFilter.original,
      ScanFilter.blackAndWhite,
      ScanFilter.original,
    ]);
    final all = one.applyFilterToAll(ScanFilter.grayscale);
    expect(all.pages.map((p) => p.filter), everyElement(ScanFilter.grayscale));
    expect(all.applyFilterToAll(ScanFilter.grayscale), same(all));
  });

  test('recortar e voltar ao automático não muda a foto nem o resto', () {
    final corners = ok(ScanCorners.full.move(ScanCorner.topLeft, crop));
    final session = sessionWith(1).rotate(1);
    final cropped = session.crop(1, corners);

    expect(cropped.pageById(1)!.corners, corners);
    expect(cropped.pageById(1)!.path, '/temporario/1.jpg');
    expect(cropped.pageById(1)!.quarterTurns, 1);
    expect(cropped.resetCrop(1).pageById(1), session.pageById(1));
    expect(session.resetCrop(1), same(session));
  });
}
