import Accelerate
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
  enum Filter { case original, vivid, lighten, grayscale, blackAndWhite }

  /// O mesmo de `ScanImageSize.maxPixels`.
  static let maxPixels = 100_000_000

  /// O mesmo de `PageProcessor.maxPreviewSide`.
  static let maxPreviewSide = 2048

  /// Qualidade do JPEG final, a mesma das páginas da câmera.
  static let pageQuality = 0.9

  static let previewQuality = 0.8

  // Os filtros. Os valores de cor vão de 0 a 1, já codificados em sRGB, e os
  // tamanhos são frações do maior lado, para a prévia sair como a exportação.
  // **Falta calibrar com fotos reais.**

  /// O lado da cópia reduzida em que a luz do papel é estimada e os níveis são
  /// medidos. É a mesma conta na prévia e na exportação.
  private static let lightSide = 512

  /// O raio do fechamento morfológico. Precisa passar da altura de um traço de
  /// marca-texto, para ele não ser tomado como sombra.
  private static let closingRadius = 0.02

  /// O raio de um segundo fechamento, mais largo, que atravessa tarjas, blocos
  /// de cor e figuras de até o dobro disso.
  private static let wideClosingRadius = 0.15

  /// Quanto a luz local é da luz larga. Abaixo do começo, a área é tratada como
  /// desenho, e vale a luz larga; acima do fim, como sombra, e vale a local. No
  /// meio, as duas são misturadas.
  private static let objectRatio: ClosedRange<CGFloat> = 0.45...0.6

  /// O desfoque da estimativa de luz, para não sobrar o desenho do fechamento.
  private static let lightBlur = 0.015

  /// A luz mínima. Sem ela, uma área escura maior que o fechamento, como uma
  /// tarja preta, seria dividida por si mesma e sairia branca.
  private static let lightFloor: CGFloat = 0.2

  /// Como o resultado sem sombra é esticado entre o preto e o branco.
  private struct Levels {
    /// O percentil do brilho que vira preto, a fração dele usada e o teto, para
    /// uma folha quase em branco não virar mancha.
    let blackPercentile: Double
    let blackShare: Double
    let blackLimit: Double

    /// O branco fica [whiteMargin] abaixo do brilho do papel, para o grão dele
    /// sumir, sem sair de [whiteRange].
    let whiteMargin: Double
    let whiteRange: ClosedRange<Double>

    /// Acima de 1, escurece os meios-tons, onde fica o traço fino.
    let gamma: Float
  }

  /// O papel é o brilho que [paperPercentile] dos pontos não passam.
  private static let paperPercentile = 0.4

  private static let strongLevels = Levels(
    blackPercentile: 0.01, blackShare: 0.9, blackLimit: 0.35,
    whiteMargin: 0.04, whiteRange: 0.75...0.95, gamma: 1.25)

  private static let softLevels = Levels(
    blackPercentile: 0.01, blackShare: 0.6, blackLimit: 0.25,
    whiteMargin: 0.02, whiteRange: 0.8...0.97, gamma: 1.15)

  private static let vividSaturation: Float = 1.15

  /// Preto e branco: o raio da média local, quanto abaixo dela já é tinta, o
  /// brilho abaixo do qual é sempre tinta (o miolo de uma área cheia, igual à
  /// própria média) e a inclinação da passagem, para a borda não serrilhar.
  private static let localRadius = 0.015
  private static let localOffset: CGFloat = 0.12
  private static let inkFloor: CGFloat = 0.55
  private static let inkSlope: CGFloat = 12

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
    // Em pixels inteiros: a borda pela metade entraria na conta dos filtros.
    image = image.cropped(
      to: CGRect(
        x: 0, y: 0, width: max(1, image.extent.width.rounded(.down)),
        height: max(1, image.extent.height.rounded(.down))))
    // Depois de reduzir, para a prévia não filtrar pontos que serão jogados fora.
    image = try filtered(image, filter)
    try checkCancelled()

    defer { context.clearCaches() }
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
      let result = context.createCGImage(image, from: image.extent, format: .RGBA8, colorSpace: space)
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

  /// Todos, menos o original, tiram antes a sombra e a luz desigual, dividindo
  /// a página pela luz estimada do papel:
  /// - Cores vivas: cada cor é dividida pela própria luz, o que também branqueia
  ///   o papel amarelado; depois níveis fortes, saturação e nitidez.
  /// - Clarear: as três cores são divididas pela mesma luz, o que mantém o tom
  ///   do papel e das tintas; depois níveis suaves.
  /// - Tons de cinza: o tratamento das cores vivas, em cinza.
  /// - Preto e branco: o cinza, com limiar em relação à média de cada região.
  ///
  /// As contas são nos valores codificados em sRGB, e não nos lineares do Core
  /// Image. O antigo Realçar (`CIDocumentEnhancer`) saiu: deixava a sombra
  /// visível, e Cores vivas e Clarear fazem o que ele prometia.
  private static func filtered(_ image: CIImage, _ filter: Filter) throws -> CIImage {
    if filter == .original { return image }
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
      let encoded = image.matchedFromWorkingSpace(to: space)
    else { throw PdfImagePages.Failure.unreadable }
    let flat = try flattened(encoded, perChannel: filter != .lighten)
    let result: CIImage
    switch filter {
    case .original, .vivid:
      let controls = CIFilter.colorControls()
      controls.inputImage = try leveled(flat.page, sample: flat.sample, strongLevels)
      controls.saturation = vividSaturation
      result = try sharpened(try clamped(try output(controls.outputImage)))
    case .lighten:
      result = try leveled(flat.page, sample: flat.sample, softLevels)
    case .grayscale:
      result = try sharpened(
        try leveled(try gray(flat.page), sample: flat.sample, strongLevels))
    case .blackAndWhite:
      result = try binarized(
        try leveled(try gray(flat.page), sample: flat.sample, strongLevels))
    }
    guard let managed = result.cropped(to: image.extent).matchedToWorkingSpace(from: space) else {
      throw PdfImagePages.Failure.unreadable
    }
    return managed
  }

  private static func output(_ image: CIImage?) throws -> CIImage {
    guard let image else { throw PdfImagePages.Failure.unreadable }
    return image
  }

  /// A página sem a luz desigual, e a cópia reduzida dela, onde os níveis são
  /// medidos. A luz do papel é um fechamento morfológico (o máximo apaga a
  /// tinta, o mínimo devolve as bordas das sombras) seguido de desfoque. Sem
  /// [perChannel], a luz é uma só para as três cores.
  private static func flattened(
    _ image: CIImage, perChannel: Bool
  ) throws -> (page: CIImage, sample: CIImage) {
    let size = image.extent.size
    let scale = min(1, Double(lightSide) / Double(max(size.width, size.height)))
    let width = max(1, (size.width * scale).rounded())
    let height = max(1, (size.height * scale).rounded())
    // Desenhada uma vez: a foto inteira não é lida de novo a cada conta.
    let small = try baked(
      image.clampedToExtent().transformed(
        by: CGAffineTransform(scaleX: width / size.width, y: height / size.height),
        highQualityDownsample: true
      ).cropped(to: CGRect(x: 0, y: 0, width: width, height: height)))
    let longest = Float(max(width, height))

    let paper = try perChannel ? small : gray(small)
    let local = try closed(paper, radius: longest * Float(closingRadius), longest: longest)
    let wide = try closed(paper, radius: longest * Float(wideClosingRadius), longest: longest)

    // Quanto de cada luz usar, ponto a ponto, pelo brilho delas.
    let ratio = CIFilter.divideBlendMode()
    ratio.inputImage = try gray(wide)
    ratio.backgroundImage = try gray(local)
    let slope = 1 / (objectRatio.upperBound - objectRatio.lowerBound)
    let weight = try clamped(
      try linear(
        try output(ratio.outputImage).cropped(to: small.extent), gain: slope,
        bias: -objectRatio.lowerBound * slope))
    let mix = CIFilter.blendWithMask()
    mix.inputImage = local
    mix.backgroundImage = wide
    mix.maskImage = weight
    let floor = CIFilter.colorClamp()
    floor.inputImage = mix.outputImage
    floor.minComponents = CIVector(x: lightFloor, y: lightFloor, z: lightFloor, w: 1)
    floor.maxComponents = CIVector(x: 1, y: 1, z: 1, w: 1)
    let light = try baked(try output(floor.outputImage).cropped(to: small.extent))

    func divided(_ page: CIImage, by light: CIImage) throws -> CIImage {
      let divide = CIFilter.divideBlendMode()
      divide.inputImage = light
      divide.backgroundImage = page
      return try clamped(try output(divide.outputImage).cropped(to: page.extent))
    }
    let enlarged = light.clampedToExtent().transformed(
      by: CGAffineTransform(scaleX: size.width / width, y: size.height / height))
    return (
      try divided(image, by: enlarged.cropped(to: image.extent)),
      try divided(small, by: light))
  }

  /// O fechamento morfológico de [paper] com [radius], desfocado.
  private static func closed(_ paper: CIImage, radius: Float, longest: Float) throws -> CIImage {
    let dilate = CIFilter.morphologyMaximum()
    dilate.inputImage = paper.clampedToExtent()
    dilate.radius = max(1, radius)
    let erode = CIFilter.morphologyMinimum()
    erode.inputImage = dilate.outputImage
    erode.radius = dilate.radius
    let blur = CIFilter.gaussianBlur()
    blur.inputImage = erode.outputImage
    blur.radius = longest * Float(lightBlur)
    return try baked(try output(blur.outputImage).cropped(to: paper.extent))
  }

  /// [image], pequena, desenhada na memória com os valores que tem.
  private static func baked(_ image: CIImage) throws -> CIImage {
    let width = Int(image.extent.width)
    let height = Int(image.extent.height)
    var pixels = Data(count: width * height * 4)
    try pixels.withUnsafeMutableBytes { buffer in
      guard let base = buffer.baseAddress else { throw PdfImagePages.Failure.outOfMemory }
      context.render(
        image, toBitmap: base, rowBytes: width * 4, bounds: image.extent, format: .RGBA8,
        colorSpace: nil)
    }
    return CIImage(
      bitmapData: pixels, bytesPerRow: width * 4, size: CGSize(width: width, height: height),
      format: .RGBA8, colorSpace: nil)
  }

  /// Quantos pontos de [image] há em cada um dos 256 brilhos.
  private static func histogram(_ image: CIImage) throws -> [vImagePixelCount] {
    let width = Int(image.extent.width)
    let height = Int(image.extent.height)
    var pixels = [UInt8](repeating: 0, count: width * height)
    var counts = [vImagePixelCount](repeating: 0, count: 256)
    let gray = try gray(image)
    let status = try pixels.withUnsafeMutableBytes { bytes in
      guard let base = bytes.baseAddress else { throw PdfImagePages.Failure.outOfMemory }
      context.render(
        gray, toBitmap: base, rowBytes: width, bounds: image.extent, format: .R8, colorSpace: nil)
      var buffer = vImage_Buffer(
        data: base, height: vImagePixelCount(height), width: vImagePixelCount(width),
        rowBytes: width)
      return counts.withUnsafeMutableBufferPointer {
        vImageHistogramCalculation_Planar8(&buffer, $0.baseAddress!, vImage_Flags(kvImageNoFlags))
      }
    }
    guard status == kvImageNoError else { throw PdfImagePages.Failure.unreadable }
    return counts
  }

  /// Estica [image] entre o preto e o branco medidos em [sample].
  private static func leveled(
    _ image: CIImage, sample: CIImage, _ levels: Levels
  ) throws -> CIImage {
    let counts = try histogram(sample)
    let total = counts.reduce(0, +)
    func percentile(_ share: Double) -> Double {
      var seen: vImagePixelCount = 0
      for (value, count) in counts.enumerated() {
        seen += count
        if Double(seen) >= share * Double(total) { return Double(value) / 255 }
      }
      return 1
    }
    let black = min(levels.blackLimit, percentile(levels.blackPercentile) * levels.blackShare)
    let white = min(
      levels.whiteRange.upperBound,
      max(levels.whiteRange.lowerBound, percentile(paperPercentile) - levels.whiteMargin))
    let gain = 1 / (white - black)
    let stretched = try clamped(try linear(image, gain: gain, bias: -black * gain))
    let gamma = CIFilter.gammaAdjust()
    gamma.inputImage = stretched
    gamma.power = levels.gamma
    return try output(gamma.outputImage)
  }

  /// Cada cor vezes [gain], mais [bias]. Recortada, porque o [bias] pinta até
  /// fora da imagem.
  private static func linear(_ image: CIImage, gain: Double, bias: Double) throws -> CIImage {
    let matrix = CIFilter.colorMatrix()
    matrix.inputImage = image
    matrix.rVector = CIVector(x: gain, y: 0, z: 0, w: 0)
    matrix.gVector = CIVector(x: 0, y: gain, z: 0, w: 0)
    matrix.bVector = CIVector(x: 0, y: 0, z: gain, w: 0)
    matrix.biasVector = CIVector(x: bias, y: bias, z: bias, w: 0)
    return try output(matrix.outputImage).cropped(to: image.extent)
  }

  private static func clamped(_ image: CIImage) throws -> CIImage {
    let clamp = CIFilter.colorClamp()
    clamp.inputImage = image
    clamp.minComponents = CIVector(x: 0, y: 0, z: 0, w: 1)
    clamp.maxComponents = CIVector(x: 1, y: 1, z: 1, w: 1)
    return try output(clamp.outputImage).cropped(to: image.extent)
  }

  private static func gray(_ image: CIImage) throws -> CIImage {
    let luma = CIVector(x: 0.299, y: 0.587, z: 0.114, w: 0)
    let matrix = CIFilter.colorMatrix()
    matrix.inputImage = image
    matrix.rVector = luma
    matrix.gVector = luma
    matrix.bVector = luma
    return try output(matrix.outputImage)
  }

  /// Uma nitidez leve, para o traço fino.
  private static func sharpened(_ image: CIImage) throws -> CIImage {
    let mask = CIFilter.unsharpMask()
    mask.inputImage = image.clampedToExtent()
    mask.radius = Float(max(image.extent.width, image.extent.height) / 1000)
    mask.intensity = 0.5
    return try clamped(try output(mask.outputImage).cropped(to: image.extent))
  }

  /// Limiar adaptativo, no estilo de Bradley: é tinta o que fica [localOffset]
  /// abaixo da média da região, ou abaixo de [inkFloor]. Antes, um desfoque de
  /// menos de um ponto tira o ruído sem apagar o traço fino.
  private static func binarized(_ image: CIImage) throws -> CIImage {
    let longest = max(image.extent.width, image.extent.height)
    let denoise = CIFilter.gaussianBlur()
    denoise.inputImage = image.clampedToExtent()
    denoise.radius = Float(min(0.8, longest / 3000))
    let smooth = try output(denoise.outputImage)

    let box = CIFilter.boxBlur()
    box.inputImage = smooth
    box.radius = Float(max(2, longest * localRadius))
    let subtract = CIFilter.subtractBlendMode()
    // A média menos o ponto.
    subtract.inputImage = smooth
    subtract.backgroundImage = box.outputImage
    let local = try clamped(
      try linear(
        try output(subtract.outputImage).cropped(to: image.extent), gain: inkSlope,
        bias: 0.5 - localOffset * inkSlope))
    let dark = try clamped(
      try linear(
        smooth.cropped(to: image.extent), gain: -inkSlope, bias: 0.5 + inkFloor * inkSlope))

    let either = CIFilter.maximumCompositing()
    either.inputImage = local
    either.backgroundImage = dark
    return try linear(
      try output(either.outputImage).cropped(to: image.extent), gain: -1, bias: 1)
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
