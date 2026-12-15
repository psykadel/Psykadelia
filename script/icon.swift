// Procedural variant of the seven-petal opening. The smaller sizes use
// fewer, wider strokes to keep the silhouette legible in Finder.
// Rebuild from the repo root using swift script/icon.swift, then run
// iconutil -c icns .tools/AppIcon.iconset -o Resources/AppIcon.icns
import AppKit

func icon(_ n: Int) -> NSBitmapImageRep {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(
        data: nil, width: n, height: n, bitsPerComponent: 8,
        bytesPerRow: 4 * n, space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let factor = Double(n) / 1024.0
    ctx.scaleBy(x: factor, y: factor)
    let frame = CGRect(x: 83, y: 83, width: 858, height: 858)
    let mask = CGPath(roundedRect: frame, cornerWidth: 197, cornerHeight: 197, transform: nil)
    ctx.addPath(mask)
    ctx.clip()
    func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: r, green: g, blue: b, alpha: a)
    }
    let bg = CGGradient(
        colorsSpace: space,
        colors: [
            color(0.165, 0.056, 0.36), color(0.059, 0.027, 0.187), color(0.024, 0.015, 0.085),
        ] as CFArray, locations: [0, 0.53, 1])!
    ctx.drawLinearGradient(
        bg, start: CGPoint(x: 357, y: 952), end: CGPoint(x: 576, y: 71),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    let glow = CGGradient(
        colorsSpace: space,
        colors: [
            color(0.481, 0.119, 0.791, 0.33), color(0.179, 0.173, 0.98, 0.16), color(0.16, 0.06, 0.54, 0),
        ] as CFArray, locations: [0, 0.51, 1])!
    let center = CGPoint(x: 512, y: 512)
    ctx.drawRadialGradient(
        glow, startCenter: center, startRadius: 0, endCenter: center, endRadius: 465, options: [])
    if n > 32 {
        ctx.setLineWidth(7)
        ctx.setStrokeColor(color(0.54, 0.41, 0.97, 0.28))
        ctx.addPath(mask)
        ctx.strokePath()
    }
    let colors = [
        color(0.023, 0.69, 1), color(0.263, 1, 0.938), color(0.343, 0.51, 1),
        color(0.819, 0.409, 1), color(1, 0.147, 0.567), color(1, 0.761, 0.34),
    ]
    let ink = CGGradient(
        colorsSpace: space, colors: colors as CFArray, locations: [0, 0.23, 0.42, 0.57, 0.791, 1])!
    let lines = n < 64 ? 2 : n <= 128 ? 5 : 10
    let petals = 7.0
    for i in 0..<lines {
        let u = Double(i) / Double(lines - 1)
        let path = CGMutablePath()
        for j in 0..<720 {
            let a = Double(j) * 2 * Double.pi / 720
            let w = petals * a + 1.57 * u + 0.13 * sin(3 * u)
            let twist = 0.52
            let theta = a + twist * sin(w) + 0.53 * u + 0.013
            let radius = 348 * (0.489 + 0.139 * u + (0.306 + 0.041 * u) * cos(w) + 0.031 * cos(2 * w))
            let loc = CGPoint(x: 512 + radius * cos(theta), y: 512 + radius * sin(theta))
            if j == 0 { path.move(to: loc) } else { path.addLine(to: loc) }
        }
        path.closeSubpath()
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        let edge = i == 0 || i == lines - 1
        let width = max(55.0 / sqrt(Double(n) / 16), edge ? 18 : 8.7)
        if edge && n >= 64 {
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 34 * factor, color: color(0.75, 0.41, 1, 0.55))
            ctx.setLineWidth(width * 0.52)
            ctx.setStrokeColor(color(0.39, 0.24, 0.87))
            ctx.addPath(path)
            ctx.strokePath()
            ctx.restoreGState()
        }
        ctx.setLineWidth(width)
        ctx.addPath(path)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        ctx.setAlpha(edge ? 1.0 : 0.78 + 0.16 * cos(4.91 * u))
        ctx.drawLinearGradient(
            ink, start: CGPoint(x: 197, y: 659), end: CGPoint(x: 837, y: 347),
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        if edge && n > 128 {
            ctx.setStrokeColor(color(1, 1, 1, 0.37))
            ctx.setLineWidth(5)
            ctx.addPath(path)
            ctx.strokePath()
        }
        ctx.restoreGState()
    }
    return NSBitmapImageRep(cgImage: ctx.makeImage()!)
}
let folder = URL(fileURLWithPath: ".tools/AppIcon.iconset")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for pt in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let image = icon(pt * scale)
        let file = "icon_\(pt)x\(pt)" + (scale == 2 ? "@2x" : "") + ".png"
        try image.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(file))
    }
}
