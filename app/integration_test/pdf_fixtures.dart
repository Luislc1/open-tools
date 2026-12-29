/// PDFs fictícios montados byte a byte, só para os testes no simulador.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Monta um PDF. [objects] começa no objeto 3: o 1 é o catálogo e o 2 é a
/// árvore de páginas, criados aqui.
///
/// Cada página é um quadrado vermelho no canto inferior esquerdo de uma folha
/// de [width] por [height].
///
/// Com [userPassword] ou [ownerPassword], o arquivo é cifrado com o esquema
/// padrão de 40 bits (revisão 2), e [permissions] é o campo `P`.
Uint8List buildPdf({
  int pages = 1,
  int width = 200,
  int height = 400,
  int rotate = 0,
  String catalogExtra = '',
  Map<int, List<String>> annotations = const {},
  List<String> objects = const [],
  String? userPassword,
  String? ownerPassword,
  int permissions = -4,
}) {
  final encrypted = userPassword != null || ownerPassword != null;
  final id = List<int>.generate(16, (i) => i);
  List<int>? key;
  var encrypt = '';
  if (encrypted) {
    final user = _pad(userPassword ?? '');
    final owner = _rc4(
      _md5(_pad(ownerPassword ?? 'dono ficticio')).sublist(0, 5),
      user,
    );
    key = _md5([
      ...user,
      ...owner,
      ...(ByteData(
        4,
      )..setInt32(0, permissions, Endian.little)).buffer.asUint8List(),
      ...id,
    ]).sublist(0, 5);
    encrypt =
        '<</Filter/Standard/V 1/R 2/O<${_hex(owner)}>'
        '/U<${_hex(_rc4(key, _padding))}>/P $permissions>>';
  }

  // Os extras vêm logo depois das duas raízes, para as referências do teste
  // serem fixas: o primeiro é o objeto 3.
  final firstPage = 3 + objects.length;
  final content = firstPage + pages;
  final pageRefs = [for (var i = 0; i < pages; i++) '${firstPage + i} 0 R'];
  final bodies = <List<int>>[
    latin1.encode('<</Type/Catalog/Pages 2 0 R$catalogExtra>>'),
    latin1.encode('<</Type/Pages/Count $pages/Kids[${pageRefs.join(' ')}]>>'),
    for (final object in objects) latin1.encode(object),
    for (var i = 0; i < pages; i++)
      latin1.encode(
        '<</Type/Page/Parent 2 0 R/MediaBox[0 0 $width $height]'
        '/Rotate $rotate/Resources<<>>/Contents $content 0 R'
        '/Annots[${(annotations[i] ?? const []).join(' ')}]>>',
      ),
  ];
  var stream = latin1.encode('1 0 0 rg 0 0 100 100 re f') as List<int>;
  if (key != null) {
    stream = _rc4(
      _md5([
        ...key,
        content & 0xFF,
        (content >> 8) & 0xFF,
        (content >> 16) & 0xFF,
        0,
        0,
      ]).sublist(0, 10),
      stream,
    );
  }
  bodies.add([
    ...latin1.encode('<</Length ${stream.length}>>\nstream\n'),
    ...stream,
    ...latin1.encode('\nendstream'),
  ]);

  final out = BytesBuilder();
  void write(String text) => out.add(latin1.encode(text));
  write('%PDF-1.7\n');
  final offsets = <int>[];
  for (final (i, body) in bodies.indexed) {
    offsets.add(out.length);
    write('${i + 1} 0 obj\n');
    out.add(body);
    write('\nendobj\n');
  }
  final xref = out.length;
  write('xref\n0 ${bodies.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  write(
    'trailer\n<</Size ${bodies.length + 1}/Root 1 0 R'
    '/ID[<${_hex(id)}><${_hex(id)}>]'
    '${encrypted ? '/Encrypt$encrypt' : ''}>>\n'
    'startxref\n$xref\n%%EOF\n',
  );
  return out.takeBytes();
}

String _hex(List<int> bytes) =>
    [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();

const _padding = <int>[
  0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, //
  0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08,
  0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80,
  0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A,
];

List<int> _pad(String password) =>
    [...latin1.encode(password), ..._padding].sublist(0, 32);

List<int> _rc4(List<int> key, List<int> data) {
  final s = List<int>.generate(256, (i) => i);
  void swap(int a, int b) {
    final t = s[a];
    s[a] = s[b];
    s[b] = t;
  }

  for (var i = 0, j = 0; i < 256; i++) {
    j = (j + s[i] + key[i % key.length]) & 0xFF;
    swap(i, j);
  }
  var i = 0, j = 0;
  return [
    for (final byte in data)
      () {
        i = (i + 1) & 0xFF;
        j = (j + s[i]) & 0xFF;
        swap(i, j);
        return byte ^ s[(s[i] + s[j]) & 0xFF];
      }(),
  ];
}

/// O esquema de senha do PDF usa MD5, que o SDK não traz.
List<int> _md5(List<int> input) {
  const shifts = [
    [7, 12, 17, 22],
    [5, 9, 14, 20],
    [4, 11, 16, 23],
    [6, 10, 15, 21],
  ];
  final length = input.length;
  final padded = Uint8List(((length + 8) ~/ 64 + 1) * 64)
    ..setAll(0, input)
    ..[length] = 0x80;
  final data = ByteData.sublistView(padded)
    ..setUint64(padded.length - 8, length * 8, Endian.little);
  final state = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476];
  for (var block = 0; block < padded.length; block += 64) {
    var [a, b, c, d] = state;
    for (var i = 0; i < 64; i++) {
      final (f, g) = switch (i ~/ 16) {
        0 => ((b & c) | (~b & d), i),
        1 => ((d & b) | (~d & c), (5 * i + 1) % 16),
        2 => (b ^ c ^ d, (3 * i + 5) % 16),
        _ => (c ^ (b | ~d), (7 * i) % 16),
      };
      final constant = (sin(i + 1).abs() * 0x100000000).floor();
      final sum =
          (a + f + constant + data.getUint32(block + g * 4, Endian.little)) &
          0xFFFFFFFF;
      final shift = shifts[i ~/ 16][i % 4];
      a = d;
      d = c;
      c = b;
      b = (b + ((sum << shift) | (sum >> (32 - shift)))) & 0xFFFFFFFF;
    }
    for (final (i, value) in [a, b, c, d].indexed) {
      state[i] = (state[i] + value) & 0xFFFFFFFF;
    }
  }
  final digest = ByteData(16);
  for (final (i, value) in state.indexed) {
    digest.setUint32(i * 4, value, Endian.little);
  }
  return digest.buffer.asUint8List();
}
