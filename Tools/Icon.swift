import AppKit

let dir = URL(fileURLWithPath: "LeafMD.iconset")
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let n = size * scale
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let transform = NSAffineTransform()
    transform.scale(by: CGFloat(n) / 1024)
    transform.concat()
    let frame = NSBezierPath(
      roundedRect: NSRect(x: 90, y: 90, width: 844, height: 844), xRadius: 190, yRadius: 190)
    NSGradient(
      starting: NSColor(srgbRed: 0.11, green: 0.65, blue: 0.56, alpha: 1),
      ending: NSColor(srgbRed: 0.01, green: 0.27, blue: 0.29, alpha: 1))!.draw(
        in: frame, angle: -64)
    let leaf = NSBezierPath()
    leaf.move(to: NSPoint(x: 295, y: 304))
    leaf.curve(
      to: NSPoint(x: 780, y: 763), controlPoint1: NSPoint(x: 200, y: 648),
      controlPoint2: NSPoint(x: 490, y: 644))
    leaf.curve(
      to: NSPoint(x: 348, y: 274), controlPoint1: NSPoint(x: 762, y: 485),
      controlPoint2: NSPoint(x: 680, y: 208))
    leaf.curve(
      to: NSPoint(x: 640, y: 594), controlPoint1: NSPoint(x: 415, y: 383),
      controlPoint2: NSPoint(x: 536, y: 522))
    leaf.curve(
      to: NSPoint(x: 295, y: 304), controlPoint1: NSPoint(x: 505, y: 544),
      controlPoint2: NSPoint(x: 368, y: 415))
    NSColor.white.setFill()
    leaf.fill()
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
    try bitmap.representation(using: .png, properties: [:])!.write(
      to: dir.appendingPathComponent(name))
  }
}
