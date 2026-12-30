import CoreGraphics
import Foundation
import ImageIO
import os

/// Lê as imagens e as desenha no PDF, uma por página.
///
/// Só os pixels e o perfil de cor chegam ao arquivo: nenhum dicionário de
/// propriedades da imagem é levado adiante.
enum PdfImagePages {
  enum Failure: Error { case unreadable, unsupportedFormat, outOfMemory }

  struct Info {
    let width: Int
    let height: Int
    let orientation: Int
  }

  /// Uma imagem pronta para desenhar.
  struct Drawable {
    let image: CGImage

    /// Quanto ela deve ocupar no arquivo, para conferir o espaço antes.
    let estimatedBytes: Int64
  }

  private enum Format { case jpeg, png, heic }

  /// Qualidade do JPEG em que o HEIC é convertido.
  private static let heicQuality = 0.92

  /// Lê o cabeçalho e confere se o arquivo está inteiro, sem decodificar.
  static func info(path: String) throws -> Info {
    let (source, index, data, format) = try open(path: path)
    // O ImageIO dá como completo um JPEG ou um PNG cortado.
    switch format {
    case .jpeg: _ = try stripped(data)
    case .png: try requireWholePng(data)
    case .heic: try requireWholeHeic(data)
    }
    guard
      let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int,
      width > 0, height > 0
    else { throw Failure.unreadable }
    let orientation = properties[kCGImagePropertyOrientation] as? Int ?? 1
    return Info(
      width: width, height: height,
      orientation: (1...8).contains(orientation) ? orientation : 1)
  }

  static func load(path: String) throws -> Drawable {
    let (source, index, data, format) = try open(path: path)
    switch format {
    case .jpeg:
      if let jpeg = try stripped(data), let drawable = passThrough(jpeg) {
        return drawable
      }
      // Um JPEG que o PDF não aceita como está vai como pixels, sem perda.
      return try decoded(source, index)
    case .png:
      try requireWholePng(data)
      return try decoded(source, index)
    case .heic:
      try requireWholeHeic(data)
      let image = try decoded(source, index).image
      let output = NSMutableData()
      guard
        let destination = CGImageDestinationCreateWithData(
          output, "public.jpeg" as CFString, 1, nil)
      else { throw Failure.unreadable }
      CGImageDestinationAddImage(
        destination, image,
        [kCGImageDestinationLossyCompressionQuality: heicQuality] as CFDictionary)
      // O codificador põe um EXIF próprio, que sai como o de qualquer JPEG.
      guard
        CGImageDestinationFinalize(destination),
        let jpeg = try stripped(output as Data),
        let drawable = passThrough(jpeg)
      else { throw Failure.unreadable }
      return drawable
    }
  }

  /// Desenha [image], como está gravada, no retângulo [rect] em que ela é
  /// vista, aplicando a marca EXIF [orientation].
  static func draw(_ image: CGImage, in rect: CGRect, orientation: Int, context: CGContext) {
    context.saveGState()
    context.translateBy(x: rect.minX, y: rect.minY)
    context.scaleBy(x: rect.width, y: rect.height)
    // Leva o quadrado de lado 1 da imagem gravada ao da imagem vista. No PDF,
    // o eixo vertical sobe.
    switch orientation {
    case 2: context.concatenate(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 1, ty: 0))
    case 3: context.concatenate(CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: 1, ty: 1))
    case 4: context.concatenate(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 1))
    case 5: context.concatenate(CGAffineTransform(a: 0, b: -1, c: -1, d: 0, tx: 1, ty: 1))
    case 6: context.concatenate(CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: 1))
    case 7: context.concatenate(CGAffineTransform(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0))
    case 8: context.concatenate(CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 1, ty: 0))
    default: break
    }
    context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
    context.restoreGState()
  }

  private static func stripped(_ jpeg: Data) throws -> Data? {
    do { return try PdfJpeg.stripped(jpeg) } catch { throw Failure.unreadable }
  }

  /// Anda pelos blocos, depois da assinatura de 8 bytes, até o `IEND`. Cada um
  /// tem tamanho, tipo, dados e conferência.
  private static func requireWholePng(_ data: Data) throws {
    var at = 8
    while at + 12 <= data.count {
      let head = [UInt8](data[at..<(at + 8)])
      let length = head[0..<4].reduce(0) { $0 << 8 | Int($1) }
      if head[4..<8].elementsEqual("IEND".utf8) { return }
      at += 12 + length
    }
    throw Failure.unreadable
  }

  /// Um HEIC é uma sequência de caixas, cada uma começando pelo próprio tamanho:
  /// 1 manda ler o de 64 bits e 0 vai até o fim. Num arquivo cortado, a última
  /// passa do tamanho dele.
  private static func requireWholeHeic(_ data: Data) throws {
    func number(_ at: Int, _ count: Int) -> UInt64 {
      data[at..<(at + count)].reduce(0) { $0 << 8 | UInt64($1) }
    }
    var at = 0
    while at + 8 <= data.count {
      var size = number(at, 4)
      if size == 0 { return }
      if size == 1, at + 16 <= data.count { size = number(at + 8, 8) }
      guard size >= 8, size <= UInt64(data.count - at) else { throw Failure.unreadable }
      at += Int(size)
    }
  }

  private static func open(path: String) throws -> (CGImageSource, Int, Data, Format) {
    guard
      let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe),
      !data.isEmpty
    else { throw Failure.unreadable }
    let format = try format(of: data)
    let options = [kCGImageSourceShouldCache: false] as CFDictionary
    guard let source = CGImageSourceCreateWithData(data as CFData, options),
      CGImageSourceGetCount(source) > 0
    else { throw Failure.unreadable }
    // Um HEIC pode guardar várias imagens; a foto é a principal.
    let index = format == .heic ? CGImageSourceGetPrimaryImageIndex(source) : 0
    return (source, index, data, format)
  }

  /// Pelos primeiros bytes, nunca pela extensão.
  private static func format(of data: Data) throws -> Format {
    let head = [UInt8](data.prefix(64))
    if head.starts(with: [0xFF, 0xD8, 0xFF]) { return .jpeg }
    if head.starts(with: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) { return .png }
    if isHeic(head) { return .heic }
    throw Failure.unsupportedFormat
  }

  /// A caixa `ftyp`: tamanho, tipo, marca principal, versão e marcas
  /// compatíveis, de 4 bytes cada.
  private static func isHeic(_ head: [UInt8]) -> Bool {
    guard head.count >= 16, head[4..<8].elementsEqual("ftyp".utf8) else { return false }
    let size = head[0..<4].reduce(0) { $0 << 8 | Int($1) }
    func brand(_ at: Int) -> String { String(decoding: head[at..<(at + 4)], as: UTF8.self) }
    let heic: Set<String> = ["heic", "heix", "heim", "heis"]
    if heic.contains(brand(8)) { return true }
    // `mif1` e `msf1` também são usados pelo AVIF, que não é aceito.
    guard brand(8) == "mif1" || brand(8) == "msf1" else { return false }
    return stride(from: 16, through: min(size, head.count) - 4, by: 4).contains {
      heic.contains(brand($0))
    }
  }

  /// Recusa antes de abrir os pixels, se não couberem: sem isso o iOS encerra o
  /// app. Quando o sistema não informa a memória livre, deixa tentar.
  private static func requireMemory(_ source: CGImageSource, _ index: Int) throws {
    let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
    let width = properties?[kCGImagePropertyPixelWidth] as? Int ?? 0
    let height = properties?[kCGImagePropertyPixelHeight] as? Int ?? 0
    let available = os_proc_available_memory()
    if available > 0, width * height * 4 > available { throw Failure.outOfMemory }
  }

  /// O Core Graphics grava os bytes do JPEG no PDF, como DCT.
  private static func passThrough(_ jpeg: Data) -> Drawable? {
    guard
      let provider = CGDataProvider(data: jpeg as CFData),
      let image = CGImage(
        jpegDataProviderSource: provider, decode: nil, shouldInterpolate: true,
        intent: .defaultIntent)
    else { return nil }
    return Drawable(image: image, estimatedBytes: Int64(jpeg.count))
  }

  private static func decoded(_ source: CGImageSource, _ index: Int) throws -> Drawable {
    try requireMemory(source, index)
    let options = [kCGImageSourceShouldCache: false] as CFDictionary
    guard
      let image = CGImageSourceCreateImageAtIndex(source, index, options),
      CGImageSourceGetStatusAtIndex(source, index) == .statusComplete
    else { throw Failure.unreadable }
    // O pior caso: os pixels sem compressão nenhuma.
    return Drawable(image: image, estimatedBytes: Int64(image.width) * Int64(image.height) * 4)
  }
}
