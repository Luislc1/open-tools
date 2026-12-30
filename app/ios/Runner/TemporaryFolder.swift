import Foundation

/// O que as pontes aceitam como pasta de destino e começo de nome, quando os
/// dois vêm do Dart. É a mesma regra de `TemporaryFiles`.
enum TemporaryFolder {
  /// A pasta pedida, com os atalhos resolvidos, se existir e estiver
  /// estritamente dentro da temporária do app.
  static func allowed(_ path: String) -> URL? {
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
    else { return nil }
    return folder
  }

  /// De 1 a 16 letras ou números seguidos de `_`.
  static func isValidPrefix(_ prefix: String) -> Bool {
    prefix.range(of: #"\A[A-Za-z0-9]{1,16}_\z"#, options: .regularExpression) != nil
  }
}
