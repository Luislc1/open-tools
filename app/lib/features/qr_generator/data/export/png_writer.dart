import 'dart:io';
import 'dart:typed_data';

/// Escreve um PNG de 8 bits por canal, sem nenhum metadado: só `IHDR`, `IDAT` e
/// `IEND`.
///
/// [row] devolve os pixels da linha `y`, em RGB ou, com [alpha], em RGBA. Ele
/// pode devolver a mesma lista para linhas iguais.
Uint8List writePng({
  required int width,
  required int height,
  required Uint8List Function(int y) row,
  bool alpha = false,
}) {
  final compressed = BytesBuilder(copy: false);
  // Uma linha por vez, para não montar a imagem inteira na memória.
  final deflate = ZLibCodec().encoder.startChunkedConversion(
    _BytesSink(compressed),
  );
  final noFilter = Uint8List(1);
  for (var y = 0; y < height; y++) {
    deflate
      ..add(noFilter)
      ..add(row(y));
  }
  deflate.close();

  final header = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8) // bits por canal
    ..setUint8(9, alpha ? 6 : 2); // RGBA ou RGB
  final png = BytesBuilder(copy: false)
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  _chunk(png, 'IHDR', header.buffer.asUint8List());
  _chunk(png, 'IDAT', compressed.takeBytes());
  _chunk(png, 'IEND', Uint8List(0));
  return png.takeBytes();
}

void _chunk(BytesBuilder png, String type, Uint8List data) {
  final name = Uint8List.fromList(type.codeUnits);
  png
    ..add(_uint32(data.length))
    ..add(name)
    ..add(data)
    ..add(_uint32(_crc32(data, _crc32(name, 0xFFFFFFFF)) ^ 0xFFFFFFFF));
}

Uint8List _uint32(int value) =>
    Uint8List(4)..buffer.asByteData().setUint32(0, value);

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = c.isOdd ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(Uint8List data, int crc) {
  for (final byte in data) {
    crc = _crcTable[(crc ^ byte) & 0xFF] ^ (crc >> 8);
  }
  return crc;
}

class _BytesSink implements Sink<List<int>> {
  _BytesSink(this._bytes);

  final BytesBuilder _bytes;

  @override
  void add(List<int> data) => _bytes.add(data);

  @override
  void close() {}
}
