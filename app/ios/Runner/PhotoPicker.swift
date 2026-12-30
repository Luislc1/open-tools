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
final class PhotoPicker: NSObject, PhotoPickerApi, PHPickerViewControllerDelegate,
  UIAdaptivePresentationControllerDelegate
{
  /// O pedido em andamento. Só um por vez.
  private var current: PhotoCopy?

  /// Quem espera o seletor aberto.
  private var waiting: CheckedContinuation<[PHPickerResult], Error>?

  func pickPhotos(folder: String, prefix: String) async throws -> [String] {
    // Antes de abrir o seletor: fora das regras, nada é escolhido nem gravado.
    // A pasta e o prefixo são conferidos antes da fila, então `busy` diz que o
    // pedido passou por eles.
    let target = try Self.allowedFolder(folder)
    guard prefix.range(of: #"\A[A-Za-z0-9]{1,16}_\z"#, options: .regularExpression) != nil else {
      throw Self.failure("failed")
    }
    guard current == nil else { throw Self.failure("busy") }
    let copy = PhotoCopy()
    current = copy
    defer { current = nil }
    let results = try await choose()
    let names = try await copy.run(results.map(\.itemProvider), into: target, prefix: prefix)
    // No mesmo formato em que a pasta foi pedida, sem os atalhos resolvidos.
    return names.map { (folder as NSString).appendingPathComponent($0) }
  }

  func cancelPickPhotos() async throws {
    current?.cancel()
  }

  /// A pasta pedida, com os atalhos resolvidos, se existir e estiver
  /// estritamente dentro da temporária do app.
  private static func allowedFolder(_ path: String) throws -> URL {
    let manager = FileManager.default
    let temporary = manager.temporaryDirectory.resolvingSymlinksInPath().pathComponents
    let folder = URL(fileURLWithPath: path, isDirectory: true).resolvingSymlinksInPath()
    var isDirectory: ObjCBool = false
    guard
      path.hasPrefix("/"),
      !(path as NSString).pathComponents.contains(".."),
      folder.pathComponents.count > temporary.count,
      folder.pathComponents.starts(with: temporary),
      manager.fileExists(atPath: folder.path, isDirectory: &isDirectory), isDirectory.boolValue
    else { throw failure("failed") }
    return folder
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

  fileprivate nonisolated static func failure(_ code: String) -> PigeonError {
    PigeonError(code: code, message: nil, details: nil)
  }
}

/// A cópia das fotos de um pedido, que pode ser interrompida.
///
/// O `lock` cobre também a gravação: quando `cancel` volta, nenhum arquivo
/// está sendo escrito, e o que o iOS entregar depois é ignorado. A cópia de um
/// arquivo no mesmo volume é imediata; o que demora é o download, fora dele.
private final class PhotoCopy: @unchecked Sendable {
  private let lock = NSLock()
  private var cancelled = false

  /// O download da foto atual.
  private var progress: Progress?

  /// Quem espera a foto atual.
  private var waiting: CheckedContinuation<URL, Error>?

  private var isCancelled: Bool {
    lock.lock()
    defer { lock.unlock() }
    return cancelled
  }

  /// Uma foto por vez, para não somar a memória. É tudo ou nada. Devolve os
  /// nomes das cópias em `folder`.
  func run(_ providers: [NSItemProvider], into folder: URL, prefix: String) async throws -> [String]
  {
    var copies: [URL] = []
    do {
      for provider in providers {
        copies.append(try await copy(provider, into: folder, prefix: prefix))
      }
      guard !isCancelled else { throw PhotoPicker.failure("cancelled") }
    } catch {
      for url in copies {
        try? FileManager.default.removeItem(at: url)
      }
      if isCancelled { throw PhotoPicker.failure("cancelled") }
      throw PhotoPicker.failure(Self.isOutOfSpace(error) ? "out-of-space" : "failed")
    }
    return copies.map(\.lastPathComponent)
  }

  func cancel() {
    lock.lock()
    cancelled = true
    let download = progress
    let pending = waiting
    progress = nil
    waiting = nil
    lock.unlock()
    // Fora do `lock`: cancelar pode chamar o bloco da carga na mesma thread.
    download?.cancel()
    pending?.resume(throwing: PhotoPicker.failure("cancelled"))
  }

  private func copy(_ provider: NSItemProvider, into folder: URL, prefix: String) async throws -> URL
  {
    let (identifier, fileExtension) = Self.representation(of: provider.registeredTypeIdentifiers)
    let target = folder.appendingPathComponent("\(prefix)\(UUID().uuidString).\(fileExtension)")
    return try await withCheckedThrowingContinuation { continuation in
      lock.lock()
      guard !cancelled else {
        lock.unlock()
        continuation.resume(throwing: PhotoPicker.failure("cancelled"))
        return
      }
      waiting = continuation
      lock.unlock()

      // O arquivo entregue só existe até este bloco terminar. Uma foto que só
      // está no iCloud, sem rede, chega aqui como erro.
      let download = provider.loadFileRepresentation(forTypeIdentifier: identifier) {
        source, error in
        self.deliver(source, error, to: target)
      }

      lock.lock()
      let abandoned = cancelled
      if !abandoned { progress = download }
      lock.unlock()
      if abandoned { download.cancel() }
    }
  }

  private func deliver(_ source: URL?, _ error: Error?, to target: URL) {
    lock.lock()
    defer { lock.unlock() }
    // Cancelado, ninguém espera e nada é gravado.
    guard let continuation = waiting else { return }
    waiting = nil
    continuation.resume(
      with: Result {
        guard let source else { throw error ?? PhotoPicker.failure("failed") }
        // Uma pasta ou um pacote seria copiado inteiro: só arquivo comum.
        guard try source.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
          throw PhotoPicker.failure("failed")
        }
        do {
          try FileManager.default.copyItem(at: source, to: target)
        } catch {
          try? FileManager.default.removeItem(at: target)
          throw error
        }
        return target
      })
  }

  /// O tipo a pedir e a extensão da cópia. Os tipos vêm do mais fiel para o
  /// menos; sem nenhum de JPEG, PNG ou HEIC, vale a primeira imagem, copiada
  /// como está. Quem usa a cópia decide se o formato serve.
  private static func representation(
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

  private static func isOutOfSpace(_ error: Error) -> Bool {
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
}
