import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../../../core/sharing/exported_files.dart';
import '../../../../core/sharing/file_sharer.dart';
import '../../../../shared/theme/tokens.dart';
import '../../domain/document_camera.dart';
import '../../domain/page_processor.dart';
import '../../domain/scan_export.dart';
import 'file_names.dart';
import 'page_previews.dart';
import 'review_state.dart';

/// O filtro com que uma página entra na sessão. A foto em que a folha não foi
/// encontrada entra no original.
///
/// Se a câmera da Apple já devolver a página tratada, é aqui que se troca.
const scannerInitialFilter = ScanFilter.enhance;

/// Em bytes, ou nada se não der para ler.
typedef ScanFileSizeReader = Future<int?> Function(String path);

Future<int?> readScanFileSize(String path) async {
  try {
    return await File(path).length();
  } on FileSystemException {
    return null;
  }
}

/// A sessão de digitalização: páginas, edições e exportação. Caminhos e nomes
/// nunca vão para log.
class ScannerViewModel extends ChangeNotifier {
  ScannerViewModel({
    required this._camera,
    required this._processor,
    required this._exporter,
    required this._sharer,
    required this._files,
    this._sizeOf = readScanFileSize,
    this._now = DateTime.now,
    this._sharedFileGrace = const Duration(minutes: 10),
    List<ScanInput>? initialPhotos,
  }) : previews = PagePreviews(_processor),
       _pending = initialPhotos;

  /// Antes disso, nenhum andamento aparece.
  static const progressDelay = Duration(milliseconds: 300);

  /// Quantos passos o Desfazer guarda.
  static const maxUndo = 20;

  final DocumentCamera _camera;
  final PageProcessor _processor;
  final ScanExporter _exporter;
  final FileSharer _sharer;
  final ExportedFiles _files;
  final ScanFileSizeReader _sizeOf;
  final DateTime Function() _now;
  final Duration _sharedFileGrace;
  final PagePreviews previews;

  ScanSession _session = const ScanSession();

  /// As fotos recebidas ao abrir, até entrarem.
  List<ScanInput>? _pending;
  List<ScanRefusal> _refusals = const [];
  bool _noneEntered = false;

  /// Uma sessão por passo que o Desfazer volta.
  final _history = <ScanSession>[];

  /// Os arquivos de trabalho desta tela, apagados ao sair.
  final _workFiles = <String>{};

  /// As páginas que vieram de fotos já tiradas.
  final _photoIds = <int>{};

  /// A sessão como foi salva ou compartilhada.
  ScanSession? _sharedSession;

  bool _adding = false;
  bool _choosing = false;
  bool _adjusting = false;
  ScanFailure? _cameraProblem;
  bool _problemOnEntry = false;
  ReviewNotice _notice = const ReviewNotice();

  ScanFormat _format = ScanFormat.pdf;
  ExportState _export = const ExportIdle();
  ScanCancellation? _cancellation;
  Future<void> _generation = Future.value();
  String _name = '';
  bool _keepName = false;
  DateTime? _expiresAt;
  Timer? _slow;
  Timer? _done;
  bool _disposed = false;

  ScanSession get session => _session;
  List<ScanPage> get pages => _session.pages;

  /// Câmera ou fotos em andamento: outro pedido é ignorado.
  bool get adding => _adding;

  /// Há páginas sendo gravadas. Enquanto as fotos são escolhidas, ainda não.
  bool get saving => _adding && !_choosing;

  /// [ScanCameraUnavailable] ou [ScanPermissionDenied], a mostrar em tela cheia.
  ScanFailure? get cameraProblem => _cameraProblem;

  /// O aviso apareceu logo ao entrar: voltar sai do digitalizador.
  bool get problemOnEntry => _problemOnEntry;

  ReviewNotice get notice => _notice;

  /// As fotos que não entraram no último pedido, até o "Entendi".
  List<ScanRefusal> get refusals => _refusals;

  /// O último pedido de fotos não deixou nenhuma página, e não havia outras.
  bool get noneEntered => _noneEntered;
  bool get canUndo => _history.isNotEmpty;
  bool get needsExitConfirmation =>
      !_session.isEmpty && !identical(_session, _sharedSession);

  ScanFormat get format => _format;
  ExportState get export => _export;

  /// O começo do nome sugerido, como está no campo.
  String get name => _name;

  /// Os nomes com que os arquivos saem.
  List<String> get outputNames {
    final state = _export;
    if (state is! ExportReady) return const [];
    final defaultBase = _defaultBase(state.outputs.first.name);
    final base = safeBaseName(_name);
    return [
      for (final output in state.outputs)
        '$base${output.name.substring(defaultBase.length)}',
    ];
  }

  bool get canShare => safeBaseName(_name).isNotEmpty;

  /// A folha não foi encontrada e o recorte ainda é a foto inteira.
  bool needsAdjust(ScanPage page) =>
      _photoIds.contains(page.id) && page.corners == ScanCorners.full;

  // Entrada de páginas.

  Future<AddOutcome> addFromCamera({bool onEntry = false}) async {
    if (_disposed || _adding) return AddOutcome.ignored;
    _startAdding();
    final result = await _camera.scan();
    switch (result) {
      case Ok(:final value):
        return _accept([for (final path in value) ScanInput(path)], false);
      case Err(:final failure):
        _adding = false;
        final scanFailure = failure as ScanFailure;
        if (scanFailure is ScanCameraUnavailable ||
            scanFailure is ScanPermissionDenied) {
          _cameraProblem = scanFailure;
          _problemOnEntry = onEntry;
          _notify();
          return AddOutcome.cameraProblem;
        }
        _notice = ReviewNotice(failure: scanFailure);
        _notify();
        return AddOutcome.failed;
    }
  }

  /// As fotos recebidas ao abrir a tela.
  Future<AddOutcome> addInitialPhotos() async {
    final inputs = _pending;
    if (_disposed || _adding || inputs == null) return AddOutcome.ignored;
    _pending = null;
    return addPhotos(() async => inputs);
  }

  void dismissRefusals() {
    if (_refusals.isEmpty) return;
    _refusals = const [];
    _notify();
  }

  /// As fotos já tiradas, que [pick] entrega como arquivos de trabalho. Com
  /// `null`, a pessoa preferiu fotografar e a câmera é aberta.
  Future<AddOutcome> addPhotos(Future<List<ScanInput>?> Function() pick) async {
    if (_disposed || _adding) return AddOutcome.ignored;
    _choosing = true;
    _startAdding();
    var answered = false;
    final List<ScanInput>? inputs;
    try {
      inputs = await pick();
      answered = true;
    } finally {
      _choosing = false;
      // Um erro de programação em [pick] não deixa a tela presa.
      if (!answered) {
        _adding = false;
        _notify();
      }
    }
    if (inputs != null) {
      if (inputs.isNotEmpty) _notify();
      return _accept(inputs, true);
    }
    _adding = false;
    final outcome = await addFromCamera();
    // Desistir da câmera aqui não é desistir das fotos: a tela fica.
    return outcome == AddOutcome.gaveUp ? AddOutcome.ignored : outcome;
  }

  void _startAdding() {
    _adding = true;
    _notice = const ReviewNotice();
    _clearRefusals();
    _notify();
  }

  void _clearRefusals() {
    _refusals = const [];
    _noneEntered = false;
  }

  Future<AddOutcome> _accept(List<ScanInput> inputs, bool fromPhotos) async {
    final accepted = <ScanInput>[];
    final rejected = <String>[];
    final refusals = <ScanRefusal>[];
    var leftOut = 0;
    for (final (i, input) in inputs.indexed) {
      if (_disposed) break;
      if (accepted.length >= _session.remainingPages) {
        leftOut++;
        rejected.add(input.path);
        continue;
      }
      final result = await _processor.inspect(input.path);
      if (result case Err(failure: final reason)) {
        rejected.add(input.path);
        refusals.add((
          number: i + 1,
          problem: reason is ScanImageRejected ? reason.problem : null,
          failure: reason as ScanFailure,
        ));
      } else {
        accepted.add(input);
      }
    }
    if (_disposed) {
      await _processor.discard([for (final input in inputs) input.path]);
      return AddOutcome.ignored;
    }
    if (rejected.isNotEmpty) unawaited(_processor.discard(rejected));
    _adding = false;
    if (inputs.isNotEmpty) {
      _cameraProblem = null;
      _problemOnEntry = false;
    }

    final before = pages.length;
    var filtered = true;
    if (accepted.isNotEmpty) {
      // Desfazer não pode tirar as páginas novas: o histórico recomeça, e as
      // excluídas já não voltam.
      _history.clear();
      _discardRemoved();
      var next = (_session.add(accepted) as Ok<ScanSession>).value;
      for (final (i, input) in accepted.indexed) {
        final id = next.pages[before + i].id;
        _workFiles.add(input.path);
        if (fromPhotos) _photoIds.add(id);
        if (fromPhotos && input.corners == ScanCorners.full) {
          filtered = false;
        } else {
          next = next.applyFilter(id, scannerInitialFilter);
        }
      }
      _session = next;
    }
    _notice = ReviewNotice(
      added: before > 0 ? accepted.length : 0,
      filtered: filtered,
      leftOut: leftOut,
    );
    _refusals = List.unmodifiable(refusals);
    _noneEntered = refusals.isNotEmpty && pages.isEmpty;
    _notify();
    if (accepted.isNotEmpty) return AddOutcome.added;
    return inputs.isEmpty ? AddOutcome.gaveUp : AddOutcome.failed;
  }

  /// Apaga o que nem a sessão nem o Desfazer alcançam mais.
  void _discardRemoved() {
    final kept = {
      for (final session in [_session, ..._history])
        for (final page in session.pages) page.path,
    };
    final removed = _workFiles.difference(kept).toList();
    if (removed.isEmpty) return;
    _workFiles.removeAll(removed);
    unawaited(_processor.discard(removed));
  }

  void dismissCameraProblem() {
    if (_cameraProblem == null) return;
    _cameraProblem = null;
    _notify();
  }

  // Edição. A página pode ter saído entre o toque e o pedido.

  bool move(int id, int to) {
    final from = pages.indexWhere((page) => page.id == id);
    if (_disposed || from < 0 || to < 0 || to >= pages.length) return false;
    return _change(_session.move(from, to));
  }

  bool rotate(int id) {
    if (_disposed || _session.pageById(id) == null) return false;
    return _change(_session.rotate(id));
  }

  /// O número que a página tinha, ou `null` se ela já não estava.
  ///
  /// O arquivo só é apagado quando o Desfazer já não puder trazê-la de volta.
  int? delete(int id) {
    final index = pages.indexWhere((page) => page.id == id);
    if (_disposed || index < 0) return null;
    // O aviso da exclusão toma o lugar das recusas, que ficaram para trás.
    _clearRefusals();
    _change(_session.remove(id), notice: ReviewNotice(deleted: index + 1));
    return index + 1;
  }

  /// O filtro de uma página, ou de todas com [all].
  bool setFilter(int id, ScanFilter filter, {required bool all}) {
    if (_disposed || _session.pageById(id) == null) return false;
    return _change(
      all
          ? _session.applyFilterToAll(filter)
          : _session.applyFilter(id, filter),
    );
  }

  bool _change(ScanSession next, {ReviewNotice notice = const ReviewNotice()}) {
    if (identical(next, _session)) return false;
    _history.add(_session);
    _session = next;
    _notice = notice;
    if (_history.length > maxUndo) {
      _history.removeAt(0);
      _discardRemoved();
    }
    _notify();
    return true;
  }

  void undo() {
    if (_disposed || _history.isEmpty) return;
    _session = _history.removeLast();
    _notice = const ReviewNotice();
    _notify();
  }

  /// [adjust] mostra a tela de cantos e devolve a página ajustada, ou `null`.
  Future<void> adjustCorners(
    int id,
    Future<ScanPage?> Function(ScanPage page) adjust,
  ) async {
    final page = _session.pageById(id);
    if (_disposed || _adjusting || page == null) return;
    _adjusting = true;
    try {
      final adjusted = await adjust(page);
      if (_disposed || adjusted == null || _session.pageById(id) == null) {
        return;
      }
      _change(_session.crop(id, adjusted.corners));
    } finally {
      _adjusting = false;
    }
  }

  // Exportação.

  void setFormat(ScanFormat format) {
    if (_disposed || _export is! ExportIdle || format == _format) return;
    _format = format;
    _keepName = false;
    _export = const ExportIdle();
    _notify();
  }

  Future<void> create() async {
    if (_disposed || _export is! ExportIdle || !_session.canExport) return;
    await _start(thenShare: false);
  }

  Future<void> _start({required bool thenShare}) {
    final cancellation = _cancellation = ScanCancellation();
    final request = ScanExportRequest(_session, format: _format, date: _now());
    _expiresAt = null;
    _setExport(const ExportRunning());
    _slow = Timer(progressDelay, () {
      final state = _export;
      if (state is! ExportRunning) return;
      _setExport(
        ExportRunning(
          visible: true,
          progress: state.progress,
          cancelling: state.cancelling,
        ),
      );
    });
    final previous = _generation;
    return _generation = _generate(previous, request, cancellation, thenShare);
  }

  Future<void> _generate(
    Future<void> previous,
    ScanExportRequest request,
    ScanCancellation cancellation,
    bool thenShare,
  ) async {
    // Uma exportação cancelada ainda pode estar terminando.
    await previous;
    final result = await _exporter.export(
      request,
      cancellation: cancellation,
      onProgress: (progress) {
        final state = _export;
        if (_cancellation != cancellation ||
            state is! ExportRunning ||
            state.cancelling) {
          return;
        }
        _setExport(ExportRunning(visible: state.visible, progress: progress));
      },
    );
    // A tela saiu da exportação, ou já começou outra.
    if (_disposed || _cancellation != cancellation) {
      if (result case Ok(:final value)) await _discardOutputs(value);
      return;
    }
    _slow?.cancel();
    switch (result) {
      case Ok(:final value):
        if (!_keepName) _name = _defaultBase(value.first.name);
        _setExport(ExportReady(outputs: value, format: request.format));
        unawaited(_readSize(value));
        if (thenShare) unawaited(share());
      case Err(:final failure):
        _setExport(
          failure is ScanCancelled
              ? const ExportIdle()
              : ExportIdle(failure: failure as ScanFailure),
        );
    }
  }

  /// `documento-30-12-2026-01.jpg` vira `documento-30-12-2026`.
  String _defaultBase(String name) =>
      name.replaceFirst(RegExp(r'(-\d{2,3}\.jpg|\.pdf)$'), '');

  void cancelExport() {
    final state = _export;
    if (state is! ExportRunning || state.cancelling) return;
    _cancellation?.cancel();
    _setExport(
      ExportRunning(
        visible: state.visible,
        progress: state.progress,
        cancelling: true,
      ),
    );
  }

  Future<void> _readSize(List<ScanOutput> outputs) async {
    var total = 0;
    for (final output in outputs) {
      final size = await _sizeOf(output.path);
      if (size == null) return;
      total += size;
    }
    final state = _export;
    if (state is! ExportReady || !identical(state.outputs, outputs)) return;
    _setExport(
      state.copyWith(sizeInBytes: total, shareFailure: state.shareFailure),
    );
  }

  void rename(String name) {
    if (name == _name) return;
    _name = name;
    _notify();
  }

  Future<void> share() async {
    final ready = _export;
    if (_disposed ||
        ready is! ExportReady ||
        ready.share != ShareStage.idle ||
        !canShare) {
      return;
    }
    if (_expiresAt case final expiresAt?) {
      // O prazo passou e os arquivos já podem ter saído: gera de novo.
      if (!_now().isBefore(expiresAt)) {
        _keepName = true;
        return _start(thenShare: true);
      }
      // Ainda existem: renova o prazo para não saírem com a folha aberta.
      _keep(ready.outputs);
    }
    final names = outputNames;
    final shared = _session;
    _setExport(ready.copyWith(share: ShareStage.sharing));

    Result<ShareOutcome>? result;
    try {
      result = await _sharer.share([
        for (final (i, output) in ready.outputs.indexed)
          SharedFile(
            path: output.path,
            mimeType: ready.format == ScanFormat.pdf
                ? 'application/pdf'
                : 'image/jpeg',
            name: names[i],
          ),
      ]);
    } finally {
      final current = _export;
      final state = current is ExportReady ? current : ready;
      switch (result) {
        case Ok(value: ShareOutcome.completed):
          _keep(state.outputs);
          _sharedSession = shared;
          _setExport(state.copyWith(share: ShareStage.done));
          if (!_disposed) {
            _done = Timer(AppMotion.doneHold, () {
              final state = _export;
              if (state is ExportReady) {
                _setExport(state.copyWith(share: ShareStage.idle));
              }
            });
          }
        case Ok(value: ShareOutcome.cancelled):
          _setExport(state.copyWith(share: ShareStage.idle));
          if (_disposed) await _discardOutputs(state.outputs);
        case Err() || null:
          _setExport(
            state.copyWith(
              share: ShareStage.idle,
              shareFailure: switch (result) {
                Err(:final failure) => failure as FileShareFailure,
                _ => const SharingUnavailable(),
              },
            ),
          );
          if (_disposed) await _discardOutputs(state.outputs);
      }
    }
  }

  void _keep(List<ScanOutput> outputs) {
    for (final output in outputs) {
      _files.discardLater(output.path);
    }
    _expiresAt = _now().add(_sharedFileGrace);
  }

  Future<void> _discardOutputs(List<ScanOutput> outputs) async {
    for (final output in outputs) {
      await _files.discard(output.path);
    }
  }

  /// Volta do "Pronto" ou de um erro: o que foi criado sai, e as páginas e o
  /// formato ficam.
  void closeExport() {
    final state = _export;
    if (state is ExportReady) {
      if (state.share == ShareStage.sharing) return;
      unawaited(_discardOutputs(state.outputs));
    }
    _cancellation?.cancel();
    _cancellation = null;
    _slow?.cancel();
    _done?.cancel();
    _expiresAt = null;
    _keepName = false;
    _setExport(const ExportIdle());
  }

  void _setExport(ExportState state) {
    if (_disposed) return;
    _export = state;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _slow?.cancel();
    _done?.cancel();
    _cancellation?.cancel();
    // Com a folha aberta, os arquivos estão em uso: quem cuida é [share].
    if (_export case ExportReady(:final outputs, :final share)
        when share != ShareStage.sharing) {
      unawaited(_discardOutputs(outputs));
    }
    previews.dispose();
    final copies = [..._workFiles, ...?_pending?.map((input) => input.path)];
    if (copies.isNotEmpty) {
      unawaited(_generation.whenComplete(() => _processor.discard(copies)));
    }
    super.dispose();
  }
}
