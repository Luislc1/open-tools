import Foundation

/// A ponte de `PdfAssembly`: guarda o documento de cada trabalho entre um passo
/// e outro, e confere o espaço antes de gravar.
///
/// Uma fila em série, fora da thread principal. O cancelamento fica no Dart,
/// entre um passo e outro; a gravação não é interrompida.
///
/// Os erros levam só um código fixo, sem caminho nem nome.
final class PdfWriter: PdfWriterApi {
  private let queue = DispatchQueue(label: "opentool.pdf.writer", qos: .userInitiated)

  /// Só é tocado dentro da fila.
  private var jobs: [Int64: PdfAssembly] = [:]

  func load(job: Int64, path: String, pages: [PdfPageChoice]) async throws {
    try await run {
      self.jobs[job] = try PdfAssembly(
        path: path,
        pages: pages.map {
          .init(index: Int($0.index), quarterTurns: Int($0.quarterTurns))
        })
    }
  }

  func append(job: Int64, path: String) async throws {
    try await run { try self.assembly(job).append(path: path) }
  }

  func save(job: Int64, path: String, requiredBytes: Int64) async throws {
    try await run {
      let assembly = try self.assembly(job)
      let folder = URL(fileURLWithPath: path).deletingLastPathComponent()
      // Só um arquivo novo na pasta do PDF: nunca por cima de outro.
      guard Self.isPdfFolder(folder), !FileManager.default.fileExists(atPath: path) else {
        throw Self.failure("failed")
      }
      guard Self.hasSpace(requiredBytes, in: folder) else { throw Self.failure("out-of-space") }
      do {
        try assembly.write(to: path)
      } catch {
        try? FileManager.default.removeItem(atPath: path)
        // O PDFKit não diz o motivo.
        if !Self.hasSpace(requiredBytes, in: folder) { throw Self.failure("out-of-space") }
        throw error
      }
      self.jobs[job] = nil
    }
  }

  func discard(job: Int64) async throws {
    try await run { self.jobs[job] = nil }
  }

  private func assembly(_ job: Int64) throws -> PdfAssembly {
    guard let assembly = jobs[job] else { throw Self.failure("failed") }
    return assembly
  }

  private func run(_ work: @escaping () throws -> Void) async throws {
    try await withCheckedThrowingContinuation {
      (continuation: CheckedContinuation<Void, Error>) in
      queue.async {
        do {
          try autoreleasepool(invoking: work)
          continuation.resume()
        } catch PdfAssembly.Failure.corrupted {
          continuation.resume(throwing: Self.failure("corrupted"))
        } catch let error as PigeonError {
          continuation.resume(throwing: error)
        } catch {
          continuation.resume(throwing: Self.failure("failed"))
        }
      }
    }
  }

  /// A pasta `pdf_tools` dentro da temporária do app, com os atalhos resolvidos.
  private static func isPdfFolder(_ folder: URL) -> Bool {
    let temporary = FileManager.default.temporaryDirectory.resolvingSymlinksInPath()
    let resolved = folder.resolvingSymlinksInPath().pathComponents
    return resolved.last == "pdf_tools" && resolved.starts(with: temporary.pathComponents)
  }

  /// Sem resposta do iOS, deixa a gravação tentar.
  private static func hasSpace(_ bytes: Int64, in folder: URL) -> Bool {
    let values = try? folder.resourceValues(forKeys: [
      .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey,
    ])
    // O primeiro conta o que o iOS pode liberar, mas às vezes vem zerado.
    var available = values?.volumeAvailableCapacityForImportantUsage ?? 0
    if available <= 0 {
      guard let plain = values?.volumeAvailableCapacity else { return true }
      available = Int64(plain)
    }
    return available >= bytes
  }

  private static func failure(_ code: String) -> PigeonError {
    PigeonError(code: code, message: nil, details: nil)
  }
}
