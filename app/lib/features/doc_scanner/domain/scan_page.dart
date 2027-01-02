import 'scan_corners.dart';

export 'scan_corners.dart';

/// Como a página fica mais legível. O arquivo de trabalho não muda: o filtro é
/// aplicado na prévia e na exportação.
///
/// A ordem é a da tela. Todos, menos o original, tiram a sombra do papel.
enum ScanFilter { original, vivid, lighten, grayscale, blackAndWhite }

/// O filtro com que entram as páginas da câmera e as fotos em que a folha foi
/// encontrada. Sem folha, a foto entra no original.
const scannerInitialFilter = ScanFilter.vivid;

/// Uma foto que vai entrar na sessão, da câmera, da galeria ou dos arquivos.
final class ScanInput {
  const ScanInput(this.path, {this.corners = ScanCorners.full});

  /// Arquivo de trabalho, na pasta temporária do app. Não vai para log.
  final String path;

  /// O recorte automático, se algum foi encontrado.
  final ScanCorners corners;
}

/// Uma página da sessão. Para gerar o resultado, o recorte vem primeiro, depois
/// o giro e o filtro.
final class ScanPage {
  const ScanPage({
    required this.id,
    required this.path,
    this.corners = ScanCorners.full,
    this.automaticCorners = ScanCorners.full,
    this.quarterTurns = 0,
    this.filter = ScanFilter.original,
  }) : assert(quarterTurns >= 0 && quarterTurns < 4);

  /// Identifica a página enquanto a sessão existir, mesmo que ela mude de
  /// lugar. Quem a define é a `ScanSession`.
  final int id;

  /// Arquivo de trabalho com a foto inteira. Não vai para log.
  final String path;

  /// O recorte atual, relativo à foto antes do giro.
  final ScanCorners corners;

  /// O recorte de quando a página entrou, para voltar a ele.
  final ScanCorners automaticCorners;

  /// Giros de 90 graus no sentido horário.
  final int quarterTurns;

  final ScanFilter filter;

  int get degrees => quarterTurns * 90;

  ScanPage copyWith({
    ScanCorners? corners,
    int? quarterTurns,
    ScanFilter? filter,
  }) => ScanPage(
    id: id,
    path: path,
    corners: corners ?? this.corners,
    automaticCorners: automaticCorners,
    quarterTurns: quarterTurns ?? this.quarterTurns,
    filter: filter ?? this.filter,
  );

  @override
  bool operator ==(Object other) =>
      other is ScanPage &&
      other.id == id &&
      other.path == path &&
      other.corners == corners &&
      other.automaticCorners == automaticCorners &&
      other.quarterTurns == quarterTurns &&
      other.filter == filter;

  @override
  int get hashCode =>
      Object.hash(id, path, corners, automaticCorners, quarterTurns, filter);
}
