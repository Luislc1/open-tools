import 'package:app/features/pdf_tools/domain/page_plan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/results.dart';

List<int> numbers(PagePlan plan) => [for (final p in plan.pages) p.number];
List<int> degrees(PagePlan plan) => [for (final p in plan.pages) p.degrees];

void main() {
  final plan = PagePlan(4);

  test('começa como o documento, sem nada a desfazer', () {
    expect(numbers(plan), [1, 2, 3, 4]);
    expect(degrees(plan), [0, 0, 0, 0]);
    expect(plan.isChanged, isFalse);
    expect(plan.removesPages, isFalse);
    expect(plan.canUndo, isFalse);
    expect(plan.undo(), same(plan));
  });

  test('exige pelo menos uma página', () {
    expect(() => PagePlan(0), throwsRangeError);
  });

  test('reordena sem mudar o plano anterior', () {
    final forward = plan.move(0, 2);

    expect(numbers(forward), [2, 3, 1, 4]);
    expect(numbers(plan.move(3, 0)), [4, 1, 2, 3]);
    expect(numbers(plan), [1, 2, 3, 4]);
    expect(forward.isChanged, isTrue);
    expect(plan.move(1, 1), same(plan));
  });

  test('gira no sentido horário, dando a volta', () {
    final once = plan.rotate({0, 2});

    expect(degrees(once), [90, 0, 90, 0]);
    expect(once.isChanged, isTrue);
    expect(degrees(once.rotate({0}, quarterTurns: 3))[0], 0);
    expect(degrees(plan.rotate({1}, quarterTurns: -1))[1], 270);
    expect(plan.rotate({1}, quarterTurns: 4), same(plan));
    expect(plan.rotate({}), same(plan));
  });

  test('o giro acompanha a página quando ela muda de lugar', () {
    final changed = plan.rotate({0}).move(0, 3);

    expect(numbers(changed), [2, 3, 4, 1]);
    expect(degrees(changed), [0, 0, 0, 90]);
  });

  test('exclui as páginas escolhidas', () {
    final changed = ok(plan.remove({1, 3}));

    expect(numbers(changed), [1, 3]);
    expect(changed.removesPages, isTrue);
    expect(changed.isChanged, isTrue);
    expect(ok(plan.remove({})), same(plan));
  });

  test('excluir só a última página conta como mudança', () {
    final changed = ok(plan.remove({3}));

    expect(numbers(changed), [1, 2, 3]);
    expect(changed.isChanged, isTrue);
  });

  test('não deixa excluir todas', () {
    expect(err(plan.remove({0, 1, 2, 3})), isA<CannotRemoveAllPages>());
    final one = ok(plan.remove({0, 1, 2}));
    expect(err(one.remove({0})), isA<CannotRemoveAllPages>());
  });

  test('extrai na ordem da tela, sem mudar o plano', () {
    final current = plan.move(3, 0).rotate({0});
    final extracted = ok(current.extract({2, 0}));

    expect(numbers(extracted), [4, 2]);
    expect(degrees(extracted), [90, 0]);
    expect(extracted.removesPages, isTrue);
    expect(extracted.canUndo, isFalse);
    expect(numbers(current), [4, 1, 2, 3]);
    expect(err(current.extract({})), isA<NoPageSelected>());
  });

  test('desfaz uma mudança por vez até o começo', () {
    final moved = plan.move(0, 1);
    final rotated = moved.rotate({0});
    var current = ok(rotated.remove({3}));

    expect(current.canUndo, isTrue);
    current = current.undo();
    expect(current, same(rotated));
    current = current.undo();
    expect(current, same(moved));
    current = current.undo();
    expect(current, same(plan));
    expect(current.canUndo, isFalse);
  });

  test('voltar à mão ao começo não conta como mudança', () {
    final back = plan.move(0, 1).move(1, 0);

    expect(back.isChanged, isFalse);
    expect(back.canUndo, isTrue);
  });

  test('a lista de páginas não pode ser alterada', () {
    expect(() => plan.pages.clear(), throwsUnsupportedError);
    expect(() => plan.move(0, 1).pages.clear(), throwsUnsupportedError);
  });

  test('posição fora do plano é erro de programação', () {
    expect(() => plan.move(4, 0), throwsRangeError);
    expect(() => plan.move(0, -1), throwsRangeError);
    expect(() => plan.rotate({4}), throwsRangeError);
    expect(() => plan.remove({-1}), throwsRangeError);
    expect(() => plan.extract({4}), throwsRangeError);
  });
}
