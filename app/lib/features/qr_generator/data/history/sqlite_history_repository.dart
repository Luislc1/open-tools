import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/result.dart';
import '../../../../core/storage/private_folder.dart';
import '../../domain/history_preference.dart';
import '../../domain/history_repository.dart';
import 'history_logo_files.dart';
import 'history_migrations.dart';
import 'history_row.dart';

/// [HistoryRepository] no SQLite do app, com os logos em arquivo.
///
/// Banco e arquivo não mudam juntos, então a ordem é: ao salvar, o logo antes
/// da linha; ao apagar, a linha antes do logo. Uma interrupção no meio deixa no
/// máximo um logo sem linha, apagado na próxima vez. As operações entram em
/// fila, para a limpeza não apagar o logo de um item ainda sendo salvo: use uma
/// só instância.
final class SqliteHistoryRepository implements HistoryRepository {
  SqliteHistoryRepository({
    required this._database,
    required this._folder,
    required this._preference,
    this._now = DateTime.now,
  });

  final AppDatabase _database;
  final PrivateFolder _folder;
  final HistoryPreference _preference;
  final DateTime Function() _now;

  final _random = Random.secure();
  Future<void> _queue = Future.value();
  var _swept = false;

  @override
  Future<Result<List<HistoryEntry>>> list({
    int limit = HistoryRepository.maxPageSize,
    HistoryEntry? after,
  }) {
    RangeError.checkValueInInterval(
      limit,
      1,
      HistoryRepository.maxPageSize,
      'limit',
    );
    return _run(const HistoryReadFailed(), (database, logos) async {
      await _sweepOnce(database, logos);
      final entries = <HistoryEntry>[];
      final from = after?.createdAt.millisecondsSinceEpoch;
      // Lê em blocos até completar a página, porque há linhas que se pulam.
      const block = HistoryRepository.maxPageSize;
      for (var at = 0; entries.length < limit; at += block) {
        final rows = await database.query(
          qrHistoryTable,
          columns: historyColumns,
          where: after == null
              ? null
              : 'created_at < ? OR (created_at = ? AND id < ?)',
          whereArgs: after == null ? null : [from, from, after.id],
          // `id` desempata itens do mesmo milissegundo. O nome da tabela
          // evita que a ordem use a coluna convertida, sem o índice.
          orderBy: '$qrHistoryTable.created_at DESC, $qrHistoryTable.id DESC',
          limit: block,
          offset: at,
        );
        for (final row in rows) {
          if (entries.length == limit) break;
          final entry = historyEntryFromRow(row);
          if (entry != null) entries.add(entry);
        }
        if (rows.length < block) break;
      }
      return Ok(List.unmodifiable(entries));
    });
  }

  @override
  Future<Result<QrLogo?>> loadLogo(String id) =>
      _run(const HistoryReadFailed(), (database, logos) async {
        final rows = await database.query(
          qrHistoryTable,
          columns: [historyText('style'), historyText('logo_path')],
          where: 'id = ?',
          whereArgs: [id],
        );
        if (rows.isEmpty) return const Ok(null);
        final width = historyLogoWidth(rows.first['style']);
        if (width == null) return const Ok(null);
        final image = await logos.read(historyString(rows.first['logo_path']));
        if (image == null) return const Ok(null);
        return switch (QrLogo.create(image, widthFraction: width)) {
          Ok(:final value) => Ok(value),
          Err() => const Ok(null),
        };
      });

  @override
  Future<Result<HistoryEntry?>> save({
    required HistoryContent content,
    required QrStyle style,
  }) => _enqueue(() async {
    switch (await _preference.isEnabled()) {
      case Err():
        // Sem saber a escolha, nada é gravado.
        return const Err(HistoryWriteFailed());
      case Ok(value: false):
        return const Ok(null);
      case Ok():
        break;
    }
    return _guard(const HistoryWriteFailed(), (database, logos) async {
      final id = _newId();
      var saved = style;
      String? logoPath;
      final logo = style.logo;
      if (logo != null) {
        final png = await HistoryLogoFiles.clean(logo.image);
        if (png == null) return const Err(HistoryWriteFailed());
        final cleaned = QrLogo.create(
          LogoImage(bytes: png, format: LogoFormat.png),
          widthFraction: logo.widthFraction,
        );
        // A largura já foi validada quando o logo foi criado.
        saved = style.withLogo((cleaned as Ok<QrLogo>).value);
        logoPath = HistoryLogoFiles.pathFor(id);
      }
      final entry = HistoryEntry(
        id: id,
        // O banco guarda milissegundos; o item devolvido já sai igual.
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          _now().millisecondsSinceEpoch,
          isUtc: true,
        ),
        content: content,
        style: saved,
      );
      var stored = false;
      try {
        if (saved.logo case final logo?) {
          await logos.write(id, logo.image.bytes);
        }
        await database.insert(qrHistoryTable, {
          ...historyRow(entry),
          'logo_path': logoPath,
        });
        stored = true;
      } finally {
        if (!stored && logoPath != null) await _sweep(database, logos);
      }
      return Ok(entry);
    });
  });

  @override
  Future<Result<void>> delete(String id) =>
      _run(const HistoryWriteFailed(), (database, logos) async {
        await database.delete(qrHistoryTable, where: 'id = ?', whereArgs: [id]);
        await _truncateLog(database);
        await logos.deleteExcept(await _referencedLogos(database));
        return const Ok(null);
      });

  @override
  Future<Result<void>> clear() =>
      _run(const HistoryWriteFailed(), (database, logos) async {
        await database.delete(qrHistoryTable);
        await _truncateLog(database);
        await logos.deleteExcept(const {});
        return const Ok(null);
      });

  Future<Result<T>> _run<T>(
    HistoryFailure failure,
    Future<Result<T>> Function(Database, HistoryLogoFiles) action,
  ) => _enqueue(() => _guard(failure, action));

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Só chega ao banco com a pasta privada conferida. Qualquer exceção vira
  /// [failure] aqui, sem registro: a do banco traz o SQL e os argumentos.
  Future<Result<T>> _guard<T>(
    HistoryFailure failure,
    Future<Result<T>> Function(Database, HistoryLogoFiles) action,
  ) async {
    try {
      final String root;
      switch (await _folder.path()) {
        case Err():
          return Err(failure);
        case Ok(:final value):
          root = value;
      }
      switch (await _database.open()) {
        case Err():
          return Err(failure);
        case Ok(value: final database):
          // O que for apagado é sobrescrito com zeros no arquivo. Vale para a
          // conexão, e o `PRAGMA` devolve uma linha: por isso `rawQuery`.
          await database.rawQuery('PRAGMA secure_delete = ON');
          return await action(database, HistoryLogoFiles(root));
      }
    } on Exception {
      return Err(failure);
    }
  }

  /// Em modo WAL, o texto apagado ficaria no arquivo auxiliar. Fora dele, o
  /// comando não faz nada.
  Future<void> _truncateLog(Database database) =>
      database.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');

  Future<Set<String?>> _referencedLogos(Database database) async => {
    for (final row in await database.query(
      qrHistoryTable,
      columns: [historyText('logo_path')],
      where: 'logo_path IS NOT NULL',
    ))
      historyString(row['logo_path']),
  };

  /// Limpeza de sobras, sem falhar quem a chamou.
  Future<bool> _sweep(Database database, HistoryLogoFiles logos) async {
    try {
      await logos.deleteExcept(await _referencedLogos(database));
      return true;
    } on Exception {
      return false;
    }
  }

  /// Uma vez por execução, apaga o que uma interrupção tenha deixado.
  Future<void> _sweepOnce(Database database, HistoryLogoFiles logos) async {
    if (!_swept) _swept = await _sweep(database, logos);
  }

  String _newId() => [
    for (var i = 0; i < 16; i++)
      _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}
