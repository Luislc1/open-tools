import 'dart:io';

import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/core/sharing/system_file_sharer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/qr_generator/support/results.dart';

void main() {
  const png = SharedFile(path: '/t/a.png', mimeType: 'image/png');
  const svg = SharedFile(path: '/t/a.svg', mimeType: 'image/svg+xml');

  SystemFileSharer answering(ShareResultStatus status) =>
      SystemFileSharer(share: (_) async => ShareResult('', status));

  test('entrega só os arquivos, todos na mesma folha, com o tipo', () async {
    final asked = <ShareParams>[];
    final sharer = SystemFileSharer(
      share: (params) async {
        asked.add(params);
        return const ShareResult('x', ShareResultStatus.success);
      },
    );

    await sharer.share([png, svg]);

    final params = asked.single;
    expect(
      [for (final file in params.files!) (file.path, file.mimeType)],
      [('/t/a.png', 'image/png'), ('/t/a.svg', 'image/svg+xml')],
    );
    expect(params.text ?? params.subject ?? params.title, isNull);
  });

  test('concluído, cancelado e indisponível', () async {
    expect(
      ok(await answering(ShareResultStatus.success).share([png])),
      ShareOutcome.completed,
    );
    expect(
      ok(await answering(ShareResultStatus.dismissed).share([png])),
      ShareOutcome.cancelled,
    );
    expect(
      err(await answering(ShareResultStatus.unavailable).share([png])),
      isA<SharingUnavailable>(),
    );
  });

  test('exceção do plugin vira falha', () async {
    for (final error in [
      PlatformException(code: 'error'),
      MissingPluginException(),
    ]) {
      final sharer = SystemFileSharer(share: (_) async => throw error);
      expect(err(await sharer.share([png])), isA<SharingUnavailable>());
    }
  });

  test('lista vazia e nome com barra são erro de programação', () async {
    final sharer = answering(ShareResultStatus.success);

    await expectLater(sharer.share([]), throwsArgumentError);
    for (final name in ['', '.', '..', 'a/b.pdf']) {
      await expectLater(
        sharer.share([
          SharedFile(path: '/t/a.pdf', mimeType: 'application/pdf', name: name),
        ]),
        throwsArgumentError,
      );
    }
  });

  group('nome sugerido', () {
    late Directory root;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('share_');
    });
    tearDown(() => root.delete(recursive: true));

    SharedFile pdf(String file, {String? name, String content = 'x'}) {
      File('${root.path}/$file').writeAsStringSync(content);
      return SharedFile(
        path: '${root.path}/$file',
        mimeType: 'application/pdf',
        name: name,
      );
    }

    /// O nome e o conteúdo do que a folha recebeu.
    Future<List<(String, String)>> received(ShareParams params) async => [
      for (final file in params.files!)
        (file.path.split('/').last, await File(file.path).readAsString()),
    ];

    List<String> left() => [
      for (final entry in root.listSync(recursive: true))
        if (entry is File) entry.path.substring(root.path.length + 1),
    ]..sort();

    test('a folha recebe cada arquivo com o nome pedido', () async {
      var delivered = <(String, String)>[];
      final sharer = SystemFileSharer(
        share: (params) async {
          delivered = await received(params);
          return const ShareResult('x', ShareResultStatus.success);
        },
      );

      ok(
        await sharer.share([
          pdf('1.pdf', name: 'contrato-01.pdf', content: 'um'),
          pdf('2.pdf', name: 'contrato-01.pdf', content: 'dois'),
          pdf('cardapio.pdf', content: 'três'),
        ]),
      );

      expect(delivered, [
        ('contrato-01.pdf', 'um'),
        ('contrato-01.pdf', 'dois'),
        ('cardapio.pdf', 'três'),
      ]);
      // Os originais continuam, e as cópias ficam para o destino ler.
      expect(left(), hasLength(5));
      expect(left(), containsAll(['1.pdf', '2.pdf', 'cardapio.pdf']));
    });

    test(
      'cancelar uma segunda entrega não apaga a cópia já entregue',
      () async {
        final delivered = <String>[];
        var status = ShareResultStatus.success;
        final sharer = SystemFileSharer(
          share: (params) async {
            delivered.add(params.files!.single.path);
            return ShareResult('', status);
          },
        );
        final file = pdf('1.pdf', name: 'contrato.pdf');

        await sharer.share([file]);
        status = ShareResultStatus.dismissed;
        await sharer.share([file]);

        expect(delivered.last, isNot(delivered.first));
        expect(File(delivered.first).existsSync(), isTrue);
        expect(File(delivered.last).existsSync(), isFalse);
      },
    );

    test('nome igual ao do arquivo entrega o original, sem cópia', () async {
      final delivered = <String>[];
      final sharer = SystemFileSharer(
        share: (params) async {
          delivered.add(params.files!.single.path);
          return const ShareResult('x', ShareResultStatus.success);
        },
      );
      final file = pdf('contrato.pdf', name: 'contrato.pdf');

      await sharer.share([file]);

      expect(delivered, [file.path]);
      expect(root.listSync(), hasLength(1));
    });

    test('cancelado, indisponível ou com erro não sobra cópia', () async {
      final sharers = [
        answering(ShareResultStatus.dismissed),
        answering(ShareResultStatus.unavailable),
        SystemFileSharer(share: (_) async => throw MissingPluginException()),
      ];
      final file = pdf('1.pdf', name: 'contrato.pdf');

      for (final sharer in sharers) {
        await sharer.share([file]);
        expect(left(), ['1.pdf']);
      }
    });

    test('um arquivo que sumiu vira falha, sem deixar cópias', () async {
      final sharer = answering(ShareResultStatus.success);
      final result = await sharer.share([
        pdf('1.pdf', name: 'contrato.pdf'),
        SharedFile(
          path: '${root.path}/sumiu.pdf',
          mimeType: 'application/pdf',
          name: 'outro.pdf',
        ),
      ]);

      expect(err(result), isA<SharingUnavailable>());
      expect(left(), ['1.pdf']);
    });

    test('sem espaço para a cópia, a falha diz isso', () async {
      final file = pdf('1.pdf', name: 'contrato.pdf');

      final result = await IOOverrides.runZoned(
        () => answering(ShareResultStatus.success).share([file]),
        createFile: _FullDiskFile.new,
      );

      expect(err(result), isA<SharingOutOfSpace>());
    });
  });
}

/// Arquivo cuja cópia não cabe no aparelho.
class _FullDiskFile implements File {
  _FullDiskFile(this.path);

  @override
  final String path;

  @override
  Future<File> copy(String newPath) async =>
      throw FileSystemException('falha simulada', path, const OSError('', 28));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
