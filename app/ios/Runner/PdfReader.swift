import Flutter
import PDFKit
import UIKit

/// Lê PDFs e desenha miniaturas com o PDFKit, sem gravar nada.
///
/// Uma fila em série, fora da thread principal: a grade pede muitas miniaturas
/// de uma vez, e desenhá-las juntas multiplicaria a memória usada. O documento
/// é aberto a cada pedido e solto em seguida.
///
/// Os erros levam só um código fixo, sem caminho nem nome.
final class PdfReader: PdfReaderApi {
  private let queue = DispatchQueue(label: "opentool.pdf", qos: .userInitiated)

  func read(path: String, maxPages: Int64) async throws -> PdfDocumentInfo {
    try await run { try Self.inspect(path, maxPages: Int(maxPages)) }
  }

  func thumbnail(
    path: String, pageNumber: Int64, maxSide: Int64
  ) async throws -> FlutterStandardTypedData {
    try await run {
      FlutterStandardTypedData(
        bytes: try Self.render(path, pageNumber: Int(pageNumber), maxSide: Int(maxSide)))
    }
  }

  private func run<T>(_ work: @escaping () throws -> T) async throws -> T {
    try await withCheckedThrowingContinuation { continuation in
      queue.async {
        continuation.resume(with: Result { try autoreleasepool(invoking: work) })
      }
    }
  }

  private static func inspect(_ path: String, maxPages: Int) throws -> PdfDocumentInfo {
    guard
      let attributes = try? FileManager.default.attributesOfItem(atPath: path),
      let size = attributes[.size] as? Int
    else { throw failure("failed") }

    let document = try open(path)
    guard isUnrestricted(document, path: path) else { throw failure("restricted") }
    let pageCount = document.pageCount
    guard pageCount > 0 else { throw failure("corrupted") }
    guard pageCount <= maxPages else { throw failure("too-many-pages") }
    guard let cg = document.documentRef, let catalog = cg.catalog else {
      throw failure("corrupted")
    }

    var internalLinks = false
    // Total do documento: um arquivo hostil repete a mesma lista enorme em todas
    // as páginas e prenderia a fila.
    var annotationsLeft = 100_000
    for number in 1...pageCount {
      guard let page = cg.page(at: number), let dictionary = page.dictionary else {
        throw failure("corrupted")
      }
      if !internalLinks {
        internalLinks = hasInternalLink(dictionary, annotationsLeft: &annotationsLeft)
      }
    }

    let fields = formFields(catalog)
    let outlines = self.dictionary(catalog, "Outlines")
    return PdfDocumentInfo(
      pageCount: Int64(pageCount),
      sizeInBytes: Int64(size),
      signed: fields.signed,
      form: fields.form,
      bookmarks: outlines.flatMap { self.dictionary($0, "First") } != nil,
      internalLinks: internalLinks)
  }

  private static let maxThumbnailSide = 2048

  private static func render(_ path: String, pageNumber: Int, maxSide: Int) throws -> Data {
    let document = try open(path)
    // O Dart já limita; repetido aqui porque é a memória que está em jogo.
    let side = min(maxSide, maxThumbnailSide)
    guard side > 0, pageNumber > 0, pageNumber <= document.pageCount else {
      throw failure("failed")
    }
    guard let page = document.page(at: pageNumber - 1) else { throw failure("corrupted") }

    let box = page.bounds(for: .cropBox)
    let sideways = page.rotation % 180 != 0
    let width = sideways ? box.height : box.width
    let height = sideways ? box.width : box.height
    guard width > 0, height > 0, width.isFinite, height.isFinite else {
      throw failure("corrupted")
    }
    let scale = CGFloat(side) / max(width, height)
    let size = CGSize(
      width: max(1, (width * scale).rounded()), height: max(1, (height * scale).rounded()))

    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    format.preferredRange = .standard
    return UIGraphicsImageRenderer(size: size, format: format).pngData { context in
      UIColor.white.setFill()
      context.fill(CGRect(origin: .zero, size: size))
      let cg = context.cgContext
      cg.translateBy(x: 0, y: size.height)
      cg.scaleBy(x: size.width / width, y: -size.height / height)
      // Já aplica a rotação da página e a origem da caixa.
      page.draw(with: .cropBox, to: cg)
    }
  }

  private static func open(_ path: String) throws -> PDFDocument {
    // Arquivo que sumiu não é arquivo corrompido.
    guard FileManager.default.fileExists(atPath: path) else { throw failure("failed") }
    guard let document = PDFDocument(url: URL(fileURLWithPath: path)) else {
      throw failure("corrupted")
    }
    // Só fica trancado o que pede senha para abrir.
    guard !document.isLocked else { throw failure("password") }
    return document
  }

  /// Os `allows*` não bastam para um arquivo cifrado (ver `PdfEncryption`), mas
  /// continuam valendo como segunda barreira.
  private static func isUnrestricted(_ document: PDFDocument, path: String) -> Bool {
    if document.isEncrypted {
      guard
        let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe),
        PdfEncryption.grantsEverything(data)
      else { return false }
    }
    return document.allowsPrinting && document.allowsCopying && document.allowsDocumentChanges
      && document.allowsDocumentAssembly && document.allowsContentAccessibility
      && document.allowsCommenting && document.allowsFormFieldEntry
  }

  /// Só as anotações do dicionário, sem criar um `PDFPage` por página.
  /// Esgotado o limite, responde que há links: avisar à toa é melhor que perder
  /// um sem avisar.
  private static func hasInternalLink(
    _ page: CGPDFDictionaryRef, annotationsLeft: inout Int
  ) -> Bool {
    guard let annotations = array(page, "Annots") else { return false }
    for index in 0..<CGPDFArrayGetCount(annotations) {
      guard annotationsLeft > 0 else { return true }
      annotationsLeft -= 1
      var item: CGPDFDictionaryRef?
      guard CGPDFArrayGetDictionary(annotations, index, &item), let annotation = item,
        name(annotation, "Subtype") == "Link"
      else { continue }
      var destination: CGPDFObjectRef?
      if CGPDFDictionaryGetObject(annotation, "Dest", &destination) { return true }
      if let action = dictionary(annotation, "A"), name(action, "S") == "GoTo" { return true }
    }
    return false
  }

  /// Percorre os campos do formulário. Um campo de assinatura vazio não é
  /// assinatura nem formulário.
  private static func formFields(
    _ catalog: CGPDFDictionaryRef
  ) -> (signed: Bool, form: Bool) {
    var signed = dictionary(catalog, "Perms").flatMap { dictionary($0, "DocMDP") } != nil
    guard let acroForm = dictionary(catalog, "AcroForm") else { return (signed, false) }
    var xfa: CGPDFObjectRef?
    var form = CGPDFDictionaryGetObject(acroForm, "XFA", &xfa)
    // O limite protege de um arquivo com campos que apontam uns para os outros.
    var remaining = 20_000

    func walk(_ fields: CGPDFArrayRef, inheritedType: String?, inheritedValue: Bool, depth: Int) {
      for index in 0..<CGPDFArrayGetCount(fields) {
        guard remaining > 0, !(signed && form) else { return }
        remaining -= 1
        var item: CGPDFDictionaryRef?
        guard CGPDFArrayGetDictionary(fields, index, &item), let field = item else { continue }
        let type = name(field, "FT") ?? inheritedType
        // Como o tipo, o valor pode estar só no pai.
        let hasValue = inheritedValue || dictionary(field, "V") != nil
        if type == "Sig" {
          if hasValue { signed = true }
        } else if type != nil {
          form = true
        }
        if depth < 32, let kids = array(field, "Kids") {
          walk(kids, inheritedType: type, inheritedValue: hasValue, depth: depth + 1)
        }
      }
    }

    if let fields = array(acroForm, "Fields") {
      walk(fields, inheritedType: nil, inheritedValue: false, depth: 0)
    }
    return (signed, form)
  }

  private static func dictionary(
    _ parent: CGPDFDictionaryRef, _ key: String
  ) -> CGPDFDictionaryRef? {
    var value: CGPDFDictionaryRef?
    return CGPDFDictionaryGetDictionary(parent, key, &value) ? value : nil
  }

  private static func array(_ parent: CGPDFDictionaryRef, _ key: String) -> CGPDFArrayRef? {
    var value: CGPDFArrayRef?
    return CGPDFDictionaryGetArray(parent, key, &value) ? value : nil
  }

  private static func name(_ parent: CGPDFDictionaryRef, _ key: String) -> String? {
    var value: UnsafePointer<CChar>?
    guard CGPDFDictionaryGetName(parent, key, &value), let pointer = value else { return nil }
    return String(cString: pointer)
  }

  private static func failure(_ code: String) -> PigeonError {
    PigeonError(code: code, message: nil, details: nil)
  }
}
