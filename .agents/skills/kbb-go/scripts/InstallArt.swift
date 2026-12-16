import AppKit

func render(_ scale: Int, _ suffix: String) throws {
  let space = CGColorSpace(name: CGColorSpace.sRGB)!
  let context = CGContext(
    data: nil, width: 640 * scale, height: 380 * scale, bitsPerComponent: 8,
    bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  context.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
  NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
  func color(_ n: Int, _ a: CGFloat = 1) -> NSColor {
    NSColor(
      srgbRed: CGFloat(n >> 16 & 255) / 255, green: CGFloat(n >> 8 & 255) / 255,
      blue: CGFloat(n & 255) / 255, alpha: a)
  }
  func paint(_ colors: [Int]) {
    let gradient = CGGradient(
      colorsSpace: space, colors: colors.map { color($0).cgColor } as CFArray, locations: nil)!
    context.drawLinearGradient(
      gradient, start: CGPoint(x: 0, y: 280), end: CGPoint(x: 640, y: 100),
      options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
  }
  paint([0xe2f6ff, 0xf7f6ff, 0xf2ebff, 0xffeef6])
  let palette = [0x00baca, 0x4188fd, 0x6a41f5, 0xbb3ce5, 0xf73383, 0xff9234]
  for j in 0...32 {
    let t = Double(j) / 32
    for upper in [true, false] {
      let path = CGMutablePath()
      for i in -1...641 {
        let x = Double(i)
        let r = (upper ? x : 640 - x) / 640
        let w = pow(abs(r - 0.5) * 2, 1.8)
        let y0 =
          20 + 34 * sin(9 * r + 1.8 * t) + 24 * cos(15 * r - 3 * t) + 16 * sin(28 * r + 1.4 * t)
          + 64 * t
        let y = w * y0 - 10 + 4 * cos(24 * r + 2 * t)
        let pt = CGPoint(x: x, y: upper ? 380 - y : y)
        if i == -1 { path.move(to: pt) } else { path.addLine(to: pt) }
      }
      context.saveGState()
      context.addPath(path)
      context.setLineWidth(0.84)
      context.replacePathWithStrokedPath()
      context.clip()
      context.setAlpha(0.4 + 0.3 * cos(9 * t))
      paint(upper ? palette : Array(palette.reversed()))
      context.restoreGState()
    }
  }
  func label(
    _ s: String, _ y: Double, _ size: Double, _ weight: NSFont.Weight, _ ink: Int, _ spacing: Double
  ) {
    let font = NSFont.systemFont(ofSize: size, weight: weight)
    let text = NSAttributedString(
      string: s, attributes: [.font: font, .foregroundColor: color(ink), .kern: spacing])
    text.draw(
      at: NSPoint(x: (640 - text.size().width) * 0.5, y: 380 - y - 0.5 * text.size().height))
  }
  label("Psykadelia", 59, 34, .bold, 0x25174b, -1.1)
  label("Drag Psykadelia into Applications", 312, 17, .medium, 0x3a2b61, -0.25)
  context.setLineCap(.round)
  context.setLineJoin(.round)
  context.setLineWidth(3.6)
  context.setStrokeColor(color(0x6942cf).cgColor)
  let arrow = CGMutablePath()
  arrow.move(to: CGPoint(x: 293, y: 200))
  arrow.addLine(to: CGPoint(x: 347, y: 200))
  arrow.move(to: CGPoint(x: 334, y: 213))
  arrow.addLine(to: CGPoint(x: 347, y: 200))
  arrow.addLine(to: CGPoint(x: 334, y: 187))
  context.addPath(arrow)
  context.strokePath()
  let image = NSBitmapImageRep(cgImage: context.makeImage()!)
  image.size = NSSize(width: 640, height: 380)
  try image.representation(using: .png, properties: [:])!.write(
    to: URL(fileURLWithPath: "Install" + suffix + ".png"))
}
try render(1, "")
try render(2, "@2x")
