import 'package:share_plus/share_plus.dart';

import '../../../../core/result.dart';
import '../../domain/file_sharer.dart';

/// [FileSharer] pela folha de compartilhamento do iOS.
///
/// No iPad, o plugin ancora a folha no centro da tela quando não recebe origem.
final class SystemFileSharer implements FileSharer {
  SystemFileSharer({Future<ShareResult> Function(ShareParams)? share})
    : _share = share ?? SharePlus.instance.share;

  final Future<ShareResult> Function(ShareParams) _share;

  @override
  Future<Result<ShareOutcome>> share(ExportedFile file) async {
    try {
      final result = await _share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: switch (file.format) {
                QrExportFormat.png => 'image/png',
                QrExportFormat.svg => 'image/svg+xml',
              },
            ),
          ],
        ),
      );
      return switch (result.status) {
        ShareResultStatus.success => const Ok(ShareOutcome.completed),
        ShareResultStatus.dismissed => const Ok(ShareOutcome.cancelled),
        ShareResultStatus.unavailable => const Err(SharingUnavailable()),
      };
    } on Exception {
      return const Err(SharingUnavailable());
    }
  }
}
