import 'package:app/features/qr_generator/data/share/system_file_sharer.dart';
import 'package:app/features/qr_generator/domain/file_sharer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

import '../../support/results.dart';

void main() {
  const png = ExportedFile(path: '/t/a.png', format: QrExportFormat.png);
  const svg = ExportedFile(path: '/t/a.svg', format: QrExportFormat.svg);

  test('entrega só o arquivo, com o tipo dele', () async {
    final asked = <ShareParams>[];
    final sharer = SystemFileSharer(
      share: (params) async {
        asked.add(params);
        return const ShareResult('x', ShareResultStatus.success);
      },
    );

    await sharer.share(png);
    await sharer.share(svg);

    expect(
      [for (final p in asked) (p.files!.single.path, p.files!.single.mimeType)],
      [('/t/a.png', 'image/png'), ('/t/a.svg', 'image/svg+xml')],
    );
    expect(asked.map((p) => p.text ?? p.subject ?? p.title), [null, null]);
  });

  test('concluído, cancelado e indisponível', () async {
    SystemFileSharer answering(ShareResultStatus status) =>
        SystemFileSharer(share: (_) async => ShareResult('', status));

    expect(
      ok(await answering(ShareResultStatus.success).share(png)),
      ShareOutcome.completed,
    );
    expect(
      ok(await answering(ShareResultStatus.dismissed).share(png)),
      ShareOutcome.cancelled,
    );
    expect(
      err(await answering(ShareResultStatus.unavailable).share(png)),
      isA<SharingUnavailable>(),
    );
  });

  test('exceção do plugin vira falha', () async {
    for (final error in [
      PlatformException(code: 'error'),
      MissingPluginException(),
    ]) {
      final sharer = SystemFileSharer(share: (_) async => throw error);
      expect(err(await sharer.share(png)), isA<SharingUnavailable>());
    }
  });
}
