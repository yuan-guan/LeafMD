import Foundation

enum Markdown {
  static let register: Void = cmark_gfm_core_extensions_ensure_registered()
  static func render(_ source: String) -> String {
    _ = register
    guard let parser = cmark_parser_new(0) else { return "无法初始化阅读器" }
    defer { cmark_parser_free(parser) }
    for name in ["table", "strikethrough", "autolink", "tasklist"] {
      if let ext = cmark_find_syntax_extension(name) {
        cmark_parser_attach_syntax_extension(parser, ext)
      }
    }
    source.withCString { cmark_parser_feed(parser, $0, source.utf8.count) }
    guard let doc = cmark_parser_finish(parser) else { return "无法解析文件" }
    defer { cmark_node_free(doc) }
    guard let result = cmark_render_html(doc, 0, cmark_parser_get_syntax_extensions(parser)) else {
      return "无法渲染文件"
    }
    defer { free(result) }
    return String(cString: result)
  }
}
