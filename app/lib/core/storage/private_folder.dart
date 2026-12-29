import '../result.dart';

/// A pasta dos dados pessoais, fora do backup do iPhone e do iCloud.
///
/// Todo dado pessoal gravado em arquivo vai aqui: o banco e, em uma subpasta,
/// os logos salvos pelo QR Code. A marca vale para tudo o que estiver dentro.
abstract interface class PrivateFolder {
  /// Caminho da pasta, já criada e com a marca conferida. Peça antes de gravar.
  /// Em um `Err`, nada pode ser gravado; uma nova chamada tenta de novo.
  ///
  /// Não guarde o caminho entre aberturas do app nem em disco: o iOS o muda em
  /// atualizações. Grave caminhos relativos a esta pasta.
  Future<Result<String>> path();
}
