import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/domain/history_preference.dart';
import 'package:app/features/qr_generator/domain/history_repository.dart';

import '../support/fakes.dart';
import '../support/results.dart';

/// A opção em memória.
class FakeHistoryPreference implements HistoryPreference {
  FakeHistoryPreference([this.enabled = true]);

  bool enabled;
  var readFails = false;
  var writeFails = false;

  @override
  Future<Result<bool>> isEnabled() async =>
      readFails ? const Err(HistoryReadFailed()) : Ok(enabled);

  @override
  Future<Result<void>> setEnabled(bool value) async {
    if (writeFails) return const Err(HistoryWriteFailed());
    enabled = value;
    return const Ok(null);
  }
}

/// O fake, com falhas só de uma operação.
class FlakyHistoryRepository extends FakeHistoryRepository {
  var deleteFails = false;

  /// Só a primeira página é lida.
  var nextPageFails = false;
  var clearFails = false;

  /// Lançado por apagar e apagar tudo, no lugar da resposta.
  Object? thrown;
  var clearCalls = 0;
  var deleteCalls = 0;
  var failOnce = false;
  var logoFails = false;
  var listCalls = 0;
  var logoCalls = 0;

  @override
  Future<Result<List<HistoryEntry>>> list({
    int limit = HistoryRepository.maxPageSize,
    HistoryEntry? after,
  }) {
    listCalls++;
    if (after != null && nextPageFails) {
      return Future.value(const Err(HistoryReadFailed()));
    }
    return super.list(limit: limit, after: after);
  }

  @override
  Future<Result<QrLogo?>> loadLogo(String id) async {
    logoCalls++;
    return logoFails ? const Err(HistoryReadFailed()) : super.loadLogo(id);
  }

  @override
  Future<Result<void>> delete(String id) async {
    deleteCalls++;
    if (thrown case final thrown?) throw thrown;
    if (failOnce) {
      failOnce = false;
      return const Err(HistoryWriteFailed());
    }
    return deleteFails ? const Err(HistoryWriteFailed()) : super.delete(id);
  }

  @override
  Future<Result<void>> clear() async {
    clearCalls++;
    if (thrown case final thrown?) throw thrown;
    return clearFails ? const Err(HistoryWriteFailed()) : super.clear();
  }
}

/// Meio-dia de 29/12/2026, no fuso de quem roda o teste.
final today = DateTime(2026, 12, 29, 12);

void seed(
  FakeHistoryRepository repository,
  QrContent content, {
  int daysAgo = 0,
  QrStyle style = const QrStyle(),
}) {
  repository.entries.add(
    HistoryEntry(
      id: 'item${repository.entries.length}',
      createdAt: today.subtract(
        Duration(days: daysAgo, minutes: repository.entries.length),
      ),
      content: HistoryContent.from(content)!,
      style: style,
    ),
  );
}

QrContent wifi({String name = 'Padaria Sol Nascente'}) => ok(
  WifiContent.create(
    ssid: name,
    security: WifiSecurity.wpa,
    password: 'senha da padaria',
  ),
);

QrContent link([String address = 'padariasolnascente.example']) =>
    ok(LinkContent.create(address));

QrContent note(String text) => ok(TextContent.create(text));

QrContent contact() =>
    ok(ContactContent.create(name: 'Ana Lima', phone: '+55 11 5550-1234'));
