import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../../../core/result.dart';
import '../../../../core/sharing/exported_files.dart';
import '../../../../core/sharing/file_sharer.dart';
import '../../../../shared/theme/tokens.dart';
import '../../domain/pdf_file_picker.dart';
import '../../domain/pdf_losses.dart';
import '../../domain/pdf_reader.dart';
import '../../domain/pdf_writer.dart';
import 'merge_state.dart';

/// A tela de unir PDFs. Os nomes dos arquivos nunca vão para log.
class MergeViewModel extends ChangeNotifier {
  MergeViewModel({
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

  static const minFiles = 2;
  static const _thumbnailSide = 156;

  final PdfFilePicker _picker;
  final PdfReader _reader;
  final PdfWriter _writer;
  final FileSharer _sharer;
  final ExportedFiles _files;

  /// Quanto [ExportedFiles.discardLater] mantém um arquivo entregue.
  final Duration _sharedFileGrace;
  final DateTime Function() _now;

  final _items = <MergeItem>[];
  final _refusals = <MergeRefusal>[];
  MergeState _state = const MergeEditing();
  String _name = '';

  /// O nome digitado vale para a nova tentativa de gerar o mesmo PDF.
  bool _keepName = false;
  int _nextId = 0;
  bool _disposed = false;

  PdfCancellation? _pickCancellation;
  PdfCancellation? _cancellation;

  /// A geração em andamento. As cópias só são apagadas depois dela.
  Future<void> _generation = Future.value();

  Timer? _slow;
  Timer? _done;

  /// Até quando o arquivo entregue fica no aparelho.
  DateTime? _expiresAt;

  List<MergeItem> get items => List.unmodifiable(_items);
  List<MergeRefusal> get refusals => List.unmodifiable(_refusals);
  MergeState get state => _state;

  /// O nome do arquivo gerado, sem a extensão, como está no campo.
  String get name => _name;

  bool get canMerge =>
      _items.length >= minFiles && _items.every((item) => item.source != null);

  List<PdfSource> get _sources => [for (final item in _items) ?item.source];

  /// O que o arquivo novo perde, só do que está na lista.
  Set<PdfFeature> get losses => lossesOnMerge(_sources);

  /// Tamanho das origens, para dizer quanto espaço liberar.
  int get totalBytes =>
      _sources.fold(0, (total, source) => total + source.sizeInBytes);

  Future<void> addFiles() async {
    if (_disposed || _state is! MergeEditing) return;
    final cancellation = _pickCancellation = PdfCancellation();
    _refusals.clear();
    _keepName = false;
    _set(const MergeAdding());

    PdfProcessing? copying;
    var copyVisible = false;
    final result = await _picker.pickPdfs(
      cancellation: cancellation,
      onProgress: (progress) {
        if (progress is! PdfProcessing || _state is! MergeAdding) return;
        copying = progress;
        if (copyVisible) {
          _set(MergeAdding(copying: copying));
        } else {
          _slow ??= Timer(progressDelay, () {
            copyVisible = true;
            _set(MergeAdding(copying: copying));
          });
        }
      },
    );
    _stopSlow();

    switch (result) {
      case Ok(:final value):
        if (_disposed) return _picker.discard(value);
        await _read(value);
      case Err(:final failure):
        _set(
          failure is PdfCancelled
              ? const MergeEditing()
              : MergeEditing(failure: failure as PdfFailure),
        );
    }
  }

  void cancelAdding() {
    if (_state is MergeAdding) _pickCancellation?.cancel();
  }

  /// Um arquivo por vez: a recusa de um não afeta os outros.
  Future<void> _read(List<PickedFile> files) async {
    if (files.isEmpty) return _set(const MergeEditing());
    final added = [
      for (final file in files) MergeItem(id: _nextId++, file: file),
    ];
    _items.addAll(added);
    _set(const MergeAdding());
    _slow = Timer(progressDelay, () => _set(const MergeAdding(slow: true)));

    for (final item in added) {
      // Tirado da lista enquanto esperava.
      if (!_items.any((other) => other.id == item.id)) continue;
      final result = await _reader.read(item.file);
      if (_disposed) return;
      final index = _items.indexWhere((other) => other.id == item.id);
      if (index < 0) continue;
      switch (result) {
        case Ok(:final value):
          _items[index] = _items[index].copyWith(source: value);
        case Err(:final failure):
          _items.removeAt(index);
          _refusals.add((name: item.name, failure: failure as PdfFailure));
          unawaited(_picker.discard([item.file]));
      }
      notifyListeners();
    }
    _stopSlow();
    _set(const MergeEditing());
    unawaited(_loadThumbnails(added));
  }

  Future<void> _loadThumbnails(List<MergeItem> added) async {
    for (final item in added) {
      final source = _find(item.id)?.source;
      if (source == null) continue;
      final result = await _reader.thumbnail(
        source,
        pageNumber: 1,
        maxSide: _thumbnailSide,
      );
      if (_disposed) return;
      final index = _items.indexWhere((other) => other.id == item.id);
      // Sem miniatura, a linha fica com o ícone.
      if (index < 0 || result is! Ok<Uint8List>) continue;
      _items[index] = _items[index].copyWith(thumbnail: result.value);
      notifyListeners();
    }
  }

  MergeItem? _find(int id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// A lista só muda fora da geração.
  bool get _canEdit => _state is MergeEditing || _state is MergeAdding;

  /// Leva o arquivo da posição [from] para a posição [to].
  /// Se a ordem mudou.
  bool move(int from, int to) {
    if (_disposed || !_canEdit || from == to) return false;
    if (to < 0 || to >= _items.length) return false;
    _items.insert(to, _items.removeAt(from));
    _listChanged();
    return true;
  }

  /// Se o arquivo saiu.
  bool remove(int id) {
    final item = _find(id);
    if (_disposed || !_canEdit || item == null) return false;
    _items.remove(item);
    _evictThumbnail(item);
    unawaited(_picker.discard([item.file]));
    _listChanged();
    return true;
  }

  /// A página decodificada não fica na memória.
  void _evictThumbnail(MergeItem item) {
    if (item.thumbnail case final bytes?) {
      PaintingBinding.instance.imageCache.evict(MemoryImage(bytes));
    }
  }

  /// Uma falha anterior não vale para a lista nova.
  void _listChanged() {
    _keepName = false;
    if (_state is MergeEditing) _state = const MergeEditing();
    notifyListeners();
  }

  void dismissRefusals() {
    if (_refusals.isEmpty) return;
    _refusals.clear();
    notifyListeners();
  }

  Future<void> merge() async {
    if (_disposed || _state is! MergeEditing || !canMerge) return;
    if (!_keepName) _name = _suggestedName(_items.first.name);
    await (_generation = _generate());
  }

  /// Corta o começo, e não o sufixo, quando o nome não cabe inteiro.
  static String _suggestedName(String first) {
    const suffix = '-unido';
    var base = pdfBaseName(first);
    while (base.isNotEmpty && pdfBaseName('$base$suffix') != '$base$suffix') {
      base = String.fromCharCodes(base.runes.toList()..removeLast());
    }
    return '$base$suffix';
  }

  void cancelMerge() {
    final state = _state;
    if (state is! MergeRunning || state.cancelling) return;
    _cancellation?.cancel();
    _set(
      MergeRunning(
        visible: state.visible,
        progress: state.progress,
        cancelling: true,
      ),
    );
  }

  /// Gera o PDF. Com [thenShare], abre a folha em seguida.
  Future<void> _generate({bool thenShare = false}) async {
    final sources = _sources;
    final cancellation = _cancellation = PdfCancellation();
    _expiresAt = null;
    _set(const MergeRunning());
    _slow = Timer(progressDelay, () {
      final state = _state;
      if (state is! MergeRunning) return;
      _set(
        MergeRunning(
          visible: true,
          progress: state.progress,
          cancelling: state.cancelling,
        ),
      );
    });

    final result = await _writer.merge(
      sources,
      name: _name,
      cancellation: cancellation,
      onProgress: (progress) {
        final state = _state;
        if (state is! MergeRunning || state.cancelling) return;
        _set(MergeRunning(visible: state.visible, progress: progress));
      },
    );
    _stopSlow();

    switch (result) {
      case Ok(:final value):
        if (_disposed) return _files.discard(value.path);
        _set(
          MergeReady(
            output: value,
            pageCount: sources.fold(0, (sum, s) => sum + s.pageCount),
          ),
        );
        unawaited(_readSize(value));
        if (thenShare) unawaited(share());
      case Err(:final failure):
        _set(
          failure is PdfCancelled
              ? const MergeEditing()
              : MergeEditing(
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
    if (state is! MergeReady || state.output != output) return;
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
    if (name == _name) return;
    _name = name;
    notifyListeners();
  }

  Future<void> share() async {
    final ready = _state;
    if (_disposed ||
        ready is! MergeReady ||
        ready.share != MergeShare.idle ||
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
    _set(ready.copyWith(share: MergeShare.sharing));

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
      final state = current is MergeReady ? current : ready;
      switch (shared) {
        case Ok(value: ShareOutcome.completed):
          _keep(path);
          _set(state.copyWith(share: MergeShare.done));
          if (!_disposed) {
            _done = Timer(AppMotion.doneHold, () {
              final state = _state;
              if (state is MergeReady) {
                _set(state.copyWith(share: MergeShare.idle));
              }
            });
          }
        case Ok(value: ShareOutcome.cancelled):
          _set(state.copyWith(share: MergeShare.idle));
          // O arquivo fica para outra tentativa; sem a tela, sai agora.
          if (_disposed) await _files.discard(path);
        case Err(:final failure):
          _set(
            state.copyWith(
              share: MergeShare.idle,
              shareFailure: failure as FileShareFailure,
            ),
          );
          if (_disposed) await _files.discard(path);
        case null:
          _set(
            state.copyWith(
              share: MergeShare.idle,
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

  /// Volta da tela "Pronto": o arquivo criado sai, e a lista fica.
  void backToList() {
    final state = _state;
    if (state is! MergeReady || state.share == MergeShare.sharing) return;
    _done?.cancel();
    unawaited(_files.discard(state.output.path));
    _expiresAt = null;
    _keepName = false;
    _set(const MergeEditing());
  }

  void _stopSlow() {
    _slow?.cancel();
    _slow = null;
  }

  void _set(MergeState state) {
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
    if (_state case MergeReady(:final output, :final share)
        when share != MergeShare.sharing) {
      unawaited(_files.discard(output.path));
    }
    _items.forEach(_evictThumbnail);
    final copies = [for (final item in _items) item.file];
    if (copies.isNotEmpty) {
      unawaited(_generation.whenComplete(() => _picker.discard(copies)));
    }
    super.dispose();
  }
}
