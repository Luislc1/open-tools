import 'dart:io';

import 'package:file_selector/file_selector.dart';

import '../../../../core/photos/photos.g.dart';
import '../../../../core/photos/system_photo_picker.dart';
import '../../../../core/result.dart';
import '../../domain/pdf_file_picker.dart';
import '../files/pdf_temporary_files.dart';

/// [PdfFilePicker] pelo [SystemPhotoPicker], com as cópias na pasta do PDF.
///
/// O app deve usar uma única instância: os seletores atendem um pedido por vez,
/// e é a instância que os enfileira.
final class SystemPdfFilePicker implements PdfFilePicker {
  SystemPdfFilePicker({
    required PdfTemporaryFiles files,
    OpenDocuments openDocuments = openFiles,
    PhotoPickerApi? gallery,
    Directory? temporary,
  }) : _picker = SystemPhotoPicker(
         files: files,
         openDocuments: openDocuments,
         gallery: gallery,
         temporary: temporary,
       );

  final SystemPhotoPicker _picker;

  @override
  Future<Result<List<PickedFile>>> pickPdfs({
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) async => _translate(
    await _picker.pickDocuments(
      const ['com.adobe.pdf'],
      onProgress: _progress(onProgress),
      cancellation: _cancellation(cancellation),
    ),
  );

  @override
  Future<Result<List<PickedFile>>> pickImages(
    ImageOrigin origin, {
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) async => _translate(
    await _picker.pickImages(
      switch (origin) {
        ImageOrigin.gallery => PhotoSource.gallery,
        ImageOrigin.files => PhotoSource.files,
      },
      onProgress: _progress(onProgress),
      cancellation: _cancellation(cancellation),
    ),
  );

  @override
  Future<void> discard(List<PickedFile> files) =>
      _picker.discard([for (final file in files) file.path]);

  /// Para a abertura do app: apaga a pasta do PDF e as cópias que os seletores
  /// deixaram.
  Future<void> cleanUp() => _picker.cleanUp();

  static PickProgressListener? _progress(PdfProgressListener? listener) =>
      listener == null
      ? null
      : (completed, total) =>
            listener(PdfProcessing(completed: completed, total: total));

  static PickCancellation? _cancellation(PdfCancellation? cancellation) =>
      cancellation == null
      ? null
      : PickCancellation(
          isCancelled: () => cancellation.isCancelled,
          whenCancelled: cancellation.whenCancelled,
        );

  static Result<List<PickedFile>> _translate(Result<List<PickedCopy>> result) =>
      switch (result) {
        Ok(:final value) => Ok(
          List.unmodifiable([
            for (final copy in value)
              PickedFile(path: copy.path, name: copy.name),
          ]),
        ),
        Err(:final failure) => Err(switch (failure) {
          PickCancelled() => const PdfCancelled(),
          PickOutOfSpace() => const PdfOutOfSpace(),
          _ => const PdfOperationFailed(),
        }),
      };
}
