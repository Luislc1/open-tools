import Foundation

/// Cria a pasta dos dados pessoais e a deixa fora do backup do iPhone e do
/// iCloud. A marca vai na pasta, então vale para tudo o que estiver dentro,
/// inclusive os arquivos `-wal`, `-shm` e `-journal` do SQLite.
///
/// Só aceita pastas dentro de Application Support do próprio app. Os erros
/// levam só um código fixo, sem caminho nem descrição do sistema.
final class PrivateFolder: PrivateFolderApi {
  /// Os arquivos ficam cifrados até o primeiro desbloqueio depois de ligar.
  /// Não usa `.complete`: com o aparelho bloqueado o SQLite perderia o acesso
  /// ao banco aberto, e uma gravação em andamento falharia.
  private static let protection = FileProtectionType.completeUntilFirstUserAuthentication

  func excludeFromBackup(path: String) throws -> Bool {
    var folder = try Self.allowedFolder(path)
    do {
      try FileManager.default.createDirectory(
        at: folder, withIntermediateDirectories: true,
        attributes: [.protectionKey: Self.protection])
    } catch {
      throw Self.failure("folder-unavailable")
    }
    do {
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try folder.setResourceValues(values)
    } catch {
      throw Self.failure("mark-failed")
    }
    return try Self.mark(of: folder)
  }

  func isExcludedFromBackup(path: String) throws -> Bool {
    try Self.mark(of: Self.allowedFolder(path))
  }

  private static func mark(of folder: URL) throws -> Bool {
    // Uma URL nova, para ler do disco e não o valor que a outra guardou.
    let fresh = URL(fileURLWithPath: folder.path, isDirectory: true)
    guard
      let values = try? fresh.resourceValues(forKeys: [.isExcludedFromBackupKey]),
      let excluded = values.isExcludedFromBackup
    else { throw failure("mark-unreadable") }
    return excluded
  }

  /// A pasta pedida, com os atalhos resolvidos, se estiver estritamente dentro
  /// de Application Support.
  private static func allowedFolder(_ path: String) throws -> URL {
    let manager = FileManager.default
    guard
      path.hasPrefix("/"),
      !(path as NSString).pathComponents.contains(".."),
      let support = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
    else { throw failure("outside-app-support") }

    // Só o que já existe pode ser resolvido: parte do trecho mais fundo que
    // existe e recoloca o resto.
    var existing = URL(fileURLWithPath: path, isDirectory: true)
    var missing: [String] = []
    while !manager.fileExists(atPath: existing.path), existing.pathComponents.count > 1 {
      missing.insert(existing.lastPathComponent, at: 0)
      existing.deleteLastPathComponent()
    }
    var folder = existing.resolvingSymlinksInPath()
    for name in missing {
      folder.appendPathComponent(name, isDirectory: true)
    }

    let base = support.resolvingSymlinksInPath().pathComponents
    guard folder.pathComponents.count > base.count, folder.pathComponents.starts(with: base)
    else { throw failure("outside-app-support") }
    return folder
  }

  private static func failure(_ code: String) -> PigeonError {
    PigeonError(code: code, message: nil, details: nil)
  }
}
