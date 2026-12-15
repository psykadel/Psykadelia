// Procedural miniature of the ribbon. Run with "swift script/icon.swift".
import AppKit
let folder = URL(fileURLWithPath: ".tools/AppIcon.iconset")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for pt in [16,32,128,256,512] {
    for scale in [1,2] {
        let n = pt * scale
        let space = CGColorSpaceCreateDeviceRGB()
        let ctx = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 4*n, space: space,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let factor = Double(n)/1024.0
        ctx.scaleBy(x: factor,y: factor)
        let mask = CGPath(roundedRect: CGRect(x: 83, y: 83, width: 858, height: 858),
                          cornerWidth: 197, cornerHeight: 197, transform: nil)
        ctx.addPath(mask)
        ctx.clip()
        let bg = CGGradient(colorsSpace: space, colors: [CGColor(red: 0.12, green: 0.055, blue: 0.31, alpha: 1),
            CGColor(red: 0.014, green: 0.011, blue: 0.07, alpha: 1)] as CFArray, locations: [0,1])!
        ctx.drawLinearGradient(bg, start: CGPoint(x: 420,y: 955),end: CGPoint(x: 670,y: 60),options: [.drawsBeforeStartLocation,.drawsAfterEndLocation])
        let colors = [CGColor(red: 0.1, green: 0.96, blue: 1, alpha: 1),
                      CGColor(red: 0.53, green: 0.32, blue: 1, alpha: 1),
                      CGColor(red: 1, green: 0.13, blue: 0.68, alpha: 1)]
        let ink = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0,0.52,1])!
        let lines = n <= 64 ? 5 : 12
        for i in 0..<lines {
            let t = Double(i) / Double(lines-1)
            ctx.saveGState()
            ctx.setLineCap(.round)
            ctx.setLineWidth(n <= 64 ? 24 : 10 + 8*t)
            for j in 0...300 {
                let u = Double(j)/300
                let angle = 2*Double.pi*u + 1.4*t
                let y = 506 + (t-0.5)*245 + (159*sin(angle-0.65)+74*sin(2*angle-2.3))*sin(Double.pi*u)
                let v = CGPoint(x: 178+668*u, y: y)
                if j==0 { ctx.move(to:v) } else { ctx.addLine(to:v) }
            }
            ctx.replacePathWithStrokedPath()
            ctx.clip()
            ctx.drawLinearGradient(ink,start: CGPoint(x: 170,y: 470),end: CGPoint(x: 854,y: 570), options: [.drawsBeforeStartLocation,.drawsAfterEndLocation])
            ctx.restoreGState()
        }
        let image = NSBitmapImageRep(cgImage: ctx.makeImage()!)
        let file = "icon_\(pt)x\(pt)" + (scale==2 ? "@2x" : "") + ".png"
        try image.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(file))
    }
}
