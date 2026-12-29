import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../../core/failure.dart';
import '../../core/result.dart';
import '../../core/storage/private_folder.dart';
import 'profile.dart';

const _table = 'app_profile';

/// O Perfil, em uma única linha do banco do app.
final class SqliteProfileRepository implements ProfileRepository {
  const SqliteProfileRepository({
    required this._database,
    required this._folder,
  });

  final AppDatabase _database;
  final PrivateFolder _folder;

  @override
  Future<Result<Profile>> load() => _guard((database) async {
    final rows = await database.query(_table, where: 'id = ?', whereArgs: [1]);
    if (rows.isEmpty) return Profile.empty;
    String text(String column) => switch (rows.first[column]) {
      final String value => value,
      _ => '',
    };
    return Profile(
      name: text('name'),
      phone: text('phone'),
      email: text('email'),
    );
  });

  @override
  Future<Result<void>> save(Profile profile) {
    if (profile.isEmpty) return delete();
    return _guard((database) async {
      await database.insert(_table, {
        'id': 1,
        'name': profile.name,
        'phone': profile.phone,
        'email': profile.email,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await _truncateLog(database);
    });
  }

  @override
  Future<Result<void>> delete() => _guard((database) async {
    await database.delete(_table, where: 'id = ?', whereArgs: [1]);
    await _truncateLog(database);
  });

  /// Em modo WAL, o texto antigo ficaria no arquivo auxiliar. Fora dele, o
  /// comando não faz nada.
  Future<void> _truncateLog(Database database) =>
      database.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');

  /// Só chega ao banco com a pasta privada conferida. Qualquer exceção vira
  /// [StorageFailure] aqui, sem registro: a do banco traz o SQL e os dados.
  Future<Result<T>> _guard<T>(Future<T> Function(Database) action) async {
    try {
      if (await _folder.path() case Err()) return const Err(StorageFailure());
      switch (await _database.open()) {
        case Err():
          return const Err(StorageFailure());
        case Ok(value: final database):
          // O que for trocado ou apagado é sobrescrito com zeros no arquivo.
          await database.rawQuery('PRAGMA secure_delete = ON');
          return Ok(await action(database));
      }
    } on Exception {
      return const Err(StorageFailure());
    }
  }
}
