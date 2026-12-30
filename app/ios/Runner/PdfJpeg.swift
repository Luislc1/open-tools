import Foundation

/// Um JPEG sem nada além do que desenha a imagem, para entrar no PDF sem
/// recompressão.
///
/// Só passam SOI, DQT, SOF, DHT, SOS com os dados, DRI, APP0 (JFIF, sem a
/// miniatura), APP2 (perfil ICC), APP14 (Adobe) e EOI. EXIF, XMP, IPTC, MPF,
/// comentários e o que mais houver ficam de fora, assim como tudo depois do
/// primeiro EOI, onde vêm o mapa de ganho do HDR e o de profundidade.
enum PdfJpeg {
  /// A estrutura está quebrada ou o arquivo está cortado.
  struct Broken: Error {}

  /// Sem perdas, hierárquico ou aritmético: o PDF não aceita, e o app recusa.
  struct Unsupported: Error {}

  /// `nil` se for baseline, sequencial estendido ou progressivo sem ser de 8
  /// bits: o PDF não o aceita como está, mas os pixels podem ser redesenhados.
  ///
  /// Sem [copying], só confere a estrutura, com as mesmas recusas, e o resultado
  /// não tem o conteúdo.
  static func stripped(_ source: Data, copying: Bool = true) throws -> Data? {
    try source.withUnsafeBytes {
      try strip($0.bindMemory(to: UInt8.self), copying: copying)
    }
  }

  private static func strip(
    _ bytes: UnsafeBufferPointer<UInt8>, copying: Bool
  ) throws -> Data? {
    let count = bytes.count
    guard count > 3, bytes[0] == 0xFF, bytes[1] == 0xD8 else { throw Broken() }
    var result = Data([0xFF, 0xD8])
    var hasFrame = false
    var hasScan = false
    var at = 2
    while true {
      // Bytes soltos entre os blocos também saem.
      while at < count, bytes[at] != 0xFF { at += 1 }
      while at < count, bytes[at] == 0xFF { at += 1 }
      guard at < count else { throw Broken() }
      let marker = bytes[at]
      at += 1
      switch marker {
      case 0xD9:
        guard hasFrame, hasScan else { throw Broken() }
        result.append(contentsOf: [0xFF, 0xD9])
        return result
      case 0xD8: throw Broken()
      case 0x00, 0x01, 0xD0...0xD7: continue
      default: break
      }
      guard at + 2 <= count else { throw Broken() }
      let length = Int(bytes[at]) << 8 | Int(bytes[at + 1])
      guard length >= 2, at + length <= count else { throw Broken() }
      let payload = UnsafeBufferPointer(rebasing: bytes[(at + 2)..<(at + length)])
      // O bloco inteiro, como está.
      let segment = UnsafeBufferPointer(rebasing: bytes[at..<(at + length)])
      func keep() {
        guard copying else { return }
        result.append(contentsOf: [0xFF, marker])
        result.append(contentsOf: segment)
      }
      at += length
      switch marker {
      case 0xC0, 0xC1, 0xC2:
        guard payload.first == 8 else { return nil }
        hasFrame = true
        keep()
      case 0xC4, 0xDB, 0xDD:
        keep()
      // Os demais tipos de quadro. `C4` é tabela e `CC`, condicionamento.
      case 0xC3, 0xC5...0xCB, 0xCD...0xCF:
        throw Unsupported()
      case 0xE0 where copying && payload.starts(with: Array("JFIF\0".utf8)) && payload.count >= 14:
        // Versão e densidade. A miniatura, que pode mostrar o que a pessoa
        // cortou, fica de fora.
        result.append(contentsOf: [0xFF, 0xE0, 0x00, 0x10])
        result.append(contentsOf: payload[0..<12])
        result.append(contentsOf: [0, 0])
      case 0xE2 where payload.starts(with: Array("ICC_PROFILE\0".utf8)):
        keep()
      case 0xEE where copying && payload.starts(with: Array("Adobe".utf8)) && payload.count >= 12:
        result.append(contentsOf: [0xFF, 0xEE, 0x00, 0x0E])
        result.append(contentsOf: payload[0..<12])
      case 0xDA:
        keep()
        // Os dados comprimidos vão até o próximo marcador. `FF00` é um byte e
        // `FFD0` a `FFD7` são os reinícios.
        var end = at
        while end + 1 < count {
          if bytes[end] == 0xFF {
            let next = bytes[end + 1]
            if next != 0x00, !(0xD0...0xD7).contains(next) { break }
          }
          end += 1
        }
        guard end + 1 < count else { throw Broken() }
        if copying { result.append(contentsOf: UnsafeBufferPointer(rebasing: bytes[at..<end])) }
        at = end
        hasScan = true
      default:
        continue
      }
    }
  }
}
