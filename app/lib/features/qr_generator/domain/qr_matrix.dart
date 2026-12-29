/// Módulos de um QR Code, sem a margem.
final class QrMatrix {
  /// [modules] vai linha por linha; `true` é escuro. Um tamanho que não bate é
  /// erro de programação.
  QrMatrix({required this.size, required List<bool> modules})
    : _modules = List.unmodifiable(modules) {
    if (size <= 0 || _modules.length != size * size) {
      throw ArgumentError('A matriz precisa ter size x size módulos.');
    }
  }

  /// Módulos por lado.
  final int size;

  final List<bool> _modules;

  bool isDark(int row, int column) {
    RangeError.checkValidIndex(row, this, 'row', size);
    RangeError.checkValidIndex(column, this, 'column', size);
    return _modules[row * size + column];
  }
}
