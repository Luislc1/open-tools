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

  /// O raio do fechamento morfológico, que apaga o traço da escrita. É pequeno
  /// para uma sombra estreita não ser apagada junto e continuar na página.
  private static let closingRadius = 0.008

  /// Quanto a luz do lado escuro avança sobre a borda de uma sombra, em pontos da
  /// cópia reduzida.
  private static let edgeRadius: Float = 1.5

  /// A página é escura, como um slide, se o brilho que 70% dela não passam fica
  /// abaixo de [darkPageLevel] e as marcas nela são claras. Papel mal iluminado é
  /// escuro, mas a tinta nele é mais escura ainda. Sem marca nenhuma, só vale
  /// como escura abaixo de [blackPageLevel].
  private static let darkPageLevel = 0.35
  private static let blackPageLevel = 0.16

  /// Quanto da cor da luz o Clarear desconta: tira parte do tom de uma luz
  /// quente ou fria, sem perder o tom do papel.
  private static let lightenBalance = 0.65

  /// A rede de segurança: o lado dos blocos da cópia reduzida, quantas marcas um
  /// bloco precisa ter para contar, quanto do contraste de uma marca precisa
  /// sobrar e quantas podem sumir antes de o bloco voltar a ser como era.
  private static let netBlock = 12
  private static let netMarks = 4
  private static let netKept = 0.45
  private static let netLost = 0.3

  /// O menor brilho que a versão conservadora leva a branco.
  private static let netWhite = 0.5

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

  /// Preto e branco: o raio da média local, quanto abaixo dela já é tinta e a
  /// inclinação da passagem, para a borda não serrilhar.
  private static let localRadius = 0.015
  private static let localOffset: CGFloat = 0.12
  private static let inkSlope: CGFloat = 12

  /// No papel, o brilho abaixo do qual é sempre tinta, para o miolo de um traço
  /// cheio. É baixo, para o resto de uma sombra não virar mancha preta.
  private static let paperInkFloor: CGFloat = 0.3

  /// Numa área com marcas claras, como uma tarja: com o fundo abaixo de
  /// [blockInkFloor] ela sai preta com o texto branco; mais clara, sai branca, e
  /// é tinta o que passa da média por [lightOffset].
  private static let blockInkFloor: CGFloat = 0.68
  private static let lightOffset: CGFloat = 0.035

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
  /// a página pela luz do papel. A luz é medida só no que parece papel (veja
  /// [PaperLight]); o resto, como caixas de cor, fotos e sobra de mesa, recebe a
  /// luz do papel em volta e nenhum ajuste de níveis, para não sumir.
  /// - Cores vivas: cada cor é dividida pela própria luz, o que também branqueia
  ///   o papel amarelado; depois níveis fortes, saturação e nitidez.
  /// - Clarear: as três cores são divididas pela mesma luz, o que mantém o tom
  ///   do papel e das tintas; depois níveis suaves.
  /// - Tons de cinza: o tratamento das cores vivas, em cinza.
  /// - Preto e branco: o cinza, com limiar em relação à média de cada região.
  ///
  /// No fim, a rede de segurança devolve o detalhe que tiver sumido.
  ///
  /// Uma página escura não é dividida por nada: só os níveis mudam.
  ///
  /// As contas são nos valores codificados em sRGB, e não nos lineares do Core
  /// Image. O antigo Realçar (`CIDocumentEnhancer`) saiu: deixava a sombra
  /// visível, e Cores vivas e Clarear fazem o que ele prometia.
  private static func filtered(_ image: CIImage, _ filter: Filter) throws -> CIImage {
    if filter == .original { return image }
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
      let encoded = image.matchedFromWorkingSpace(to: space)
    else { throw PdfImagePages.Failure.unreadable }
    let small = try reduced(encoded)
    let analysis = try Marks(small)
    let brightness = try histogram(analysis.pixels)
    let level = percentile(0.7, of: brightness)
    let dark =
      level < darkPageLevel && (analysis.mostlyLight || level < blackPageLevel)
    var result =
      dark
      ? try darkened(encoded, filter, brightness: brightness)
      : try lit(encoded, small: small, analysis, filter)
    // Calculado uma vez: a rede de segurança lê o resultado, e o JPEG também.
    result = try safeguarded(
      try computed(result.cropped(to: image.extent)), original: encoded, small: small, analysis,
      filter)
    guard let managed = result.cropped(to: image.extent).matchedToWorkingSpace(from: space) else {
      throw PdfImagePages.Failure.unreadable
    }
    return managed
  }

  /// [image] já em pontos, com os valores que tem.
  private static func computed(_ image: CIImage) throws -> CIImage {
    guard
      let pixels = context.createCGImage(image, from: image.extent, format: .RGBA8, colorSpace: nil)
    else { throw PdfImagePages.Failure.outOfMemory }
    return CIImage(cgImage: pixels, options: [.colorSpace: NSNull()])
      .transformed(by: CGAffineTransform(translationX: image.extent.minX, y: image.extent.minY))
  }

  /// A página clara, com a luz do papel tirada.
  private static func lit(
    _ image: CIImage, small: CIImage, _ marks: Marks, _ filter: Filter
  ) throws -> CIImage {
    let size = image.extent.size
    let paper = PaperLight(marks)

    // Na borda dura de uma sombra, vale a luz do lado escuro: ampliada, a luz
    // intermediária deixaria um risco escuro. Do lado claro, o papel já satura no
    // branco.
    let darker = CIFilter.morphologyMinimum()
    // Clarear divide quase só pelo brilho, para manter parte do tom do papel.
    darker.inputImage = bitmap(
      filter == .lighten ? PaperLight.balanced(paper.light, lightenBalance) : paper.light,
      like: small
    ).clampedToExtent()
    darker.radius = edgeRadius
    let light = try output(darker.outputImage).cropped(to: small.extent)

    func enlarged(_ image: CIImage) -> CIImage {
      image.clampedToExtent().transformed(
        by: CGAffineTransform(
          scaleX: size.width / small.extent.width, y: size.height / small.extent.height))
    }
    func divided(_ page: CIImage, by light: CIImage) throws -> CIImage {
      let divide = CIFilter.divideBlendMode()
      divide.inputImage = light
      divide.backgroundImage = page
      return try clamped(try output(divide.outputImage).cropped(to: page.extent))
    }
    var page = try divided(image, by: enlarged(light).cropped(to: image.extent))
    var sample = try divided(small, by: light)
    if filter == .grayscale || filter == .blackAndWhite {
      page = try gray(page)
      sample = try gray(sample)
    }

    let levels = filter == .lighten ? softLevels : strongLevels
    // Só o papel entra na conta: uma tarja ou uma foto puxariam o preto.
    let counts = try histogram(try bytes(sample), where: paper.isPaper)
    let black = min(levels.blackLimit, percentile(levels.blackPercentile, of: counts)
      * levels.blackShare)
    let white = min(
      levels.whiteRange.upperBound,
      max(
        levels.whiteRange.lowerBound,
        percentile(paperPercentile, of: counts) - levels.whiteMargin))
    let onPaper = try leveled(page, black: black, white: white, gamma: levels.gamma)
    // Fora do papel, nada além de tirar a sombra: a cor e o escuro continuam.
    let mask = CIFilter.blendWithMask()
    mask.inputImage = onPaper
    mask.backgroundImage = page
    mask.maskImage = enlarged(bitmap(PaperLight.mask(paper.isPaper), like: small))
    var result = try output(mask.outputImage).cropped(to: image.extent)

    switch filter {
    case .vivid:
      let controls = CIFilter.colorControls()
      controls.inputImage = result
      controls.saturation = vividSaturation
      result = try sharpened(try clamped(try output(controls.outputImage)))
    case .grayscale:
      result = try sharpened(result)
    case .blackAndWhite:
      func area(_ include: [Bool]) -> CIImage {
        enlarged(bitmap(PaperLight.mask(include), like: small)).cropped(to: image.extent)
      }
      result = try binarized(
        result, darkBlocks: area(paper.isDarkBlock), paleBlocks: area(paper.isPaleBlock))
    case .original, .lighten:
      break
    }
    return result
  }

  /// A página escura: os mesmos pontos, só com mais contraste.
  private static func darkened(
    _ image: CIImage, _ filter: Filter, brightness: [Int]
  ) throws -> CIImage {
    let page = filter == .grayscale || filter == .blackAndWhite ? try gray(image) : image
    let black = min(0.08, percentile(0.005, of: brightness))
    let white = max(0.85, percentile(0.995, of: brightness))
    if filter == .blackAndWhite {
      // O texto claro fica claro: o corte é um pouco acima do fundo.
      let background = percentile(0.5, of: brightness)
      let cut =
        background + max(0.12, (percentile(0.995, of: brightness) - background) * 0.3)
      return try clamped(try linear(page, gain: inkSlope, bias: 0.5 - cut * inkSlope))
    }
    return try leveled(page, black: black, white: white, gamma: 1)
  }

  /// A rede de segurança: onde as marcas que a foto tinha sumiram no resultado,
  /// volta uma versão conservadora, com passagem suave. Nas cores, a própria
  /// foto; no preto e branco, o limiar pela média, no sentido das marcas. Um erro
  /// de classificação deixa um resto de sombra, mas não apaga o texto.
  private static func safeguarded(
    _ result: CIImage, original: CIImage, small: CIImage, _ before: Marks, _ filter: Filter
  ) throws -> CIImage {
    let after = try Marks(try reduced(result))
    let width = before.width
    let height = before.height
    var keep = [Bool](repeating: false, count: width * height)
    for top in stride(from: 0, to: height, by: netBlock / 2) {
      for left in stride(from: 0, to: width, by: netBlock / 2) {
        let rows = top..<min(height, top + netBlock)
        let columns = left..<min(width, left + netBlock)
        var marks = 0
        var lost = 0
        for y in rows {
          for x in columns where before.isMark(y * width + x) {
            marks += 1
            if after.contrast[y * width + x] < netKept * before.detail[y * width + x] { lost += 1 }
          }
        }
        guard marks >= netMarks, Double(lost) > netLost * Double(marks) else { continue }
        for y in rows { for x in columns { keep[y * width + x] = true } }
      }
    }
    guard keep.contains(true) else { return result }

    let spread = CIFilter.morphologyMaximum()
    spread.inputImage = bitmap(PaperLight.mask(keep), like: small).clampedToExtent()
    spread.radius = Float(netBlock) / 2
    let soft = CIFilter.gaussianBlur()
    soft.inputImage = spread.outputImage
    soft.radius = Float(netBlock) / 3
    let mask = try output(soft.outputImage).cropped(to: small.extent).clampedToExtent()
      .transformed(
        by: CGAffineTransform(
          scaleX: original.extent.width / small.extent.width,
          y: original.extent.height / small.extent.height)
      ).cropped(to: original.extent)

    // Só clareada por igual: o remendo destoa menos, e o contraste não cai.
    let white = max(netWhite, percentile(0.95, of: try histogram(before.pixels)))
    var safe = try leveled(original, black: 0, white: white, gamma: 1)
    if filter == .grayscale || filter == .blackAndWhite { safe = try gray(safe) }
    if filter == .blackAndWhite {
      let light = bitmap(PaperLight.mask(before.lightZone), like: small).clampedToExtent()
        .transformed(
          by: CGAffineTransform(
            scaleX: original.extent.width / small.extent.width,
            y: original.extent.height / small.extent.height)
        ).cropped(to: original.extent)
      let blend = CIFilter.blendWithMask()
      // Sobre fundo escuro, o texto claro continua claro.
      blend.inputImage = try linear(
        try localInk(safe, offset: lightOffset, lighter: true), gain: 1, bias: 0)
      blend.backgroundImage = try linear(
        try localInk(safe, offset: localOffset / 2, lighter: false), gain: -1, bias: 1)
      blend.maskImage = light
      safe = try output(blend.outputImage).cropped(to: original.extent)
    }
    let blend = CIFilter.blendWithMask()
    blend.inputImage = safe
    blend.backgroundImage = result
    blend.maskImage = mask
    return try output(blend.outputImage).cropped(to: original.extent)
  }

  fileprivate static func output(_ image: CIImage?) throws -> CIImage {
    guard let image else { throw PdfImagePages.Failure.unreadable }
    return image
  }

  /// A cópia de [image] com o maior lado de até [lightSide], desenhada uma vez:
  /// a foto inteira não é lida de novo a cada conta.
  private static func reduced(_ image: CIImage) throws -> CIImage {
    let size = image.extent.size
    let scale = min(1, Double(lightSide) / Double(max(size.width, size.height)))
    let width = max(1, (size.width * scale).rounded())
    let height = max(1, (size.height * scale).rounded())
    let small = image.clampedToExtent().transformed(
      by: CGAffineTransform(scaleX: width / size.width, y: height / size.height),
      highQualityDownsample: true
    ).cropped(to: CGRect(x: 0, y: 0, width: width, height: height))
    return bitmap(try bytes(small), like: small)
  }

  /// Os pontos de [image], pequena, em RGBA e com os valores que tem.
  fileprivate static func bytes(_ image: CIImage) throws -> [UInt8] {
    let width = Int(image.extent.width)
    let height = Int(image.extent.height)
    var pixels = [UInt8](repeating: 0, count: width * height * 4)
    try pixels.withUnsafeMutableBytes { buffer in
      guard let base = buffer.baseAddress else { throw PdfImagePages.Failure.outOfMemory }
      context.render(
        image, toBitmap: base, rowBytes: width * 4, bounds: image.extent, format: .RGBA8,
        colorSpace: nil)
    }
    return pixels
  }

  private static func bitmap(_ pixels: [UInt8], like image: CIImage) -> CIImage {
    let width = Int(image.extent.width)
    let height = Int(image.extent.height)
    return CIImage(
      bitmapData: Data(pixels), bytesPerRow: width * 4,
      size: CGSize(width: width, height: height), format: .RGBA8, colorSpace: nil)
  }

  /// Quantos pontos há em cada um dos 256 brilhos, contando só os de [where].
  private static func histogram(_ pixels: [UInt8], where include: [Bool]? = nil) throws -> [Int] {
    var counts = [Int](repeating: 0, count: 256)
    for at in 0..<pixels.count / 4 where include?[at] ?? true {
      counts[Int(PaperLight.luma(pixels, at).rounded())] += 1
    }
    return counts
  }

  /// O brilho, de 0 a 1, que a fração [share] dos pontos não passa.
  private static func percentile(_ share: Double, of counts: [Int]) -> Double {
    let total = counts.reduce(0, +)
    var seen = 0
    for (value, count) in counts.enumerated() {
      seen += count
      if seen > 0, Double(seen) >= share * Double(total) { return Double(value) / 255 }
    }
    return 1
  }

  /// Estica [image] entre [black] e [white].
  private static func leveled(
    _ image: CIImage, black: Double, white: Double, gamma power: Float
  ) throws -> CIImage {
    let gain = 1 / (white - black)
    let stretched = try clamped(try linear(image, gain: gain, bias: -black * gain))
    let gamma = CIFilter.gammaAdjust()
    gamma.inputImage = stretched
    gamma.power = power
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

  /// De 0 a 1, o quanto cada ponto passa da média da região por mais de
  /// [offset]: para mais escuro ou, com [lighter], para mais claro. Antes, um
  /// desfoque de menos de um ponto tira o ruído sem apagar o traço fino.
  private static func localInk(
    _ image: CIImage, offset: CGFloat, lighter: Bool
  ) throws -> CIImage {
    let longest = max(image.extent.width, image.extent.height)
    let smooth = try denoised(image)
    let box = CIFilter.boxBlur()
    box.inputImage = smooth
    box.radius = Float(max(2, longest * localRadius))
    let mean = try output(box.outputImage)
    let subtract = CIFilter.subtractBlendMode()
    // O fundo menos a frente.
    subtract.inputImage = lighter ? mean : smooth
    subtract.backgroundImage = lighter ? smooth : mean
    return try clamped(
      try linear(
        try output(subtract.outputImage).cropped(to: image.extent), gain: inkSlope,
        bias: 0.5 - offset * inkSlope))
  }

  private static func denoised(_ image: CIImage) throws -> CIImage {
    let longest = max(image.extent.width, image.extent.height)
    let denoise = CIFilter.gaussianBlur()
    denoise.inputImage = image.clampedToExtent()
    denoise.radius = Float(min(0.8, longest / 3000))
    return try output(denoise.outputImage)
  }

  /// Limiar adaptativo, no estilo de Bradley: é tinta o que fica [localOffset]
  /// abaixo da média da região, ou abaixo do mínimo. Em [darkBlocks], o mínimo é
  /// o dos blocos escuros; em [paleBlocks], o texto claro vira a tinta.
  private static func binarized(
    _ image: CIImage, darkBlocks: CIImage, paleBlocks: CIImage
  ) throws -> CIImage {
    let smooth = try denoised(image)
    func below(_ floor: CGFloat) throws -> CIImage {
      try clamped(
        try linear(
          smooth.cropped(to: image.extent), gain: -inkSlope, bias: 0.5 + floor * inkSlope))
    }
    func either(_ a: CIImage, _ b: CIImage) throws -> CIImage {
      let maximum = CIFilter.maximumCompositing()
      maximum.inputImage = a
      maximum.backgroundImage = b
      return try output(maximum.outputImage).cropped(to: image.extent)
    }
    func chosen(_ a: CIImage, over b: CIImage, where mask: CIImage) throws -> CIImage {
      let blend = CIFilter.blendWithMask()
      blend.inputImage = a
      blend.backgroundImage = b
      blend.maskImage = mask
      return try output(blend.outputImage).cropped(to: image.extent)
    }
    let local = try localInk(image, offset: localOffset, lighter: false)
    var ink = try either(local, try below(paperInkFloor))
    ink = try chosen(try below(blockInkFloor), over: ink, where: darkBlocks)
    ink = try chosen(
      try localInk(image, offset: lightOffset, lighter: true), over: ink, where: paleBlocks)
    return try linear(ink, gain: -1, bias: 1)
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

/// As marcas de uma página pequena: o que é fino, como um traço, e para que lado
/// se afasta do fundo.
///
/// Um fechamento morfológico apaga as marcas escuras, e uma abertura, as claras.
/// Onde os dois diferem há marcas; o fundo é o valor da maioria. Sombra e pouca
/// luz escurecem o fundo, mas a tinta continua mais escura que ele; numa tarja,
/// num slide ou num bloco escuro, as marcas são mais claras.
private struct Marks {
  let width: Int
  let height: Int

  /// Os pontos da página, em RGBA.
  let pixels: [UInt8]

  /// Quanto cada ponto, se é marca, se afasta do fundo, em níveis de brilho.
  private(set) var detail: [Double]

  /// Quanto cada ponto se afasta do fundo, para qualquer dos lados.
  private(set) var contrast: [Double]

  /// Os pontos de regiões onde o fundo é escuro e as marcas são claras.
  private(set) var lightZone: [Bool]

  /// O fundo, sem as marcas, em RGBA.
  private(set) var background: [UInt8]

  private(set) var mostlyLight = false

  private let thresholds: [Double]

  /// O raio das marcas, em fração do maior lado.
  private static let radius = 0.008

  /// Uma marca se afasta do fundo pelo menos [minContrast] dele, e nunca menos que
  /// [noise] níveis, para o grão da foto não contar.
  private static let minContrast = 0.09
  private static let noise = 8.0

  /// O raio em que se decide qual é o fundo. Em volta das bordas, onde o brilho
  /// fica entre o mais escuro e o mais claro da vizinhança, o fundo é a maioria:
  /// abaixo de [darkShare] do caminho, ele é o escuro, e as marcas são claras.
  private static let window = 0.025
  private static let darkShare = 0.4

  init(_ image: CIImage) throws {
    width = Int(image.extent.width)
    height = Int(image.extent.height)
    let count = width * height
    let longest = Double(max(width, height))
    pixels = try ScannerImage.bytes(image)

    let size = Float(max(2, longest * Self.radius))
    func dilated(_ image: CIImage) throws -> CIImage {
      let filter = CIFilter.morphologyMaximum()
      filter.inputImage = image.clampedToExtent()
      filter.radius = size
      return try ScannerImage.output(filter.outputImage).cropped(to: image.extent)
    }
    func eroded(_ image: CIImage) throws -> CIImage {
      let filter = CIFilter.morphologyMinimum()
      filter.inputImage = image.clampedToExtent()
      filter.radius = size
      return try ScannerImage.output(filter.outputImage).cropped(to: image.extent)
    }
    let highest = try dilated(image)
    let lowest = try eroded(image)
    let maxima = try ScannerImage.bytes(highest)
    let minima = try ScannerImage.bytes(lowest)
    let closed = try ScannerImage.bytes(try eroded(highest))
    let opened = try ScannerImage.bytes(try dilated(lowest))

    var thresholds = [Double](repeating: 0, count: count)
    // Somas acumuladas, para a média de uma janela sair em quatro contas.
    let stride = width + 1
    var near = [Double](repeating: 0, count: stride * (height + 1))
    var seen = [Double](repeating: 0, count: stride * (height + 1))
    for y in 0..<height {
      var rowNear = 0.0
      var rowSeen = 0.0
      for x in 0..<width {
        let at = y * width + x
        let high = PaperLight.luma(maxima, at)
        let low = PaperLight.luma(minima, at)
        thresholds[at] = max(Self.noise, Self.minContrast * PaperLight.luma(closed, at))
        if high - low > thresholds[at] {
          // Perto de 1, o ponto é do lado claro.
          rowNear += (PaperLight.luma(pixels, at) - low) / (high - low)
          rowSeen += 1
        }
        near[(y + 1) * stride + x + 1] = near[y * stride + x + 1] + rowNear
        seen[(y + 1) * stride + x + 1] = seen[y * stride + x + 1] + rowSeen
      }
    }
    self.thresholds = thresholds

    let reach = Int((longest * Self.window).rounded(.up))
    var lightZone = [Bool](repeating: false, count: count)
    var background = closed
    var detail = [Double](repeating: 0, count: count)
    var contrast = [Double](repeating: 0, count: count)
    var light = 0
    var dark = 0
    for y in 0..<height {
      let top = max(0, y - reach) * stride
      let bottom = min(height, y + reach + 1) * stride
      for x in 0..<width {
        let at = y * width + x
        let left = max(0, x - reach)
        let right = min(width, x + reach + 1)
        func sum(_ table: [Double]) -> Double {
          table[bottom + right] - table[bottom + left] - table[top + right] + table[top + left]
        }
        let total = sum(seen)
        let isLight = total >= Double(reach) && sum(near) < Self.darkShare * total
        let high = PaperLight.luma(closed, at)
        let low = PaperLight.luma(opened, at)
        let value = PaperLight.luma(pixels, at)
        contrast[at] = max(high - value, value - low)
        if isLight {
          lightZone[at] = true
          for channel in 0..<3 { background[4 * at + channel] = opened[4 * at + channel] }
          detail[at] = max(0, value - low)
          if detail[at] > thresholds[at] { light += 1 }
        } else {
          detail[at] = max(0, high - value)
          if detail[at] > thresholds[at] { dark += 1 }
        }
      }
    }
    self.lightZone = lightZone
    self.background = background
    self.detail = detail
    self.contrast = contrast
    mostlyLight = light > dark
  }

  func isMark(_ at: Int) -> Bool { detail[at] > thresholds[at] }
}

/// A luz do papel numa página pequena, já sem o traço da escrita.
///
/// A sombra muda o brilho e quase não muda a cor do papel. A página é separada em
/// áreas sem salto de brilho nem de cor, e é papel a área que tem a cor do papel
/// não tem marcas claras e: é quase tão clara quanto ele; ou toca a borda, como
/// a sombra que vem de fora, e tem marcas escuras; ou é quase tão clara quanto o
/// papel em volta. O resto (tarja, caixa, foto, mesa) é conteúdo: a luz dele é a
/// do papel em volta, para ele continuar como é. Na dúvida, é conteúdo.
private struct PaperLight {
  /// A luz do papel em cada ponto, em RGBA.
  private(set) var light: [UInt8]

  private(set) var isPaper: [Bool]

  /// Conteúdo com marcas claras, de fundo escuro e de fundo claro.
  private(set) var isDarkBlock: [Bool]
  private(set) var isPaleBlock: [Bool]

  /// O salto de brilho, em fração, e de cor que separa duas áreas.
  private static let lumaStep = 0.035
  private static let chromaStep = 0.012

  /// A distância de cor até o papel dentro da qual uma área pode ser papel.
  private static let paperChroma = 0.055

  /// A sombra sob o céu azula o papel: uma área mais escura, encostada na borda
  /// e puxada para o azul é aceita até esta distância.
  private static let blueShadowChroma = 0.075

  /// Quanto de uma área precisa ter marcas claras para ela ser um bloco, e
  /// marcas escuras para ela ser sombra sobre escrita.
  private static let lightArea = 0.04
  private static let writtenArea = 0.01

  /// O brilho, em relação ao papel em volta, abaixo do qual um bloco é escuro.
  private static let darkBlock = 0.68

  /// Quanto do brilho do papel uma área precisa ter: solta, encostada na borda e
  /// cercada de conteúdo.
  private static let brightShare = 0.9
  private static let shadowShare = 0.3
  private static let enclosedShare = 0.86

  /// A luz mínima, para não dividir por zero nem estourar o grão no escuro.
  private static let floor: UInt8 = 24

  private struct Area {
    var count = 0
    var sum = (r: 0.0, g: 0.0, b: 0.0)
    var touchesBorder = false
    var light = 0
    var dark = 0

    var hasLightMarks: Bool { Double(light) > lightArea * Double(count) }
    var isWritten: Bool { Double(dark) > writtenArea * Double(count) }

    var luma: Double { (0.299 * sum.r + 0.587 * sum.g + 0.114 * sum.b) / Double(count) }
    var chroma: (Double, Double) {
      let total = max(1, sum.r + sum.g + sum.b)
      return (sum.r / total, sum.g / total)
    }
  }

  static func luma(_ pixels: [UInt8], _ at: Int) -> Double {
    0.299 * Double(pixels[4 * at]) + 0.587 * Double(pixels[4 * at + 1])
      + 0.114 * Double(pixels[4 * at + 2])
  }

  /// [pixels] com só a parte [share] da própria cor; o resto é o brilho.
  static func balanced(_ pixels: [UInt8], _ share: Double) -> [UInt8] {
    var result = pixels
    for at in 0..<pixels.count / 4 {
      let value = (1 - share) * luma(pixels, at)
      for channel in 0..<3 {
        result[4 * at + channel] = UInt8(
          min(255, (value + share * Double(pixels[4 * at + channel])).rounded()))
      }
    }
    return result
  }

  static func mask(_ include: [Bool]) -> [UInt8] {
    var result = [UInt8](repeating: 255, count: include.count * 4)
    for (at, included) in include.enumerated() where !included {
      for channel in 0..<3 { result[4 * at + channel] = 0 }
    }
    return result
  }

  init(_ marks: Marks) {
    let closed = marks.background
    let width = marks.width
    let height = marks.height
    let count = width * height
    var labels = [Int](repeating: -1, count: count)
    var areas: [Area] = []
    var pending: [Int] = []

    func chroma(_ at: Int) -> (Double, Double) {
      let r = Double(closed[4 * at])
      let g = Double(closed[4 * at + 1])
      let total = max(1, r + g + Double(closed[4 * at + 2]))
      return (r / total, g / total)
    }
    func similar(_ a: Int, _ b: Int) -> Bool {
      let first = Self.luma(closed, a)
      let second = Self.luma(closed, b)
      // A folga fixa é o grão da foto no escuro.
      guard abs(first - second) <= max(3, Self.lumaStep * max(first, second)) else { return false }
      let x = chroma(a)
      let y = chroma(b)
      return max(first, second) < 40 || abs(x.0 - y.0) + abs(x.1 - y.1) <= Self.chromaStep
    }

    for start in 0..<count where labels[start] < 0 {
      let label = areas.count
      var area = Area()
      labels[start] = label
      pending.append(start)
      while let at = pending.popLast() {
        let x = at % width
        let y = at / width
        area.count += 1
        if marks.isMark(at) {
          if marks.lightZone[at] { area.light += 1 } else { area.dark += 1 }
        }
        area.sum.r += Double(closed[4 * at])
        area.sum.g += Double(closed[4 * at + 1])
        area.sum.b += Double(closed[4 * at + 2])
        if x == 0 || y == 0 || x == width - 1 || y == height - 1 { area.touchesBorder = true }
        func visit(_ next: Int) {
          if labels[next] < 0, similar(at, next) {
            labels[next] = label
            pending.append(next)
          }
        }
        if x > 0 { visit(at - 1) }
        if x < width - 1 { visit(at + 1) }
        if y > 0 { visit(at - width) }
        if y < height - 1 { visit(at + width) }
      }
      areas.append(area)
    }

    // O papel de referência é a área grande e clara, de preferência sem marcas
    // claras.
    func weight(_ area: Area) -> Double {
      Double(area.count) * area.luma * area.luma * (area.hasLightMarks ? 0.01 : 1)
    }
    let mainIndex = areas.indices.max { weight(areas[$0]) < weight(areas[$1]) }!
    let main = areas[mainIndex]
    let reference = main.chroma
    let distance = areas.map {
      let chroma = $0.chroma
      return abs(chroma.0 - reference.0) + abs(chroma.1 - reference.1)
    }
    let neutral = areas.indices.map {
      distance[$0] <= Self.paperChroma && !areas[$0].hasLightMarks
    }
    var accepted = areas.indices.map { i in
      let area = areas[i]
      if i == mainIndex { return true }
      // Sombra que vem de fora, sobre escrita.
      let shadow =
        area.touchesBorder && area.isWritten && !area.hasLightMarks
        && area.luma >= Self.shadowShare * main.luma
      // Menos vermelho e verde na soma é mais azul.
      let bluer = area.chroma.0 + area.chroma.1 < reference.0 + reference.1
      return neutral[i] && (area.luma >= Self.brightShare * main.luma || shadow)
        || shadow && bluer && area.luma < Self.brightShare * main.luma
          && distance[i] <= Self.blueShadowChroma
    }
    var light = Self.fill(closed, width: width, height: height) { accepted[labels[$0]] }

    // As cercadas, como a célula de uma tabela, comparadas com o papel em volta.
    var around = [Double](repeating: 0, count: areas.count)
    for at in 0..<count { around[labels[at]] += Self.luma(light, at) }
    for i in areas.indices where !accepted[i] && neutral[i] {
      accepted[i] = areas[i].luma >= Self.enclosedShare * around[i] / Double(areas[i].count)
    }
    light = Self.fill(closed, width: width, height: height) { accepted[labels[$0]] }

    around = [Double](repeating: 0, count: areas.count)
    for at in 0..<count {
      around[labels[at]] += Self.luma(light, at)
      for channel in 0..<3 { light[4 * at + channel] = max(Self.floor, light[4 * at + channel]) }
    }
    let block = areas.indices.map { !accepted[$0] && areas[$0].hasLightMarks }
    let darkness = areas.indices.map {
      areas[$0].luma < Self.darkBlock * around[$0] / Double(areas[$0].count)
    }
    self.light = light
    isPaper = labels.map { accepted[$0] }
    isDarkBlock = labels.map { block[$0] && darkness[$0] }
    isPaleBlock = labels.map { block[$0] && !darkness[$0] }
  }

  /// [pixels] onde [known] vale; nos outros pontos, a média dos conhecidos em
  /// volta, cada vez mais longe (reduz pela metade até não faltar nenhum).
  private static func fill(
    _ pixels: [UInt8], width: Int, height: Int, known: (Int) -> Bool
  ) -> [UInt8] {
    var result = pixels
    var missing = false
    let halfWidth = (width + 1) / 2
    let halfHeight = (height + 1) / 2
    var half = [UInt8](repeating: 255, count: halfWidth * halfHeight * 4)
    var found = [Bool](repeating: false, count: halfWidth * halfHeight)
    for y in 0..<halfHeight {
      for x in 0..<halfWidth {
        var sum = (0, 0, 0)
        var n = 0
        for row in 2 * y..<min(height, 2 * y + 2) {
          for column in 2 * x..<min(width, 2 * x + 2) {
            let at = row * width + column
            if !known(at) {
              missing = true
              continue
            }
            sum.0 += Int(pixels[4 * at])
            sum.1 += Int(pixels[4 * at + 1])
            sum.2 += Int(pixels[4 * at + 2])
            n += 1
          }
        }
        guard n > 0 else { continue }
        let at = y * halfWidth + x
        found[at] = true
        half[4 * at] = UInt8(sum.0 / n)
        half[4 * at + 1] = UInt8(sum.1 / n)
        half[4 * at + 2] = UInt8(sum.2 / n)
      }
    }
    // Sem nenhum conhecido, fica como está.
    guard missing, found.contains(true) else { return result }
    let coarse = fill(half, width: halfWidth, height: halfHeight) { found[$0] }
    for y in 0..<height {
      for x in 0..<width {
        let at = y * width + x
        if known(at) { continue }
        // Entre os quatro pontos mais próximos da metade, sem degrau.
        let fx = max(0, (Double(x) - 0.5) / 2)
        let fy = max(0, (Double(y) - 0.5) / 2)
        let left = Int(fx)
        let top = Int(fy)
        let right = min(halfWidth - 1, left + 1)
        let bottom = min(halfHeight - 1, top + 1)
        let dx = fx - Double(left)
        let dy = fy - Double(top)
        for channel in 0..<3 {
          func value(_ x: Int, _ y: Int) -> Double {
            Double(coarse[4 * (y * halfWidth + x) + channel])
          }
          let upper = value(left, top) * (1 - dx) + value(right, top) * dx
          let lower = value(left, bottom) * (1 - dx) + value(right, bottom) * dx
          result[4 * at + channel] = UInt8((upper * (1 - dy) + lower * dy).rounded())
        }
      }
    }
    return result
  }
}
