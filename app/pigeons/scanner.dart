// Ponte com o digitalizador no iOS (ios/Runner/Scanner*.swift).
//
// Depois de alterar este arquivo, gere o código de novo, dentro de app/:
//
//   dart run pigeon --input pigeons/scanner.dart
//   dart format .
//
// Os arquivos gerados são versionados e não se editam à mão.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/doc_scanner/data/scanner.g.dart',
    swiftOut: 'ios/Runner/Scanner.g.swift',
    // `PigeonError` já é declarado em QrReader.g.swift.
    swiftOptions: SwiftOptions(includeErrorClass: false),
  ),
)
/// A câmera de documentos do iOS.
///
/// Os erros levam só um código fixo: `busy`, `unavailable`,
/// `permission-denied`, `out-of-space` ou `failed`.
@HostApi()
abstract class DocumentCameraApi {
  /// Abre a câmera, grava um JPEG por página em [folder] e devolve os caminhos
  /// na ordem das fotos, ou a lista vazia se a pessoa desistiu. A permissão da
  /// câmera só é pedida aqui.
  ///
  /// [folder] já existe e fica dentro da pasta temporária do app; o nome de
  /// cada página começa por [prefix], letras ou números seguidos de `_`. Fora
  /// disso, falha com `failed` sem olhar a câmera.
  ///
  /// Os arquivos não levam os dados da foto, e a orientação já vem aplicada aos
  /// pixels. Todas as páginas fotografadas são devolvidas. Com falha, nenhuma
  /// fica na pasta. Só um pedido por vez.
  @async
  List<String> scan(String folder, String prefix);
}

/// Os Ajustes do iPhone.
///
/// Os erros levam só o código `failed`.
@HostApi()
abstract class AppSettingsApi {
  /// Abre a página do Open Tool nos Ajustes, onde fica a chave da câmera. O
  /// endereço é o fixo do iOS: nada vem do Dart.
  @async
  void open();
}

/// O tamanho de uma foto como ela é vista, com a orientação aplicada.
class PageHeader {
  PageHeader({required this.width, required this.height});

  int width;
  int height;
}

/// Os filtros de `ScanFilter`.
enum PageFilter { original, vivid, lighten, grayscale, blackAndWhite }

/// Como gerar uma página: o recorte, depois o giro e o filtro.
class PageRecipe {
  PageRecipe({
    required this.path,
    required this.corners,
    required this.quarterTurns,
    required this.filter,
  });

  String path;

  /// `x` e `y` de cada canto, em frações da foto como é vista, com a origem em
  /// cima à esquerda: superior esquerdo, superior direito, inferior direito e
  /// inferior esquerdo. São 8 valores.
  List<double> corners;

  /// Giros de 90 graus no sentido horário.
  int quarterTurns;

  PageFilter filter;
}

/// Lê, acha a folha e gera as prévias. Só abre arquivos da pasta temporária do
/// app, um de cada vez, e recusa fotos acima de 100 MP.
///
/// Os erros levam só um código fixo: `unreadable`, `unsupported-format`,
/// `too-large`, `out-of-memory`, `cancelled` ou `failed`.
@HostApi()
abstract class ScanPageApi {
  /// Lê o cabeçalho e confere se o arquivo está inteiro, sem decodificar.
  @async
  PageHeader inspect(String path);

  /// Os quatro cantos da folha como o Vision os dá, em frações e com a origem
  /// **embaixo** à esquerda: `x` e `y` de cada um, 8 valores, ou a lista vazia
  /// sem folha encontrada. [request] identifica o pedido em [cancel].
  @async
  List<double> detectCorners(int request, String path);

  /// JPEG da página pronta, sem metadados, com o maior lado de até [maxSide]
  /// pixels e nunca maior que o da foto.
  @async
  Uint8List preview(int request, PageRecipe page, int maxSide);

  /// O pedido falha com `cancelled`. Se já respondeu, não faz nada.
  @async
  void cancel(int request);
}

/// O tamanho, em pixels, de uma página já gerada na resolução original.
class RenderedPage {
  RenderedPage({required this.width, required this.height});

  int width;
  int height;
}

/// A página de uma imagem no PDF, em pontos. [left] e [top] são do canto
/// superior esquerdo da imagem.
class PagePlacement {
  PagePlacement({
    required this.pageWidth,
    required this.pageHeight,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  double pageWidth;
  double pageHeight;
  double left;
  double top;
  double width;
  double height;
}

/// Grava os arquivos finais. Cada exportação é um trabalho, identificado por
/// `job`: começa em [begin], recebe uma página por vez e termina em [finish] ou
/// em [discard]. Só um trabalho por vez, e os pedidos são atendidos em ordem.
///
/// Os erros levam só um código fixo: os de [ScanPageApi], `out-of-space` ou
/// `busy`.
@HostApi()
abstract class ScanExportApi {
  /// [folder] e [prefix] seguem as regras de `DocumentCameraApi.scan`. Com
  /// [pdf], o trabalho gera um PDF; sem, um JPEG por página.
  @async
  void begin(int job, String folder, String prefix, bool pdf);

  /// Gera a próxima página em um JPEG na pasta, sem metadados. Sem o espaço
  /// dele mais [spareBytes] livres, nada é gravado.
  @async
  RenderedPage renderPage(int job, PageRecipe page, int spareBytes);

  /// Só no PDF: desenha a página recém-gerada e apaga o JPEG dela.
  @async
  void addToPdf(int job, PagePlacement placement, int spareBytes);

  /// Fecha o trabalho e devolve os caminhos: um do PDF, ou um por página, na
  /// ordem delas. Se falhar, nada fica na pasta.
  @async
  List<String> finish(int job);

  /// Apaga tudo o que o trabalho gravou. Sem trabalho, não faz nada.
  @async
  void discard(int job);
}

/// Só para o teste de integração, registrada apenas na compilação de depuração:
/// grava uma imagem como uma página da câmera, que o simulador não tem.
@HostApi()
abstract class ScannerPageTestApi {
  /// Lê [sourcePath], que está em [folder], e devolve o caminho da página
  /// gravada ali. As regras de [folder] e [prefix] são as de
  /// `DocumentCameraApi.scan`.
  String writePage(String sourcePath, String folder, String prefix);
}
