import '../../domain/scan_session.dart';

export '../../domain/scan_session.dart';

/// Uma foto pronta para entrar na sessão. O arquivo passa a ser de quem a
/// recebe, que o descarta com `PageProcessor.discard`.
final class ImportedPhoto {
  const ImportedPhoto(this.input);

  /// O caminho e o recorte automático, para `ScanSession.add`.
  final ScanInput input;

  /// Sem folha encontrada, a foto entra inteira.
  bool get sheetFound => input.corners != ScanCorners.full;

  /// O filtro com que a página entra: tratar a mesa junto pioraria a foto.
  ScanFilter get filter =>
      sheetFound ? scannerInitialFilter : ScanFilter.original;
}

/// Uma foto recusada. Não leva o nome nem o caminho do arquivo.
final class ImportRefusal {
  const ImportRefusal({required this.photoNumber, required this.failure});

  /// A posição na escolha, a partir de 1.
  final int photoNumber;

  final ScanFailure failure;
}

/// O que a importação devolve.
final class ImportResult {
  const ImportResult({
    this.photos = const [],
    this.refusals = const [],
    this.remainingAtLimit,
    this.takePhoto = false,
  });

  /// Na ordem da escolha.
  final List<ImportedPhoto> photos;

  final List<ImportRefusal> refusals;

  /// Com valor, a escolha não cabia na sessão e nenhuma foto entrou. É quantas
  /// páginas ainda cabiam.
  final int? remainingAtLimit;

  /// Na tela "Nenhuma foto entrou", a pessoa preferiu fotografar: quem abriu a
  /// importação abre a câmera.
  final bool takePhoto;
}
