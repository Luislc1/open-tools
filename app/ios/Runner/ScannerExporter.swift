import CoreGraphics
import Flutter
import Foundation

/// A ponte que grava o PDF ou os JPEGs, uma página por vez. O PDF é feito com
/// o gerador de imagens da etapa do PDF, [PdfImagePages].
///
/// Tudo sai da fila em série das páginas, na ordem em que foi pedido: quando
/// [discard] responde, nada mais está sendo escrito. O cancelamento fica no
/// Dart, entre um pedido e outro; a gravação final não é interrompida.
///
/// Tudo o que é gravado aqui, inclusive o que ainda está em construção, leva
/// `FileProtectionType.complete`: enquanto o aparelho está bloqueado, o
/// documento não pode ser lido.
///
/// Os erros levam só um código fixo, sem caminho nem nome.
final class ScannerExporter: ScanExportApi {
  private struct Job {
    let id: Int64

    /// Como o Dart a pediu, sem os atalhos resolvidos.
    let folder: String

    let target: URL
    let prefix: String

    /// `nil` no JPEG.
    let pdf: (name: String, context: CGContext)?

    /// Os nomes das páginas em JPEG, na ordem.
    var pages: [String] = []

    /// Tudo o que o trabalho criou, para apagar numa falha.
    var files: [URL] = []

    var drawn = 0
    var spareBytes: Int64 = 0

    func path(_ name: String) -> String { (folder as NSString).appendingPathComponent(name) }
  }

  /// Só é tocado dentro da fila.
  private var job: Job?

  func begin(job: Int64, folder: String, prefix: String, pdf: Bool) async throws {
    try await ScannerPages.run {
      guard let target = TemporaryFolder.allowed(folder), TemporaryFolder.isValidPrefix(prefix)
      else { throw ScannerPages.failure("failed") }
      guard self.job == nil else { throw ScannerPages.failure("busy") }
      var files: [URL] = []
      var document: (name: String, context: CGContext)?
      if pdf {
        let name = "\(prefix)\(UUID().uuidString).pdf"
        let url = target.appendingPathComponent(name)
        files.append(url)
        // O arquivo nasce protegido, antes de receber a primeira página.
        FileManager.default.createFile(
          atPath: url.path, contents: nil, attributes: [.protectionKey: FileProtectionType.complete])
        guard let context = CGContext(url as CFURL, mediaBox: nil, nil) else {
          Self.remove(files)
          throw ScannerPages.failure("failed")
        }
        // De novo, caso o Core Graphics tenha trocado o arquivo.
        Self.protect(url)
        document = (name, context)
      }
      self.job = Job(
        id: job, folder: folder, target: target, prefix: prefix, pdf: document, files: files)
    }
  }

  func renderPage(job: Int64, page: PageRecipe, spareBytes: Int64) async throws -> RenderedPage {
    try await ScannerPages.run {
      var current = try self.current(job)
      let image = try ScannerPages.render(page, maxSide: nil)
      let data = try ScannerImage.jpeg(image, quality: ScannerImage.pageQuality)
      try Self.requireSpace(Int64(data.count), spareBytes, in: current.target)
      let name = "\(current.prefix)\(UUID().uuidString).jpg"
      let url = current.target.appendingPathComponent(name)
      // Entra antes de gravar, para a limpeza cobrir o arquivo pela metade.
      current.files.append(url)
      current.pages.append(name)
      current.spareBytes = spareBytes
      self.job = current
      // Sem gravação atômica, que criaria um arquivo sem o prefixo.
      try data.write(to: url, options: .completeFileProtection)
      return RenderedPage(width: Int64(image.width), height: Int64(image.height))
    }
  }

  func addToPdf(job: Int64, placement: PagePlacement, spareBytes: Int64) async throws {
    try await ScannerPages.run {
      var current = try self.current(job)
      guard let pdf = current.pdf, let name = current.pages.popLast() else {
        throw ScannerPages.failure("failed")
      }
      let source = current.target.appendingPathComponent(name)
      try PdfImagePages.load(path: source.path) { drawable in
        try Self.requireSpace(drawable.estimatedBytes, spareBytes, in: current.target)
        var page = CGRect(x: 0, y: 0, width: placement.pageWidth, height: placement.pageHeight)
        let box = Data(bytes: &page, count: MemoryLayout<CGRect>.size)
        pdf.context.beginPDFPage([kCGPDFContextMediaBox: box] as CFDictionary)
        PdfImagePages.draw(
          drawable.image,
          // No PDF, o eixo vertical sobe a partir do pé da página.
          in: CGRect(
            x: placement.left, y: placement.pageHeight - placement.top - placement.height,
            width: placement.width, height: placement.height),
          orientation: 1, context: pdf.context)
        pdf.context.endPDFPage()
      }
      current.drawn += 1
      current.spareBytes = spareBytes
      self.job = current
      try? FileManager.default.removeItem(at: source)
    }
  }

  func finish(job: Int64) async throws -> [String] {
    try await ScannerPages.run {
      let current = try self.current(job)
      self.job = nil
      do {
        let names: [String]
        if let pdf = current.pdf {
          pdf.context.closePDF()
          try Self.seal(
            current.target.appendingPathComponent(pdf.name), pages: current.drawn,
            spareBytes: current.spareBytes)
          names = [pdf.name]
          // Um JPEG intermediário que não tenha saído ao ser desenhado.
          Self.remove(current.files.filter { $0.lastPathComponent != pdf.name })
          // O arquivo foi alterado ao ser conferido.
          Self.protect(current.target.appendingPathComponent(pdf.name))
        } else {
          names = current.pages
        }
        return names.map(current.path)
      } catch {
        Self.remove(current.files)
        throw error
      }
    }
  }

  func discard(job: Int64) async throws {
    try await ScannerPages.run {
      guard let current = self.job, current.id == job else { return }
      self.job = nil
      current.pdf?.context.closePDF()
      Self.remove(current.files)
    }
  }

  private func current(_ id: Int64) throws -> Job {
    guard let job, job.id == id else { throw ScannerPages.failure("failed") }
    return job
  }

  private static func requireSpace(_ bytes: Int64, _ spare: Int64, in folder: URL) throws {
    let (required, overflow) = bytes.addingReportingOverflow(spare)
    guard !overflow, PdfWriter.hasSpace(required, in: folder) else {
      throw ScannerPages.failure("out-of-space")
    }
  }

  /// Confere se o PDF ficou inteiro, porque o Core Graphics não avisa quando a
  /// escrita falha, e tira dele o instante em que foi criado.
  private static func seal(_ url: URL, pages: Int, spareBytes: Int64) throws {
    // A leitura mapeada sai da memória antes de o arquivo ser alterado.
    let patches: [(at: Int, bytes: Data)] = try autoreleasepool {
      guard let data = try? Data(contentsOf: url, options: .mappedIfSafe),
        data.suffix(32).range(of: Data("%%EOF".utf8)) != nil,
        CGPDFDocument(url as CFURL)?.numberOfPages == pages
      else {
        let full = !PdfWriter.hasSpace(spareBytes, in: url.deletingLastPathComponent())
        throw ScannerPages.failure(full ? "out-of-space" : "failed")
      }
      return ScannerImage.coarsePdfDates(in: data)
    }
    // No próprio arquivo, sem cópia: só os algarismos mudam.
    let file = try FileHandle(forUpdating: url)
    defer { try? file.close() }
    for patch in patches {
      try file.seek(toOffset: UInt64(patch.at))
      try file.write(contentsOf: patch.bytes)
    }
  }

  /// Sem o resultado conferido: o arquivo já está numa pasta temporária, que o
  /// iOS protege até o primeiro desbloqueio. O PDF é criado pelo Core Graphics,
  /// que não aceita a proteção como opção.
  private static func protect(_ url: URL) {
    try? FileManager.default.setAttributes(
      [.protectionKey: FileProtectionType.complete], ofItemAtPath: url.path)
  }

  private static func remove(_ files: [URL]) {
    for file in files {
      try? FileManager.default.removeItem(at: file)
    }
  }
}
