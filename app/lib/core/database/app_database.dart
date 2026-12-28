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
  final Future<String> Function() _path;
  final List<MigrationSet> Function() _migrations;

  Future<Result<Database>>? _opening;

  /// Chamadas repetidas reaproveitam a abertura. Depois de uma falha, a
  /// próxima chamada tenta de novo.
  Future<Result<Database>> open() => _opening ??= _open().then((result) {
    if (result is Err) _opening = null;
    return result;
  });

  Future<void> close() async {
    final opening = _opening;
    if (opening == null) return;
    _opening = null;
    if (await opening case Ok(value: final database)) await database.close();
  }

  Future<Result<Database>> _open() async {
    final sets = _migrations();
    validateMigrationSets(sets);
    try {
      final database = await _factory.openDatabase(await _path());
      try {
        await runMigrations(database, sets);
      } catch (_) {
        await database.close();
        rethrow;
      }
      return Ok(database);
    } on DatabaseException {
      return const Err(StorageFailure());
    } on FileSystemException {
      return const Err(StorageFailure());
    } on PlatformException {
      return const Err(StorageFailure());
    }
  }
}
