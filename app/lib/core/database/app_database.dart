import 'dart:io';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../failure.dart';
import '../result.dart';
import 'migration.dart';
import 'migration_runner.dart';

/// O único arquivo SQLite do app, aberto na primeira vez que é pedido.
class AppDatabase {
  AppDatabase({
    required this._factory,
    required this._path,
    required this._migrations,
  });

  final DatabaseFactory _factory;
  final Future<Result<String>> Function() _path;
  final List<MigrationSet> Function() _migrations;

  Future<Result<Database>>? _opening;
  Future<void> _closing = Future.value();

  /// Chamadas repetidas reaproveitam a abertura. Depois de uma falha ou de
  /// uma exceção, a próxima chamada tenta de novo.
  Future<Result<Database>> open() {
    final current = _opening;
    if (current != null) return current;

    late final Future<Result<Database>> attempt;
    void forget() {
      if (identical(_opening, attempt)) _opening = null;
    }

    attempt = _open().then(
      (result) {
        if (result is Err) forget();
        return result;
      },
      onError: (Object error, StackTrace stackTrace) {
        forget();
        Error.throwWithStackTrace(error, stackTrace);
      },
    );
    return _opening = attempt;
  }

  /// Um [open] chamado durante o fechamento espera e abre de novo.
  Future<void> close() {
    final opening = _opening;
    if (opening == null) return _closing;
    _opening = null;
    return _closing = _close(opening);
  }

  Future<void> _close(Future<Result<Database>> opening) async {
    if (await opening case Ok(value: final database)) await database.close();
  }

  /// Valem para a conexão, então uma vez basta. `rawQuery` porque um `PRAGMA`
  /// pode devolver uma linha, o que `execute` recusa no iOS.
  Future<void> _protect(Database database) async {
    // O que for apagado é sobrescrito com zeros no arquivo.
    await database.rawQuery('PRAGMA secure_delete = ON');
    // Ordenações e índices temporários não vão para o disco.
    await database.rawQuery('PRAGMA temp_store = MEMORY');
  }

  Future<Result<Database>> _open() async {
    // A falha do fechamento é entregue a quem chamou `close`; aqui só importa
    // que ele terminou. Este `await` precisa vir antes de `_migrations()`:
    // assim um módulo pode chamar `open` enquanto o registro é montado, e as
    // migrações só são lidas depois que todos existem.
    await _closing.then((_) {}, onError: (_) {});
    final sets = _migrations();
    validateMigrationSets(sets);
    try {
      // Sem um caminho seguro, o banco nem chega a ser criado.
      switch (await _path()) {
        case Err(:final failure):
          return Err(failure);
        case Ok(value: final path):
          final database = await _factory.openDatabase(path);
          try {
            await _protect(database);
            await runMigrations(database, sets);
          } catch (_) {
            await database.close();
            rethrow;
          }
          return Ok(database);
      }
    } on DatabaseException {
      return const Err(StorageFailure());
    } on SchemaTooNewException {
      return const Err(StorageFailure());
    } on FileSystemException {
      return const Err(StorageFailure());
    } on PlatformException {
      return const Err(StorageFailure());
    }
  }
}
