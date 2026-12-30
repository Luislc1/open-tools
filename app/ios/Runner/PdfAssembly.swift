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

  private static let maxAnnotations = 100_000
  private static let maxOutlineDepth = 64

  private let document: PDFDocument

  /// As páginas acrescentadas dependem do documento de onde vieram.
  private var appended: [PDFDocument] = []

  /// Total dos documentos abertos neste trabalho: um arquivo hostil repete a
  /// mesma lista enorme em todas as páginas.
  private var annotationsLeft = PdfAssembly.maxAnnotations

  /// Os campos de formulário de cada página, para conferir depois de gravar.
  /// Nulo sem páginas acrescentadas.
  private var fields: [[Field]]?

  private var removedPages = false

  /// Abre [path] e deixa só [pages], nessa ordem. Vazio é o documento como
  /// está.
  init(path: String, pages: [Page]) throws {
    document = try Self.open(path)
    let originals = try load(document)
    guard !pages.isEmpty else { return }
    var kept = Set<Int>()
    for page in pages {
      guard originals.indices.contains(page.index), kept.insert(page.index).inserted else {
        throw Failure.failed
      }
    }
    if kept.count < originals.count {
      removedPages = true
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
  /// Os campos de formulário ganham um nome próprio: com o mesmo nome, o PDF os
  /// trata como um campo só, e a página mostraria o valor do outro arquivo.
  ///
  /// Ao mudar de documento, o PDFKit grava o destino de um link pela posição que
  /// a página tinha na origem, o que o levaria a uma página de outro arquivo.
  /// Os destinos são anotados antes e refeitos depois.
  func append(path: String) throws {
    let other = try Self.open(path)
    let pages = try load(other)

    var current: [[Field]] = []
    var names = Set<String>()
    for index in 0..<document.pageCount {
      let widgets = document.page(at: index).map(Self.widgets) ?? []
      current.append(widgets.filter(Self.hasValue).map { Self.field($0, name: $0.fieldName) })
      names.formUnion(widgets.compactMap(\.fieldName))
    }
    // Nenhum nome já usado começa assim, então nenhum dos novos colide.
    var number = 2
    while names.contains(where: { $0.hasPrefix("f\(number)_") }) { number += 1 }
    let prefix = "f\(number)_"

    let widgets = pages.map(Self.widgets)
    let added = widgets.map { page in
      page.filter(Self.hasValue).map { Self.field($0, name: $0.fieldName.map { prefix + $0 }) }
    }
    // Renomear um botão de opção o desmarca; a marca é reposta no fim.
    let checked = widgets.joined().filter {
      $0.widgetFieldType == .button && $0.buttonWidgetState == .onState
    }
    // Os nomes são lidos antes: renomear um botão de um grupo muda os outros.
    let renamed = widgets.joined().compactMap { widget in
      widget.fieldName.map { (widget, prefix + $0) }
    }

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

    for (widget, name) in renamed {
      widget.fieldName = name
    }
    for page in pages {
      document.insert(page, at: document.pageCount)
    }
    appended.append(other)
    fields = (fields ?? current) + added

    for link in links {
      guard let target = link.target else {
        Self.disarm(link.annotation, on: link.page)
        continue
      }
      link.annotation.action = PDFActionGoTo(
        destination: PDFDestination(page: pages[target], at: link.point))
    }
    for button in checked {
      button.buttonWidgetState = .onState
    }
  }

  /// Grava em [path]. Se falhar, pode sobrar um arquivo pela metade.
  ///
  /// Com páginas excluídas, apaga o XMP do documento, que o PDFKit copia e que
  /// pode guardar miniaturas delas. Título, autor e os demais dados ficam.
  ///
  /// Com páginas acrescentadas, reabre o arquivo e falha se os campos de
  /// formulário não saíram como estavam (ver `checkFields`).
  func write(to path: String) throws {
    let url = URL(fileURLWithPath: path)
    guard document.write(to: url) else { throw Failure.failed }
    if removedPages { try Self.eraseMetadata(at: url) }
    if let fields { try Self.checkFields(of: url, expecting: fields) }
  }

  /// Cada widget tem de sair com a marca e o valor do seu arquivo, e nenhum
  /// nome pode servir a dois campos, o que mostraria o valor de um no outro.
  ///
  /// O nome em si não é comparado: conforme o documento que recebe as páginas, o
  /// iOS grava os campos sem nome, mesmo sem renomear, e ao reabrir eles ganham
  /// nomes como `text3`, um por widget.
  private static func checkFields(of url: URL, expecting fields: [[Field]]) throws {
    guard fields.contains(where: { !$0.isEmpty }) else { return }
    guard let written = PDFDocument(url: url), written.pageCount == fields.count else {
      throw Failure.failed
    }
    var originalNames: [String: String] = [:]
    for (index, expected) in fields.enumerated() {
      var found = (written.page(at: index).map(widgets) ?? []).filter(hasValue).map {
        field($0, name: $0.fieldName)
      }
      guard found.count == expected.count else { throw Failure.failed }
      for before in expected {
        guard let match = found.firstIndex(where: before.accepts) else { throw Failure.failed }
        let after = found.remove(at: match)
        guard !before.name.isEmpty else { continue }
        guard originalNames.updateValue(before.name, forKey: after.name) ?? before.name == before.name
        else { throw Failure.failed }
      }
    }
  }

  /// Apaga o XMP do arquivo recém-gravado sem mudar o tamanho de nada: a
  /// referência no catálogo vira espaços e o objeto, `null`. Os objetos são
  /// achados pela tabela do fim do arquivo, que o iOS grava sem compressão. Se
  /// algo não estiver como esperado, falha.
  private static func eraseMetadata(at url: URL) throws {
    guard try hasMetadata(url) else { return }
    var data = try Data(contentsOf: url)

    func find(
      _ pattern: String, in range: Range<Int>, options: Data.SearchOptions = []
    ) throws -> Range<Int> {
      guard let found = data.range(of: Data(pattern.utf8), options: options, in: range) else {
        throw Failure.failed
      }
      return found
    }
    /// O número que começa em [start], depois de espaços.
    func number(at start: Int) throws -> (value: Int, end: Int) {
      var index = start
      while index < data.count, data[index] == 32 || data[index] == 10 || data[index] == 13 {
        index += 1
      }
      let first = index
      while index < data.count, (48...57).contains(data[index]) { index += 1 }
      guard let value = Int(String(decoding: data[first..<index], as: UTF8.self)) else {
        throw Failure.failed
      }
      return (value, index)
    }

    let startxref = try find("startxref", in: 0..<data.count, options: .backwards)
    let table = try number(at: startxref.upperBound).value
    guard table > 0, table < startxref.lowerBound else { throw Failure.failed }
    let header = try find("xref", in: table..<startxref.lowerBound)
    let first = try number(at: header.upperBound)
    let count = try number(at: first.end)
    guard first.value == 0, count.value > 0, count.value < data.count / 20 else {
      throw Failure.failed
    }
    var offsets: [Int] = []
    var position = count.end
    for _ in 0..<count.value {
      let offset = try number(at: position)
      let generation = try number(at: offset.end)
      offsets.append(offset.value)
      // Depois da geração vem " n" ou " f".
      position = generation.end + 2
    }

    /// Do começo do objeto até o seu último `endobj`.
    func object(_ id: Int) throws -> Range<Int> {
      guard offsets.indices.contains(id), offsets[id] > 0, offsets[id] < table else {
        throw Failure.failed
      }
      let start = offsets[id]
      let next = offsets.filter { $0 > start && $0 < table }.min() ?? table
      return start..<(try find("endobj", in: start..<next, options: .backwards)).lowerBound
    }
    func blank(_ range: Range<Int>) {
      data.replaceSubrange(range, with: repeatElement(UInt8(32), count: range.count))
    }

    let root = try find("/Root", in: table..<data.count, options: .backwards)
    let catalog = try object(try number(at: root.upperBound).value)
    let key = try find("/Metadata", in: catalog)
    let id = try number(at: key.upperBound)
    let reference = try find("R", in: id.end..<catalog.upperBound)
    let metadata = try object(id.value)
    let body = try find("obj", in: metadata).upperBound
    blank(key.lowerBound..<reference.upperBound)
    blank(body..<metadata.upperBound)
    data.replaceSubrange((body + 1)..<(body + 5), with: Data("null".utf8))
    data[metadata.upperBound - 1] = 10
    try data.write(to: url)
    guard try !hasMetadata(url) else { throw Failure.failed }
  }

  private static func hasMetadata(_ url: URL) throws -> Bool {
    guard let document = CGPDFDocument(url as CFURL) else { throw Failure.failed }
    // O catálogo só vale enquanto o documento existe.
    return try withExtendedLifetime(document) {
      guard let catalog = document.catalog else { throw Failure.failed }
      var value: CGPDFObjectRef?
      return CGPDFDictionaryGetObject(catalog, "Metadata", &value)
    }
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
    // O limite protege de um arquivo com marcadores sem fim. O que está abaixo
    // dele não é avaliado, então sai.
    guard depth < maxOutlineDepth else {
      while parent.numberOfChildren > 0, let child = parent.child(at: 0) {
        child.removeFromParent()
      }
      return
    }
    var index = 0
    while index < parent.numberOfChildren {
      guard let child = parent.child(at: index) else { break }
      let hadChildren = child.numberOfChildren > 0
      prune(child, depth: depth + 1, leaves: leaves)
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

  private static func widgets(of page: PDFPage) -> [PDFAnnotation] {
    page.annotations.filter { $0.type == "Widget" }
  }

  /// Um botão de ação, como "Limpar", não guarda valor e fica fora da
  /// conferência.
  private static func hasValue(_ widget: PDFAnnotation) -> Bool {
    widget.widgetFieldType != .button || widget.widgetControlType != .pushButtonControl
  }

  /// O que se confere de um campo depois de gravar: o bastante para pegar o
  /// valor de outro arquivo ou uma marca perdida, sem recusar o que o PDFKit
  /// apenas escreve de outro jeito.
  private struct Field {
    let name: String
    /// Posição na página, que separa os botões de um mesmo grupo.
    let origin: [Int]
    /// Só em caixa de marcar e botão de opção. O nome da marca não se compara:
    /// o PDFKit o regrava com outra codificação quando tem acento.
    let isOn: Bool
    /// O texto como o PDFKit o mostra e, depois dele, o `/V`: numa lista com
    /// rótulos, ou num texto maior que o limite do campo, um pode sair no lugar
    /// do outro. Vazio em caixas e botões de opção, que não têm texto a
    /// conferir.
    let values: [String]

    func accepts(_ written: Field) -> Bool {
      origin == written.origin && isOn == written.isOn
        && (values.isEmpty || written.values.first.map(values.contains) == true)
    }
  }

  private static func field(_ widget: PDFAnnotation, name: String?) -> Field {
    let isButton = widget.widgetFieldType == .button
    let text = widget.widgetStringValue ?? ""
    let raw = widget.value(forAnnotationKey: .widgetValue) as? String
    return Field(
      name: name ?? "",
      origin: [Int(widget.bounds.minX.rounded()), Int(widget.bounds.minY.rounded())],
      isOn: isButton && widget.buttonWidgetState == .onState,
      values: isButton ? [] : [text] + (raw.map { [$0] } ?? []))
  }

  private static func open(_ path: String) throws -> PDFDocument {
    // Arquivo que sumiu não é arquivo corrompido.
    guard FileManager.default.fileExists(atPath: path) else { throw Failure.failed }
    guard let document = PDFDocument(url: URL(fileURLWithPath: path)) else {
      throw Failure.corrupted
    }
    // A leitura já recusou senha e restrição; aqui o arquivo mudou depois dela.
    guard !document.isLocked, PdfEncryption.isUnrestricted(document, path: path) else {
      throw Failure.failed
    }
    return document
  }

  /// Carrega todas as páginas antes de qualquer mudança: o destino de um link
  /// para uma página ainda não carregada pode vir vazio. As anotações são
  /// contadas no dicionário, sem criá-las.
  private func load(_ document: PDFDocument) throws -> [PDFPage] {
    guard document.pageCount > 0 else { throw Failure.corrupted }
    return try (0..<document.pageCount).map {
      guard let page = document.page(at: $0) else { throw Failure.corrupted }
      var annotations: CGPDFArrayRef?
      if let dictionary = page.pageRef?.dictionary,
        CGPDFDictionaryGetArray(dictionary, "Annots", &annotations), let annotations
      {
        annotationsLeft -= CGPDFArrayGetCount(annotations)
        guard annotationsLeft >= 0 else { throw Failure.failed }
      }
      return page
    }
  }
}
