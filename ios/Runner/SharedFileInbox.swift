import Flutter
import Foundation
import UIKit

/// Files other apps hand to DiveDown through "Open in" / "Share" (security.md
/// A2, T5.9). With LSSupportsOpeningDocumentsInPlace = false, iOS copies them
/// into Documents/Inbox. Only a path inside that folder goes to Dart, where
/// readSharedFile reads it into memory (≤ 10 MB) and deletes the copy.
enum SharedFileInbox {
  /// Documents/Inbox of this app.
  static func inbox() -> URL {
    FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("Inbox", isDirectory: true)
  }

  /// Marks Documents/Inbox as excluded from iCloud backups so shared FIT files
  /// left behind by a crash are never uploaded.
  static func excludeFromBackup(inbox: URL? = nil) {
    var folder = inbox ?? Self.inbox()
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try? folder.setResourceValues(values)
  }

  /// Removes stale files from Documents/Inbox older than [maxAgeSeconds] (default
  /// 1 hour, leaving a fresh cold-start share untouched).
  static func cleanupStaleFiles(inbox: URL? = nil, maxAgeSeconds: TimeInterval = 3600) {
    let folder = inbox ?? Self.inbox()
    let cutoff = Date().addingTimeInterval(-maxAgeSeconds)
    guard let entries = try? FileManager.default.contentsOfDirectory(
      at: folder,
      includingPropertiesForKeys: [.contentModificationDateKey, .isRegularFileKey],
      options: [.skipsHiddenFiles]
    ) else { return }
    for url in entries {
      guard let values = try? url.resourceValues(
        forKeys: [.contentModificationDateKey, .isRegularFileKey]
      ) else { continue }
      if values.isRegularFile == true, let modified = values.contentModificationDate, modified < cutoff {
        try? FileManager.default.removeItem(at: url)
      }
    }
  }

  /// Strips control characters and Unicode bidi overrides from a displayed file name.
  static func cleanName(_ raw: String) -> String {
    let cleaned = raw.unicodeScalars.filter { scalar in
      if CharacterSet.controlCharacters.contains(scalar) { return false }
      // Unicode directional formatting characters (LRM/RLM, LRE..RLO, LRI..PDI).
      let v = scalar.value
      if (0x202A...0x202E).contains(v) || (0x2066...0x2069).contains(v) || v == 0x200E || v == 0x200F {
        return false
      }
      return true
    }
    let name = String(String.UnicodeScalarView(cleaned)).trimmingCharacters(in: .whitespaces)
    return name.isEmpty ? "dive.fit" : String(name.prefix(120))
  }

  /// The path of [url] if it is a regular local file inside [inbox] (after
  /// resolving symlinks and `..`), otherwise nil.
  static func acceptedPath(_ url: URL, inbox: URL) -> String? {
    guard url.isFileURL else { return nil }
    let file = url.standardizedFileURL.resolvingSymlinksInPath()
    let folder = inbox.standardizedFileURL.resolvingSymlinksInPath().path
    let prefix = folder.hasSuffix("/") ? folder : folder + "/"
    guard file.path.hasPrefix(prefix) else { return nil }
    var isDirectory: ObjCBool = false
    guard FileManager.default.fileExists(atPath: file.path, isDirectory: &isDirectory),
      !isDirectory.boolValue
    else { return nil }
    guard let values = try? file.resourceValues(forKeys: [.isRegularFileKey]),
      values.isRegularFile == true
    else { return nil }
    return file.path
  }
}

/// Receives shared files from the scene and hands them to Dart over
/// `io.github.wessleph.divedown/share` (lib/data/platform/share_channel.dart):
/// `initial` returns the file the app was opened with, later files arrive as
/// `shared`. Each message is `{name, path}` or `{name, error}`; the name is
/// only shown.
final class SharedFileReceiver: NSObject, FlutterSceneLifeCycleDelegate {
  private static let maxPending = 10

  private let channel: FlutterMethodChannel
  private var pending: [[String: Any]] = []
  private var dartListens = false

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "io.github.wessleph.divedown/share", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self, call.method == "initial" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.dartListens = true
      result(self.pending.isEmpty ? nil : self.pending.removeFirst())
      let rest = self.pending
      self.pending = []
      rest.forEach { self.channel.invokeMethod("shared", arguments: $0) }
    }
  }

  func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    guard let contexts = connectionOptions?.urlContexts, !contexts.isEmpty else { return false }
    return receive(contexts)
  }

  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool {
    receive(URLContexts)
  }

  private func receive(_ contexts: Set<UIOpenURLContext>) -> Bool {
    SharedFileInbox.excludeFromBackup()
    let files = contexts.map(\.url).filter(\.isFileURL)
    for url in files {
      let name = SharedFileInbox.cleanName(url.lastPathComponent)
      let message: [String: Any]
      if let path = SharedFileInbox.acceptedPath(url, inbox: SharedFileInbox.inbox()) {
        message = ["name": name, "path": path]
      } else {
        message = ["name": name, "error": "unreadable"]
      }
      if dartListens {
        channel.invokeMethod("shared", arguments: message)
      } else if pending.count < Self.maxPending {
        pending.append(message)
      }
    }
    return !files.isEmpty
  }
}
