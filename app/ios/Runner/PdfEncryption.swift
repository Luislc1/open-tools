import PDFKit

/// Permissões de um PDF cifrado, lidas do dicionário de cifra nos bytes do
/// arquivo. Com cifra de revisão 3 ou 4, o PDFKit e o CoreGraphics dão como
/// livres restrições como a de alterar (`/P -12`) ou a de imprimir em alta
/// qualidade.
///
/// Esse dicionário nunca é cifrado nem comprimido. Numa atualização
/// incremental, vale o último.
///
/// Limitação: um dicionário falso no fim do arquivo vence o verdadeiro (só afeta
/// alterar e imprimir em alta qualidade, pois os `allows*` seguram o resto).
/// Seguir o `/Encrypt` do trailer fica para depois.
enum PdfEncryption {
  /// Os `allows*` não bastam para um arquivo cifrado (ver acima), mas
  /// continuam valendo como segunda barreira.
  static func isUnrestricted(_ document: PDFDocument, path: String) -> Bool {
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

  /// Falso também quando não dá para ler o `/P`.
  static func grantsEverything(_ data: Data) -> Bool {
    let marker = Data("/Standard".utf8)
    var upper = data.endIndex
    // Os limites protegem de um arquivo feito para travar a busca.
    var budget = 4_000_000
    var occurrences = 1_000

    while occurrences > 0,
      let found = data.range(of: marker, options: .backwards, in: data.startIndex..<upper)
    {
      upper = found.lowerBound
      // `/StandardEncoding` e afins são outros nomes, e não gastam o limite.
      if found.upperBound < data.endIndex, !Parser.endsName(data[found.upperBound]) { continue }
      occurrences -= 1
      var start = found.lowerBound - 2
      while start >= data.startIndex, found.lowerBound - start <= 4_096 {
        if data[start] == UInt8(ascii: "<"), data[start + 1] == UInt8(ascii: "<") {
          var parser = Parser(data: data, position: start, end: min(data.endIndex, start + 8_192))
          let entries = parser.dictionary(depth: 0)
          budget -= parser.position - start
          guard budget > 0 else { return false }
          if let entries, case .name("Standard", at: found.lowerBound) = entries["Filter"] {
            return grantsEverything(entries)
          }
        }
        start -= 1
      }
    }
    return false
  }

  private static func grantsEverything(_ entries: [String: Value]) -> Bool {
    guard case .integer(let revision) = entries["R"], revision >= 2,
      case .integer(let permissions) = entries["P"]
    else { return false }
    // Bits contados a partir de 1: imprimir (3), alterar (4), copiar (5) e
    // anotar (6). Da revisão 3 em diante, também acessibilidade (10) e imprimir
    // em alta qualidade (12). Os bits 9 e 11 só liberam o que 6 e 4 já liberam.
    let required: Int64 = revision == 2 ? 0x3C : 0xA3C
    return permissions & required == required
  }

  private enum Value {
    case name(String, at: Int)
    case integer(Int64)
    case other
  }

  /// O mínimo da sintaxe do PDF para percorrer um dicionário sem se confundir
  /// com os bytes de dentro das strings.
  private struct Parser {
    let data: Data
    var position: Int
    let end: Int

    mutating func dictionary(depth: Int) -> [String: Value]? {
      guard depth < 8, take("<<") else { return nil }
      var entries: [String: Value] = [:]
      var key: String?
      while true {
        skipSpace()
        if take(">>") { return entries }
        if let name = name() {
          skipSpace()
          guard let value = value(depth: depth) else { return nil }
          entries[name] = value
          key = name
        } else {
          // Sobra de uma referência, como "12 0 R": o valor não é direto.
          guard let key, value(depth: depth) != nil else { return nil }
          entries[key] = .other
        }
      }
    }

    private mutating func value(depth: Int) -> Value? {
      skipSpace()
      guard position < end else { return nil }
      let start = position
      if let name = name() { return .name(name, at: start) }
      switch data[position] {
      case UInt8(ascii: "<"):
        if position + 1 < end, data[position + 1] == UInt8(ascii: "<") {
          return dictionary(depth: depth + 1) == nil ? nil : .other
        }
        while position < end, data[position] != UInt8(ascii: ">") { position += 1 }
        return take(">") ? .other : nil
      case UInt8(ascii: "("):
        return literalString() ? .other : nil
      case UInt8(ascii: "["):
        guard depth < 8 else { return nil }
        position += 1
        while true {
          skipSpace()
          if take("]") { return .other }
          guard value(depth: depth + 1) != nil else { return nil }
        }
      default:
        let token = regularToken()
        guard !token.isEmpty else { return nil }
        return Int64(token).map { .integer($0) } ?? .other
      }
    }

    private mutating func literalString() -> Bool {
      var open = 0
      while position < end {
        let byte = data[position]
        position += 1
        if byte == UInt8(ascii: "\\") {
          position += 1
        } else if byte == UInt8(ascii: "(") {
          open += 1
        } else if byte == UInt8(ascii: ")") {
          open -= 1
          if open == 0 { return true }
        }
      }
      return false
    }

    private mutating func name() -> String? {
      guard take("/") else { return nil }
      return regularToken()
    }

    /// Espaço ou delimitador.
    static func endsName(_ byte: UInt8) -> Bool {
      isSpace(byte) || delimiters.contains(byte)
    }

    private static let delimiters = Set("()<>[]{}/%".utf8)

    private mutating func regularToken() -> String {
      let start = position
      while position < end, !Self.endsName(data[position]) {
        position += 1
      }
      return String(decoding: data[start..<position], as: UTF8.self)
    }

    private mutating func skipSpace() {
      while position < end {
        if Self.isSpace(data[position]) {
          position += 1
        } else if data[position] == UInt8(ascii: "%") {
          while position < end, data[position] != 10, data[position] != 13 { position += 1 }
        } else {
          return
        }
      }
    }

    private mutating func take(_ text: String) -> Bool {
      let bytes = Array(text.utf8)
      guard position + bytes.count <= end,
        data[position..<position + bytes.count].elementsEqual(bytes)
      else { return false }
      position += bytes.count
      return true
    }

    private static func isSpace(_ byte: UInt8) -> Bool {
      byte == 0 || byte == 9 || byte == 10 || byte == 12 || byte == 13 || byte == 32
    }
  }
}
