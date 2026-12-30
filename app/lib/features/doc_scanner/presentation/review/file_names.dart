/// O nome que a pessoa pode trocar antes de salvar. É só a sugestão para a folha
/// do iOS: os arquivos gerados não mudam de lugar.
library;

import 'dart:convert';

/// Folga para o sufixo e a extensão dentro dos 255 bytes de um nome de arquivo.
const _maxBaseBytes = 200;

/// Controles e quebras de linha.
final _breaks = RegExp(r'[\x00-\x1F\x7F-\x9F\u2028\u2029]');

/// Separadores de caminho e marcas que invertem a direção do texto.
final _unsafe = RegExp(r'[/\\:\u202A-\u202E\u2066-\u2069]');

/// Ponto no início esconde o arquivo.
final _leadingDots = RegExp(r'^[.\s]+');

/// O começo do nome, seguro para sugerir. Vazio quando não sobra nada.
String safeBaseName(String name) {
  final clean = name
      .replaceAll(_breaks, ' ')
      .replaceAll(_unsafe, '_')
      .trim()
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
  return base.toString().trim();
}
