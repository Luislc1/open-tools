import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/data/files/pdf_temporary_files.dart';
import 'package:app/features/pdf_tools/data/reader/apple_pdf_reader.dart';
import 'package:app/features/pdf_tools/data/reader/pdf.g.dart';
import 'package:app/features/pdf_tools/data/writer/apple_pdf_writer.dart';
import 'package:app/features/pdf_tools/domain/pdf_writer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'pdf_fixtures.dart';

/// Precisa do simulador ou de um aparelho iOS. Os PDFs são gerados aqui, com
/// conteúdo fictício, numa pasta temporária apagada no fim.
///
/// Páginas, texto, links e o que sobrou no arquivo são conferidos lendo os
/// objetos do PDF gerado; a ordem e a rotação, também pelas miniaturas.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const timeout = Timeout(Duration(minutes: 3));
  final reader = ApplePdfReader();
  late Directory temporary;
  late ApplePdfWriter writer;
  var count = 0;

  setUpAll(() async {
    temporary = await Directory.systemTemp.createTemp('pdf_writer_');
    writer = ApplePdfWriter(files: PdfTemporaryFiles(temporary: temporary));
  });

  tearDownAll(() => temporary.delete(recursive: true));

  T ok<T>(Result<T> result) {
    if (result case Err(:final failure)) fail('falhou: $failure');
    return (result as Ok<T>).value;
  }

  Future<PdfSource> source(List<int> bytes) async {
    final file = File('${temporary.path}/origem ${count++} ção.pdf');
    await file.writeAsBytes(bytes);
    return ok(
      await reader.read(PickedFile(path: file.path, name: 'exemplo.pdf')),
    );
  }

  /// Os arquivos gerados que estão no disco.
  List<String> generated() {
    final folder = Directory(
      '${temporary.path}/${PdfTemporaryFiles.folderName}',
    );
    if (!folder.existsSync()) return const [];
    return [for (final entry in folder.listSync()) entry.path];
  }

  Future<_Pdf> open(PdfOutput output) async =>
      _Pdf(await File(output.path).readAsBytes());

  /// A cor do ponto, em frações, na miniatura de uma página do arquivo.
  Future<(int, int, String Function(double, double))> thumbnail(
    PdfOutput output,
    int pageNumber,
  ) async {
    final pdf = ok(
      await reader.read(PickedFile(path: output.path, name: output.name)),
    );
    final png = ok(
      await reader.thumbnail(pdf, pageNumber: pageNumber, maxSide: 200),
    );
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final pixels = (await image.toByteData())!;
    final (width, height) = (image.width, image.height);
    image.dispose();
    codec.dispose();
    String color(double x, double y) {
      final at =
          ((y * (height - 1)).round() * width + (x * (width - 1)).round()) * 4;
      final [r, g, b] = [
        for (var i = 0; i < 3; i++) pixels.getUint8(at + i) > 127,
      ];
      return switch ((r, g, b)) {
        (true, false, false) => 'vermelho',
        (false, true, false) => 'verde',
        (false, false, true) => 'azul',
        (true, true, true) => 'branco',
        _ => 'outra',
      };
    }

    return (width, height, color);
  }

  testWidgets('une mantendo texto, imagem, links e os dados do primeiro', (
    _,
  ) async {
    final first = await source(_first());
    final second = await source(_second());
    final originals = [
      await File(first.file.path).readAsBytes(),
      await File(second.file.path).readAsBytes(),
    ];
    final progress = <PdfProgress>[];

    final output = ok(
      await writer.merge(
        [first, second],
        name: 'junto',
        onProgress: progress.add,
      ),
    );
    final pdf = await open(output);

    expect(output.name, 'junto.pdf');
    expect(pdf.texts, [
      'PRIMEIRA',
      'SEGUNDA',
      'TERCEIRA',
      'BETAUM',
      'BETADOIS',
    ]);
    expect(pdf.links(0), ['pagina 1', 'pagina 2', 'web']);
    // O link do segundo arquivo continua na página dele, e não na de mesmo
    // número do primeiro.
    expect(pdf.links(3), ['pagina 4']);
    expect(pdf.outline, {'Capitulo um': 0, 'Capitulo tres': 2});
    expect(pdf.all, contains('Titulo ficticio'));
    expect(pdf.all, isNot(contains('Titulo do segundo')));
    expect(pdf.all, contains(latin1.decode(_jpegScan())));
    for (final (i, color) in ['vermelho', 'verde', 'azul'].indexed) {
      final (_, _, at) = await thumbnail(output, i + 1);
      expect(at(0.1, 0.95), color);
    }
    expect(progress.last, isA<PdfSaving>());
    expect([
      await File(first.file.path).readAsBytes(),
      await File(second.file.path).readAsBytes(),
    ], originals);
  }, timeout: timeout);

  testWidgets('divide retirando o que aponta para fora', (_) async {
    final input = await source(_first());

    final outputs = ok(
      await writer.split(
        input,
        ok(SplitPlan.byRanges('1-2, 3', pageCount: 3)),
        name: 'parte',
      ),
    );

    expect(
      [for (final output in outputs) output.name],
      ['parte-01.pdf', 'parte-02.pdf'],
    );
    final start = await open(outputs.first);
    expect(start.texts, ['PRIMEIRA', 'SEGUNDA']);
    expect(start.links(0), ['pagina 1', 'web']);
    expect(start.outline, {'Capitulo um': 0});
    start.expectWithout(_secretsOfThird);

    final end = await open(outputs.last);
    expect(end.texts, ['TERCEIRA']);
    expect(end.links(0), isEmpty);
    expect(end.outline, {'Capitulo tres': 0});
    end.expectWithout(['PRIMEIRA', 'SEGUNDA', 'FORMUM', 'VALORUM']);
  }, timeout: timeout);

  testWidgets('organiza na ordem e rotação pedidas, sem a página excluída', (
    _,
  ) async {
    final input = await source(_first());
    // Terceira fora; a segunda vai para a frente e a primeira gira.
    final plan = ok(PagePlan(3).remove({2})).move(1, 0).rotate({1});

    final output = ok(await writer.organize(input, plan, name: 'novo'));
    final pdf = await open(output);

    expect(pdf.texts, ['SEGUNDA', 'PRIMEIRA']);
    expect(pdf.rotations, [0, 90]);
    expect(pdf.links(1), ['pagina 0', 'web']);
    expect(pdf.outline, {'Capitulo um': 1});
    pdf.expectWithout(_secretsOfThird);

    final (width, height, at) = await thumbnail(output, 2);
    // Deitada, com o quadrado que estava embaixo à esquerda agora no alto.
    expect(width, greaterThan(height));
    expect(at(0.05, 0.1), 'vermelho');
    final (_, _, second) = await thumbnail(output, 1);
    expect(second(0.1, 0.95), 'verde');
    expect(ok(await reader.read(input.file)).pageCount, 3);
  }, timeout: timeout);

  testWidgets('só girar e reordenar mantém links e marcadores', (_) async {
    final input = await source(_first());

    final rotated = ok(
      await writer.organize(input, PagePlan(3).rotate({0}), name: 'girado'),
    );
    final moved = ok(
      await writer.organize(input, PagePlan(3).move(0, 2), name: 'movido'),
    );

    final turned = await open(rotated);
    expect(turned.rotations, [90, 0, 0]);
    expect(turned.links(0), ['pagina 1', 'pagina 2', 'web']);
    expect(turned.outline, {'Capitulo um': 0, 'Capitulo tres': 2});
    final reordered = await open(moved);
    expect(reordered.texts, ['SEGUNDA', 'TERCEIRA', 'PRIMEIRA']);
    expect(reordered.links(2), ['pagina 0', 'pagina 1', 'web']);
    expect(reordered.outline, {'Capitulo um': 2, 'Capitulo tres': 1});
  }, timeout: timeout);

  testWidgets('gera a partir de um PDF cifrado sem restrição', (_) async {
    final input = await source(
      buildPdf(pages: 3, ownerPassword: 'dono ficticio'),
    );

    final output = ok(
      await writer.organize(input, ok(PagePlan(3).remove({0})), name: 'x'),
    );

    final (_, _, at) = await thumbnail(output, 1);
    expect(at(0.1, 0.95), 'vermelho');
    expect(
      ok(await reader.read(PickedFile(path: output.path, name: 'x.pdf')))
          .pageCount,
      2,
    );
  }, timeout: timeout);

  testWidgets('divide 100 páginas, uma por arquivo', (_) async {
    final input = await source(buildPdf(pages: 100));
    final progress = <PdfProgress>[];

    final outputs = ok(
      await writer.split(
        input,
        SplitPlan.everyPage(100),
        name: 'p',
        onProgress: progress.add,
      ),
    );

    expect(outputs, hasLength(100));
    expect(outputs.last.name, 'p-100.pdf');
    expect(progress, hasLength(102));
    for (final output in outputs) {
      await File(output.path).delete();
    }
  }, timeout: timeout);

  testWidgets('sem espaço ou cancelado, não deixa arquivo', (_) async {
    final input = await source(_first());
    final huge = PdfSource(
      file: input.file,
      pageCount: 3,
      sizeInBytes: 1 << 60,
    );
    final before = generated().toSet();

    final full = await writer.organize(huge, PagePlan(3), name: 'x');
    expect((full as Err<PdfOutput>).failure, isA<PdfOutOfSpace>());

    final cancellation = PdfCancellation();
    final cancelled = await writer.split(
      input,
      SplitPlan.everyPage(3),
      name: 'x',
      cancellation: cancellation,
      onProgress: (progress) {
        if (progress is PdfSaving) cancellation.cancel();
      },
    );
    expect((cancelled as Err<List<PdfOutput>>).failure, isA<PdfCancelled>());
    expect(generated().toSet(), before);
  }, timeout: timeout);

  /// Os bytes RGBA da miniatura de uma página.
  Future<Uint8List> pixels(PdfSource pdf, int pageNumber) async {
    final png = ok(
      await reader.thumbnail(pdf, pageNumber: pageNumber, maxSide: 300),
    );
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final data = (await image.toByteData())!;
    image.dispose();
    codec.dispose();
    return data.buffer.asUint8List();
  }

  int difference(Uint8List a, Uint8List b) {
    expect(a.length, b.length);
    var total = 0;
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 64) total++;
    }
    return total;
  }

  testWidgets('une formulários iguais sem misturar os valores', (_) async {
    final first = await source(
      _form(text: 'MARIA', checked: true, radio: 'A', child: 'ANA'),
    );
    final second = await source(
      _form(text: 'JOANA', checked: false, radio: 'B', child: 'BIA'),
    );

    final output = ok(
      await writer.merge([first, second, first], name: 'fichas'),
    );
    final pdf = await open(output);

    const maria = {
      'campo': 'MARIA',
      'caixa': 'Yes Yes',
      'radio': 'A A Off',
      'pai.filho': 'ANA',
    };
    expect(pdf.fields(0), maria);
    expect(pdf.fields(1), {
      'f2_campo': 'JOANA',
      'f2_caixa': 'Off Off',
      'f2_radio': 'B Off B',
      'f2_pai.filho': 'BIA',
    });
    expect(pdf.fields(2), {
      for (final MapEntry(:key, :value) in maria.entries) 'f3_$key': value,
    });

    // O que se vê em cada página é o do próprio arquivo.
    final merged = ok(
      await reader.read(PickedFile(path: output.path, name: output.name)),
    );
    final shown = await pixels(merged, 2);
    expect(
      difference(shown, await pixels(second, 1)),
      lessThan(difference(shown, await pixels(first, 1))),
    );
  }, timeout: timeout);

  testWidgets('une campos que o PDFKit regrava de outro jeito', (_) async {
    const cases = {
      'botão de ação': '/FT/Btn/Ff 65536/MK<</CA(Limpar)>>',
      'marca com acento':
          '/FT/Btn/V/N#C3#A3o/AS/N#C3#A3o'
          '/AP<</N<</N#C3#A3o 5 0 R/Off 5 0 R>>>>',
      'lista com rótulos': '/FT/Ch/Ff 131072/Opt[[(1)(Um)][(2)(Dois)]]/V(2)',
      'texto maior que o limite': '/FT/Tx/MaxLen 3/V(abcdefgh)',
    };
    final other = await source(buildPdf());

    for (final MapEntry(:key, :value) in cases.entries) {
      final odd = await source(_oneField(value));

      final first = await writer.merge([odd, other], name: 'x');
      final second = await writer.merge([other, odd], name: 'x');

      expect(first, isA<Ok<PdfOutput>>(), reason: key);
      expect(second, isA<Ok<PdfOutput>>(), reason: key);
      expect((await open(ok(first))).fields(0).keys, ['c'], reason: key);
      // O iOS pode trocar o nome ao regravar; o campo continua lá.
      expect((await open(ok(second))).fields(1), hasLength(1), reason: key);

      // Duas vezes o mesmo campo: cada página fica com o seu.
      final twice = await open(ok(await writer.merge([odd, odd], name: 'x')));
      expect(
        twice.fields(0).keys.single,
        isNot(twice.fields(1).keys.single),
        reason: key,
      );
    }

    // Depois de um documento sem formulário, o iOS grava os campos sem nome.
    // Cada página ainda tem de mostrar o que o seu arquivo mostrava.
    final joana = await source(
      _form(text: 'JOANA', checked: false, radio: 'B', child: 'BIA'),
    );
    final maria = await source(
      _form(text: 'MARIA', checked: true, radio: 'A', child: 'ANA'),
    );
    final merged = ok(await writer.merge([other, joana], name: 'x'));
    final shown = await pixels(
      ok(await reader.read(PickedFile(path: merged.path, name: merged.name))),
      2,
    );
    expect(
      difference(shown, await pixels(joana, 1)),
      lessThan(difference(shown, await pixels(maria, 1))),
    );
  }, timeout: timeout);

  testWidgets('excluir páginas apaga o XMP e mantém título e autor', (_) async {
    final input = await source(_withXmp());

    final parts = ok(
      await writer.split(input, SplitPlan.everyPage(2), name: 'x'),
    );
    final organized = ok(
      await writer.organize(input, ok(PagePlan(2).remove({1})), name: 'y'),
    );

    for (final output in [...parts, organized]) {
      final pdf = await open(output);
      expect(pdf.all, isNot(contains('MINIATURASECRETA')));
      expect(pdf.all, isNot(contains('xmpmeta')));
      expect(pdf.all, contains('Titulo ficticio'));
      expect(pdf.all, contains('Autora ficticia'));
      expect(pdf.pages, hasLength(1));
      ok(await reader.read(PickedFile(path: output.path, name: output.name)));
    }
  }, timeout: timeout);

  testWidgets('recusa anotações sem fim e arquivo que passou a ter restrição', (
    _,
  ) async {
    final crowded = await source(
      buildPdf(
        pages: 200,
        sharedAnnotations: '3 0 R',
        objects: ['[${'4 0 R ' * 1000}]', '<</Subtype/Text/Rect[0 0 1 1]>>'],
      ),
    );
    final many = await writer.organize(
      crowded,
      ok(PagePlan(200).remove({0})),
      name: 'x',
    );
    expect((many as Err<PdfOutput>).failure, isA<PdfOperationFailed>());

    final input = await source(buildPdf(pages: 2));
    await File(input.file.path).writeAsBytes(
      buildPdf(pages: 2, ownerPassword: 'dono ficticio', permissions: -12),
    );
    final restricted = await writer.organize(input, PagePlan(2), name: 'x');
    expect((restricted as Err<PdfOutput>).failure, isA<PdfOperationFailed>());
  }, timeout: timeout);

  testWidgets('só grava arquivo novo na pasta do PDF', (_) async {
    final input = await source(buildPdf());
    final api = PdfWriterApi();
    final files = PdfTemporaryFiles(temporary: temporary);
    final existing = await files.newFilePath('pdf');
    await File(existing).writeAsString('antes');

    await api.load(9000, input.file.path, const []);
    for (final path in [
      existing,
      '${temporary.path}/fora.pdf',
      '${temporary.path}/pdf_tools/../fora.pdf',
    ]) {
      await expectLater(
        api.save(9000, path, 0),
        throwsA(isA<PlatformException>()),
        reason: path,
      );
    }
    await api.discard(9000);

    expect(await File(existing).readAsString(), 'antes');
    expect(File('${temporary.path}/fora.pdf').existsSync(), isFalse);
    await File(existing).delete();
  }, timeout: timeout);

  testWidgets('arquivo que deixou de ser PDF é recusado', (_) async {
    final input = await source(_first());
    await File(input.file.path).writeAsString('nada');

    final result = await writer.organize(input, PagePlan(3), name: 'x');

    expect((result as Err<PdfOutput>).failure, isA<PdfCorrupted>());
  }, timeout: timeout);
}

/// O que só a terceira página de [_first] usa.
const _secretsOfThird = ['TERCEIRA', 'FORMTRES', 'VALORTRES', 'Capitulo tres'];

/// Monta um PDF com [objects] a partir do objeto 1, que é o catálogo.
Uint8List _build(List<List<int>> objects, {int? info}) {
  final out = BytesBuilder();
  void write(String text) => out.add(latin1.encode(text));
  write('%PDF-1.7\n');
  final offsets = <int>[];
  for (final (i, body) in objects.indexed) {
    offsets.add(out.length);
    write('${i + 1} 0 obj\n');
    out.add(body);
    write('\nendobj\n');
  }
  final xref = out.length;
  write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  write(
    'trailer\n<</Size ${objects.length + 1}/Root 1 0 R'
    '${info == null ? '' : '/Info $info 0 R'}>>\nstartxref\n$xref\n%%EOF\n',
  );
  return out.takeBytes();
}

List<int> _object(String text) => latin1.encode(text);

List<int> _stream(List<int> data, [String entries = '']) => [
  ...latin1.encode('<<$entries/Length ${data.length}>>\nstream\n'),
  ...data,
  ...latin1.encode('\nendstream'),
];

/// Um quadrado colorido embaixo à esquerda, o texto [word] e o XObject [form].
List<int> _content(String color, String word, [String form = '']) => _stream(
  latin1.encode(
    '$color rg 0 0 60 60 re f 0 0 0 rg '
    'BT /F1 24 Tf 20 200 Td ($word) Tj ET $form',
  ),
);

/// Três páginas, com os recursos das três num dicionário só, como fazem vários
/// geradores. A primeira tem links para as outras e para a web; há marcadores,
/// um campo de formulário na primeira e outro na terceira, e um título.
Uint8List _first() {
  List<int> form(String word) => _stream(
    latin1.encode('BT /F1 12 Tf 0 0 Td ($word) Tj ET'),
    '/Type/XObject/Subtype/Form/BBox[0 0 100 100]'
    '/Resources<</Font<</F1 9 0 R>>>>',
  );
  String link(String target) => '<</Type/Annot/Subtype/Link$target>>';
  String field(String name, String value, int page) =>
      '<</Type/Annot/Subtype/Widget/FT/Tx/T($name)/V($value)'
      '/Rect[100 300 200 320]/P $page 0 R>>';
  return _build([
    _object(
      '<</Type/Catalog/Pages 2 0 R/Outlines 10 0 R'
      '/AcroForm<</Fields[16 0 R 17 0 R]>>/OpenAction[5 0 R /Fit]>>',
    ),
    _object(
      '<</Type/Pages/Count 3/Kids[3 0 R 4 0 R 5 0 R]/MediaBox[0 0 300 400]'
      '/Resources<</Font<</F1 9 0 R>>'
      '/XObject<</X1 18 0 R/X2 19 0 R/X3 20 0 R>>>>>>',
    ),
    _object(
      '<</Type/Page/Parent 2 0 R/Contents 6 0 R'
      '/Annots[13 0 R 14 0 R 15 0 R 16 0 R]>>',
    ),
    _object('<</Type/Page/Parent 2 0 R/Contents 7 0 R>>'),
    _object('<</Type/Page/Parent 2 0 R/Contents 8 0 R/Annots[17 0 R]>>'),
    _content('1 0 0', 'PRIMEIRA', '/X1 Do'),
    _content('0 1 0', 'SEGUNDA', '/X2 Do'),
    _content('0 0 1', 'TERCEIRA', '/X3 Do'),
    _object('<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>'),
    _object('<</Type/Outlines/First 11 0 R/Last 12 0 R/Count 2>>'),
    _object(
      '<</Title(Capitulo um)/Parent 10 0 R/Next 12 0 R/Dest[3 0 R /Fit]>>',
    ),
    _object(
      '<</Title(Capitulo tres)/Parent 10 0 R/Prev 11 0 R'
      '/A<</S/GoTo/D[5 0 R /Fit]>>>>',
    ),
    _object(link('/Rect[0 100 10 110]/Dest[4 0 R /Fit]')),
    _object(link('/Rect[20 100 30 110]/A<</S/GoTo/D[5 0 R /Fit]>>')),
    _object(link('/Rect[40 100 50 110]/A<</S/URI/URI(https://example.com/)>>')),
    _object(field('um', 'VALORUM', 3)),
    _object(field('tres', 'VALORTRES', 5)),
    form('FORMUM'),
    form('FORMDOIS'),
    form('FORMTRES'),
    _object('<</Title(Titulo ficticio)>>'),
  ], info: 21);
}

/// Duas páginas com um link da primeira para a segunda e uma imagem JPEG.
Uint8List _second() => _build([
  _object('<</Type/Catalog/Pages 2 0 R>>'),
  _object(
    '<</Type/Pages/Count 2/Kids[3 0 R 4 0 R]/MediaBox[0 0 300 400]'
    '/Resources<</Font<</F1 7 0 R>>/XObject<</I 9 0 R>>>>>>',
  ),
  _object('<</Type/Page/Parent 2 0 R/Contents 5 0 R/Annots[8 0 R]>>'),
  _object('<</Type/Page/Parent 2 0 R/Contents 6 0 R>>'),
  _content('1 0 0', 'BETAUM', 'q 100 0 0 100 100 50 cm /I Do Q'),
  _content('0 1 0', 'BETADOIS'),
  _object('<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>'),
  _object('<</Type/Annot/Subtype/Link/Rect[0 100 10 110]/Dest[4 0 R /Fit]>>'),
  _stream(
    base64.decode(_jpeg),
    '/Type/XObject/Subtype/Image/Width 16/Height 16/ColorSpace/DeviceRGB'
    '/BitsPerComponent 8/Filter/DCTDecode',
  ),
  _object('<</Title(Titulo do segundo)>>'),
], info: 10);

/// Os dados comprimidos da imagem, que não podem mudar.
List<int> _jpegScan() {
  final bytes = base64.decode(_jpeg);
  for (var i = 0; i + 1 < bytes.length; i++) {
    if (bytes[i] == 0xFF && bytes[i + 1] == 0xDA) return bytes.sublist(i);
  }
  throw StateError('JPEG sem dados');
}

/// Uma página com um campo de texto, uma caixa de marcar, dois botões de opção
/// e um campo dentro de outro, sempre com os mesmos nomes.
Uint8List _form({
  required String text,
  required bool checked,
  required String radio,
  required String child,
}) {
  List<int> box(String color) => _stream(
    latin1.encode('$color rg 2 2 26 26 re f'),
    '/Type/XObject/Subtype/Form/BBox[0 0 30 30]',
  );
  String widget(String rect, String entries) =>
      '<</Type/Annot/Subtype/Widget/Rect[$rect]/P 3 0 R$entries>>';
  String option(String rect, String name) => widget(
    rect,
    '/Parent 9 0 R/AS/${radio == name ? name : 'Off'}'
    '/AP<</N<</$name 13 0 R/Off 14 0 R>>>>',
  );
  String field(String rect, String name, String value) =>
      widget(rect, '/FT/Tx/T($name)/V($value)/DA(/Helv 30 Tf 0 g)');
  final state = checked ? 'Yes' : 'Off';
  return _build([
    _object(
      '<</Type/Catalog/Pages 2 0 R/AcroForm<</Fields[7 0 R 8 0 R 9 0 R 12 0 R]'
      '/DR<</Font<</Helv 5 0 R>>>>>>>>',
    ),
    _object('<</Type/Pages/Count 1/Kids[3 0 R]/MediaBox[0 0 300 400]>>'),
    _object(
      '<</Type/Page/Parent 2 0 R/Contents 4 0 R'
      '/Annots[7 0 R 8 0 R 10 0 R 11 0 R 6 0 R]>>',
    ),
    _stream(const []),
    _object('<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>'),
    _object(
      widget(
        '10 100 280 150',
        '/FT/Tx/Parent 12 0 R/T(filho)/V($child)/DA(/Helv 30 Tf 0 g)',
      ),
    ),
    _object(field('10 300 280 350', 'campo', text)),
    _object(
      widget(
        '10 250 40 280',
        '/FT/Btn/T(caixa)/V/$state/AS/$state'
            '/AP<</N<</Yes 13 0 R/Off 14 0 R>>>>',
      ),
    ),
    _object('<</FT/Btn/Ff 49152/T(radio)/V/$radio/Kids[10 0 R 11 0 R]>>'),
    _object(option('10 200 40 230', 'A')),
    _object(option('60 200 90 230', 'B')),
    _object('<</T(pai)/Kids[6 0 R]>>'),
    box('0 0 0'),
    box('1 0 0'),
  ]);
}

/// Uma página com um único campo, chamado `c`.
Uint8List _oneField(String entries) => _build([
  _object('<</Type/Catalog/Pages 2 0 R/AcroForm<</Fields[4 0 R]>>>>'),
  _object('<</Type/Pages/Count 1/Kids[3 0 R]/MediaBox[0 0 300 400]>>'),
  _object('<</Type/Page/Parent 2 0 R/Annots[4 0 R]>>'),
  _object(
    '<</Type/Annot/Subtype/Widget/T(c)/Rect[10 10 200 40]/P 3 0 R$entries>>',
  ),
  _stream(
    latin1.encode('0 g 2 2 10 10 re f'),
    '/Type/XObject/Subtype/Form/BBox[0 0 30 30]',
  ),
]);

/// Duas páginas, título, autor e um XMP com a miniatura de uma delas.
Uint8List _withXmp() => _build([
  _object('<</Type/Catalog/Pages 2 0 R/Metadata 5 0 R>>'),
  _object('<</Type/Pages/Count 2/Kids[3 0 R 4 0 R]/MediaBox[0 0 300 400]>>'),
  _object('<</Type/Page/Parent 2 0 R>>'),
  _object('<</Type/Page/Parent 2 0 R>>'),
  _stream(
    latin1.encode(
      '<x:xmpmeta xmlns:x="adobe:ns:meta/">'
      '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">'
      '<rdf:Description xmlns:xmp="http://ns.adobe.com/xap/1.0/" '
      'xmlns:xmpGImg="http://ns.adobe.com/xap/1.0/g/img/">'
      '<xmp:Thumbnails><rdf:Alt><rdf:li rdf:parseType="Resource">'
      '<xmpGImg:image>MINIATURASECRETA</xmpGImg:image>'
      '</rdf:li></rdf:Alt></xmp:Thumbnails>'
      '</rdf:Description></rdf:RDF></x:xmpmeta>',
    ),
    '/Type/Metadata/Subtype/XML',
  ),
  _object('<</Title(Titulo ficticio)/Author(Autora ficticia)>>'),
], info: 6);

/// O mínimo para ler um PDF gravado pelo iOS: objetos soltos, árvore de
/// páginas, links, marcadores e o texto dos conteúdos.
class _Pdf {
  _Pdf(List<int> bytes) {
    final text = latin1.decode(bytes);
    for (final match in RegExp(
      r'(?<!\d)(\d+) 0 obj\b(.*?)\bendobj',
      dotAll: true,
    ).allMatches(text)) {
      _objects[int.parse(match[1]!)] = match[2]!;
    }
    // O texto cru e o de cada fluxo comprimido, para nada passar escondido.
    final everything = StringBuffer(text);
    for (final number in _objects.keys) {
      final data = _streamOf(number);
      if (data != null) everything.write(data);
    }
    all = everything.toString();
    final root = RegExp(r'/Root\s+(\d+) 0 R').allMatches(text).last[1]!;
    _catalog = _objects[int.parse(root)]!;
    _walk(_reference(_catalog, 'Pages')!);
  }

  final _objects = <int, String>{};
  late final String all;
  late final String _catalog;

  /// Os objetos das páginas, na ordem do documento.
  final pages = <int>[];

  void _walk(int number) {
    final node = _objects[number]!;
    final kids = RegExp(r'/Kids\s*\[([^\]]*)\]').firstMatch(node);
    if (kids == null) {
      pages.add(number);
      return;
    }
    for (final kid in _references(kids[1]!)) {
      _walk(kid);
    }
  }

  static List<int> _references(String list) => [
    for (final match in RegExp(r'(\d+) 0 R').allMatches(list))
      int.parse(match[1]!),
  ];

  static int? _reference(String object, String key) {
    final match = RegExp('/$key\\s+(\\d+) 0 R').firstMatch(object);
    return match == null ? null : int.parse(match[1]!);
  }

  String? _streamOf(int number) {
    final object = _objects[number]!;
    final match = RegExp(
      r'stream\r?\n(.*?)\r?\n?endstream',
      dotAll: true,
    ).firstMatch(object);
    if (match == null) return null;
    if (!object.substring(0, match.start).contains('/FlateDecode')) {
      return match[1];
    }
    return latin1.decode(zlib.decode(latin1.encode(match[1]!)));
  }

  /// A palavra escrita direto no conteúdo de cada página.
  List<String> get texts => [
    for (final page in pages) _textOf(_objects[page]!),
  ];

  String _textOf(String page) {
    final contents = RegExp(r'/Contents\s*(\[[^\]]*\]|\d+ 0 R)')
        .firstMatch(page)![1]!;
    final data = [
      for (final number in _references(contents)) _streamOf(number) ?? '',
    ].join(' ');
    return RegExp(r'\((PRIMEIRA|SEGUNDA|TERCEIRA|BETAUM|BETADOIS)\)')
        .firstMatch(data)![1]!;
  }

  List<int> get rotations => [
    for (final page in pages)
      int.parse(
        RegExp(r'/Rotate\s+(-?\d+)').firstMatch(_objects[page]!)?[1] ?? '0',
      ),
  ];

  /// A página de um destino: `/Dest [..]` ou uma ação `/A` com `/D [..]`.
  String? _target(String object) {
    String? destination(String text) {
      final match = RegExp(r'/(?:Dest|D)\s*\[\s*(\d+) 0 R').firstMatch(text);
      return match == null
          ? null
          : 'pagina ${pages.indexOf(int.parse(match[1]!))}';
    }

    final direct = destination(object);
    if (direct != null) return direct;
    final number = _reference(object, 'A');
    final action = number == null ? object : _objects[number]!;
    if (action.contains('/URI')) return 'web';
    return destination(action);
  }

  List<String> links(int pageIndex) {
    final page = _objects[pages[pageIndex]]!;
    final inline = RegExp(r'/Annots\s*\[([^\]]*)\]').firstMatch(page)?[1];
    final number = _reference(page, 'Annots');
    final list = inline ?? (number == null ? '' : _objects[number]!);
    return [
      for (final annotation in _references(list))
        if (RegExp(r'/Subtype\s*/Link\b').hasMatch(_objects[annotation]!))
          _target(_objects[annotation]!) ?? 'sem destino',
    ]..sort();
  }

  /// Título e página de cada marcador.
  Map<String, int> get outline {
    final found = <String, int>{};
    for (final object in _objects.values) {
      final title = RegExp(r'/Title\s*\((Capitulo[^)]*)\)').firstMatch(object);
      if (title == null) continue;
      found[title[1]!] = int.parse(_target(object)!.split(' ').last);
    }
    return found;
  }

  /// Cada campo de uma página: o valor e, nos botões, o estado de cada um.
  Map<String, String> fields(int pageIndex) {
    final page = _objects[pages[pageIndex]]!;
    final inline = RegExp(r'/Annots\s*\[([^\]]*)\]').firstMatch(page)?[1];
    final number = _reference(page, 'Annots');
    final list = inline ?? (number == null ? '' : _objects[number]!);
    String? entry(String object, String key) {
      final match = RegExp(
        '/$key(?![a-zA-Z])\\s*(?:\\(([^)]*)\\)|/([A-Za-z]+))',
      ).firstMatch(object);
      return match?[1] ?? match?[2];
    }

    final found = <String, String>{};
    final states = <String, List<String>>{};
    for (final reference in _references(list)) {
      final widget = _objects[reference]!;
      final parent = _reference(widget, 'Parent');
      final field = parent == null ? '' : _objects[parent]!;
      // Sem `/T`, o campo saiu sem nome.
      final name =
          entry(widget, 'T') ?? entry(field, 'T') ?? 'sem nome $reference';
      found[name] = entry(widget, 'V') ?? entry(field, 'V') ?? '';
      final state = entry(widget, 'AS');
      if (state != null) (states[name] ??= []).add(state);
    }
    for (final MapEntry(:key, :value) in states.entries) {
      found[key] = [found[key], ...value].join(' ');
    }
    return found;
  }

  /// Nem página a mais, nem conteúdo de página excluída.
  void expectWithout(List<String> secrets) {
    final objects = _objects.values.where(
      (object) => RegExp(r'/Type\s*/Page(?![a-zA-Z])').hasMatch(object),
    );
    expect(objects, hasLength(pages.length));
    for (final secret in secrets) {
      expect(all, isNot(contains(secret)), reason: secret);
    }
  }
}

const _jpeg =
    '/9j/4AAQSkZJRgABAQAASABIAAD/wAARCAAQABADASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEA'
    'AAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1Fh'
    'ByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVW'
    'V1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5'
    'usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEB'
    'AQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdh'
    'cRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RV'
    'VldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3'
    'uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9sAQwACAgICAgIDAgID'
    'BQMDAwUGBQUFBQYIBgYGBgYICggICAgICAoKCgoKCgoKDAwMDAwMDg4ODg4PDw8PDw8PDw8P'
    '/9sAQwECAgIEBAQHBAQHEAsJCxAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQ'
    'EBAQEBAQEBAQEBAQEBAQ/90ABAAB/9oADAMBAAIRAxEAPwD80fgZ4X8P/wDCvbaTxJolg8vi'
    'XWoPsurXwQraxafmaSPPLqspjKPhSCGH0r0nw5cfDTTPFVt8SIPDKa7daVLqd/rFnFaI1nb2'
    'zB4rZ9rLzGUIkwRgYzjNcboPj/4c6J4Us7TRrO31KOy8Pixu2vJISkOoXzqGuI4n2O3lldx2'
    '7yM9hXW6t8XtO+ztPe+Ira+itptM0SOK0kT7DdaZZBZmSUShZQrEuhIXac4JxXiYjKVVlNTp'
    'fHdP3t09H33S1u4xWkknqelDPZyp/U6NZPT4Y0m35KTu2neUU3eNtJL3W7f/2Q==';
