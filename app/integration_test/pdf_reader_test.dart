import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/data/reader/apple_pdf_reader.dart';
import 'package:app/features/pdf_tools/domain/pdf_reader.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'pdf_fixtures.dart';

/// Precisa do simulador ou de um aparelho iOS. Os PDFs são gerados aqui, com
/// conteúdo fictício, numa pasta temporária apagada no fim.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const timeout = Timeout(Duration(minutes: 2));
  final reader = ApplePdfReader();
  late Directory temporary;
  var count = 0;

  setUpAll(() async {
    temporary = await Directory.systemTemp.createTemp('pdf_reader_');
  });

  tearDownAll(() => temporary.delete(recursive: true));

  Future<PickedFile> save(List<int> bytes) async {
    final file = File('${temporary.path}/arquivo ${count++} ção.pdf');
    await file.writeAsBytes(bytes);
    return PickedFile(path: file.path, name: 'exemplo.pdf');
  }

  Future<PdfSource> accepted(List<int> bytes) async {
    final result = await reader.read(await save(bytes));
    if (result case Err(:final failure)) fail('recusado: $failure');
    return (result as Ok<PdfSource>).value;
  }

  Future<Object> refused(PickedFile file) async =>
      (await reader.read(file) as Err<PdfSource>).failure;

  /// Largura, altura e uma função que diz se o ponto, em frações, é vermelho.
  Future<(int, int, bool Function(double, double))> thumbnail(
    PdfSource source, {
    int pageNumber = 1,
    int maxSide = 200,
  }) async {
    final result = await reader.thumbnail(
      source,
      pageNumber: pageNumber,
      maxSide: maxSide,
    );
    final png = (result as Ok<Uint8List>).value;
    expect(png.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final pixels = (await image.toByteData())!;
    final (width, height) = (image.width, image.height);
    image.dispose();
    codec.dispose();
    bool red(double x, double y) {
      final at =
          ((y * (height - 1)).round() * width + (x * (width - 1)).round()) * 4;
      final r = pixels.getUint8(at), g = pixels.getUint8(at + 1);
      return r > 200 && g < 80;
    }

    return (width, height, red);
  }

  testWidgets('informa páginas e tamanho sem alterar o arquivo', (_) async {
    final bytes = buildPdf(pages: 3);
    final file = await save(bytes);
    final modified = await File(file.path).lastModified();

    final source = (await reader.read(file) as Ok<PdfSource>).value;
    await thumbnail(source, pageNumber: 3);

    expect(source.pageCount, 3);
    expect(source.sizeInBytes, bytes.length);
    expect(source.features, isEmpty);
    expect(await File(file.path).readAsBytes(), bytes);
    expect(await File(file.path).lastModified(), modified);
  }, timeout: timeout);

  testWidgets('informa marcadores e links internos', (_) async {
    const link = '<</Type/Annot/Subtype/Link/Rect[0 0 10 10]';
    final bookmarked = await accepted(
      buildPdf(
        pages: 2,
        catalogExtra: '/Outlines 3 0 R',
        objects: const [
          '<</Type/Outlines/First 4 0 R/Last 4 0 R/Count 1>>',
          '<</Title(Capitulo ficticio)/Parent 3 0 R/Dest[5 0 R/Fit]>>',
        ],
      ),
    );
    final empty = await accepted(
      buildPdf(
        catalogExtra: '/Outlines 3 0 R',
        objects: const ['<</Type/Outlines/Count 0>>'],
      ),
    );
    final internal = await accepted(
      buildPdf(
        pages: 2,
        objects: const ['$link/Dest[5 0 R/Fit]>>'],
        annotations: const {
          1: ['3 0 R'],
        },
      ),
    );
    final action = await accepted(
      buildPdf(
        objects: const ['$link/A<</S/GoTo/D[4 0 R/Fit]>>>>'],
        annotations: const {
          0: ['3 0 R'],
        },
      ),
    );
    final web = await accepted(
      buildPdf(
        objects: const ['$link/A<</S/URI/URI(https://example.com)>>>>'],
        annotations: const {
          0: ['3 0 R'],
        },
      ),
    );

    expect(bookmarked.features, {PdfFeature.bookmarks});
    expect(empty.features, isEmpty);
    expect(internal.features, {PdfFeature.links});
    expect(action.features, {PdfFeature.links});
    expect(web.features, isEmpty);
  }, timeout: timeout);

  testWidgets('aceita assinado e informa formulário', (_) async {
    Future<Set<PdfFeature>> features(List<String> fields, String refs) async =>
        (await accepted(
          buildPdf(
            catalogExtra: '/AcroForm<</Fields[$refs]/SigFlags 3>>',
            objects: fields,
          ),
        )).features;

    const signed =
        '<</FT/Sig/T(assinatura)/V<</Type/Sig/Filter/Adobe.PPKLite>>>>';
    expect(await features([signed], '3 0 R'), {PdfFeature.signature});
    expect(await features(['<</FT/Sig/T(vazia)>>'], '3 0 R'), isEmpty);
    expect(await features(['<</FT/Tx/T(nome)/V(Fulano Exemplo)>>'], '3 0 R'), {
      PdfFeature.form,
    });
    // O tipo do campo vem do pai.
    expect(
      await features([
        '<</FT/Tx/T(grupo)/Kids[4 0 R]>>',
        '<</T(filho)/Parent 3 0 R>>',
      ], '3 0 R'),
      {PdfFeature.form},
    );
    // O valor no pai e o tipo só no filho.
    expect(
      await features([
        '<</T(pai)/V<</Type/Sig>>/Kids[4 0 R]>>',
        '<</FT/Sig/T(filho)/Parent 3 0 R>>',
      ], '3 0 R'),
      {PdfFeature.signature},
    );
    // Campos que apontam um para o outro não travam a leitura.
    expect(await features(['<</T(a)/Kids[3 0 R 3 0 R]>>'], '3 0 R'), isEmpty);
  }, timeout: timeout);

  testWidgets('recusa o que pede senha', (_) async {
    final file = await save(buildPdf(userPassword: 'senha da padaria'));

    expect(await refused(file), isA<PdfPasswordProtected>());
  }, timeout: timeout);

  testWidgets('recusa restrição de uso, mas não a cifra sem restrição', (
    _,
  ) async {
    // Bits do campo P: imprimir (-8), alterar (-12), copiar (-20), anotar (-36).
    for (final permissions in [-8, -12, -20, -36]) {
      final file = await save(
        buildPdf(ownerPassword: 'dono', permissions: permissions),
      );

      expect(await refused(file), isA<PdfRestricted>(), reason: '$permissions');
    }
    final free = await accepted(buildPdf(ownerPassword: 'dono'));
    final (_, _, red) = await thumbnail(free);
    expect(red(0.1, 0.9), isTrue, reason: 'o conteúdo foi decifrado');
  }, timeout: timeout);

  testWidgets('na revisão 3, lê as permissões do dicionário de cifra', (
    _,
  ) async {
    Future<PickedFile> encrypted(int permissions, {int? updated}) => save(
      buildPdf(
        revision: 3,
        ownerPassword: 'dono',
        permissions: permissions,
        updatedPermissions: updated,
      ),
    );

    // Imprimir (-8), alterar (-12), copiar (-20), anotar (-36), acessibilidade
    // (-516) e imprimir em alta qualidade (-2052).
    for (final permissions in [-8, -12, -20, -36, -516, -2052]) {
      expect(
        await refused(await encrypted(permissions)),
        isA<PdfRestricted>(),
        reason: '$permissions',
      );
    }
    final free = await accepted(buildPdf(revision: 3, ownerPassword: 'dono'));
    final (_, _, red) = await thumbnail(free);
    expect(red(0.1, 0.9), isTrue, reason: 'o conteúdo foi decifrado');

    // Numa atualização incremental, vale o último dicionário.
    expect(
      await refused(await encrypted(-4, updated: -12)),
      isA<PdfRestricted>(),
    );
    expect(
      await reader.read(await encrypted(-12, updated: -4)),
      isA<Ok<PdfSource>>(),
    );
  }, timeout: timeout);

  testWidgets('certificação só em Perms é assinatura', (_) async {
    final source = await accepted(
      buildPdf(
        catalogExtra: '/Perms<</DocMDP 3 0 R>>',
        objects: const ['<</Type/Sig/Filter/Adobe.PPKLite>>'],
      ),
    );

    expect(source.features, {PdfFeature.signature});
  }, timeout: timeout);

  testWidgets('limita as anotações lidas no documento', (_) async {
    const web =
        '<</Type/Annot/Subtype/Link/Rect[0 0 1 1]'
        '/A<</S/URI/URI(https://example.com)>>>>';
    final shared = List.filled(1000, '4 0 R').join(' ');
    final source = await accepted(
      buildPdf(
        pages: 200,
        objects: ['[$shared]', web],
        sharedAnnotations: '3 0 R',
      ),
    );

    // Passado o limite, avisa por precaução.
    expect(source.features, {PdfFeature.links});
  }, timeout: timeout);

  testWidgets('recusa corrompido e sem páginas', (_) async {
    final damaged = {
      'vazio': <int>[],
      'não é PDF': 'isto nao e um pdf'.codeUnits,
      'lixo': [...'%PDF-1.7\n'.codeUnits, for (var i = 0; i < 5000; i++) i % 7],
      'cortado no começo': buildPdf().sublist(0, 40),
      'sem páginas': buildPdf(pages: 0),
    };
    for (final MapEntry(key: name, value: bytes) in damaged.entries) {
      expect(
        await refused(await save(bytes)),
        isA<PdfCorrupted>(),
        reason: name,
      );
    }
    expect(
      await refused(
        PickedFile(path: '${temporary.path}/nao existe.pdf', name: 'x.pdf'),
      ),
      isA<PdfOperationFailed>(),
    );
  }, timeout: timeout);

  testWidgets('aceita 5000 páginas e recusa 5001', (_) async {
    const max = PdfSource.maxPageCount;
    final source = await accepted(buildPdf(pages: max));
    expect(source.pageCount, max);
    final (_, _, red) = await thumbnail(source, pageNumber: max);
    expect(red(0.1, 0.9), isTrue);

    expect(
      await refused(await save(buildPdf(pages: max + 1))),
      isA<PdfTooManyPages>(),
    );
  }, timeout: timeout);

  testWidgets('miniatura respeita o maior lado e a rotação', (_) async {
    // Onde o quadrado, que está embaixo à esquerda, aparece depois do giro.
    const corners = {
      0: (100, 200, 0.1, 0.9),
      90: (200, 100, 0.1, 0.1),
      180: (100, 200, 0.9, 0.1),
      270: (200, 100, 0.9, 0.9),
    };
    for (final MapEntry(key: rotate, value: expected) in corners.entries) {
      final source = await accepted(buildPdf(rotate: rotate));

      final (width, height, red) = await thumbnail(source);

      final (w, h, x, y) = expected;
      expect((width, height), (w, h), reason: '$rotate');
      for (final cx in [0.1, 0.9]) {
        for (final cy in [0.1, 0.9]) {
          expect(red(cx, cy), cx == x && cy == y, reason: '$rotate $cx $cy');
        }
      }
    }
    final source = await accepted(buildPdf());
    final (width, height, _) = await thumbnail(source, maxSide: 100000);
    expect((width, height), (1024, ApplePdfReader.maxThumbnailSide));
  }, timeout: timeout);

  testWidgets('várias miniaturas pedidas juntas', (_) async {
    final source = await accepted(buildPdf(pages: 40));

    final results = await Future.wait([
      for (var page = 1; page <= 40; page++)
        reader.thumbnail(source, pageNumber: page, maxSide: 200),
    ]);

    expect(results, everyElement(isA<Ok<Uint8List>>()));
  }, timeout: timeout);

  testWidgets('miniatura de arquivo que deixou de abrir', (_) async {
    final source = await accepted(buildPdf());
    await File(source.file.path).writeAsString('isto nao e um pdf');

    final result = await reader.thumbnail(source, pageNumber: 1, maxSide: 100);

    expect((result as Err<Uint8List>).failure, isA<PdfCorrupted>());
  }, timeout: timeout);

  testWidgets('miniatura de arquivo que não existe mais', (_) async {
    final source = await accepted(buildPdf());
    await File(source.file.path).delete();

    final result = await reader.thumbnail(source, pageNumber: 1, maxSide: 100);

    expect((result as Err<Uint8List>).failure, isA<PdfOperationFailed>());
  }, timeout: timeout);
}
