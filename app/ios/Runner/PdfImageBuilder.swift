import CoreGraphics
import Foundation

/// A ponte de `PdfImagePages`: guarda o arquivo aberto de cada trabalho entre
/// uma imagem e outra, e confere o espaço.
///
/// Uma fila em série, fora da thread principal. O cancelamento fica no Dart,
/// entre uma imagem e outra; a gravação final não é interrompida.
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
        } catch let error as PdfImagePages.Failure {
          let code =
            switch error {
            case .unreadable: "unreadable"
            case .unsupportedFormat: "unsupported-format"
            case .tooLarge: "too-large"
            case .outOfMemory: "out-of-memory"
            }
          continuation.resume(throwing: PdfWriter.failure(code))
        } catch let error as PigeonError {
          continuation.resume(throwing: error)
        } catch {
          continuation.resume(throwing: PdfWriter.failure("failed"))
        }
      }
    }
  }
}
