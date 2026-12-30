import AVFoundation
import Flutter
import UIKit
import VisionKit

/// Abre a câmera de documentos da Apple e grava cada página na pasta pedida.
///
/// Os erros levam só um código fixo, sem caminho nem nome.
@MainActor
final class ScannerCamera: NSObject, DocumentCameraApi, VNDocumentCameraViewControllerDelegate {
  /// Um pedido por vez, até a última página estar gravada.
  private var busy = false

  /// Quem espera a câmera aberta. `nil` na resposta é desistência.
  private var waiting: CheckedContinuation<VNDocumentCameraScan?, Error>?

  func scan(folder: String, prefix: String) async throws -> [String] {
    // Antes da câmera: fora das regras, nada é pedido nem gravado.
    guard let target = TemporaryFolder.allowed(folder), TemporaryFolder.isValidPrefix(prefix) else {
      throw Self.failure("failed")
    }
    guard !busy else { throw Self.failure("busy") }
    busy = true
    defer { busy = false }
    guard VNDocumentCameraViewController.isSupported else { throw Self.failure("unavailable") }
    try await Self.authorize()
    guard let scan = try await capture() else { return [] }
    // Fora da thread principal: são várias fotos grandes.
    let names = try await Task.detached(priority: .userInitiated) {
      try Self.write(scan, into: target, prefix: prefix)
    }.value
    // No mesmo formato em que a pasta foi pedida, sem os atalhos resolvidos.
    return names.map { (folder as NSString).appendingPathComponent($0) }
  }

  private static func authorize() async throws {
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized: return
    case .notDetermined:
      if await AVCaptureDevice.requestAccess(for: .video) { return }
    default: break
    }
    throw failure("permission-denied")
  }

  private func capture() async throws -> VNDocumentCameraScan? {
    guard let presenter = await Self.freeViewController() else { throw Self.failure("failed") }
    let camera = VNDocumentCameraViewController()
    camera.delegate = self
    // Sem o gesto de arrastar para baixo, que fecharia sem avisar.
    camera.modalPresentationStyle = .fullScreen
    return try await withCheckedThrowingContinuation { continuation in
      waiting = continuation
      presenter.present(camera, animated: true)
    }
  }

  func documentCameraViewController(
    _ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan
  ) {
    close(controller, with: .success(scan))
  }

  func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
    close(controller, with: .success(nil))
  }

  func documentCameraViewController(
    _ controller: VNDocumentCameraViewController, didFailWithError error: Error
  ) {
    close(controller, with: .failure(Self.failure("failed")))
  }

  /// Responde só com a câmera fechada, para o pedido seguinte poder abrir.
  private func close(
    _ controller: UIViewController, with result: Result<VNDocumentCameraScan?, Error>
  ) {
    let finish = {
      // Só a primeira resposta vale.
      self.waiting?.resume(with: result)
      self.waiting = nil
    }
    guard controller.presentingViewController != nil else { return finish() }
    controller.dismiss(animated: true, completion: finish)
  }

  /// Uma página por vez na memória. É tudo ou nada. Devolve os nomes em
  /// `folder`.
  private nonisolated static func write(
    _ scan: VNDocumentCameraScan, into folder: URL, prefix: String
  ) throws -> [String] {
    var pages: [URL] = []
    do {
      for index in 0..<scan.pageCount {
        try autoreleasepool {
          let data = try ScannerPageWriter.jpeg(from: scan.imageOfPage(at: index))
          guard PdfWriter.hasSpace(Int64(data.count), in: folder) else {
            throw failure("out-of-space")
          }
          let page = folder.appendingPathComponent("\(prefix)\(UUID().uuidString).jpg")
          // Entra antes de gravar, para a limpeza cobrir a página pela metade.
          // Sem gravação atômica, que criaria um arquivo sem o prefixo.
          pages.append(page)
          try data.write(to: page)
        }
      }
    } catch {
      for page in pages {
        try? FileManager.default.removeItem(at: page)
      }
      if let known = error as? PigeonError { throw known }
      throw failure(isOutOfSpace(error) ? "out-of-space" : "failed")
    }
    return pages.map(\.lastPathComponent)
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

  /// A tela que pode apresentar a câmera. Recusada a apresentação, nenhum aviso
  /// viria: se outra tela ainda está fechando, espera até 2 s.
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

  private nonisolated static func failure(_ code: String) -> PigeonError {
    PigeonError(code: code, message: nil, details: nil)
  }
}
