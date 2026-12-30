import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import ImageIO
import Vision
import os

/// O tratamento das fotos do digitalizador, sem a ponte.
///
/// Toda imagem que sai daqui é redesenhada a partir dos pixels, em sRGB, e
/// passa por `PdfJpeg.stripped`: nenhum dado da foto segue, nem miniatura.
///
/// As falhas são as de `PdfImagePages`, de onde vem a conferência do arquivo:
/// formato pelos primeiros bytes (JPEG, PNG ou HEIC) e arquivo inteiro.
enum ScannerImage {
  enum Filter { case original, enhance, grayscale, blackAndWhite }

  /// O mesmo de `ScanImageSize.maxPixels`.
  static let maxPixels = 100_000_000

  /// O mesmo de `PageProcessor.maxPreviewSide`.
  static let maxPreviewSide = 2048

  /// Qualidade do JPEG final, a mesma das páginas da câmera.
  static let pageQuality = 0.9

  static let previewQuality = 0.8

  /// Acima disto de brilho, depois de realçada e em cinza, a página em preto e
  /// branco fica branca. É medido no espaço linear do Core Image. Fixo, e não o
  /// de Otsu, para uma folha quase em branco não virar ruído.
  private static let blackAndWhiteThreshold: Float = 0.45

  /// Abaixo disto, o que o Vision achou não é tratado como folha. Com imagens
  /// desenhadas, folhas ficaram entre 0,92 e 0,99; fundos lisos, perto de 0,55,
  /// e um documento ocupando a foto inteira, até 0,70, com o recorte no meio
  /// dele. Errar para menos deixa a foto inteira, que se ajusta à mão.
  /// **Falta calibrar com fotos reais.**
  private static let minConfidence: VNConfidence = 0.8

  /// O lado em que a folha é procurada: o Vision reduz a foto de qualquer forma.
  private static let detectionSide = 2048

  private static let context = CIContext(options: [.cacheIntermediates: false])

  /// O tamanho como a foto é vista, lido do cabeçalho.
  static func size(path: String) throws -> (width: Int, height: Int) {
    let info = try PdfImagePages.info(path: path)
    // Por divisão: o produto de dois lados enormes estoura.
    guard info.width <= maxPixels / info.height else { throw PdfImagePages.Failure.tooLarge }
    // As orientações de 5 a 8 trocam largura e altura.
    return info.orientation > 4 ? (info.height, info.width) : (info.width, info.height)
  }

  /// Os pixels da foto em pé, com o maior lado de até [side]. Nunca amplia.
  private static func pixels(path: String, side: Int) throws -> CGImage {
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: side,
      kCGImageSourceShouldCache: false,
      kCGImageSourceShouldCacheImmediately: true,
    ]
    guard
      let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe),
      let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateThumbnailAtIndex(
        source, CGImageSourceGetPrimaryImageIndex(source), options as CFDictionary)
    else { throw PdfImagePages.Failure.unreadable }
    return image
  }

  /// Recusa antes de abrir os pixels, se não couberem: sem isso o iOS encerra o
  /// app. São contados a foto decodificada, o resultado e uma folga.
  private static func requireMemory(pixels: Int) throws {
    #if os(iOS)
      let available = os_proc_available_memory()
      // Zero é o sistema sem informar.
      if available > 0, pixels * 12 > available { throw PdfImagePages.Failure.outOfMemory }
    #endif
  }

  /// Os cantos da folha nas coordenadas do Vision, com a origem embaixo à
  /// esquerda, ou vazio sem folha.
  static func detect(path: String) throws -> [CGPoint] {
    let photo = try size(path: path)
    let longest = max(photo.width, photo.height)
    let side = min(detectionSide, longest)
    // A memória é a da imagem reduzida, que é a decodificada.
    let scale = Double(side) / Double(longest)
    try requireMemory(
      pixels: Int(Double(photo.width) * scale) * Int(Double(photo.height) * scale))
    let image = try pixels(path: path, side: side)
    let request = VNDetectDocumentSegmentationRequest()
    #if targetEnvironment(simulator)
      // O simulador nem sempre cria o contexto de inferência da GPU.
      request.usesCPUOnly = true
    #endif
    try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
    guard let sheet = request.results?.first, sheet.confidence >= minConfidence else { return [] }
    return [sheet.topLeft, sheet.topRight, sheet.bottomRight, sheet.bottomLeft]
  }

  /// A página recortada, girada e filtrada. [corners] são os 8 valores de
  /// `PageRecipe.corners`. Sem [maxSide], sai na resolução original.
  static func render(
    path: String, corners: [Double], quarterTurns: Int, filter: Filter, maxSide: Int?,
    checkCancelled: () throws -> Void = {}
  ) throws -> CGImage {
    guard corners.count == 8, corners.allSatisfy({ $0 >= 0 && $0 <= 1 }) else {
      throw PdfImagePages.Failure.unreadable
    }
    let photo = try size(path: path)
    let longest = max(photo.width, photo.height)
    let points = (0..<4).map {
      CGPoint(
        x: corners[2 * $0] * Double(photo.width), y: corners[2 * $0 + 1] * Double(photo.height))
    }
    var side = longest
    var limit: Int?
    if let maxSide {
      let target = min(maxSide, maxPreviewSide, longest)
      limit = target
      // A foto é lida só com o tamanho que o recorte precisa para a prévia.
      let cropped = (0..<4).map {
        hypot(points[$0].x - points[($0 + 1) % 4].x, points[$0].y - points[($0 + 1) % 4].y)
      }.max()!
      let needed = (Double(longest) * Double(target) / max(cropped, 1)).rounded(.up)
      side = Int(min(Double(longest), max(needed, Double(target))))
    }
    let scale = Double(side) / Double(longest)
    try requireMemory(
      pixels: Int(Double(photo.width) * scale) * Int(Double(photo.height) * scale))
    try checkCancelled()

    var image = CIImage(cgImage: try pixels(path: path, side: side))
    let bounds = image.extent
    // O transparente de um PNG vira branco, como o papel.
    image = image.composited(over: CIImage(color: .white).cropped(to: bounds))
    if corners != [0, 0, 1, 0, 1, 1, 0, 1] {
      // No Core Image, o eixo vertical sobe.
      let at = (0..<4).map {
        CGPoint(
          x: corners[2 * $0] * bounds.width, y: (1 - corners[2 * $0 + 1]) * bounds.height)
      }
      let correction = CIFilter.perspectiveCorrection()
      correction.inputImage = image
      correction.topLeft = at[0]
      correction.topRight = at[1]
      correction.bottomRight = at[2]
      correction.bottomLeft = at[3]
      image = try atOrigin(correction.outputImage)
    }
    switch quarterTurns {
    case 1: image = try atOrigin(image.oriented(.right))
    case 2: image = try atOrigin(image.oriented(.down))
    case 3: image = try atOrigin(image.oriented(.left))
    default: break
    }
    image = try filtered(image, filter)

    let size = image.extent.size
    // A correção de perspectiva pode passar do lado ou dos pixels da foto.
    var shrink = min(1, (Double(maxPixels) / Double(size.width * size.height)).squareRoot())
    if let limit { shrink = min(shrink, Double(limit) / Double(max(size.width, size.height))) }
    if shrink < 1 {
      image = try atOrigin(
        image.clampedToExtent()
          .transformed(by: CGAffineTransform(scaleX: shrink, y: shrink), highQualityDownsample: true)
          .cropped(to: CGRect(x: 0, y: 0, width: size.width * shrink, height: size.height * shrink)))
    }
    try checkCancelled()

    let area = CGRect(
      x: 0, y: 0, width: max(1, image.extent.width.rounded(.down)),
      height: max(1, image.extent.height.rounded(.down)))
    defer { context.clearCaches() }
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
      let result = context.createCGImage(image, from: area, format: .RGBA8, colorSpace: space)
    else { throw PdfImagePages.Failure.outOfMemory }
    return result
  }

  private static func atOrigin(_ image: CIImage?) throws -> CIImage {
    guard let image, !image.extent.isEmpty, !image.extent.isInfinite else {
      throw PdfImagePages.Failure.unreadable
    }
    return image.transformed(
      by: CGAffineTransform(translationX: -image.extent.minX, y: -image.extent.minY))
  }

  /// - Realçar: `CIDocumentEnhancer`.
  /// - Tons de cinza: `CIColorControls` sem saturação, que só tira a cor.
  /// - Preto e branco: realça, tira a cor e aplica `CIColorThreshold`, para a
  ///   sombra não virar mancha preta.
  private static func filtered(_ image: CIImage, _ filter: Filter) throws -> CIImage {
    func enhanced(_ input: CIImage) throws -> CIImage {
      let enhancer = CIFilter.documentEnhancer()
      enhancer.inputImage = input
      enhancer.amount = 1
      guard let output = enhancer.outputImage else { throw PdfImagePages.Failure.unreadable }
      return output.cropped(to: input.extent)
    }
    func gray(_ input: CIImage) throws -> CIImage {
      let controls = CIFilter.colorControls()
      controls.inputImage = input
      controls.saturation = 0
      guard let output = controls.outputImage else { throw PdfImagePages.Failure.unreadable }
      return output
    }
    switch filter {
    case .original: return image
    case .enhance: return try enhanced(image)
    case .grayscale: return try gray(image)
    case .blackAndWhite:
      let threshold = CIFilter.colorThreshold()
      threshold.inputImage = try gray(try enhanced(image))
      threshold.threshold = blackAndWhiteThreshold
      guard let output = threshold.outputImage else { throw PdfImagePages.Failure.unreadable }
      return output
    }
  }

  /// O JPEG de [image] sem o EXIF que o codificador põe.
  static func jpeg(_ image: CGImage, quality: Double) throws -> Data {
    let output = NSMutableData()
    guard
      let destination = CGImageDestinationCreateWithData(
        output, "public.jpeg" as CFString, 1, nil)
    else { throw PdfImagePages.Failure.unreadable }
    CGImageDestinationAddImage(
      destination, image,
      [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
    guard CGImageDestinationFinalize(destination),
      let clean = try PdfJpeg.stripped(output as Data)
    else { throw PdfImagePages.Failure.unreadable }
    return clean
  }

  /// O iOS grava no PDF o instante em que ele foi criado, com hora e fuso. Deve
  /// ficar só o dia, que já vai no nome sugerido. Devolve o que escrever por
  /// cima de [pdf], e onde: os outros algarismos viram zero, sem mudar o tamanho
  /// do arquivo nem a posição de nada.
  static func coarsePdfDates(in pdf: Data) -> [(at: Int, bytes: Data)] {
    let blank: Set<UInt8> = [0x00, 0x09, 0x0A, 0x0C, 0x0D, 0x20]
    var patches: [(at: Int, bytes: Data)] = []
    for key in ["/CreationDate", "/ModDate"] {
      var from = pdf.startIndex
      while let found = pdf.range(of: Data(key.utf8), in: from..<pdf.endIndex) {
        from = found.upperBound
        var at = found.upperBound
        // O Core Graphics pode quebrar a linha entre a chave e o valor.
        while at < pdf.endIndex, blank.contains(pdf[at]) { at += 1 }
        guard pdf[at...].starts(with: Data("(D:".utf8)) else { continue }
        // Depois do `(D:`, 8 algarismos são o dia.
        at += 11
        var end = at
        var bytes = Data()
        while end < pdf.endIndex, pdf[end] != UInt8(ascii: ")") {
          switch pdf[end] {
          case UInt8(ascii: "0")...UInt8(ascii: "9"): bytes.append(UInt8(ascii: "0"))
          case UInt8(ascii: "+"), UInt8(ascii: "-"): bytes.append(UInt8(ascii: "Z"))
          default: bytes.append(pdf[end])
          }
          end += 1
        }
        if !bytes.isEmpty { patches.append((at - pdf.startIndex, bytes)) }
      }
    }
    return patches
  }
}
