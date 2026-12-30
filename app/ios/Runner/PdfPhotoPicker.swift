import Flutter
import PhotosUI
import UIKit
import UniformTypeIdentifiers

/// Escolhe fotos com o PHPicker e copia os arquivos para a pasta pedida, sem
/// decodificar nem regravar.
///
/// A configuração não leva a fototeca: o iOS não pede permissão e o app não
/// recebe o identificador das fotos.
///
/// Os erros levam só um código fixo, sem caminho nem nome.
@MainActor
final class PdfPhotoPicker: NSObject, PdfPhotoPickerApi, PHPickerViewControllerDelegate,
  UIAdaptivePresentationControllerDelegate
{
  private var busy = false

  /// Quem espera o seletor aberto.
  private var waiting: CheckedContinuation<[PHPickerResult], Error>?

  func pickPhotos(folder: String) async throws -> [String] {
    guard !busy else { throw Self.failure("busy") }
    busy = true
    defer { busy = false }
    let results = try await choose()
    return try await Self.copy(
      results.map(\.itemProvider), into: URL(fileURLWithPath: folder, isDirectory: true))
  }

  private func choose() async throws -> [PHPickerResult] {
    guard let presenter = await Self.freeViewController() else { throw Self.failure("failed") }
    var configuration = PHPickerConfiguration()
    configuration.filter = .images
    configuration.selectionLimit = 0
    // A lista volta na ordem em que as fotos foram tocadas.
    configuration.selection = .ordered
    // Sem conversão pelo caminho.
    configuration.preferredAssetRepresentationMode = .current
    let picker = PHPickerViewController(configuration: configuration)
    picker.delegate = self
    picker.presentationController?.delegate = self

    return try await withCheckedThrowingContinuation { continuation in
      waiting = continuation
      presenter.present(picker, animated: true)
    }
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    // Responde só com o seletor fechado, para o pedido seguinte poder abrir.
    // Sem tela que o apresente, o aviso do fechamento pode não vir.
    guard picker.presentingViewController != nil else {
      picker.dismiss(animated: true)
      finish(.success(results))
      return
    }
    picker.dismiss(animated: true) { self.finish(.success(results)) }
  }

  /// Fechado com o gesto de arrastar para baixo.
  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
    finish(.success([]))
  }

  /// Só a primeira resposta vale.
  private func finish(_ result: Result<[PHPickerResult], Error>) {
    waiting?.resume(with: result)
    waiting = nil
  }

  /// A tela que pode apresentar o seletor. Recusada a apresentação, nenhum
  /// aviso viria: se outra tela ainda está fechando, espera até 2 s.
  private static func freeViewController() async -> UIViewController? {
    for _ in 0..<20 {
      // Só sobra uma tela apresentada quando ela está fechando.
      if let top = topViewController(), top.presentedViewController == nil,
        !top.isBeingDismissed
      {
        return top
      }
      try? await Task.sleep(nanoseconds: 100_000_000)
    }
    return nil
  }

  private static func topViewController() -> UIViewController? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
    var top = (windows.first(where: \.isKeyWindow) ?? windows.first)?.rootViewController
    while let next = top?.presentedViewController, !next.isBeingDismissed {
      top = next
    }
    return top
  }

  /// Uma foto por vez, para não somar a memória. É tudo ou nada.
  private nonisolated static func copy(
    _ providers: [NSItemProvider], into folder: URL
  ) async throws -> [String] {
    var copies: [String] = []
    do {
      for provider in providers {
        copies.append(try await copy(provider, into: folder))
      }
    } catch {
      for path in copies {
        try? FileManager.default.removeItem(atPath: path)
      }
      throw failure(isOutOfSpace(error) ? "out-of-space" : "failed")
    }
    return copies
  }

  private nonisolated static func copy(
    _ provider: NSItemProvider, into folder: URL
  ) async throws -> String {
    let (identifier, fileExtension) = representation(of: provider.registeredTypeIdentifiers)
    return try await withCheckedThrowingContinuation { continuation in
      // O arquivo entregue só existe até este bloco terminar. Uma foto que só
      // está no iCloud, sem rede, chega aqui como erro.
      provider.loadFileRepresentation(forTypeIdentifier: identifier) { source, error in
        continuation.resume(
          with: Result {
            guard let source else { throw error ?? failure("failed") }
            let target = folder.appendingPathComponent(
              "pdf_\(UUID().uuidString).\(fileExtension)")
            do {
              try FileManager.default.copyItem(at: source, to: target)
            } catch {
              try? FileManager.default.removeItem(at: target)
              throw error
            }
            return target.path
          })
      }
    }
  }

  /// O tipo a pedir e a extensão da cópia. Os tipos vêm do mais fiel para o
  /// menos; sem nenhum de JPEG, PNG ou HEIC, vale a primeira imagem, copiada
  /// como está. Quem usa a cópia decide se o formato serve.
  private nonisolated static func representation(
    of identifiers: [String]
  ) -> (String, String) {
    let accepted: [(UTType, String)] = [
      (.jpeg, "jpg"), (.png, "png"), (.heic, "heic"), (.heif, "heif"),
    ]
    for identifier in identifiers {
      guard let type = UTType(identifier) else { continue }
      if let match = accepted.first(where: { type.conforms(to: $0.0) }) {
        return (identifier, match.1)
      }
    }
    for identifier in identifiers {
      guard let type = UTType(identifier), type.conforms(to: .image) else { continue }
      // A extensão vem de quem declarou o tipo e entra no nome do arquivo.
      let preferred = type.preferredFilenameExtension ?? ""
      let plain = preferred.range(of: #"\A[A-Za-z0-9]{1,5}\z"#, options: .regularExpression)
      return (identifier, plain == nil ? "img" : preferred)
    }
    return (UTType.image.identifier, "img")
  }

  private nonisolated static func isOutOfSpace(_ error: Error) -> Bool {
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

  private nonisolated static func failure(_ code: String) -> PigeonError {
    PigeonError(code: code, message: nil, details: nil)
  }
}
