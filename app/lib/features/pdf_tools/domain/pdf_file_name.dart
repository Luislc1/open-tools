/// Nomes sugeridos para a folha do iOS, e só isso: o motor monta o caminho por
/// conta própria, numa pasta temporária do app, e nunca a partir do nome.
library;

import 'dart:convert';

/// Folga para o sufixo e a extensão dentro dos 255 bytes de um nome de arquivo.
const _maxBaseBytes = 200;

final _extension = RegExp(r'\.pdf$', caseSensitive: false);

/// Controles e quebras de linha.
final _breaks = RegExp(r'[\x00-\x1F\x7F-\x9F\u2028\u2029]');

/// Separadores de caminho e marcas que invertem a direção do texto.
final _unsafe = RegExp(r'[/\\:\u202A-\u202E\u2066-\u2069]');

/// Ponto no início esconde o arquivo.
final _leadingDots = RegExp(r'^[.\s]+');

/// O nome de um PDF sem a extensão, seguro para sugerir e para compor o nome
/// dos arquivos gerados.
String pdfBaseName(String fileName) {
  final clean = fileName
      .replaceAll(_breaks, ' ')
      .replaceAll(_unsafe, '_')
      .trim()
      .replaceFirst(_extension, '')
      .replaceFirst(_leadingDots, '');
  final base = StringBuffer();
  var bytes = 0;
  // Por `runes`, para não cortar um caractere ao meio.
  for (final rune in clean.runes) {
    final character = String.fromCharCode(rune);
    bytes += utf8.encode(character).length;
    if (bytes > _maxBaseBytes) break;
    base.write(character);
  }
  final result = base.toString().trim();
  return result.isEmpty ? 'documento' : result;
}

/// O `PdfOutput.name` de um arquivo pedido com o nome [name].
String pdfFileName(String name) => '${pdfBaseName(name)}.pdf';
