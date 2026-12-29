import 'exported_file.dart';

export 'exported_file.dart';

/// O descarte dos arquivos que a exportação criou. Eles carregam o código, e o
/// código pode carregar uma senha.
abstract interface class ExportedFiles {
  /// Apaga já um arquivo que nenhum outro app recebeu.
  Future<void> discard(ExportedFile file);

  /// Para um arquivo entregue a outro app. O iOS não garante que ele já foi
  /// copiado quando a folha devolve o resultado: é apagado depois de um prazo
  /// e, se o app fechar antes, na próxima abertura.
  void discardLater(ExportedFile file);
}
