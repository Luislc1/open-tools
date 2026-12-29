import CoreImage
import Foundation
import ImageIO

/// Lê os QR Codes de um PNG com o detector do Core Image. A comparação com o
/// texto esperado fica no Dart, para o conteúdo trafegar uma vez só.
///
/// Core Image, e não Vision: os dois leram os mesmos casos, mas o Vision
/// depende de um contexto de inferência que o simulador nem sempre cria.
///
/// Os erros levam só um código fixo, sem caminho nem conteúdo, que pode ter
/// senha de Wi-Fi.
final class QrReader: QrReaderApi {
  func readQrCodes(path: String) async throws -> [String] {
    try await withCheckedThrowingContinuation { continuation in
      DispatchQueue.global(qos: .userInitiated).async {
        continuation.resume(with: Result { try Self.read(path) })
      }
    }
  }

  private static func read(_ path: String) throws -> [String] {
    try autoreleasepool {
      guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
        isWholePng(data),
        let source = CGImageSourceCreateWithData(data as CFData, nil),
        fitsLimit(source),
        let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
      else { throw failure("unreadable-image") }

      guard
        let detector = CIDetector(
          ofType: CIDetectorTypeQRCode,
          context: nil,
          options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
      else { throw failure("detector-unavailable") }

      return detector.features(in: CIImage(cgImage: image))
        .compactMap { ($0 as? CIQRCodeFeature)?.messageString }
    }
  }

  /// O maior lado que o app exporta. Acima disso a decodificação gasta memória
  /// demais (753 MB de pico em 8192).
  private static let maxSide = 4096

  /// Lê as dimensões do cabeçalho, sem decodificar a imagem.
  private static func fitsLimit(_ source: CGImageSource) -> Bool {
    guard
      let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil)
        as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int
    else { return false }
    return width <= maxSide && height <= maxSide
  }

  /// O ImageIO aceita um PNG cortado ao meio e entrega a parte que falta em
  /// branco, o que pareceria "nenhum código". Por isso confere o começo e o fim.
  private static func isWholePng(_ data: Data) -> Bool {
    let signature: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
    let end: [UInt8] = [0, 0, 0, 0, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82]
    return data.starts(with: signature) && data.suffix(end.count).elementsEqual(end)
  }

  private static func failure(_ code: String) -> PigeonError {
    PigeonError(code: code, message: nil, details: nil)
  }
}
