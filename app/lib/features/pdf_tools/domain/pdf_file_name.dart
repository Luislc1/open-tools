import 'dart:convert';

/// Folga para o sufixo e a extensão dentro dos 255 bytes de um nome de arquivo.
const _maxBaseBytes = 200;

final _extension = RegExp(r'\.pdf$', caseSensitive: false);

/// O nome de um PDF sem a extensão, para compor o nome dos arquivos gerados.
String pdfBaseName(String fileName) {
  final base = StringBuffer();
  var bytes = 0;
  // Por `runes`, para não cortar um caractere ao meio.
  for (final rune in fileName.replaceFirst(_extension, '').runes) {
    final character = String.fromCharCode(rune);
    bytes += utf8.encode(character).length;
    if (bytes > _maxBaseBytes) break;
    base.write(character);
  }
  final result = base.toString().trim();
  return result.isEmpty ? 'documento' : result;
}
