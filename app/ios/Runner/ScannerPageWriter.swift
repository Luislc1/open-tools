import UIKit

/// Transforma uma página da câmera em um JPEG sem os dados da foto.
enum ScannerPageWriter {
  struct Failure: Error {}

  /// A imagem é redesenhada: a orientação passa para os pixels, em 8 bits e
  /// sRGB. Do JPEG saem EXIF, GPS, XMP, IPTC, TIFF e MakerNote, que o iOS pode
  /// acrescentar ao gerar o arquivo.
  static func jpeg(from image: UIImage) throws -> Data {
    // `size` já considera a orientação.
    let size = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
    guard size.width >= 1, size.height >= 1 else { throw Failure() }
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    format.preferredRange = .standard
    let upright = UIGraphicsImageRenderer(size: size, format: format).image { _ in
      image.draw(in: CGRect(origin: .zero, size: size))
    }
    guard let encoded = upright.jpegData(compressionQuality: 0.9),
      let clean = try PdfJpeg.stripped(encoded)
    else { throw Failure() }
    return clean
  }
}

#if DEBUG
  /// Entrega ao teste de integração o que a câmera, que o simulador não tem,
  /// entregaria ao [ScannerPageWriter]. Não existe no app publicado.
  final class ScannerPageTest: ScannerPageTestApi {
    func writePage(sourcePath: String, folder: String, prefix: String) throws -> String {
      let source = URL(fileURLWithPath: sourcePath).resolvingSymlinksInPath()
      guard let target = TemporaryFolder.allowed(folder), TemporaryFolder.isValidPrefix(prefix),
        source.deletingLastPathComponent().path == target.path,
        let image = UIImage(contentsOfFile: source.path)
      else { throw PigeonError(code: "failed", message: nil, details: nil) }
      let name = "\(prefix)\(UUID().uuidString).jpg"
      do {
        try ScannerPageWriter.jpeg(from: image).write(to: target.appendingPathComponent(name))
      } catch {
        throw PigeonError(code: "failed", message: nil, details: nil)
      }
      return (folder as NSString).appendingPathComponent(name)
    }
  }
#endif
