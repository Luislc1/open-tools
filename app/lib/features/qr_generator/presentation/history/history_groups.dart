/// Em que grupo de dias um item aparece.
sealed class HistoryGroup {
  const HistoryGroup();
}

final class TodayGroup extends HistoryGroup {
  const TodayGroup();
}

final class YesterdayGroup extends HistoryGroup {
  const YesterdayGroup();
}

/// De 2 a 7 dias atrás.
final class LastDaysGroup extends HistoryGroup {
  const LastDaysGroup();
}

final class MonthGroup extends HistoryGroup {
  const MonthGroup(this.month);

  /// O primeiro dia do mês, no fuso do aparelho.
  final DateTime month;

  @override
  bool operator ==(Object other) => other is MonthGroup && other.month == month;

  @override
  int get hashCode => month.hashCode;
}

/// Conta dias do calendário no fuso do aparelho, e não períodos de 24 horas.
HistoryGroup historyGroupOf(DateTime createdAt, DateTime now) {
  final local = createdAt.toLocal();
  final today = now.toLocal();
  // Em UTC, para um dia de horário de verão não contar 23 ou 25 horas.
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(local.year, local.month, local.day)).inDays;
  return switch (days) {
    // Um relógio atrasado depois deixa itens "no futuro".
    <= 0 => const TodayGroup(),
    1 => const YesterdayGroup(),
    <= 7 => const LastDaysGroup(),
    _ => MonthGroup(DateTime(local.year, local.month)),
  };
}
