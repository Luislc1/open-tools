import Flutter
import Foundation

/// A ponte que lê as fotos, acha a folha e gera as prévias.
///
/// Os pedidos, junto com os da exportação, saem de uma fila em série fora da
/// thread principal: uma página por vez na memória. O cancelamento vale antes de
/// começar e entre as etapas; o pedido cancelado não entrega resultado.
///
/// Os erros levam só um código fixo, sem caminho nem nome.
final class ScannerPages: ScanPageApi {
  /// A mesma fila do [ScannerExporter].
  static let queue: OperationQueue = {
    let queue = OperationQueue()
    queue.name = "opentool.scanner"
    queue.qualityOfService = .userInitiated
    queue.maxConcurrentOperationCount = 1
    return queue
  }()

  private let lock = NSLock()

  /// Os pedidos sem resposta, e se foram cancelados. Só com [lock] fechado.
  private var requests: [Int64: Bool] = [:]

  func inspect(path: String) async throws -> PageHeader {
    try await Self.run {
      let size = try ScannerImage.size(path: Self.file(path))
      return PageHeader(width: Int64(size.width), height: Int64(size.height))
    }
  }

  // Os pedidos e o cancelamento ficam no ator principal, de onde o Pigeon os
  // chama: o cancelamento nunca passa à frente do pedido que cancela.

  @MainActor
  func detectCorners(request: Int64, path: String) async throws -> [Double] {
    try await run(request: request) { _ in
      try ScannerImage.detect(path: Self.file(path)).flatMap { [Double($0.x), Double($0.y)] }
    }
  }

  @MainActor
  func preview(
    request: Int64, page: PageRecipe, maxSide: Int64
  ) async throws -> FlutterStandardTypedData {
    try await run(request: request) { checkCancelled in
      guard maxSide > 0 else { throw Self.failure("failed") }
      let image = try Self.render(page, maxSide: Int(maxSide), checkCancelled: checkCancelled)
      return FlutterStandardTypedData(
        bytes: try ScannerImage.jpeg(image, quality: ScannerImage.previewQuality))
    }
  }

  @MainActor
  func cancel(request: Int64) async throws {
    lock.withLock {
      // Já respondido, não há o que guardar.
      if requests[request] != nil { requests[request] = true }
    }
  }

  @MainActor
  private func run<T>(
    request: Int64, _ work: @escaping (_ checkCancelled: () throws -> Void) throws -> T
  ) async throws -> T {
    lock.withLock { requests[request] = false }
    let checkCancelled = {
      if self.lock.withLock({ self.requests[request] }) == true { throw Self.failure("cancelled") }
    }
    let result: Swift.Result<T, Error>
    do {
      result = .success(
        try await Self.run {
          try checkCancelled()
          return try work(checkCancelled)
        })
    } catch {
      result = .failure(error)
    }
    // Cancelado enquanto era feito, não é entregue.
    if lock.withLock({ requests.removeValue(forKey: request) }) == true {
      throw Self.failure("cancelled")
    }
    return try result.get()
  }

  /// Roda [work] na fila, com a falha já no formato da ponte.
  static func run<T>(_ work: @escaping () throws -> T) async throws -> T {
    try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<T, Error>) in
      queue.addOperation {
        do {
          continuation.resume(returning: try autoreleasepool(invoking: work))
        } catch {
          continuation.resume(throwing: pigeonError(error))
        }
      }
    }
  }

  /// Com os atalhos e os `..` resolvidos: só o que está na pasta do
  /// digitalizador é aberto.
  private static func file(_ path: String) throws -> String {
    let file = URL(fileURLWithPath: path).resolvingSymlinksInPath()
    // O mesmo nome de `scanTemporaryFiles`, direto na temporária do app.
    let scanner = FileManager.default.temporaryDirectory
      .appendingPathComponent("doc_scanner", isDirectory: true).resolvingSymlinksInPath()
    guard file.deletingLastPathComponent().path == scanner.path else {
      throw failure("failed")
    }
    return file.path
  }

  static func render(
    _ page: PageRecipe, maxSide: Int?, checkCancelled: () throws -> Void = {}
  ) throws -> CGImage {
    let filter: ScannerImage.Filter
    switch page.filter {
    case .original: filter = .original
    case .vivid: filter = .vivid
    case .lighten: filter = .lighten
    case .grayscale: filter = .grayscale
    case .blackAndWhite: filter = .blackAndWhite
    }
    return try ScannerImage.render(
      path: file(page.path), corners: page.corners, quarterTurns: Int(page.quarterTurns),
      filter: filter, maxSide: maxSide, checkCancelled: checkCancelled)
  }

  private static func pigeonError(_ error: Error) -> PigeonError {
    switch error {
    case PdfImagePages.Failure.unreadable: failure("unreadable")
    case PdfImagePages.Failure.unsupportedFormat: failure("unsupported-format")
    case PdfImagePages.Failure.tooLarge: failure("too-large")
    case PdfImagePages.Failure.outOfMemory: failure("out-of-memory")
    case let error as PigeonError: error
    default: failure(isOutOfSpace(error) ? "out-of-space" : "failed")
    }
  }

  private static func isOutOfSpace(_ error: Error) -> Bool {
    let error = error as NSError
    if error.domain == NSCocoaErrorDomain && error.code == NSFileWriteOutOfSpaceError {
      return true
    }
    if error.domain == NSPOSIXErrorDomain && error.code == Int(ENOSPC) {
      return true
    }
    guard let cause = error.userInfo[NSUnderlyingErrorKey] as? Error else { return false }
    return isOutOfSpace(cause)
  }

  static func failure(_ code: String) -> PigeonError {
    PigeonError(code: code, message: nil, details: nil)
  }
}
