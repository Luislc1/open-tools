import CoreGraphics
import Flutter
import Foundation

/// A ponte de `PdfImagePages`: guarda o arquivo aberto de cada trabalho entre
/// uma imagem e outra, e confere o espaço.
///
/// Uma fila em série, fora da thread principal. O cancelamento fica no Dart,
/// entre uma imagem e outra; a gravação final não é interrompida. As miniaturas
/// têm uma fila própria, com no máximo duas por vez.
///
/// Os erros levam só um código fixo, sem caminho nem nome.
final class PdfImageBuilder: PdfImageApi {
  private struct Job {
    let url: URL
    let context: CGContext
    var pages = 0
    var spareBytes: Int64 = 0

    var folder: URL { url.deletingLastPathComponent() }
  }

  private let queue = DispatchQueue(label: "opentool.pdf.images", qos: .userInitiated)

  /// Só é tocado dentro da fila.
  private var jobs: [Int64: Job] = [:]

  private let thumbnails: OperationQueue = {
    let queue = OperationQueue()
    queue.name = "opentool.pdf.thumbnails"
    queue.qualityOfService = .userInitiated
    queue.maxConcurrentOperationCount = 2
    return queue
  }()

  private let lock = NSLock()

  /// Só são tocados com [lock] fechado. O cancelamento pode chegar antes do
  /// pedido, e por isso fica guardado.
  private var cancelled: Set<Int64> = []

  func inspect(path: String) async throws -> PdfImageHeader {
    try await run {
      let info = try PdfImagePages.info(path: path)
      return PdfImageHeader(
        pixelWidth: Int64(info.width), pixelHeight: Int64(info.height),
        exifOrientation: Int64(info.orientation))
    }
  }

  func begin(job: Int64, path: String) async throws {
    try await run {
      let url = URL(fileURLWithPath: path)
      // Só um arquivo novo na pasta do PDF: nunca por cima de outro.
      guard PdfWriter.isPdfFolder(url.deletingLastPathComponent()),
        !FileManager.default.fileExists(atPath: path),
        let context = CGContext(url as CFURL, mediaBox: nil, nil)
      else { throw PdfWriter.failure("failed") }
      self.jobs[job] = Job(url: url, context: context)
    }
  }

  func addImage(
    job: Int64, imagePath: String, placement: PdfImagePlacement, spareBytes: Int64
  ) async throws {
    try await run {
      guard var current = self.jobs[job] else { throw PdfWriter.failure("failed") }
      let drawable = try PdfImagePages.load(path: imagePath)
      let (required, overflow) = drawable.estimatedBytes.addingReportingOverflow(spareBytes)
      guard !overflow, PdfWriter.hasSpace(required, in: current.folder) else {
        throw PdfWriter.failure("out-of-space")
      }
      var page = CGRect(x: 0, y: 0, width: placement.pageWidth, height: placement.pageHeight)
      let box = Data(bytes: &page, count: MemoryLayout<CGRect>.size)
      current.context.beginPDFPage([kCGPDFContextMediaBox: box] as CFDictionary)
      PdfImagePages.draw(
        drawable.image,
        // No PDF, o eixo vertical sobe a partir do pé da página.
        in: CGRect(
          x: placement.left, y: placement.pageHeight - placement.top - placement.height,
          width: placement.width, height: placement.height),
        orientation: Int(placement.exifOrientation), context: current.context)
      current.context.endPDFPage()
      current.pages += 1
      current.spareBytes = spareBytes
      self.jobs[job] = current
    }
  }

  func finish(job: Int64) async throws {
    try await run {
      guard let current = self.jobs.removeValue(forKey: job) else {
        throw PdfWriter.failure("failed")
      }
      current.context.closePDF()
      // O Core Graphics não avisa quando a escrita falha.
      guard Self.isWhole(current.url, pages: current.pages) else {
        try? FileManager.default.removeItem(at: current.url)
        let full = !PdfWriter.hasSpace(current.spareBytes, in: current.folder)
        throw PdfWriter.failure(full ? "out-of-space" : "failed")
      }
    }
  }

  func discard(job: Int64) async throws {
    try await run {
      guard let current = self.jobs.removeValue(forKey: job) else { return }
      current.context.closePDF()
      try? FileManager.default.removeItem(at: current.url)
    }
  }

  func thumbnail(
    request: Int64, path: String, maxSide: Int64
  ) async throws -> FlutterStandardTypedData {
    try await withCheckedThrowingContinuation { continuation in
      thumbnails.addOperation {
        let result = Result<Data, Error> {
          try autoreleasepool {
            guard !self.isCancelled(request) else { throw PdfWriter.failure("cancelled") }
            // Com os atalhos e os `..` resolvidos: só o que está na pasta do PDF.
            let file = URL(fileURLWithPath: path).resolvingSymlinksInPath()
            guard PdfWriter.isPdfFolder(file.deletingLastPathComponent()) else {
              throw PdfWriter.failure("failed")
            }
            return try PdfImagePages.thumbnail(path: file.path, maxSide: Int(maxSide))
          }
        }
        // Cancelada enquanto era feita, não é entregue.
        self.lock.lock()
        let stopped = self.cancelled.remove(request) != nil
        self.lock.unlock()
        if stopped {
          continuation.resume(throwing: PdfWriter.failure("cancelled"))
          return
        }
        switch result {
        case .success(let data):
          continuation.resume(returning: FlutterStandardTypedData(bytes: data))
        case .failure(let error):
          continuation.resume(throwing: Self.pigeonError(error))
        }
      }
    }
  }

  func cancelThumbnail(request: Int64) async throws {
    lock.lock()
    cancelled.insert(request)
    lock.unlock()
  }

  private func isCancelled(_ request: Int64) -> Bool {
    lock.lock()
    defer { lock.unlock() }
    return cancelled.contains(request)
  }

  /// Se o arquivo termina como um PDF e tem todas as páginas.
  private static func isWhole(_ url: URL, pages: Int) -> Bool {
    guard let data = try? Data(contentsOf: url, options: .mappedIfSafe),
      data.suffix(32).range(of: Data("%%EOF".utf8)) != nil,
      let document = CGPDFDocument(url as CFURL)
    else { return false }
    return document.numberOfPages == pages
  }

  private func run<T>(_ work: @escaping () throws -> T) async throws -> T {
    try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<T, Error>) in
      queue.async {
        do {
          continuation.resume(returning: try autoreleasepool(invoking: work))
        } catch {
          continuation.resume(throwing: Self.pigeonError(error))
        }
      }
    }
  }

  private static func pigeonError(_ error: Error) -> PigeonError {
    switch error {
    case PdfImagePages.Failure.unreadable: PdfWriter.failure("unreadable")
    case PdfImagePages.Failure.unsupportedFormat: PdfWriter.failure("unsupported-format")
    case PdfImagePages.Failure.tooLarge: PdfWriter.failure("too-large")
    case PdfImagePages.Failure.outOfMemory: PdfWriter.failure("out-of-memory")
    case let error as PigeonError: error
    default: PdfWriter.failure("failed")
    }
  }
}
