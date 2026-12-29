/// O descarte dos arquivos temporários que o app gerou para entregar. Eles
/// levam conteúdo da pessoa: o código, que pode carregar uma senha, ou um
/// documento.
abstract interface class ExportedFiles {
  /// Apaga já um arquivo que nenhum outro app recebeu. Um arquivo que já passou
  /// por [discardLater] continua até o prazo.
  Future<void> discard(String path);

  /// Para um arquivo entregue a outro app. O iOS não garante que ele já foi
  /// copiado quando a folha devolve o resultado: é apagado depois de um prazo
  /// e, se o app fechar antes, na próxima abertura.
  void discardLater(String path);
}
