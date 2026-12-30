import '../../../../core/files/temporary_files.dart';

/// A pasta temporária do PDF.
final class PdfTemporaryFiles extends TemporaryFiles {
  PdfTemporaryFiles({super.temporary, super.sharedFileGrace, super.now})
    : super(folderName, prefix: 'pdf_');

  static const folderName = 'pdf_tools';
}
