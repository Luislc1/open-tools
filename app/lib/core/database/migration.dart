/// Um passo numerado do banco. Depois de publicado, nunca é editado.
final class Migration {
  const Migration(this.version, this.statements);

  /// Começa em 1 e cresce de um em um, separadamente para cada dono.
  final int version;

  /// Comandos SQL, um por item, executados em ordem.
  final List<String> statements;
}

/// Migrações de um dono: um módulo ou o próprio `app/`.
final class MigrationSet {
  const MigrationSet(this.owner, this.migrations);

  /// Identificador estável, usado como prefixo das tabelas. Nunca renomear.
  final String owner;

  final List<Migration> migrations;
}
