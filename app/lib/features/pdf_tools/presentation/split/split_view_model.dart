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
import 'split_state.dart';

/// A tela de dividir um PDF. Os nomes dos arquivos nunca vão para log.
class SplitViewModel extends ChangeNotifier {
  SplitViewModel({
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

  /// Acima disso, a tela avisa que pode demorar.
  static const manyParts = 300;

  static const _thumbnailSide = 156;

  final PdfFilePicker _picker;
  final PdfReader _reader;
  final PdfWriter _writer;
  final FileSharer _sharer;
  final ExportedFiles _files;

  /// Quanto [ExportedFiles.discardLater] mantém um arquivo entregue.
  final Duration _sharedFileGrace;
  final DateTime Function() _now;

  PdfSource? _source;

  /// A cópia que está sendo lida.
  PickedFile? _pending;
  Uint8List? _thumbnail;
  SplitRefusal? _refusal;
  bool _onlyFirst = false;

  SplitMode _mode = SplitMode.ranges;
  String _ranges = '';
  bool _showRangeError = false;

  /// O que [_ranges] e [_mode] dão no arquivo atual.
  Result<SplitPlan>? _planned;

  SplitState _state = const SplitEditing();
  String _name = '';

  /// O nome digitado vale para a nova tentativa de gerar os mesmos PDFs.
  bool _keepName = false;
  bool _disposed = false;

  /// Os nomes de [plan] com o começo [_namesStart].
  List<String> _names = const [];
  String? _namesStart;
  SplitPlan? _namesPlan;

  PdfCancellation? _pickCancellation;
  PdfCancellation? _cancellation;

  /// A geração em andamento. A cópia só é apagada depois dela.
  Future<void> _generation = Future.value();

  Timer? _slow;
  Timer? _done;

  /// Até quando os arquivos entregues ficam no aparelho.
  DateTime? _expiresAt;

  SplitState get state => _state;
  PdfSource? get source => _source;

  /// O nome do arquivo que ainda está sendo lido.
  String? get pendingName => _pending?.name;
  Uint8List? get thumbnail => _thumbnail;
  SplitRefusal? get refusal => _refusal;

  /// Se vieram mais arquivos e só o primeiro foi usado.
  bool get onlyFirst => _onlyFirst;

  SplitMode get mode => _mode;
  String get ranges => _ranges;

  /// Sem valor com o texto errado ou sem arquivo.
  SplitPlan? get plan => switch (_planned) {
    Ok(:final value) => value,
    _ => null,
  };

  /// O erro do intervalo, só depois que a pessoa sai do campo.
  PageRangeFailure? get rangeFailure => switch (_planned) {
    Err(:final failure) when _showRangeError => failure as PageRangeFailure,
    _ => null,
  };

  /// O começo do nome dos arquivos, como está no campo.
  String get name => _name;

  /// Os nomes que os arquivos têm, ou vão ter.
  List<String> get fileNames {
    final plan = this.plan;
    if (plan == null) return const [];
    final start = _keepName || _state is SplitReady
        ? _name
        : _suggestedName(_source!.name);
    if (start != _namesStart || !identical(plan, _namesPlan)) {
      _namesStart = start;
      _namesPlan = plan;
      _names = plan.fileNames(start);
    }
    return _names;
  }

  /// O que os arquivos novos perdem. Sem plano, só o que se perde em qualquer
  /// divisão.
  Set<PdfFeature> get losses {
    final source = _source;
    if (source == null) return const {};
    return lossesOnSplit(source, plan ?? _wholeDocument(source.pageCount));
  }

  static SplitPlan _wholeDocument(int pageCount) => (SplitPlan.byRanges(
    '1-$pageCount',
    pageCount: pageCount,
  ) as Ok<SplitPlan>).value;

  /// Sem o que mais o nome perderia ao ser limpo de novo, para o campo bater
  /// com o arquivo entregue.
  static String _suggestedName(String fileName) {
    var base = pdfBaseName(fileName);
    while (pdfBaseName(base) != base) {
      base = pdfBaseName(base);
    }
    return base;
  }

  Future<void> choose() async {
    if (_disposed || _state is! SplitEditing) return;
    final cancellation = _pickCancellation = PdfCancellation();
    _refusal = null;
    _onlyFirst = false;
    _set(const SplitAdding());

    PdfProcessing? copying;
    var copyVisible = false;
    final result = await _picker.pickPdfs(
      cancellation: cancellation,
      onProgress: (progress) {
        if (progress is! PdfProcessing || _state is! SplitAdding) return;
        copying = progress;
        if (copyVisible) {
          _set(SplitAdding(copying: copying));
        } else {
          _slow ??= Timer(progressDelay, () {
            copyVisible = true;
            _set(SplitAdding(copying: copying));
          });
        }
      },
    );
    _stopSlow();

    switch (result) {
      case Ok(:final value):
        if (_disposed) return _picker.discard(value);
        if (value.isEmpty) return _set(const SplitEditing());
        final [first, ...others] = value;
        if (others.isNotEmpty) unawaited(_picker.discard(others));
        await _read(first, onlyFirst: others.isNotEmpty);
      case Err(:final failure):
        _set(
          failure is PdfCancelled
              ? const SplitEditing()
              : SplitEditing(failure: failure as PdfFailure),
        );
    }
  }

  void cancelChoosing() {
    if (_state is SplitAdding) _pickCancellation?.cancel();
  }

  /// O arquivo atual só sai se o novo der para usar.
  Future<void> _read(PickedFile file, {required bool onlyFirst}) async {
    _pending = file;
    _set(const SplitAdding());
    _slow = Timer(progressDelay, () => _set(const SplitAdding(slow: true)));
    final result = await _reader.read(file);
    // Quem apaga a cópia é o [dispose].
    if (_disposed) return;
    _stopSlow();
    _pending = null;
    switch (result) {
      case Ok(:final value):
        final old = _source?.file;
        _evictThumbnail();
        _thumbnail = null;
        _source = value;
        _onlyFirst = onlyFirst;
        _ranges = '';
        _showRangeError = false;
        _replan();
        if (old != null) unawaited(_picker.discard([old]));
        _set(const SplitEditing());
        unawaited(_loadThumbnail(value));
      case Err(:final failure):
        _refusal = (name: file.name, failure: failure as PdfFailure);
        unawaited(_picker.discard([file]));
        _set(const SplitEditing());
    }
  }

  Future<void> _loadThumbnail(PdfSource source) async {
    final result = await _reader.thumbnail(
      source,
      pageNumber: 1,
      maxSide: _thumbnailSide,
    );
    // Sem miniatura, fica o ícone.
    if (_disposed || !identical(_source, source) || result is! Ok<Uint8List>) {
      return;
    }
    _thumbnail = result.value;
    notifyListeners();
  }

  /// A página decodificada não fica na memória.
  void _evictThumbnail() {
    if (_thumbnail case final bytes?) {
      PaintingBinding.instance.imageCache.evict(MemoryImage(bytes));
    }
  }

  void dismissRefusal() {
    if (_refusal == null) return;
    _refusal = null;
    notifyListeners();
  }

  /// O modo e o texto só mudam fora da geração.
  bool get _canEdit => _state is SplitEditing || _state is SplitAdding;

  void setMode(SplitMode mode) {
    if (_disposed || !_canEdit || mode == _mode) return;
    _mode = mode;
    _planChanged();
  }

  void setRanges(String ranges) {
    if (_disposed || !_canEdit || ranges == _ranges) return;
    _ranges = ranges;
    _planChanged();
  }

  /// A pessoa saiu do campo: o erro passa a aparecer. Se apareceu agora.
  bool leaveRanges() {
    if (_disposed || !_canEdit || _planned is! Err<SplitPlan>) return false;
    _showRangeError = true;
    notifyListeners();
    return true;
  }

  /// Uma falha anterior não vale para o plano novo.
  void _planChanged() {
    _replan();
    if (_state is SplitEditing) _state = const SplitEditing();
    notifyListeners();
  }

  void _replan() {
    _keepName = false;
    final source = _source;
    _planned = source == null
        ? null
        : switch (_mode) {
            SplitMode.everyPage => Ok(SplitPlan.everyPage(source.pageCount)),
            SplitMode.ranges => SplitPlan.byRanges(
              _ranges,
              pageCount: source.pageCount,
            ),
          };
    if (_planned is Ok<SplitPlan>) _showRangeError = false;
  }

  Future<void> split() async {
    if (_disposed || _state is! SplitEditing || plan == null) return;
    if (!_keepName) _name = _suggestedName(_source!.name);
    await (_generation = _generate());
  }

  void cancelSplit() {
    final state = _state;
    if (state is! SplitRunning || state.cancelling) return;
    _cancellation?.cancel();
    _set(
      SplitRunning(
        visible: state.visible,
        progress: state.progress,
        cancelling: true,
      ),
    );
  }

  /// Gera os PDFs. Com [thenShare], abre a folha em seguida.
  Future<void> _generate({bool thenShare = false}) async {
    final source = _source!;
    final plan = this.plan!;
    final cancellation = _cancellation = PdfCancellation();
    _expiresAt = null;
    _set(const SplitRunning());
    _slow = Timer(progressDelay, () {
      final state = _state;
      if (state is! SplitRunning) return;
      _set(
        SplitRunning(
          visible: true,
          progress: state.progress,
          cancelling: state.cancelling,
        ),
      );
    });

    final result = await _writer.split(
      source,
      plan,
      name: _name,
      cancellation: cancellation,
      onProgress: (progress) {
        final state = _state;
        if (state is! SplitRunning || state.cancelling) return;
        _set(SplitRunning(visible: state.visible, progress: progress));
      },
    );
    _stopSlow();

    switch (result) {
      case Ok(:final value):
        if (_disposed) return _discardOutputs(value);
        _set(SplitReady(outputs: value));
        if (thenShare) unawaited(share());
      case Err(:final failure):
        _set(
          failure is PdfCancelled
              ? const SplitEditing()
              : SplitEditing(
                  failure: failure as PdfFailure,
                  whileGenerating: true,
                ),
        );
    }
  }

  Future<void> _discardOutputs(List<PdfOutput> outputs) async {
    for (final output in outputs) {
      await _files.discard(output.path);
    }
  }

  void rename(String name) {
    if (name == _name || _state is! SplitReady) return;
    _name = name;
    notifyListeners();
  }

  /// Uma folha só, com todos os arquivos.
  Future<void> share() async {
    final ready = _state;
    if (_disposed ||
        ready is! SplitReady ||
        ready.share != SplitShare.idle ||
        _name.trim().isEmpty) {
      return;
    }
    if (_expiresAt case final expiresAt?) {
      // O prazo passou e os arquivos já podem ter saído: gera de novo.
      if (!_now().isBefore(expiresAt)) {
        _keepName = true;
        return _generation = _generate(thenShare: true);
      }
      // Ainda existem: renova o prazo para não saírem com a folha aberta.
      _keep(ready.outputs);
    }
    final names = fileNames;
    _set(ready.copyWith(share: SplitShare.sharing));

    Result<ShareOutcome>? shared;
    try {
      shared = await _sharer.share([
        for (final (i, output) in ready.outputs.indexed)
          SharedFile(
            path: output.path,
            mimeType: 'application/pdf',
            name: names[i],
          ),
      ]);
    } finally {
      final current = _state;
      final state = current is SplitReady ? current : ready;
      switch (shared) {
        case Ok(value: ShareOutcome.completed):
          _keep(ready.outputs);
          _set(state.copyWith(share: SplitShare.done));
          if (!_disposed) {
            _done = Timer(AppMotion.doneHold, () {
              final state = _state;
              if (state is SplitReady) {
                _set(state.copyWith(share: SplitShare.idle));
              }
            });
          }
        case Ok(value: ShareOutcome.cancelled):
          _set(state.copyWith(share: SplitShare.idle));
          // Os arquivos ficam para outra tentativa; sem a tela, saem agora.
          if (_disposed) await _discardOutputs(ready.outputs);
        case Err(:final failure):
          _set(
            state.copyWith(
              share: SplitShare.idle,
              shareFailure: failure as FileShareFailure,
            ),
          );
          if (_disposed) await _discardOutputs(ready.outputs);
        case null:
          _set(
            state.copyWith(
              share: SplitShare.idle,
              shareFailure: const SharingUnavailable(),
            ),
          );
          if (_disposed) await _discardOutputs(ready.outputs);
      }
    }
  }

  void _keep(List<PdfOutput> outputs) {
    for (final output in outputs) {
      _files.discardLater(output.path);
    }
    _expiresAt = _now().add(_sharedFileGrace);
  }

  /// Volta da tela "Pronto": os arquivos criados saem, e a escolha fica.
  void backToForm() {
    final state = _state;
    if (state is! SplitReady || state.share == SplitShare.sharing) return;
    _done?.cancel();
    unawaited(_discardOutputs(state.outputs));
    _expiresAt = null;
    _keepName = false;
    _set(const SplitEditing());
  }

  void _stopSlow() {
    _slow?.cancel();
    _slow = null;
  }

  void _set(SplitState state) {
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
    // Com a folha aberta, os arquivos estão em uso: quem cuida é [share].
    if (_state case SplitReady(:final outputs, :final share)
        when share != SplitShare.sharing) {
      unawaited(_discardOutputs(outputs));
    }
    _evictThumbnail();
    final copies = [?_source?.file, ?_pending];
    if (copies.isNotEmpty) {
      unawaited(_generation.whenComplete(() => _picker.discard(copies)));
    }
    super.dispose();
  }
}
