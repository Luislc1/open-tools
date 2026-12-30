import CoreGraphics
import Foundation
import ImageIO
import os

/// Lê as imagens e as desenha no PDF, uma por página.
///
/// Só os pixels e o perfil de cor chegam ao arquivo: nenhum dicionário de
/// propriedades da imagem é levado adiante.
///
/// Ficam no PDF, e são conhecidos: o perfil ICC da foto, inteiro, com os textos
/// que ele tiver; e o `Producer` e a data de geração, que o iOS põe no arquivo.
enum PdfImagePages {
  enum Failure: Error { case unreadable, unsupportedFormat, tooLarge, outOfMemory }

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

  /// Uma imagem aberta, com o que o cabeçalho diz dela.
  private struct Opened {
    let source: CGImageSource
    let index: Int
    let data: Data
    let format: Format

    /// Os bytes limpos de um JPEG que o PDF aceita como está.
    let jpeg: Data?

    let properties: [CFString: Any]
    let width: Int
    let height: Int

    /// 8 com mais de 8 bits por canal, como o PNG de 16 e o HEIC de 10.
    var bytesPerPixel: Int {
      properties[kCGImagePropertyDepth] as? Int ?? 8 > 8 ? 8 : 4
    }
  }

  /// O mesmo de `PdfImage.maxPixels`, conferido aqui sem depender do Dart.
  private static let maxPixels = 100_000_000

  /// Qualidade do JPEG em que o HEIC é convertido.
  private static let heicQuality = 0.92

  /// Lê o cabeçalho e confere se o arquivo está inteiro, sem decodificar.
  static func info(path: String) throws -> Info {
    let opened = try open(path: path)
    let orientation = opened.properties[kCGImagePropertyOrientation] as? Int ?? 1
    return Info(
      width: opened.width, height: opened.height,
      orientation: (1...8).contains(orientation) ? orientation : 1)
  }

  /// Entrega a imagem pronta a [use], que a desenha. A memória que ela ocupa
  /// fica reservada até [use] terminar, porque os pixels podem só ser abertos no
  /// desenho.
  static func load<T>(path: String, _ use: (Drawable) throws -> T) throws -> T {
    let opened = try open(path: path, cleaning: true)
    let pixels = try pixelCount(opened.width, opened.height)
    let bytes = pixels * opened.bytesPerPixel
    // Criar a imagem de um JPEG ainda não abre os pixels.
    if opened.format == .jpeg, let jpeg = opened.jpeg, let drawable = passThrough(jpeg) {
      _ = try pixelCount(drawable.image.width, drawable.image.height)
      return try reserving(bytes) { try use(drawable) }
    }
    // Um JPEG que o PDF não aceita como está vai como pixels. A imagem
    // decodificada e a redesenhada ficam na memória ao mesmo tempo.
    return try reserving(opened.format == .jpeg ? 2 * bytes : bytes) {
      try use(try pixelDrawable(opened))
    }
  }

  private static func pixelDrawable(_ opened: Opened) throws -> Drawable {
    switch opened.format {
    case .jpeg:
      return drawable(try redrawn(try decoded(opened)), bytesPerPixel: opened.bytesPerPixel)
    case .png:
      return drawable(try decoded(opened), bytesPerPixel: opened.bytesPerPixel)
    case .heic:
      let image = try decoded(opened)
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

  /// O mesmo de `AppleImageThumbnailer.maxThumbnailSide`.
  private static let maxThumbnailSide = 2048

  /// JPEG da imagem como é vista, com o maior lado de até [maxSide] pixels e
  /// sem metadados. O ImageIO a reduz na leitura, sem entregar o original.
  /// [checkCancelled] lança se o pedido foi cancelado enquanto esperava memória.
  static func thumbnail(
    path: String, maxSide: Int, checkCancelled: () throws -> Void
  ) throws -> Data {
    // O Dart já limita; repetido aqui porque é a memória que está em jogo.
    let side = min(maxSide, maxThumbnailSide)
    guard side > 0 else { throw Failure.unreadable }
    let opened = try open(path: path)
    let pixels = try pixelCount(opened.width, opened.height)
    return try reserving(pixels * opened.bytesPerPixel) {
      try checkCancelled()
      let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: side,
        kCGImageSourceShouldCache: false,
        // Decodifica já, dentro da reserva de memória.
        kCGImageSourceShouldCacheImmediately: true,
      ]
      guard
        let image = CGImageSourceCreateThumbnailAtIndex(
          opened.source, opened.index, options as CFDictionary)
      else { throw Failure.unreadable }
      return try thumbnailJpeg(image)
    }
  }

  /// Sobre branco, como no PDF, e em sRGB: o perfil da foto não segue.
  private static func thumbnailJpeg(_ image: CGImage) throws -> Data {
    let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
    guard
      let space = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
        bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
    else { throw Failure.unreadable }
    context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    context.fill(bounds)
    context.draw(image, in: bounds)
    let output = NSMutableData()
    guard
      let copy = context.makeImage(),
      let destination = CGImageDestinationCreateWithData(
        output, "public.jpeg" as CFString, 1, nil)
    else { throw Failure.unreadable }
    CGImageDestinationAddImage(destination, copy, nil)
    // Tira o EXIF que o codificador põe.
    guard CGImageDestinationFinalize(destination), let jpeg = try stripped(output as Data)
    else { throw Failure.unreadable }
    return jpeg
  }

  private static let memory = NSCondition()

  /// Quanto as miniaturas e a página em desenho podem ocupar. Só com [memory]
  /// fechado.
  private static var reserved = 0

  /// Recusa antes de abrir os pixels, se não couberem: sem isso o iOS encerra o
  /// app. Conta o que as outras reservas podem ocupar: se só não couber por
  /// causa delas, espera a vez. Quando o sistema não informa a memória livre,
  /// deixa tentar. Não se reserva de dentro de [work].
  private static func reserving<T>(_ bytes: Int, _ work: () throws -> T) throws -> T {
    memory.lock()
    while true {
      let available = os_proc_available_memory()
      if available == 0 || reserved + bytes <= available { break }
      if reserved == 0 {
        memory.unlock()
        throw Failure.outOfMemory
      }
      memory.wait()
    }
    reserved += bytes
    memory.unlock()
    defer {
      memory.lock()
      reserved -= bytes
      memory.broadcast()
      memory.unlock()
    }
    // O que [work] soltar sai antes de a reserva acabar.
    return try autoreleasepool(invoking: work)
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

  private static func stripped(_ jpeg: Data, copying: Bool = true) throws -> Data? {
    do { return try PdfJpeg.stripped(jpeg, copying: copying) } catch is PdfJpeg.Unsupported {
      throw Failure.unsupportedFormat
    } catch {
      throw Failure.unreadable
    }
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

  /// Com [cleaning], um JPEG volta com a cópia limpa; sem, é só conferido.
  private static func open(path: String, cleaning: Bool = false) throws -> Opened {
    guard
      let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe),
      !data.isEmpty
    else { throw Failure.unreadable }
    let format = try format(of: data)
    // O ImageIO dá como completo um JPEG ou um PNG cortado. O JPEG é conferido
    // antes dele, para o tipo recusado não depender do que o ImageIO abre.
    var jpeg: Data?
    switch format {
    case .jpeg: jpeg = try stripped(data, copying: cleaning)
    case .png: try requireWholePng(data)
    case .heic: try requireWholeHeic(data)
    }
    let options = [kCGImageSourceShouldCache: false] as CFDictionary
    guard let source = CGImageSourceCreateWithData(data as CFData, options),
      CGImageSourceGetCount(source) > 0
    else { throw Failure.unreadable }
    // Um HEIC pode guardar várias imagens; a foto é a principal.
    let index = format == .heic ? CGImageSourceGetPrimaryImageIndex(source) : 0
    guard
      let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int,
      width > 0, height > 0
    else { throw Failure.unreadable }
    return Opened(
      source: source, index: index, data: data, format: format, jpeg: jpeg,
      properties: properties, width: width, height: height)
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

  private static func pixelCount(_ width: Int, _ height: Int) throws -> Int {
    let (pixels, overflow) = width.multipliedReportingOverflow(by: height)
    guard !overflow, pixels <= maxPixels else { throw Failure.tooLarge }
    return pixels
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

  private static func decoded(_ opened: Opened) throws -> CGImage {
    let options = [kCGImageSourceShouldCache: false] as CFDictionary
    guard
      let image = CGImageSourceCreateImageAtIndex(opened.source, opened.index, options),
      CGImageSourceGetStatusAtIndex(opened.source, opened.index) == .statusComplete
    else { throw Failure.unreadable }
    _ = try pixelCount(image.width, image.height)
    return image
  }

  /// Os pixels de [image] num bitmap novo. A imagem que vem do arquivo de um
  /// JPEG leva o arquivo junto: o Core Graphics o copiaria inteiro para o PDF,
  /// com os metadados.
  private static func redrawn(_ image: CGImage) throws -> CGImage {
    var space = CGColorSpaceCreateDeviceRGB()
    if let own = image.colorSpace, own.supportsOutput,
      [.rgb, .monochrome, .cmyk].contains(own.model)
    {
      space = own
    }
    // Mais de 8 bits seguem com 16, para não perder precisão.
    let deep = image.bitsPerComponent > 8
    var layout = space.model == .rgb ? CGImageAlphaInfo.noneSkipLast.rawValue : 0
    if deep { layout |= CGBitmapInfo.byteOrder16Little.rawValue }
    guard
      let context = CGContext(
        data: nil, width: image.width, height: image.height, bitsPerComponent: deep ? 16 : 8,
        bytesPerRow: 0, space: space, bitmapInfo: layout)
    else { throw Failure.unreadable }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    guard let copy = context.makeImage() else { throw Failure.outOfMemory }
    return copy
  }

  /// O pior caso no arquivo: os pixels sem compressão nenhuma.
  private static func drawable(_ image: CGImage, bytesPerPixel: Int) -> Drawable {
    Drawable(
      image: image,
      estimatedBytes: Int64(image.width) * Int64(image.height) * Int64(bytesPerPixel))
  }
}
