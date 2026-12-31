#if TEST
  import AppKit
  import WebKit
  @MainActor func smoke(_ app: App) {
    func fail(_ reason: String) -> Never {
      print("FAIL", reason)
      exit(2)
    }
    let folder = Bundle.main.bundleURL.deletingLastPathComponent()
    let f = folder.appendingPathComponent("示例.md")
    let other = folder.appendingPathComponent("Other.md")
    guard folder.lastPathComponent.hasPrefix("test."),
      let reader = app.viewers.values.first,
      reader.url.resolvingSymlinksInPath().path == f.resolvingSymlinksInPath().path,
      let original = try? Data(contentsOf: f), original == (try? Data(contentsOf: other))
    else { fail("expected isolated launch fixture") }
    guard NSApp.activationPolicy() == .accessory else { fail("Dock policy") }
    app.read(reader.url)
    guard app.viewers.count == 1 else { fail("reuse") }
    DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
      print("FAIL timeout")
      exit(3)
    }
    reader.reload()
    reader.loaded = { [weak reader] in
      guard let reader else { return }
      reader.loaded = nil
      reader.web.evaluateJavaScript(
        #"""
        [document.querySelector('h1')?.innerText,document.querySelectorAll('td').length,document.querySelectorAll('script').length,document.querySelector('img')?.naturalWidth,window.innerWidth,window.innerHeight,document.querySelector('h1')?.id]
        """#
      ) { [reader] value, error in
        if let error { fail(error.localizedDescription) }
        guard let a = value as? [Any], a[0] as? String == "中文示例", a[1] as? Int == 2,
          a[2] as? Int == 0, a[3] as? Int == 256, (a[4] as? Int ?? 0) > 300,
          (a[5] as? Int ?? 0) > 200, a[6] as? String == "中文示例"
        else { fail("render") }
        reader.loaded = { [weak reader] in
          guard let reader else { return }
          reader.loaded = nil
          reader.web.evaluateJavaScript("document.querySelector('h2')?.innerText") { result, _ in
            guard result as? String == "已更新" else { fail("reload") }
            app.read(other)
            guard app.viewers.count == 2 else { fail("2 windows") }
            reader.window.performClose(nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
              guard app.viewers.count == 1, let last = app.viewers.values.first,
                last.url.lastPathComponent == other.lastPathComponent
              else { fail("1 window") }
              last.window.performClose(nil)
            }
          }
        }
        try! "## 已更新\n".write(to: f, atomically: true, encoding: .utf8)
      }
    }
  }
#endif
