import AppKit
import UniformTypeIdentifiers

@MainActor final class App: NSObject, NSApplicationDelegate {
  var viewers: [URL: Reader] = [:]
  var choosing = false
  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.accessory)
    #if TEST
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { smoke(self) }
    #else
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
        guard let self, self.viewers.isEmpty else { return }
        self.choose()
      }
    #endif
  }
  func application(_ application: NSApplication, open urls: [URL]) {
    for url in urls where url.isFileURL { read(url) }
  }
  func read(_ file: URL) {
    let key = URL(fileURLWithPath: file.standardizedFileURL.path)
    if let existing = viewers[key] {
      existing.show()
      return
    }
    let viewer = Reader(key, offset: viewers.count)
    viewers[key] = viewer
    viewer.openLocal = { [weak self] in self?.read($0) }
    viewer.didClose = { [weak self] in self?.viewers.removeValue(forKey: key) }
    viewer.show()
  }
  func choose() {
    guard !choosing else { return }
    choosing = true
    let panel = NSOpenPanel()
    panel.allowedContentTypes = supported.compactMap { UTType(filenameExtension: $0) }
    panel.allowsMultipleSelection = true
    panel.canChooseDirectories = false
    NSApp.activate(ignoringOtherApps: true)
    if panel.runModal() == .OK { for url in panel.urls { read(url) } }
    choosing = false
    if viewers.isEmpty { NSApp.terminate(nil) }
  }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    let shouldQuit = viewers.isEmpty && !choosing
    #if TEST
      if shouldQuit { print("PASS last window closed, quitting") }
    #endif
    return shouldQuit
  }
  func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }
}
MainActor.assumeIsolated {
  let app = NSApplication.shared
  let delegate = App()
  app.delegate = delegate
  withExtendedLifetime(delegate) { app.run() }
}
