import PDFKit

/// Monta um PDF novo editando em memória uma cópia do documento de origem, para
/// manter texto, imagens, marcadores, links e dados. O original só é lido.
///
/// Sem Flutter: a ponte está em `PdfWriter.swift`.
///
/// Ao gravar um documento com páginas removidas ou acrescentadas, o PDFKit
/// monta o arquivo de novo a partir das páginas que ficaram. O que só as outras
/// usavam não é copiado, desde que nada que fica aponte para elas: por isso os
/// links e marcadores saem antes.
final class PdfAssembly {
  enum Failure: Error {
    case corrupted
    case failed
  }

  /// Uma página do resultado.
  struct Page {
    /// Posição no documento de origem, a partir de 0.
    let index: Int
    /// Giros de 90 graus no sentido horário, somados à rotação do arquivo.
    let quarterTurns: Int
  }

  private let document: PDFDocument

  /// As páginas acrescentadas dependem do documento de onde vieram.
  private var appended: [PDFDocument] = []

  /// Abre [path] e deixa só [pages], nessa ordem. Vazio é o documento como
  /// está.
  init(path: String, pages: [Page]) throws {
    document = try Self.open(path)
    guard !pages.isEmpty else { return }
    let originals = try Self.pages(of: document)
    var kept = Set<Int>()
    for page in pages {
      guard originals.indices.contains(page.index), kept.insert(page.index).inserted else {
        throw Failure.failed
      }
    }
    if kept.count < originals.count {
      strip(originals, keeping: kept)
      for index in originals.indices.reversed() where !kept.contains(index) {
        document.removePage(at: index)
      }
    }
    for (position, page) in pages.enumerated() {
      let current = document.index(for: originals[page.index])
      if current != position {
        document.exchangePage(at: position, withPageAt: current)
      }
      if page.quarterTurns % 4 != 0 {
        let target = originals[page.index]
        target.rotation = (target.rotation + page.quarterTurns * 90) % 360
      }
    }
  }

  /// Todas as páginas de [path] no fim do documento.
  ///
  /// Ao mudar de documento, o PDFKit grava o destino de um link pela posição que
  /// a página tinha na origem, o que o levaria a uma página de outro arquivo.
  /// Os destinos são anotados antes e refeitos depois.
  func append(path: String) throws {
    let other = try Self.open(path)
    let pages = try Self.pages(of: other)

    var links: [(page: PDFPage, annotation: PDFAnnotation, target: Int?, point: CGPoint)] = []
    for page in pages {
      for annotation in page.annotations {
        guard let destination = Self.internalDestination(annotation) else { continue }
        let target = destination.page.map { other.index(for: $0) }
        links.append(
          (page, annotation, target.flatMap { pages.indices.contains($0) ? $0 : nil },
            destination.point))
      }
    }

    for page in pages {
      document.insert(page, at: document.pageCount)
    }
    appended.append(other)

    for link in links {
      guard let target = link.target else {
        Self.disarm(link.annotation, on: link.page)
        continue
      }
      link.annotation.action = PDFActionGoTo(
        destination: PDFDestination(page: pages[target], at: link.point))
    }
  }

  /// Grava em [path]. Se falhar, pode sobrar um arquivo pela metade.
  func write(to path: String) throws {
    guard document.write(to: URL(fileURLWithPath: path)) else { throw Failure.failed }
  }

  /// Tira o que aponta para uma página que vai sair: o PDFKit o levaria para a
  /// primeira página, ou levaria a página excluída junto para o arquivo.
  private func strip(_ pages: [PDFPage], keeping kept: Set<Int>) {
    func leaves(_ destination: PDFDestination) -> Bool {
      guard let page = destination.page else { return true }
      return !kept.contains(document.index(for: page))
    }

    for index in kept {
      let page = pages[index]
      for annotation in page.annotations {
        guard let destination = Self.internalDestination(annotation), leaves(destination) else {
          continue
        }
        Self.disarm(annotation, on: page)
      }
    }
    if let root = document.outlineRoot {
      Self.prune(root, depth: 0, leaves: leaves)
    }
  }

  /// O destino dentro do próprio arquivo. Endereços da web não têm.
  private static func internalDestination(_ annotation: PDFAnnotation) -> PDFDestination? {
    if let action = annotation.action {
      return (action as? PDFActionGoTo)?.destination
    }
    return annotation.destination
  }

  /// Um link sem destino não serve para nada e sai. O que é de outro tipo, como
  /// um botão de formulário, fica, sem a ação.
  private static func disarm(_ annotation: PDFAnnotation, on page: PDFPage) {
    if annotation.type == "Link" {
      page.removeAnnotation(annotation)
    } else {
      annotation.action = nil
      annotation.destination = nil
    }
  }

  /// Um marcador que sai entrega os que estão dentro dele ao de cima.
  private static func prune(
    _ parent: PDFOutline, depth: Int, leaves: (PDFDestination) -> Bool
  ) {
    var index = 0
    while index < parent.numberOfChildren {
      guard let child = parent.child(at: index) else { break }
      let hadChildren = child.numberOfChildren > 0
      // O limite protege de um arquivo com marcadores sem fim.
      if depth < 64 {
        prune(child, depth: depth + 1, leaves: leaves)
      }
      let action = child.action
      let destination = (action as? PDFActionGoTo)?.destination ?? child.destination
      let leads = destination.map { !leaves($0) } ?? (action != nil)
      // Sem destino nem ação, é um título de grupo: fica enquanto tiver itens.
      let isGroup = destination == nil && action == nil && hadChildren
      if leads || (isGroup && child.numberOfChildren > 0) {
        index += 1
        continue
      }
      var orphans: [PDFOutline] = []
      while child.numberOfChildren > 0, let orphan = child.child(at: 0) {
        orphan.removeFromParent()
        orphans.append(orphan)
      }
      child.removeFromParent()
      for orphan in orphans {
        parent.insertChild(orphan, at: index)
        index += 1
      }
    }
  }

  private static func open(_ path: String) throws -> PDFDocument {
    // Arquivo que sumiu não é arquivo corrompido.
    guard FileManager.default.fileExists(atPath: path) else { throw Failure.failed }
    guard let document = PDFDocument(url: URL(fileURLWithPath: path)) else {
      throw Failure.corrupted
    }
    // A leitura já recusou senha; aqui o arquivo mudou depois dela.
    guard !document.isLocked else { throw Failure.failed }
    return document
  }

  /// Carrega todas as páginas antes de qualquer mudança: o destino de um link
  /// para uma página ainda não carregada pode vir vazio.
  private static func pages(of document: PDFDocument) throws -> [PDFPage] {
    guard document.pageCount > 0 else { throw Failure.corrupted }
    return try (0..<document.pageCount).map {
      guard let page = document.page(at: $0) else { throw Failure.corrupted }
      return page
    }
  }
}
