/// O que avisar antes de gerar (PRD 4.2): só o que o arquivo escolhido tem e a
/// operação pode perder.
library;

import 'page_plan.dart';
import 'pdf_source.dart';
import 'split_plan.dart';

/// Assinatura e formulário mudam em qualquer arquivo alterado.
const _onAnyChange = {PdfFeature.signature, PdfFeature.form};

/// Apontam para páginas, e se perdem quando elas ficam de fora.
const _onPageRemoval = {PdfFeature.bookmarks, PdfFeature.links};

/// Na união, os marcadores que ficam são os do primeiro arquivo.
Set<PdfFeature> lossesOnMerge(List<PdfSource> sources) => {
  for (final (i, source) in sources.indexed) ...[
    ...source.features.intersection(_onAnyChange),
    if (i > 0 && source.features.contains(PdfFeature.bookmarks))
      PdfFeature.bookmarks,
  ],
};

Set<PdfFeature> lossesOnSplit(PdfSource source, SplitPlan plan) =>
    _losses(source, removesPages: plan.removesPages);

/// Serve também para extrair, com o plano de `PagePlan.extract`.
Set<PdfFeature> lossesOnOrganize(PdfSource source, PagePlan plan) =>
    _losses(source, removesPages: plan.removesPages);

Set<PdfFeature> _losses(PdfSource source, {required bool removesPages}) =>
    source.features.intersection({
      ..._onAnyChange,
      if (removesPages) ..._onPageRemoval,
    });
