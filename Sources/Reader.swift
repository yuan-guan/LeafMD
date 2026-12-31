import AppKit
import WebKit

let supported = ["md", "markdown", "mkd", "mdown"]
let background = DispatchQueue(label: "local.leafmd.render", qos: .userInitiated)
let css =
  Bundle.main.url(forResource: "style", withExtension: "css")
  .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""

final class LocalImages: NSObject, WKURLSchemeHandler {
  let root: URL
  init(_ folder: URL) { root = folder.resolvingSymlinksInPath().standardizedFileURL }
  func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
    let mime = [
      "png": "image/png", "jpg": "image/jpeg", "jpeg": "image/jpeg", "gif": "image/gif",
      "webp": "image/webp", "avif": "image/avif", "heic": "image/heic",
    ]
    guard let url = task.request.url, url.host == "local",
      let type = mime[url.pathExtension.lowercased()]
    else {
      task.didFailWithError(URLError(.unsupportedURL))
      return
    }
    let file = root.appendingPathComponent(url.path).standardizedFileURL.resolvingSymlinksInPath()
    guard file.path.hasPrefix(root.path + "/"),
      let info = try? file.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
      info.isRegularFile == true, let bytes = info.fileSize, bytes <= 32 * 1024 * 1024,
      let data = try? Data(contentsOf: file, options: .mappedIfSafe)
    else {
      task.didFailWithError(URLError(.fileDoesNotExist))
      return
    }
    task.didReceive(
      URLResponse(
        url: url, mimeType: type, expectedContentLength: data.count, textEncodingName: nil))
    task.didReceive(data)
    task.didFinish()
  }
  func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}

final class ReaderWindow: NSWindow {
  var shortcuts: ((String, Bool) -> Bool)?
  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
    if flags.contains(.command), !flags.contains(.control), !flags.contains(.option),
      shortcuts?(event.charactersIgnoringModifiers?.lowercased() ?? "", flags.contains(.shift))
        == true
    {
      return true
    }
    return super.performKeyEquivalent(with: event)
  }
}

@MainActor
final class Reader: NSObject, NSWindowDelegate, WKNavigationDelegate, NSSearchFieldDelegate {
  let url: URL
  let window: ReaderWindow
  let web: WKWebView
  let search = NSSearchField()
  var monitor: DispatchSourceFileSystemObject?
  var pending: DispatchWorkItem?
  var revision = 0
  var restoreY = 0.0
  var didClose: (() -> Void)?
  var openLocal: ((URL) -> Void)?
  var loaded: (() -> Void)?
  var closed = false
  init(_ file: URL, offset: Int) {
    url = file
    let config = WKWebViewConfiguration()
    config.websiteDataStore = .nonPersistent()
    config.defaultWebpagePreferences.allowsContentJavaScript = false
    config.setURLSchemeHandler(
      LocalImages(file.deletingLastPathComponent()), forURLScheme: "leaf-local")
    web = WKWebView(frame: .zero, configuration: config)
    let size = NSScreen.main?.visibleFrame.size ?? NSSize(width: 1280, height: 900)
    let frame = NSRect(
      x: 0, y: 0, width: min(size.width * 0.86, 920), height: min(size.height * 0.88, 1040))
    window = ReaderWindow(
      contentRect: frame, styleMask: [.titled, .closable, .resizable], backing: .buffered,
      defer: false)
    super.init()
    window.title = file.lastPathComponent
    window.isReleasedWhenClosed = false
    window.isRestorable = false
    window.contentMinSize = NSSize(width: 340, height: 220)
    window.delegate = self
    window.tabbingMode = .disallowed
    window.center()
    if offset > 0 {
      _ = window.cascadeTopLeft(
        from: NSPoint(
          x: window.frame.minX + CGFloat(offset % 6) * 21,
          y: window.frame.maxY - CGFloat(offset % 6) * 21))
    }
    web.navigationDelegate = self
    web.underPageBackgroundColor = .textBackgroundColor
    search.placeholderString = "查找文档"
    search.target = self
    search.action = #selector(findNext)
    search.delegate = self
    search.sendsWholeSearchString = true
    search.isHidden = true
    let stack = NSStackView(views: [search, web])
    stack.orientation = .vertical
    stack.alignment = .width
    stack.spacing = 0
    stack.distribution = .fill
    search.setContentHuggingPriority(.required, for: .vertical)
    search.setContentCompressionResistancePriority(.required, for: .vertical)
    window.contentView = stack
    window.shortcuts = { [weak self] key, shift in self?.shortcut(key, shift) ?? false }
    watch()
    reload()
  }
  func show() {
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
    window.makeFirstResponder(web)
  }
  func shortcut(_ key: String, _ shift: Bool) -> Bool {
    switch key {
    case "w": window.performClose(nil)
    case "q": NSApp.terminate(nil)
    case "r": reload()
    case "f":
      search.isHidden = false
      window.makeFirstResponder(search)
      search.selectText(nil)
    case "g": find(shift)
    case "c", "a", "v", "x", "z":
      let actions = [
        "c": "copy:", "a": "selectAll:", "v": "paste:", "x": "cut:", "z": shift ? "redo:" : "undo:",
      ]
      NSApp.sendAction(NSSelectorFromString(actions[key]!), to: nil, from: window)
    case "+", "=": web.pageZoom = min(2.5, web.pageZoom + 0.1)
    case "-", "_": web.pageZoom = max(0.6, web.pageZoom - 0.1)
    case "0": web.pageZoom = 1
    case "o": (NSApp.delegate as? App)?.choose()
    default: return false
    }
    return true
  }
  @objc func findNext() { find(false) }
  func find(_ backwards: Bool) {
    let config = WKFindConfiguration()
    config.backwards = backwards
    config.wraps = true
    web.find(search.stringValue, configuration: config) { [weak self] result in
      guard let self else { return }
      self.search.textColor =
        result.matchFound || self.search.stringValue.isEmpty ? .labelColor : .systemRed
    }
  }
  func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
    guard selector == #selector(NSResponder.cancelOperation(_:)) else { return false }
    search.isHidden = true
    window.makeFirstResponder(web)
    web.find("") { _ in }
    return true
  }
  func windowWillClose(_ notification: Notification) {
    closed = true
    pending?.cancel()
    monitor?.cancel()
    monitor = nil
    web.stopLoading()
    web.navigationDelegate = nil
    didClose?()
  }
  func watch() {
    monitor?.cancel()
    monitor = nil
    let fd = open(url.path, O_EVTONLY)
    guard fd >= 0 else { return }
    let source = DispatchSource.makeFileSystemObjectSource(
      fileDescriptor: fd, eventMask: [.write, .rename, .delete, .extend, .revoke], queue: .main)
    source.setCancelHandler { close(fd) }
    source.setEventHandler { [weak self] in
      guard let self, !self.closed else { return }
      self.pending?.cancel()
      let work = DispatchWorkItem { [weak self] in
        guard let self, !self.closed else { return }
        self.watch()
        self.reload()
      }
      self.pending = work
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: work)
    }
    monitor = source
    source.resume()
  }
  func reload() {
    revision += 1
    let ticket = revision
    let file = url
    background.async { [weak self] in
      let body: String
      do {
        let info = try file.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        if info.isRegularFile != true || (info.fileSize ?? 0) > 20 * 1024 * 1024 {
          body = "<p>仅支持不超过 20 MB 的 Markdown 文件。</p>"
        } else {
          var enc = String.Encoding.utf8
          let text = try String(contentsOf: file, usedEncoding: &enc)
          body = text.isEmpty ? "<p>空文档</p>" : Markdown.render(text)
        }
      } catch {
        body = "<p>无法读取文件。请检查文件位置、编码和读取权限，然后按 ⌘R 重试。</p>"
      }
      let html = """
        <!doctype html><html lang="zh-CN"><head><meta charset="utf-8">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src leaf-local:; base-uri 'none'; form-action 'none'">
        <meta name="referrer" content="no-referrer"><style>\(css)</style></head><body><main>\(body)</main></body></html>
        """
      DispatchQueue.main.async { [weak self] in
        guard let self, !self.closed, self.revision == ticket else { return }
        self.web.evaluateJavaScript("window.scrollY") { [weak self] value, _ in
          guard let self, !self.closed, self.revision == ticket else { return }
          self.restoreY = value as? Double ?? 0
          self.web.loadHTMLString(html, baseURL: URL(string: "leaf-local://local/"))
        }
      }
    }
  }
  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    webView.evaluateJavaScript(
      #"""
      (()=>{const seen=new Set();for (const h of document.querySelectorAll('h1,h2,h3,h4,h5,h6')) {
        const base=h.textContent.trim().toLowerCase().replace(/[^\p{L}\p{M}\p{N}\s_-]/gu,'').replace(/\s/g,'-');
        let id=base,i=0;while(seen.has(id))id=base+'-'+(++i);seen.add(id);h.id=id;
      } window.scrollTo(0,\#(restoreY)); })()
      """#
    ) { [weak self] _, _ in self?.loaded?() }
  }
  func webView(
    _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
    guard let target = action.request.url else {
      decisionHandler(.cancel)
      return
    }
    if action.navigationType != .linkActivated {
      decisionHandler(["about", "leaf-local"].contains(target.scheme ?? "") ? .allow : .cancel)
      return
    }
    decisionHandler(.cancel)
    if ["https", "http"].contains(target.scheme ?? "") {
      NSWorkspace.shared.open(target)
      return
    }
    guard target.scheme == "leaf-local", target.host == "local" else { return }
    if target.path == "/", let fragment = target.fragment?.removingPercentEncoding {
      web.callAsyncJavaScript(
        "document.getElementById(id)?.scrollIntoView()", arguments: ["id": fragment], in: nil,
        in: .page, completionHandler: nil)
    } else if supported.contains(target.pathExtension.lowercased()) {
      let next = url.deletingLastPathComponent().appendingPathComponent(target.path)
        .standardizedFileURL
      if FileManager.default.fileExists(atPath: next.path) {
        openLocal?(next)
      } else {
        NSSound.beep()
      }
    }
  }
}
