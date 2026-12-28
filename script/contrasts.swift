// Lay out unmodified RGB frames from ./script/test.sh --expression.
// Usage from the project root
//   RESPONSE_DIR="$PWD/.tools/pairs" ./script/test.sh --expression
//   swift script/contrasts.swift .tools/pairs
import AppKit
import Foundation

let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let comparisons = [
    ("direction-14", "CANTICLE", 0xe9a6ff, "The voice bends down", "The voice bends up"),
    ("bass-slide-36", "LEVIATHAN", 0x80e6ff, "The bass slides from 44 to 35 Hz", "The bass slides from 44 to 65 Hz"),
    ("instrument-pan-139", "CENOTE", 0x96efca, "A note leans left", "The same note leans right"),
    ("instrument-polarity-177", "AZIMUTH", 0xffbc7b, "A note in phase on both channels", "The note inverted on the right"),
    ("instrument-cymbal-pitch-162", "KARST", 0x9fceff, "A pulse at 6,581 Hz", "A pulse at 8,934 Hz"),
    ("kick-99", "CALDERA", 0xff9385, "A bass note holds", "A kick drum joins the same note"),
    ("special-Ligature-kick-00", "LIGATURE", 0x89e3ef, "A low note rings", "A kick sends light through the fins"),
    ("late-special-Dendrite-vowel-00", "DENDRITE", 0xe9a6ff, "A voice holds a vowel", "The vowel opens at the same pitch"),
    ("late-special-Whorl-pan-00", "WHORL", 0x76e7d4, "A tone lights the left slope", "The same tone moves to the right"),
    ("late-special-Enfilade-polarity-00", "ENFILADE", 0xffbc7b, "A note plays in phase on both channels", "Inverting the right channel opens the book")
]
let width = 1712
let height = 240 + 580 * comparisons.count
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let canvas = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                      bytesPerRow: 4 * width, space: space,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let output = URL(fileURLWithPath: "docs/response.jpg")

func ink(_ rgb: Int) -> NSColor {
    let channel = { (n: Int) -> CGFloat in CGFloat((rgb >> n) & 255) / 255 }
    return NSColor(srgbRed: channel(16), green: channel(8), blue: channel(0), alpha: 1)
}
func line(_ text: String, _ x: Int, _ top: Int, _ size: CGFloat, _ weight: NSFont.Weight,
          _ color: Int, spacing: CGFloat = 0) {
    let s = NSAttributedString(string: text, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: ink(color), .kern: spacing
    ])
    s.draw(at: NSPoint(x: CGFloat(x), y: CGFloat(height - top) - s.size().height))
}
func frame(_ file: String, _ x: Int, _ top: Int) throws {
    let data = try Data(contentsOf: folder.appendingPathComponent(file))
    precondition(data.count == 800 * 500 * 4)
    let flags = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.noneSkipFirst.rawValue
    let image = CGImage(width: 800, height: 500, bitsPerComponent: 8, bitsPerPixel: 32,
                        bytesPerRow: 3200, space: space, bitmapInfo: CGBitmapInfo(rawValue: flags),
                        provider: CGDataProvider(data: data as CFData)!, decode: nil,
                        shouldInterpolate: false, intent: .defaultIntent)!
    canvas.draw(image, in: NSRect(x: x, y: height - top - 500, width: 800, height: 500))
}

NSGraphicsContext.current = NSGraphicsContext(cgContext: canvas, flipped: false)
canvas.setFillColor(ink(0x090815).cgColor)
canvas.fill(CGRect(x: 0, y: 0, width: width, height: height))
let white = 0xf4f0ff
let dim = 0xbab6d9
line("PSYKADELIA", 44, 36, 20, .bold, 0x72eddc, spacing: 3)
line("How the spectrum moves", 44, 67, 52, .bold, white, spacing: -1)
line("Each pair uses the same visual, clock, backing track and overall sound level.", 44, 137, 25, .medium, dim)
for (i, (file, name, color, left, right)) in comparisons.enumerated() {
    let top = 209 + i * 580
    for (x, side, label) in [(44, "a", left), (868, "b", right)] {
        line(name, x, top + 6, 18, .bold, color, spacing: 2)
        line(label, x + 160, top, 26, .semibold, white)
        try frame("\(file)-\(side).bgra", x, top + 49)
    }
}
let image = NSBitmapImageRep(cgImage: canvas.makeImage()!)
let data = image.representation(using: .jpeg, properties: [.compressionFactor: 0.96])!
try data.write(to: output, options: .atomic)
print(output.path)
