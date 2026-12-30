// Ponte com o PDFKit (ios/Runner/Pdf*.swift).
//
// Depois de alterar este arquivo, gere o código de novo, dentro de app/:
//
//   dart run pigeon --input pigeons/pdf.dart
//   dart format .
//
// Os arquivos gerados são versionados e não se editam à mão.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/pdf_tools/data/reader/pdf.g.dart',
    swiftOut: 'ios/Runner/Pdf.g.swift',
    // `PigeonError` já é declarado em QrReader.g.swift.
    swiftOptions: SwiftOptions(includeErrorClass: false),
  ),
)
class PdfDocumentInfo {
  PdfDocumentInfo({
    required this.pageCount,
    required this.sizeInBytes,
    required this.signed,
    required this.form,
    required this.bookmarks,
    required this.internalLinks,
  });

  int pageCount;
  int sizeInBytes;

  /// Tem um campo de assinatura já assinado.
  bool signed;

  /// Tem campo de formulário que não é de assinatura.
  bool form;
  bool bookmarks;

  /// Links para páginas do próprio arquivo. Endereços da web não contam.
  bool internalLinks;
}

/// Os erros levam só um código fixo: `password`, `restricted`, `corrupted`,
/// `too-many-pages`, `out-of-memory` ou `failed`.
@HostApi()
abstract class PdfReaderApi {
  /// Lê o PDF em [path] sem alterá-lo. Acima de [maxPages] páginas, falha antes
  /// de percorrê-las.
  @async
  PdfDocumentInfo read(String path, int maxPages);

  /// PNG da página [pageNumber], a partir de 1, com o maior lado de [maxSide]
  /// pixels.
  @async
  Uint8List thumbnail(String path, int pageNumber, int maxSide);
}

/// O seletor de fotos do iOS. Não pede permissão.
///
/// Os erros levam só um código fixo: `busy`, `cancelled`, `out-of-space` ou
/// `failed`.
@HostApi()
abstract class PdfPhotoPickerApi {
  /// Copia as fotos escolhidas para [folder], que já existe, e devolve os
  /// caminhos na ordem da escolha, ou a lista vazia se a pessoa desistiu.
  ///
  /// As cópias têm os bytes originais, sem conversão: podem vir em um formato
  /// que o PDF não aceita. JPEG, PNG e HEIC têm preferência quando a foto
  /// existe em mais de um. Com falha, nenhuma cópia fica na pasta. Só um pedido
  /// por vez.
  @async
  List<String> pickPhotos(String folder);

  /// Interrompe a cópia do pedido em andamento, que apaga o que gravou e falha
  /// com `cancelled`. O seletor aberto não é fechado: nada é copiado quando a
  /// pessoa o fechar. Sem pedido, não faz nada.
  @async
  void cancelPickPhotos();
}

/// Uma página do resultado.
class PdfPageChoice {
  PdfPageChoice({required this.index, required this.quarterTurns});

  /// Posição no documento de origem, a partir de 0.
  int index;

  /// Giros de 90 graus no sentido horário, somados à rotação do arquivo.
  int quarterTurns;
}

/// Cada arquivo gerado é um trabalho, identificado por `job`: começa em [load],
/// recebe os demais arquivos em [append] e termina em [save] ou [discard]. Os
/// pedidos são atendidos um de cada vez, na ordem.
///
/// Os erros levam só um código fixo: `corrupted`, `out-of-space` ou `failed`.
/// Depois de um erro, o trabalho continua guardado até [discard].
@HostApi()
abstract class PdfWriterApi {
  /// Abre o PDF em [path], sem alterá-lo, e deixa só [pages], nessa ordem.
  /// Vazio é o documento como está.
  @async
  void load(int job, String path, List<PdfPageChoice> pages);

  /// Todas as páginas do PDF em [path], no fim do trabalho.
  @async
  void append(int job, String path);

  /// Grava em [path] e encerra o trabalho. Sem [requiredBytes] livres, nada é
  /// gravado.
  @async
  void save(int job, String path, int requiredBytes);

  /// Solta o que o trabalho guardava. Sem trabalho, não faz nada.
  @async
  void discard(int job);
}
