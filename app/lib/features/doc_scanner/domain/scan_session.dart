import '../../../core/result.dart';
import 'scan_page.dart';

export 'scan_page.dart';

/// As páginas em digitalização, na ordem da tela e do arquivo exportado.
///
/// É imutável: cada operação devolve outra sessão, e a que não muda nada
/// devolve a mesma. Posição fora da lista ou `id` que não existe é erro de
/// programação. A sessão não é guardada: ao sair, ela se perde.
final class ScanSession {
  /// Uma sessão vazia, que ainda não pode ser exportada.
  const ScanSession() : this._(const [], 1);

  const ScanSession._(this.pages, this._nextId);

  /// Limite para a memória e o tempo de exportação continuarem previsíveis.
  static const maxPages = 100;

  /// Não pode ser alterada.
  final List<ScanPage> pages;

  /// Um `id` excluído não é usado de novo.
  final int _nextId;

  bool get isEmpty => pages.isEmpty;

  bool get canExport => pages.isNotEmpty;

  /// Quantas páginas ainda cabem.
  int get remainingPages => maxPages - pages.length;

  /// A página, ou `null` se ela já não está na sessão.
  ScanPage? pageById(int id) {
    for (final page in pages) {
      if (page.id == id) return page;
    }
    return null;
  }

  /// Acrescenta no fim, na ordem recebida. É tudo ou nada: se não couberem
  /// todas, nenhuma entra. Falhas: [ScanPageLimitReached].
  Result<ScanSession> add(List<ScanInput> inputs) {
    if (inputs.isEmpty) return Ok(this);
    if (inputs.length > remainingPages) {
      return const Err(ScanPageLimitReached(maxPages: maxPages));
    }
    return Ok(
      ScanSession._(
        List.unmodifiable([
          ...pages,
          for (final (i, input) in inputs.indexed)
            ScanPage(
              id: _nextId + i,
              path: input.path,
              corners: input.corners,
              automaticCorners: input.corners,
            ),
        ]),
        _nextId + inputs.length,
      ),
    );
  }

  /// Leva a página da posição [from] para a posição [to], a partir de 0.
  ScanSession move(int from, int to) {
    RangeError.checkValidIndex(from, pages, 'from');
    RangeError.checkValidIndex(to, pages, 'to');
    if (from == to) return this;
    final next = [...pages];
    next.insert(to, next.removeAt(from));
    return _with(next);
  }

  /// Gira no sentido horário. Um valor negativo gira ao contrário.
  ScanSession rotate(int id, {int quarterTurns = 1}) => _update(
    id,
    (page) =>
        page.copyWith(quarterTurns: (page.quarterTurns + quarterTurns) % 4),
  );

  ScanSession remove(int id) {
    final index = _indexOf(id);
    return _with([...pages]..removeAt(index));
  }

  /// Troca o recorte. Um [ScanCorners] é sempre válido: quem arrasta um canto
  /// usa [ScanCorners.move] e só chega aqui se o resultado for aceito.
  ScanSession crop(int id, ScanCorners corners) =>
      _update(id, (page) => page.copyWith(corners: corners));

  /// Volta ao recorte de quando a página entrou.
  ScanSession resetCrop(int id) =>
      _update(id, (page) => page.copyWith(corners: page.automaticCorners));

  /// O filtro de uma página.
  ScanSession applyFilter(int id, ScanFilter filter) =>
      _update(id, (page) => page.copyWith(filter: filter));

  /// O filtro de todas as páginas que estão na sessão. As que entrarem depois
  /// começam no original.
  ScanSession applyFilterToAll(ScanFilter filter) {
    if (pages.every((page) => page.filter == filter)) return this;
    return _with([for (final page in pages) page.copyWith(filter: filter)]);
  }

  ScanSession _update(int id, ScanPage Function(ScanPage page) change) {
    final index = _indexOf(id);
    final next = change(pages[index]);
    if (next == pages[index]) return this;
    return _with([...pages]..[index] = next);
  }

  int _indexOf(int id) {
    final index = pages.indexWhere((page) => page.id == id);
    if (index < 0) {
      throw ArgumentError.value(id, 'id', 'não está na sessão');
    }
    return index;
  }

  ScanSession _with(List<ScanPage> next) =>
      ScanSession._(List.unmodifiable(next), _nextId);
}
