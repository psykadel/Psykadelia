import AppKit
import QuartzCore

/// Shown only when Metal takes long enough to prepare a cold shader cache.
/// A handful of vector paths can respond to the live meter while the GPU
/// compiler is busy. This view never owns an audio session or a timer.
final class Overture: NSView {
    private let halo = CAGradientLayer()
    private let jewel = CAGradientLayer()
    private let fan = CALayer()
    private let threads = (0..<10).map { _ in CAShapeLayer() }
    private var phase = 0.0
    private var lastTime: Double?
    private var strength = 0.0

    override init(frame: NSRect) {
        super.init(frame: frame)
        autoresizingMask = [.width, .height]
        wantsLayer = true
        setAccessibilityElement(false)
        let color: (CGFloat, CGFloat, CGFloat) -> CGColor = {
            CGColor(srgbRed: $0, green: $1, blue: $2, alpha: 1)
        }
        layer?.backgroundColor = color(0.013, 0.012, 0.047)
        layer?.addSublayer(halo)
        halo.type = .radial
        halo.startPoint = CGPoint(x: 0.5, y: 0.5)
        halo.endPoint = CGPoint(x: 1, y: 1)
        halo.colors = [color(0.105, 0.043, 0.23), color(0.035, 0.024, 0.12), color(0.013, 0.012, 0.047)]
        halo.locations = [0, 0.4, 1]
        layer?.addSublayer(jewel)
        jewel.startPoint = CGPoint(x: 0.13, y: 0.67)
        jewel.endPoint = CGPoint(x: 0.86, y: 0.3)
        jewel.colors = [
            color(0.05, 0.71, 1), color(0.36, 1, 0.92), color(0.48, 0.48, 1),
            color(0.89, 0.32, 1), color(1, 0.18, 0.49), color(1, 0.83, 0.46),
        ]
        jewel.mask = fan
        for (i, thread) in threads.enumerated() {
            thread.fillColor = nil
            thread.strokeColor = CGColor(gray: 1, alpha: 1)
            thread.opacity = i == 0 || i == threads.count - 1 ? 1 : 0.54
            thread.lineCap = .round
            thread.lineJoin = .round
            fan.addSublayer(thread)
        }
    }

    required init?(coder: NSCoder) { fatalError() }
    override func hitTest(_ p: NSPoint) -> NSView? { nil }

    func advance(_ now: Double, bass: Double, mid: Double, treble: Double, reduced: Bool) {
        let dt = min(0.06, now - (lastTime ?? now))
        if let lastTime, now - lastTime < 1.0 / 36.0 { return }
        self.lastTime = now
        if !reduced { phase += dt * (0.71 + 0.68 * bass + 0.34 * mid) }
        strength += (min(1, bass) - strength) * (1 - exp(-dt * 12))
        let t = phase
        let beat = reduced ? 0.0 : strength
        let air = reduced ? 0.0 : min(1, treble)
        let radius = min(bounds.width, bounds.height) * 0.259
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let extent: (CGFloat) -> CGRect = { delta in
            CGRect(
                x: self.bounds.midX - delta, y: self.bounds.midY - delta,
                width: 2 * delta, height: 2 * delta)
        }
        halo.frame = extent(2.33 * radius)
        jewel.frame = extent(radius)
        fan.frame = jewel.bounds
        jewel.opacity = Float(0.85 + 0.15 * strength)
        let scale = window?.backingScaleFactor ?? 2
        let twist = 0.5 + 0.085 * cos(t * 0.43)
        let size = radius * (0.88 + 0.12 * beat)
        for (i, thread) in threads.enumerated() {
            let path = CGMutablePath()
            let u = Double(i) / Double(threads.count - 1)
            for j in 0..<336 {
                let a = Double(j) * (.pi * 2 / 336)
                let w = 7 * a + 1.57 * u + 0.37 * sin(t * 0.7 + 3 * u)
                let angle = a + twist * sin(w) + 0.53 * u + t * 0.167
                let shimmer = (0.03 + 0.042 * air) * cos(2 * w - 0.93 * t)
                let r = size * (0.484 + 0.096 * u + (0.305 + 0.061 * u) * cos(w) + shimmer)
                let p = CGPoint(x: radius + r * cos(angle), y: radius + r * sin(angle))
                if j == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            path.closeSubpath()
            thread.contentsScale = scale
            thread.lineWidth = max(0.61, radius * (i == 0 || i == threads.count - 1 ? 0.0104 : 0.0044))
            thread.path = path
        }
    }
}
