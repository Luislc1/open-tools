import 'dart:async';

import 'package:app/features/qr_generator/domain/history_repository.dart';
import 'package:app/features/qr_generator/presentation/history/history_changes.dart';
import 'package:app/features/qr_generator/presentation/history/history_groups.dart';
import 'package:app/features/qr_generator/presentation/history/history_settings_view_model.dart';
import 'package:app/features/qr_generator/presentation/history/history_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import 'history_support.dart';

void main() {
  late FlakyHistoryRepository repository;
  late FakeHistoryPreference preference;
  late HistoryChanges changes;

  setUp(() {
    repository = FlakyHistoryRepository();
    preference = FakeHistoryPreference();
    changes = HistoryChanges();
  });

  HistoryViewModel build({int pageSize = 3}) => HistoryViewModel(
    repository: repository,
    preference: preference,
    encoder: FakeQrEncoder(),
    changes: changes,
    pageSize: pageSize,
  );

  HistoryLoaded loaded(HistoryViewModel model) => model.state as HistoryLoaded;

  List<String> titles(HistoryViewModel model) => [
    for (final entry in loaded(model).entries) entry.content.title,
  ];

  void seedNotes(int count) {
    for (var i = 0; i < count; i++) {
      seed(repository, note('nota $i'));
    }
  }

  test('pagina pelo cursor até a última página', () async {
    seedNotes(7);
    final model = build();
    await pumpEventQueue();
    expect(titles(model), ['nota 0', 'nota 1', 'nota 2']);
    expect(loaded(model).hasMore, isTrue);

    await model.loadMore();
    await model.loadMore();
    expect(titles(model), [for (var i = 0; i < 7; i++) 'nota $i']);
    expect(loaded(model).hasMore, isFalse);

    final calls = repository.listCalls;
    await model.loadMore();
    expect(repository.listCalls, calls);
  });

  test('não pede a mesma página duas vezes', () async {
    seedNotes(7);
    final model = build();
    await pumpEventQueue();
    repository.gate = Completer();
    final first = model.loadMore();
    unawaited(model.loadMore());
    repository.gate!.complete();
    await first;
    expect(titles(model), hasLength(6));
    expect(repository.listCalls, 2);
  });

  test('erro de leitura, e tentar de novo', () async {
    repository.failure = const HistoryReadFailed();
    final model = build();
    await pumpEventQueue();
    expect(model.state, isA<HistoryUnavailable>());

    repository.failure = null;
    await model.load();
    expect(loaded(model).entries, isEmpty);
  });

  test('falha ao ler a opção também permite tentar de novo', () async {
    preference.readFails = true;
    final model = build();
    await pumpEventQueue();
    expect(model.state, isA<HistoryUnavailable>());
  });

  test('falha na página seguinte mantém os itens', () async {
    seedNotes(5);
    final model = build();
    await pumpEventQueue();
    repository.failure = const HistoryReadFailed();
    await model.loadMore();
    expect(model.moreFailed, isTrue);
    expect(titles(model), hasLength(3));

    repository.failure = null;
    await model.loadMore();
    expect(model.moreFailed, isFalse);
    expect(titles(model), hasLength(5));
  });

  test('apaga um item e avisa quem mais usa o histórico', () async {
    seedNotes(3);
    final model = build(pageSize: 10);
    await pumpEventQueue();
    var told = 0;
    changes.addListener(() => told++);
    final calls = repository.listCalls;
    await model.delete(loaded(model).entries[1]);
    expect(titles(model), ['nota 0', 'nota 2']);
    expect(repository.entries, hasLength(2));
    expect(told, 1);
    expect(repository.listCalls, calls, reason: 'não recarrega à toa');
  });

  test('falha ao apagar: avisa e recarrega', () async {
    seedNotes(2);
    repository.deleteFails = true;
    final model = build();
    await pumpEventQueue();
    await model.delete(loaded(model).entries.first);
    await pumpEventQueue();
    expect(model.actionError, HistoryActionError.delete);
    expect(titles(model), ['nota 0', 'nota 1']);
  });

  test('a página pedida antes de apagar não traz o item de volta', () async {
    seedNotes(5);
    final model = build();
    await pumpEventQueue();
    repository.gate = Completer();
    final more = model.loadMore();
    final deletion = model.delete(loaded(model).entries.first);
    repository.gate!.complete();
    await Future.wait([more, deletion]);
    expect(titles(model), ['nota 1', 'nota 2']);
  });

  test('apagar o que estava na tela busca os itens seguintes', () async {
    seedNotes(2);
    final model = build(pageSize: 1);
    await pumpEventQueue();
    await model.delete(loaded(model).entries.single);
    await pumpEventQueue();
    expect(titles(model), ['nota 1']);
  });

  test('apagar tudo, com e sem falha', () async {
    seedNotes(2);
    repository.clearFails = true;
    final model = build();
    await pumpEventQueue();
    await model.clear();
    expect(model.actionError, HistoryActionError.clear);
    expect(titles(model), hasLength(2));

    repository.clearFails = false;
    await model.clear();
    expect(model.actionError, isNull);
    expect(loaded(model).entries, isEmpty);
  });

  test('ligar de novo; a falha é informada', () async {
    preference.enabled = false;
    preference.writeFails = true;
    final model = build();
    await pumpEventQueue();
    await model.enable();
    expect(model.actionError, HistoryActionError.enable);
    expect(loaded(model).enabled, isFalse);

    preference.writeFails = false;
    await model.enable();
    expect(loaded(model).enabled, isTrue);
  });

  test('recarrega quando o histórico muda por fora', () async {
    final model = build();
    await pumpEventQueue();
    seedNotes(1);
    changes.announce();
    await pumpEventQueue();
    expect(titles(model), ['nota 0']);
  });

  test('o logo é lido só ao reabrir, e a falha não impede', () async {
    final logo = (QrLogo.create(fakeLogoImage()) as dynamic).value as QrLogo;
    seed(repository, link(), style: const QrStyle().withLogo(logo));
    final model = build();
    await pumpEventQueue();
    expect(repository.logoCalls, 0);
    final entry = loaded(model).entries.single;

    final reopen = (await model.reopen(entry))!;
    expect(reopen.entry.style.logo, same(logo));
    expect(reopen.logoFailed, isFalse);

    repository.logoFails = true;
    final without = (await model.reopen(entry))!;
    expect(without.entry.style.logo, isNull);
    expect(without.logoFailed, isTrue);
  });

  test('um segundo toque é ignorado enquanto abre', () async {
    seedNotes(1);
    final model = build();
    await pumpEventQueue();
    repository.gate = Completer();
    final entry = loaded(model).entries.single;
    final first = model.reopen(entry);
    expect(await model.reopen(entry), isNull);
    repository.gate!.complete();
    expect(await first, isNotNull);
  });

  test('rede Wi-Fi não tem miniatura, e nada dela é codificado', () async {
    seed(repository, wifi());
    seed(repository, link());
    final encoder = FakeQrEncoder();
    final model = HistoryViewModel(
      repository: repository,
      preference: preference,
      encoder: encoder,
      changes: changes,
    );
    await pumpEventQueue();
    final [network, address] = loaded(model).entries;
    expect(model.thumbnail(network), isNull);
    expect(model.thumbnail(address), isNotNull);
    model.thumbnail(address);
    expect(encoder.encoded, hasLength(1));
  });

  test('descartado durante a leitura, não avisa', () async {
    repository.gate = Completer();
    final model = build();
    model.dispose();
    repository.gate!.complete();
    await pumpEventQueue();
    changes.announce();
  });

  group('opção no Perfil', () {
    HistorySettingsViewModel settings() => HistorySettingsViewModel(
      repository: repository,
      preference: preference,
      changes: changes,
    );

    test('desativar não apaga o que existe', () async {
      seedNotes(2);
      final model = settings();
      await pumpEventQueue();
      expect(model.enabled, isTrue);
      await model.toggle();
      expect(model.enabled, isFalse);
      expect(preference.enabled, isFalse);
      expect(repository.entries, hasLength(2));
    });

    test('falhas ao ler, mudar e apagar', () async {
      preference.readFails = true;
      final model = settings();
      await pumpEventQueue();
      expect(model.unavailable, isTrue);
      expect(model.enabled, isNull);

      preference.readFails = false;
      await model.load();
      preference.writeFails = true;
      await model.toggle();
      expect(model.enabled, isTrue);
      expect(model.message, HistorySettingsMessage.toggleFailed);

      repository.clearFails = true;
      await model.erase();
      expect(model.message, HistorySettingsMessage.eraseFailed);
      repository.clearFails = false;
      await model.erase();
      expect(model.message, HistorySettingsMessage.erased);
    });
  });

  test('os grupos contam dias do calendário', () {
    final now = DateTime(2026, 12, 29, 0, 10);
    HistoryGroup group(DateTime at) => historyGroupOf(at.toUtc(), now);
    expect(group(DateTime(2026, 12, 29, 0, 1)), isA<TodayGroup>());
    expect(group(DateTime(2027, 1, 2)), isA<TodayGroup>());
    expect(group(DateTime(2026, 12, 28, 23, 59)), isA<YesterdayGroup>());
    expect(group(DateTime(2026, 12, 27)), isA<LastDaysGroup>());
    expect(group(DateTime(2026, 12, 22)), isA<LastDaysGroup>());
    expect(group(DateTime(2026, 12, 21, 23)), MonthGroup(DateTime(2026, 12)));
    expect(group(DateTime(2026, 11, 3)), MonthGroup(DateTime(2026, 11)));
  });
}
