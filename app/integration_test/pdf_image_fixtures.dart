/// Imagens fictícias, com dados de foto inventados, montadas byte a byte para os
/// testes no simulador.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Cores dos quadrantes, de cima para baixo, como gravadas.
const _quadrants = [
  [(255, 0, 0), (0, 255, 0)],
  [(0, 0, 255), (255, 255, 255)],
];

/// Os textos que não podem aparecer no PDF.
const personalData = [
  'CameraFicticia',
  '2001:02:03',
  '2001-02-03',
  'Exif',
  'GPS-FICTICIO',
  'xmp',
  'Photoshop',
  'IPTC-FICTICIO',
  'COMENTARIO-FICTICIO',
  'MPF-FICTICIO',
  'MINIATURA',
  'MAPA-FICTICIO',
  'eXIf',
  'tEXt',
  'zTXt',
  'iTXt',
  'tIME',
];

/// Latitude e longitude inventadas, como o EXIF as grava.
final gpsBytes = [
  for (final (value, divisor) in [(12, 1), (34, 1), (5678, 100)]) ...[
    ..._little(value, 4),
    ..._little(divisor, 4),
  ],
];

List<int> _little(int value, int size) => [
  for (var i = 0; i < size; i++) (value >> (8 * i)) & 0xFF,
];

List<int> _big(int value, int size) => _little(value, size).reversed.toList();

/// Um bloco EXIF em TIFF, com orientação, câmera, data e localização.
List<int> _tiff(int orientation) {
  final make = latin1.encode('CameraFicticia\x00');
  final date = latin1.encode('2001:02:03 04:05:06\x00');
  const makeAt = 8 + 2 + 4 * 12 + 4;
  final dateAt = makeAt + make.length;
  final gpsAt = dateAt + date.length;
  final latitudeAt = gpsAt + 2 + 4 * 12 + 4;
  List<int> entry(int tag, int type, int count, List<int> value) => [
    ..._little(tag, 2),
    ..._little(type, 2),
    ..._little(count, 4),
    ...value,
    ...List.filled(4 - value.length, 0),
  ];
  return [
    ...latin1.encode('II'),
    ..._little(42, 2),
    ..._little(8, 4),
    ..._little(4, 2),
    ...entry(0x010F, 2, make.length, _little(makeAt, 4)),
    ...entry(0x0112, 3, 1, _little(orientation, 2)),
    ...entry(0x0132, 2, date.length, _little(dateAt, 4)),
    ...entry(0x8825, 4, 1, _little(gpsAt, 4)),
    ..._little(0, 4),
    ...make,
    ...date,
    ..._little(4, 2),
    ...entry(1, 2, 2, latin1.encode('S\x00')),
    ...entry(2, 5, 3, _little(latitudeAt, 4)),
    ...entry(3, 2, 2, latin1.encode('W\x00')),
    ...entry(4, 5, 3, _little(latitudeAt, 4)),
    ..._little(0, 4),
    ...gpsBytes,
  ];
}

List<int> _segment(int marker, List<int> payload) => [
  0xFF,
  marker,
  ..._big(payload.length + 2, 2),
  ...payload,
];

/// Uma foto em JPEG. [clean] é o que deve chegar ao PDF, byte a byte, e [dirty]
/// é o arquivo como sai de uma câmera, cheio de dados.
///
/// Só há o coeficiente médio de cada bloco, o que basta para cores chapadas.
({Uint8List clean, Uint8List dirty}) jpegPhoto({
  int width = 64,
  int height = 32,
  int orientation = 1,
  bool progressive = false,
  bool deep = false,
}) {
  final bits = StringBuffer();
  final previous = [0, 0, 0];
  for (var y = 0; y < height; y += 8) {
    for (var x = 0; x < width; x += 8) {
      final (r, g, b) = _quadrants[y * 2 ~/ height][x * 2 ~/ width];
      final channels = [
        0.299 * r + 0.587 * g + 0.114 * b,
        128 - 0.168736 * r - 0.331264 * g + 0.5 * b,
        128 + 0.5 * r - 0.418688 * g - 0.081312 * b,
      ];
      for (var i = 0; i < 3; i++) {
        final dc = 8 * (channels[i].round().clamp(0, 255) - 128);
        final difference = dc - previous[i];
        previous[i] = dc;
        final size = difference.abs().bitLength;
        // Código de 4 bits para o tamanho, o valor e o fim do bloco.
        bits.write(size.toRadixString(2).padLeft(4, '0'));
        if (size > 0) {
          final value = difference > 0
              ? difference
              : difference + (1 << size) - 1;
          bits.write(value.toRadixString(2).padLeft(size, '0'));
        }
        if (!progressive) bits.write('0');
      }
    }
  }
  var text = bits.toString();
  text = text.padRight((text.length + 7) ~/ 8 * 8, '1');
  final scan = <int>[];
  for (var i = 0; i < text.length; i += 8) {
    final byte = int.parse(text.substring(i, i + 8), radix: 2);
    scan.add(byte);
    if (byte == 0xFF) scan.add(0);
  }

  // Densidade de 72 por polegada, sem miniatura.
  const jfif = [74, 70, 73, 70, 0, 1, 1, 1, 0, 72, 0, 72];
  final image = [
    // Com 12 bits, os valores são 16 vezes maiores, e o passo de 16 deixa os
    // mesmos coeficientes.
    ..._segment(0xDB, [0, ...List.filled(64, deep ? 16 : 1)]),
    ..._segment(progressive ? 0xC2 : (deep ? 0xC1 : 0xC0), [
      deep ? 12 : 8,
      ..._big(height, 2),
      ..._big(width, 2),
      3,
      for (var id = 1; id <= 3; id++) ...[id, 0x11, 0],
    ]),
    ..._segment(0xC4, [
      0x00,
      ...[0, 0, 0, 12, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
      ...List.generate(12, (i) => i),
    ]),
    ..._segment(0xC4, [
      0x10,
      ...[1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
      0,
    ]),
    ..._segment(0xDA, [
      3,
      for (var id = 1; id <= 3; id++) ...[id, 0],
      0,
      progressive ? 0 : 63,
      0,
    ]),
    ...scan,
  ];
  final exif = _segment(0xE1, [
    ...latin1.encode('Exif\x00\x00'),
    ..._tiff(orientation),
  ]);
  List<int> other(int marker, String text) =>
      _segment(marker, latin1.encode(text));
  return (
    clean: Uint8List.fromList([
      0xFF,
      0xD8,
      ..._segment(0xE0, [...jfif, 0, 0]),
      ...image,
      0xFF,
      0xD9,
    ]),
    dirty: Uint8List.fromList([
      0xFF,
      0xD8,
      // JFIF com uma miniatura de 2 por 2.
      ..._segment(0xE0, [...jfif, 2, 2, ...latin1.encode('MINIATURAxyz')]),
      ...other(0xE0, 'JFXX\x00MINIATURA'),
      ...exif,
      ...other(0xE1, 'http://ns.adobe.com/xap/1.0/\x00<xmp>GPS-FICTICIO'),
      ...other(0xE1, 'http://ns.adobe.com/xmp/extension/\x00GPS-FICTICIO'),
      ...other(0xE2, 'MPF\x00MPF-FICTICIO'),
      ...other(0xEB, 'JP\x00GPS-FICTICIO'),
      ...other(0xEC, 'Ducky CameraFicticia'),
      ...other(0xED, 'Photoshop 3.0\x008BIMIPTC-FICTICIO'),
      ...other(0xFE, 'COMENTARIO-FICTICIO'),
      ...image,
      0xFF,
      0xD9,
      // O mapa de ganho do HDR vem depois do fim, com dados próprios.
      0xFF,
      0xD8,
      ...exif,
      ...other(0xFE, 'MAPA-FICTICIO'),
      ...image,
      0xFF,
      0xD9,
    ]),
  );
}

/// Um JPEG sem perdas (SOF3) de 8 bits, todo cinza, com os dados de uma
/// câmera. O PDF não aceita esse tipo.
Uint8List losslessJpeg() => Uint8List.fromList([
  0xFF,
  0xD8,
  ..._segment(0xE1, [...latin1.encode('Exif\x00\x00'), ..._tiff(1)]),
  ..._segment(0xFE, latin1.encode('COMENTARIO-FICTICIO')),
  ..._segment(0xC3, [
    8,
    ..._big(32, 2),
    ..._big(64, 2),
    3,
    for (var id = 1; id <= 3; id++) ...[id, 0x11, 0],
  ]),
  ..._segment(0xC4, [
    0x00,
    ...[0, 0, 0, 12, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    ...List.generate(12, (i) => i),
  ]),
  ..._segment(0xDA, [
    3,
    for (var id = 1; id <= 3; id++) ...[id, 0],
    1,
    0,
    0,
  ]),
  // Diferença zero em todas as amostras: 4 bits para cada uma.
  ...List.filled(64 * 32 * 3 ~/ 2, 0),
  0xFF,
  0xD9,
]);

int _crc(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = crc.isOdd ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}

List<int> _chunk(String type, List<int> data) {
  final body = [...latin1.encode(type), ...data];
  return [..._big(data.length, 4), ...body, ..._big(_crc(body), 4)];
}

/// Um PNG com os mesmos quadrantes, EXIF, textos e data.
Uint8List pngPhoto({int width = 64, int height = 32, int orientation = 1}) {
  final rows = <int>[];
  for (var y = 0; y < height; y++) {
    rows.add(0);
    for (var x = 0; x < width; x++) {
      final (r, g, b) = _quadrants[y * 2 ~/ height][x * 2 ~/ width];
      rows.addAll([r, g, b]);
    }
  }
  return Uint8List.fromList([
    0x89,
    ...latin1.encode('PNG\r\n\x1A\n'),
    ..._chunk('IHDR', [..._big(width, 4), ..._big(height, 4), 8, 2, 0, 0, 0]),
    ..._chunk('eXIf', _tiff(orientation)),
    ..._chunk('tEXt', latin1.encode('Comment\x00COMENTARIO-FICTICIO')),
    ..._chunk('zTXt', [
      ...latin1.encode('Author\x00\x00'),
      ...zlib.encode(latin1.encode('CameraFicticia')),
    ]),
    ..._chunk(
      'iTXt',
      latin1.encode('XML:com.adobe.xmp\x00\x00\x00\x00\x00<xmp>GPS-FICTICIO'),
    ),
    ..._chunk('tIME', [..._big(2001, 2), 2, 3, 4, 5, 6]),
    ..._chunk('IDAT', zlib.encode(rows)),
    ..._chunk('IEND', const []),
  ]);
}

/// Um PNG preto de 120 milhões de pixels, com um bit por pixel: poucos KB no
/// disco.
Uint8List hugePng() => Uint8List.fromList([
  0x89,
  ...latin1.encode('PNG\r\n\x1A\n'),
  ..._chunk('IHDR', [..._big(20000, 4), ..._big(6000, 4), 1, 0, 0, 0, 0]),
  // Cada linha é o byte do filtro e 2500 bytes de pixels.
  ..._chunk('IDAT', zlib.encode(Uint8List(6000 * 2501))),
  ..._chunk('IEND', const []),
]);

/// Um HEIC de 64 por 32 com os mesmos quadrantes, orientação 6, perfil Display
/// P3 e dados de foto inventados. O teste não tem como codificar HEIC, então ele
/// foi gerado uma vez num Mac, com `CGImageDestination`.
Uint8List heicPhoto() => base64.decode(
  'AAAAJGZ0eXBoZWljAAAAAG1pZjFNaUhFTWlQcm1pYWZoZWljAAAEGW1ldGEAAAAAAAAAIWhk'
  'bHIAAAAAAAAAAHBpY3QAAAAAAAAAAAAAAAAAAAAAJGRpbmYAAAAcZHJlZgAAAAAAAAABAAAA'
  'DHVybCAAAAABAAAADnBpdG0AAAAAAAEAAABhaWluZgAAAAAAAwAAABVpbmZlAgAAAAABAABo'
  'dmMxAAAAABVpbmZlAgAAAQACAABFeGlmAAAAAClpbmZlAgAAAQADAABtaW1lAGFwcGxpY2F0'
  'aW9uL3JkZit4bWwAAAAAKGlyZWYAAAAAAAAADmNkc2MAAgABAAEAAAAOY2RzYwADAAEAAQAA'
  'AvdpcHJwAAAC1mlwY28AAAIkY29scnByb2YAAAIYYXBwbAQAAABtbnRyUkdCIFhZWiAH5gAB'
  'AAEAAAAAAABhY3NwQVBQTAAAAABBUFBMAAAAAAAAAAAAAAAAAAAAAAAA9tYAAQAAAADTLWFw'
  'cGwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAApkZXNj'
  'AAAA/AAAADBjcHJ0AAABLAAAAFB3dHB0AAABfAAAABRyWFlaAAABkAAAABRnWFlaAAABpAAA'
  'ABRiWFlaAAABuAAAABRyVFJDAAABzAAAACBjaGFkAAAB7AAAACxiVFJDAAABzAAAACBnVFJD'
  'AAABzAAAACBtbHVjAAAAAAAAAAEAAAAMZW5VUwAAABQAAAAcAEQAaQBzAHAAbABhAHkAIABQ'
  'ADNtbHVjAAAAAAAAAAEAAAAMZW5VUwAAADQAAAAcAEMAbwBwAHkAcgBpAGcAaAB0ACAAQQBw'
  'AHAAbABlACAASQBuAGMALgAsACAAMgAwADIAMlhZWiAAAAAAAAD21QABAAAAANMsWFlaIAAA'
  'AAAAAIPfAAA9v////7tYWVogAAAAAAAASr8AALE3AAAKuVhZWiAAAAAAAAAoOAAAEQsAAMi5'
  'cGFyYQAAAAAAAwAAAAJmZgAA8qcAAA1ZAAAT0AAACltzZjMyAAAAAAABDEIAAAXe///zJgAA'
  'B5MAAP2Q///7ov///aMAAAPcAADAbgAAAAxjbGxpAMsAQAAAABRpc3BlAAAAAAAAAEAAAAAg'
  'AAAACWlyb3QDAAAAEHBpeGkAAAAAAwgICAAAAHFodmNDAQQIAAAAvggAAAAAHvAA/P/4+AAA'
  'CwOgAAEAF0ABDAH//wQIAAADAL4IAAADAAAeFwJAoQABACNCAQEECAAAAwC+CAAAAwAAHpAC'
  'hAg4GGCHEC9yLCpuBAQMAaIAAQAJRAHAYNQQgqkgAAAAGWlwbWEAAAAAAAAAAQABBoECAwWG'
  'hAAAADppbG9jAAAAAEQAAAMAAQAAAAEAAAaaAAAB8QACAAAAAQAABE0AAADkAAMAAAABAAAF'
  'MQAAAWkAAAABbWRhdAAAAAAAAAROAAAABkV4aWYAAE1NACoAAAAIAAQBEAACAAAADwAAAD4B'
  'EgADAAAAAQAGAACHaQAEAAAAAQAAAE6IJQAEAAAAAQAAAHQAAAAAQ2FtZXJhRmljdGljaWEA'
  'AAABkAMAAgAAABQAAABgAAAAADIwMDE6MDI6MDMgMDQ6MDU6MDYAAAQAAQACAAAAAlMAAAAA'
  'AgAFAAAAAwAAAKoAAwACAAAAAlcAAAAABAAFAAAAAwAAAMIAAAAAAAAADAAAAAEAAAAeAAAA'
  'AQAAAAAAAABkAAAAIgAAAAEAAAAeAAAAAQAAAAAAAABkPHg6eG1wbWV0YSB4bWxuczp4PSJh'
  'ZG9iZTpuczptZXRhLyIgeDp4bXB0az0iWE1QIENvcmUgNi4wLjAiPgogICA8cmRmOlJERiB4'
  'bWxuczpyZGY9Imh0dHA6Ly93d3cudzMub3JnLzE5OTkvMDIvMjItcmRmLXN5bnRheC1ucyMi'
  'PgogICAgICA8cmRmOkRlc2NyaXB0aW9uIHJkZjphYm91dD0iIgogICAgICAgICAgICB4bWxu'
  'czpwaG90b3Nob3A9Imh0dHA6Ly9ucy5hZG9iZS5jb20vcGhvdG9zaG9wLzEuMC8iPgogICAg'
  'ICAgICA8cGhvdG9zaG9wOkRhdGVDcmVhdGVkPjIwMDEtMDItMDNUMDQ6MDU6MDY8L3Bob3Rv'
  'c2hvcDpEYXRlQ3JlYXRlZD4KICAgICAgPC9yZGY6RGVzY3JpcHRpb24+CiAgIDwvcmRmOlJE'
  'Rj4KPC94OnhtcG1ldGE+CgAAAe0oAa6E5KAu/H+7C9//6zVOZtttttzvvvvvvsE///Oay///'
  'Z3snpb58+fPoIECBAgQH+nf/ipsALu0W2c9hWqyWJYliWJkWRZFkWRZFkWS3UxB94vex8d1U'
  'Mpkvv//pndLbxXMWxrGsaxrSpKkqSpKkqSogdfoaoAld7k71+vFJz86pOqTqk6pOsprKayms'
  'prKaymspqovdKC///RT6F+c/J/A/A/A/A/BjBjBjBjBjBjBjBIn+DPnL4ScP4AADHqtdUHTd'
  'oKfJ8nyfJ/v+/7/v+/7/v0PSRF//5JBvuWy22237bbbbbavlVDf//ySvkeOQExjjhjhjhjhj'
  'lLlLlLlLlLlLlLiom0YKPic0FNViAAI6vjWpyKyXd3d3eAcHBwcHBwaBY67//vMM5b0Aooor'
  'mmmmmmkk23AB/f+76vFixYsWPHjx48ePGk6XZFKH4gK///UopunYFUtLS0tP////////+6sI'
  'AB/uf2/1/n9/f39/geB4HgeB4HgeACMAALN7y8e21W8PDw8PPDw8PDw8PCJUs1lFpbkEV+JC'
  'kAARuVfyjEf4HC1S1S1S1S2Z2Z2Z2Z2Z2Z2Z1Vss///zc+aPlLxNududududuouououououo'
  'uoueKiQA4jb+B55556BJJJJJJFdJBBlst/ye',
);
