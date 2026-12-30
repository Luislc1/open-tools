import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../../../core/sharing/exported_files.dart';
import '../../../../core/sharing/file_sharer.dart';
import '../../../../shared/theme/tokens.dart';
import '../../domain/pdf_file_picker.dart';
import '../../domain/pdf_losses.dart';
import '../../domain/pdf_reader.dart';
import '../../domain/pdf_writer.dart';
import 'organize_state.dart';
import 'page_thumbnails.dart';

/// O que a geração faz: o arquivo todo ou só as escolhidas.
typedef _Job = ({PagePlan plan, bool extracted});

/// A tela de organizar páginas. Os nomes dos arquivos nunca vão para log.
///
/// A escolha é guardada pelo número da página no arquivo, que não muda com a
/// ordem.
class OrganizeViewModel extends ChangeNotifier {
  OrganizeViewModel({
    required this._picker,
    required this._reader,
    required this._writer,
    required this._sharer,
    required this._files,
    this._sharedFileGrace = const Duration(minutes: 10),
    this._now = DateTime.now,
  });

  /// Antes disso, nenhum andamento aparece.
  static const progressDelay = Duration(milliseconds: 300);

  final PdfFilePicker _picker;
  final PdfReader _reader;
  final PdfWriter _writer;
  final FileSharer _sharer;
  final ExportedFiles _files;

  /// Quanto [ExportedFiles.discardLater] mantém um arquivo entregue.
  final Duration _sharedFileGrace;
  final DateTime Function() _now;

  PdfSource? _source;
  PagePlan? _plan;
  PageThumbnails? _thumbnails;

  /// A cópia que está sendo lida.
  PickedFile? _pending;
  OrganizeRefusal? _refusal;
  bool _onlyFirst = false;

  final _selected = <int>{};
  int _selectionRevision = 0;

  /// O que o arquivo perde quando páginas ficam de fora.
  Set<PdfFeature> _lossesOnRemoval = const {};

  OrganizeState _state = const OrganizeEditing();
  String _name = '';
  _Job? _job;

  /// O nome digitado vale para a nova tentativa de gerar o mesmo PDF.
  bool _keepName = false;
  bool _disposed = false;

  PdfCancellation? _pickCancellation;
  PdfCancellation? _cancellation;

  /// A geração em andamento. A cópia só é apagada depois dela.
  Future<void> _generation = Future.value();

  Timer? _slow;
  Timer? _done;

  /// Até quando o arquivo entregue fica no aparelho.
  DateTime? _expiresAt;

  OrganizeState get state => _state;
  PdfSource? get source => _source;
  PageThumbnails? get thumbnails => _thumbnails;

  /// As páginas do arquivo novo, na ordem da tela.
  List<PlannedPage> get pages => _plan?.pages ?? const [];
  bool get canUndo => _plan?.canUndo ?? false;

  bool isSelected(int number) => _selected.contains(number);
  int get selectedCount => _selected.length;
  bool get allSelected =>
      _selected.isNotEmpty && _selected.length == pages.length;

  /// Muda a cada mudança na escolha.
  int get selectionRevision => _selectionRevision;

  /// O nome do arquivo que ainda está sendo lido.
  String? get pendingName => _pending?.name;
  OrganizeRefusal? get refusal => _refusal;

  /// Se vieram mais arquivos e só o primeiro foi usado.
  bool get onlyFirst => _onlyFirst;

  /// O nome do arquivo, como está no campo, sem a extensão.
  String get name => _name;

  /// O que o arquivo novo perde, contando que Extrair deixaria de fora as
  /// páginas não escolhidas.
  Set<PdfFeature> get losses {
    final source = _source;
    final plan = _plan;
    if (source == null || plan == null) return const {};
    final partial = _selected.isNotEmpty && !allSelected;
    return partial ? _lossesOnRemoval : lossesOnOrganize(source, plan);
  }

  /// As posições das escolhidas, em ordem.
  List<int> _positions() => [
    for (final (i, page) in pages.indexed)
      if (_selected.contains(page.number)) i,
  ];

  int _indexOf(int number) => pages.indexWhere((page) => page.number == number);

  Future<void> choose() async {
    if (_disposed || _state is! OrganizeEditing) return;
    final cancellation = _pickCancellation = PdfCancellation();
    _refusal = null;
    _onlyFirst = false;
    _set(const OrganizeAdding());

    PdfProcessing? copying;
    var copyVisible = false;
    final result = await _picker.pickPdfs(
      cancellation: cancellation,
      onProgress: (progress) {
        if (progress is! PdfProcessing || _state is! OrganizeAdding) return;
        copying = progress;
        if (copyVisible) {
          _set(OrganizeAdding(copying: copying));
        } else {
          _slow ??= Timer(progressDelay, () {
            copyVisible = true;
            _set(OrganizeAdding(copying: copying));
          });
        }
      },
    );
    _stopSlow();

    switch (result) {
      case Ok(:final value):
        if (_disposed) return _picker.discard(value);
        if (value.isEmpty) return _set(const OrganizeEditing());
        final [first, ...others] = value;
        if (others.isNotEmpty) unawaited(_picker.discard(others));
        await _read(first, onlyFirst: others.isNotEmpty);
      case Err(:final failure):
        _set(
          failure is PdfCancelled
              ? const OrganizeEditing()
              : OrganizeEditing(failure: failure as PdfFailure),
        );
    }
  }

  void cancelChoosing() {
    if (_state is OrganizeAdding) _pickCancellation?.cancel();
  }

  /// O arquivo atual só sai se o novo der para usar.
  Future<void> _read(PickedFile file, {required bool onlyFirst}) async {
    _pending = file;
    _set(const OrganizeAdding());
    _slow = Timer(progressDelay, () => _set(const OrganizeAdding(slow: true)));
    final result = await _reader.read(file);
    // Quem apaga a cópia é o [dispose].
    if (_disposed) return;
    _stopSlow();
    _pending = null;
    _onlyFirst = onlyFirst;
    switch (result) {
      case Ok(:final value):
        final old = _source?.file;
        _thumbnails?.dispose();
        _thumbnails = PageThumbnails(_reader, value);
        _source = value;
        final plan = _plan = PagePlan(value.pageCount);
        // Com uma página só, não há o que deixar de fora.
        _lossesOnRemoval = switch (value.pageCount > 1
            ? plan.remove({0})
            : null) {
          Ok(value: final smaller) => lossesOnOrganize(value, smaller),
          _ => lossesOnOrganize(value, plan),
        };
        _selected.clear();
        _selectionRevision++;
        _job = null;
        _keepName = false;
        if (old != null) unawaited(_picker.discard([old]));
        _set(const OrganizeEditing());
      case Err(:final failure):
        _refusal = (name: file.name, failure: failure as PdfFailure);
        unawaited(_picker.discard([file]));
        _set(const OrganizeEditing());
    }
  }

  void dismissRefusal() {
    if (_refusal == null) return;
    _refusal = null;
    notifyListeners();
  }

  /// As páginas só mudam com o arquivo lido e fora da geração.
  bool get _canEdit => !_disposed && _state is OrganizeEditing && _plan != null;

  /// Uma falha anterior não vale para o que mudou.
  void _changed() {
    _job = null;
    _keepName = false;
    _state = const OrganizeEditing();
    notifyListeners();
  }

  void toggle(int number) {
    if (!_canEdit || _indexOf(number) < 0) return;
    if (!_selected.remove(number)) _selected.add(number);
    _selectionRevision++;
    _changed();
  }

  void clearSelection() {
    if (!_canEdit || _selected.isEmpty) return;
    _selected.clear();
    _selectionRevision++;
    _changed();
  }

  bool _apply(PagePlan next) {
    if (identical(next, _plan)) return false;
    _plan = next;
    _changed();
    return true;
  }

  /// Leva a página [number] para a posição [to]. Se a ordem mudou.
  bool movePage(int number, int to) {
    final from = _indexOf(number);
    if (!_canEdit || from < 0 || to < 0 || to >= pages.length) return false;
    return _apply(_plan!.move(from, to));
  }

  /// Se as escolhidas estão juntas. Só assim andam num passo só.
  bool get selectionIsBlock {
    final positions = _positions();
    return positions.isNotEmpty &&
        positions.last - positions.first == positions.length - 1;
  }

  /// [delta] é -1 para antes e 1 para depois.
  bool canMoveSelection(int delta) {
    if (!selectionIsBlock) return false;
    final positions = _positions();
    return delta < 0 ? positions.first > 0 : positions.last < pages.length - 1;
  }

  /// Anda com o bloco escolhido uma posição, e isso é um passo só.
  bool moveSelection(int delta) {
    if (!_canEdit || !canMoveSelection(delta)) return false;
    final positions = _positions();
    final (first, last) = (positions.first, positions.last);
    // Quem muda de lugar é a vizinha, que passa para o outro lado do bloco.
    return _apply(
      delta < 0 ? _plan!.move(first - 1, last) : _plan!.move(last + 1, first),
    );
  }

  /// [quarterTurns] é 1 para a direita e -1 para a esquerda.
  bool rotateSelection(int quarterTurns) =>
      _canEdit &&
      _apply(_plan!.rotate(_positions().toSet(), quarterTurns: quarterTurns));

  bool rotatePage(int number, int quarterTurns) {
    final at = _indexOf(number);
    if (!_canEdit || at < 0) return false;
    return _apply(_plan!.rotate({at}, quarterTurns: quarterTurns));
  }

  /// Quantas saíram. Nenhuma, se fossem todas.
  int removeSelection() => _remove(_positions().toSet());

  bool removePage(int number) {
    final at = _indexOf(number);
    return at >= 0 && _remove({at}) == 1;
  }

  int _remove(Set<int> positions) {
    if (!_canEdit || positions.isEmpty) return 0;
    final result = _plan!.remove(positions);
    if (result is! Ok<PagePlan>) return 0;
    final numbers = [for (final at in positions) pages[at].number];
    final before = _selected.length;
    _selected.removeAll(numbers);
    if (_selected.length != before) _selectionRevision++;
    _apply(result.value);
    return numbers.length;
  }

  /// Volta um passo: ordem, giro ou exclusão.
  bool undo() => _canEdit && _apply(_plan!.undo());

  /// O PDF com as páginas como estão na tela.
  Future<void> generate() async {
    if (!_canEdit) return;
    await _start((plan: _plan!, extracted: false));
  }

  /// Um PDF só com as escolhidas. A tela fica como estava.
  Future<void> extract() async {
    if (!_canEdit) return;
    final result = _plan!.extract(_positions().toSet());
    if (result case Ok(:final value)) {
      await _start((plan: value, extracted: true));
    }
  }

  /// Gera de novo o que falhou, com o mesmo nome.
  Future<void> retry() async {
    final job = _job;
    if (!_canEdit || job == null) return;
    await _start(job);
  }

  Future<void> _start(_Job job) {
    _job = job;
    if (!_keepName) _name = _suggestedName(job);
    return _generation = _generate();
  }

  /// Corta o começo, e não o sufixo, quando o nome não cabe inteiro.
  String _suggestedName(_Job job) {
    final suffix = job.extracted ? _extractSuffix(job.plan) : '-organizado';
    var base = pdfBaseName(_source!.name);
    while (base.isNotEmpty && pdfBaseName('$base$suffix') != '$base$suffix') {
      base = String.fromCharCodes(base.runes.toList()..removeLast());
    }
    return '$base$suffix';
  }

  static String _extractSuffix(PagePlan plan) {
    final numbers = [for (final page in plan.pages) page.number];
    if (numbers.length == 1) return '-paginas-${numbers.single}';
    for (var i = 1; i < numbers.length; i++) {
      if (numbers[i] != numbers[i - 1] + 1) return '-paginas-escolhidas';
    }
    return '-paginas-${numbers.first}-${numbers.last}';
  }

  void cancelGeneration() {
    final state = _state;
    if (state is! OrganizeRunning || state.cancelling) return;
    _cancellation?.cancel();
    _set(
      OrganizeRunning(
        visible: state.visible,
        progress: state.progress,
        cancelling: true,
      ),
    );
  }

  /// Gera o PDF. Com [thenShare], abre a folha em seguida.
  Future<void> _generate({bool thenShare = false}) async {
    final source = _source!;
    final job = _job!;
    final cancellation = _cancellation = PdfCancellation();
    _expiresAt = null;
    _set(const OrganizeRunning());
    _slow = Timer(progressDelay, () {
      final state = _state;
      if (state is! OrganizeRunning) return;
      _set(
        OrganizeRunning(
          visible: true,
          progress: state.progress,
          cancelling: state.cancelling,
        ),
      );
    });

    final result = await _writer.organize(
      source,
      job.plan,
      name: _name,
      cancellation: cancellation,
      onProgress: (progress) {
        final state = _state;
        if (state is! OrganizeRunning || state.cancelling) return;
        _set(OrganizeRunning(visible: state.visible, progress: progress));
      },
    );
    _stopSlow();

    switch (result) {
      case Ok(:final value):
        if (_disposed) return _files.discard(value.path);
        _set(
          OrganizeReady(
            output: value,
            pageCount: job.plan.pages.length,
            extracted: job.extracted,
          ),
        );
        unawaited(_readSize(value));
        if (thenShare) unawaited(share());
      case Err(:final failure):
        _set(
          failure is PdfCancelled
              ? const OrganizeEditing()
              : OrganizeEditing(
                  failure: failure as PdfFailure,
                  whileGenerating: true,
                ),
        );
    }
  }

  /// Sem o tamanho, a tela mostra só as páginas.
  Future<void> _readSize(PdfOutput output) async {
    final result = await _reader.read(
      PickedFile(path: output.path, name: output.name),
    );
    final state = _state;
    if (state is! OrganizeReady || state.output != output) return;
    if (result case Ok(:final value)) {
      _set(
        state.copyWith(
          sizeInBytes: value.sizeInBytes,
          shareFailure: state.shareFailure,
        ),
      );
    }
  }

  void rename(String name) {
    if (name == _name || _state is! OrganizeReady) return;
    _name = name;
    notifyListeners();
  }

  Future<void> share() async {
    final ready = _state;
    if (_disposed ||
        ready is! OrganizeReady ||
        ready.share != OrganizeShare.idle ||
        _name.trim().isEmpty) {
      return;
    }
    final path = ready.output.path;
    if (_expiresAt case final expiresAt?) {
      // O prazo passou e o arquivo já pode ter saído: gera de novo.
      if (!_now().isBefore(expiresAt)) {
        _keepName = true;
        return _generation = _generate(thenShare: true);
      }
      // Ainda existe: renova o prazo para não sair com a folha aberta.
      _keep(path);
    }
    _set(ready.copyWith(share: OrganizeShare.sharing));

    Result<ShareOutcome>? shared;
    try {
      shared = await _sharer.share([
        SharedFile(
          path: path,
          mimeType: 'application/pdf',
          name: pdfFileName(_name),
        ),
      ]);
    } finally {
      final current = _state;
      final state = current is OrganizeReady ? current : ready;
      switch (shared) {
        case Ok(value: ShareOutcome.completed):
          _keep(path);
          _set(state.copyWith(share: OrganizeShare.done));
          if (!_disposed) {
            _done = Timer(AppMotion.doneHold, () {
              final state = _state;
              if (state is OrganizeReady) {
                _set(state.copyWith(share: OrganizeShare.idle));
              }
            });
          }
        case Ok(value: ShareOutcome.cancelled):
          _set(state.copyWith(share: OrganizeShare.idle));
          // O arquivo fica para outra tentativa; sem a tela, sai agora.
          if (_disposed) await _files.discard(path);
        case Err(:final failure):
          _set(
            state.copyWith(
              share: OrganizeShare.idle,
              shareFailure: failure as FileShareFailure,
            ),
          );
          if (_disposed) await _files.discard(path);
        case null:
          _set(
            state.copyWith(
              share: OrganizeShare.idle,
              shareFailure: const SharingUnavailable(),
            ),
          );
          if (_disposed) await _files.discard(path);
      }
    }
  }

  void _keep(String path) {
    _files.discardLater(path);
    _expiresAt = _now().add(_sharedFileGrace);
  }

  /// Volta da tela "Pronto": o arquivo criado sai, e as páginas ficam.
  void backToPages() {
    final state = _state;
    if (state is! OrganizeReady || state.share == OrganizeShare.sharing) return;
    _done?.cancel();
    unawaited(_files.discard(state.output.path));
    _expiresAt = null;
    _keepName = false;
    _job = null;
    _set(const OrganizeEditing());
  }

  void _stopSlow() {
    _slow?.cancel();
    _slow = null;
  }

  void _set(OrganizeState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopSlow();
    _done?.cancel();
    _pickCancellation?.cancel();
    _cancellation?.cancel();
    // Com a folha aberta, o arquivo está em uso: quem cuida é [share].
    if (_state case OrganizeReady(:final output, :final share)
        when share != OrganizeShare.sharing) {
      unawaited(_files.discard(output.path));
    }
    _thumbnails?.dispose();
    final copies = [?_source?.file, ?_pending];
    if (copies.isNotEmpty) {
      unawaited(_generation.whenComplete(() => _picker.discard(copies)));
    }
    super.dispose();
  }
}
