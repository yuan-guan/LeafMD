import AppKit

func leafPath() -> NSBezierPath {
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
  return leaf
}

func drawApplication() {
  let frame = NSBezierPath(
    roundedRect: NSRect(x: 90, y: 90, width: 844, height: 844), xRadius: 190, yRadius: 190)
  NSGradient(
    starting: NSColor(srgbRed: 0.11, green: 0.65, blue: 0.56, alpha: 1),
    ending: NSColor(srgbRed: 0.01, green: 0.27, blue: 0.29, alpha: 1))!.draw(
      in: frame, angle: -64)
  NSColor.white.setFill()
  leafPath().fill()
}

func drawDocument(size: Int) {
  // Work in the same 1024-unit canvas as the application icon.
  let small = size <= 32
  let paper = NSBezierPath()
  paper.move(to: NSPoint(x: 158, y: 124))
  paper.line(to: NSPoint(x: 158, y: 900))
  paper.curve(
    to: NSPoint(x: 230, y: 972), controlPoint1: NSPoint(x: 158, y: 940),
    controlPoint2: NSPoint(x: 190, y: 972))
  paper.line(to: NSPoint(x: 632, y: 972))
  paper.line(to: NSPoint(x: 866, y: 738))
  paper.line(to: NSPoint(x: 866, y: 124))
  paper.curve(
    to: NSPoint(x: 794, y: 52), controlPoint1: NSPoint(x: 866, y: 84),
    controlPoint2: NSPoint(x: 834, y: 52))
  paper.line(to: NSPoint(x: 230, y: 52))
  paper.curve(
    to: NSPoint(x: 158, y: 124), controlPoint1: NSPoint(x: 190, y: 52),
    controlPoint2: NSPoint(x: 158, y: 84))
  paper.close()

  NSGraphicsContext.saveGraphicsState()
  let shadow = NSShadow()
  shadow.shadowColor = NSColor.black.withAlphaComponent(0.21)
  shadow.shadowBlurRadius = (small ? 13 : 23) * CGFloat(size) / 1024
  shadow.shadowOffset = NSSize(width: 0, height: -12 * CGFloat(size) / 1024)
  shadow.set()
  NSColor.white.setFill()
  paper.fill()
  NSGraphicsContext.restoreGraphicsState()
  let base = NSColor(srgbRed: 0.94, green: 0.96, blue: 0.97, alpha: 1)
  NSGradient(starting: .white, ending: base)!.draw(in: paper, angle: -90)
  NSColor(srgbRed: 0.48, green: 0.56, blue: 0.61, alpha: small ? 0.8 : 0.48).setStroke()
  paper.lineWidth = small ? 25 : 6
  paper.stroke()

  let fold = NSBezierPath()
  fold.move(to: NSPoint(x: 632, y: 972))
  fold.line(to: NSPoint(x: 632, y: 800))
  fold.curve(
    to: NSPoint(x: 694, y: 738), controlPoint1: NSPoint(x: 632, y: 766),
    controlPoint2: NSPoint(x: 660, y: 738))
  fold.line(to: NSPoint(x: 866, y: 738))
  fold.close()
  let crease = NSColor(srgbRed: 0.64, green: 0.72, blue: 0.76, alpha: 1)
  NSGradient(starting: crease, ending: base)!.draw(in: fold, angle: 45)

  // Make the green silhouette larger at Finder list sizes.
  let leaf = leafPath()
  var placement = AffineTransform(translationByX: 512, byY: 420)
  placement.scale(small ? 1.12 : 1.0)
  placement.translate(x: -526, y: -500)
  leaf.transform(using: placement)
  NSGradient(
    starting: NSColor(srgbRed: 0.11, green: 0.73, blue: 0.45, alpha: 1),
    ending: NSColor(srgbRed: 0.0, green: 0.36, blue: 0.32, alpha: 1))!.draw(in: leaf, angle: -130)
}

func writeIconSet(_ name: String, draw: (Int) -> Void) throws {
  let dir = URL(fileURLWithPath: "\(name).iconset")
  try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
  for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
      let n = size * scale
      let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
      )!
      NSGraphicsContext.saveGraphicsState()
      NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
      let transform = NSAffineTransform()
      transform.scale(by: CGFloat(n) / 1024)
      transform.concat()
      draw(n)
      NSGraphicsContext.restoreGraphicsState()
      let filename = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
      try bitmap.representation(using: .png, properties: [:])!.write(
        to: dir.appendingPathComponent(filename))
    }
  }
}

try writeIconSet("LeafMD") { _ in drawApplication() }
try writeIconSet("Markdown", draw: drawDocument)
