import 'package:app/features/pdf_tools/domain/page_plan.dart';
import 'package:app/features/pdf_tools/domain/pdf_losses.dart';
import 'package:app/features/pdf_tools/domain/pdf_source.dart';
import 'package:app/features/pdf_tools/domain/split_plan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/results.dart';

void main() {
  const all = {
    PdfFeature.signature,
    PdfFeature.form,
    PdfFeature.bookmarks,
    PdfFeature.links,
  };
  const onAnyChange = {PdfFeature.signature, PdfFeature.form};

  test('guarda nome, páginas, tamanho e o que o arquivo tem', () {
    final features = {PdfFeature.form};
    final source = PdfSource(
      file: fakeFile('ata.pdf'),
      pageCount: 3,
      sizeInBytes: 0,
      features: features,
    );
    features.add(PdfFeature.links);

    expect(source.name, 'ata.pdf');
    expect(source.pageCount, 3);
    expect(source.sizeInBytes, 0);
    expect(source.features, {PdfFeature.form});
    expect(() => source.features.clear(), throwsUnsupportedError);
  });

  test('não existe sem página ou com tamanho negativo', () {
    expect(() => fakeSource(pageCount: 0), throwsRangeError);
    expect(fakeSource(pageCount: 5000).pageCount, PdfSource.maxPageCount);
    expect(() => fakeSource(pageCount: 5001), throwsRangeError);
    expect(
      () => PdfSource(file: fakeFile(), pageCount: 1, sizeInBytes: -1),
      throwsRangeError,
    );
  });

  test('na união, só avisa dos marcadores dos arquivos depois do primeiro', () {
    final marked = fakeSource(features: {PdfFeature.bookmarks});

    expect(lossesOnMerge([marked, fakeSource()]), isEmpty);
    expect(lossesOnMerge([fakeSource(), marked]), {PdfFeature.bookmarks});
    expect(lossesOnMerge([fakeSource(), fakeSource(features: all)]), {
      ...onAnyChange,
      PdfFeature.bookmarks,
    });
    expect(
      lossesOnMerge([fakeSource(features: all), fakeSource()]),
      onAnyChange,
    );
  });

  test('ao dividir, links e marcadores só se perdem se sobrar página', () {
    final source = fakeSource(features: all, pageCount: 3);

    expect(
      lossesOnSplit(source, ok(SplitPlan.byRanges('1-3', pageCount: 3))),
      onAnyChange,
    );
    expect(lossesOnSplit(source, SplitPlan.everyPage(3)), all);
  });

  test('ao organizar, links e marcadores só se perdem ao excluir', () {
    final source = fakeSource(features: all, pageCount: 3);
    final plan = PagePlan(3);

    expect(lossesOnOrganize(source, plan.move(0, 2)), onAnyChange);
    expect(lossesOnOrganize(source, ok(plan.remove({0}))), all);
    expect(lossesOnOrganize(source, ok(plan.extract({0}))), all);
  });

  test('não avisa do que o arquivo não tem', () {
    final source = fakeSource(features: {PdfFeature.links});

    expect(lossesOnSplit(source, SplitPlan.everyPage(5)), {PdfFeature.links});
    expect(lossesOnOrganize(fakeSource(), PagePlan(5)), isEmpty);
  });
}
