import AppKit
import QuartzCore

// Exercise real constraints without ordering a window, synthesizing keyboard
// events, opening an audio device or asking for screen capture permission.
private final class LayoutWindow: NSWindow {
    var pointer = NSPoint(x: -1, y: -1)
    override var mouseLocationOutsideOfEventStream: NSPoint { pointer }
}

@main
private enum LayoutTests {
    @MainActor
    static func main() {
        NSApplication.shared.setActivationPolicy(.prohibited)
        for (width, height) in [(570, 405), (570, 980), (1100, 700), (1710, 1073)] {
            run(width, height)
        }
    }

    @MainActor
    static func run(_ width: Int, _ height: Int) {
        let size = NSSize(width: width, height: height)
        let bounds = NSRect(origin: .zero, size: size)
        let window = LayoutWindow(contentRect: bounds,
                                  styleMask: [.titled, .resizable, .fullSizeContentView],
                                  backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.appearance = NSAppearance(named: .darkAqua)
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        let root = NSView(frame: bounds)
        root.wantsLayer = true
        root.layer?.backgroundColor = NSColor(calibratedRed: 0.025, green: 0.016,
                                               blue: 0.087, alpha: 1).cgColor
        window.contentView = root
        let ui = Controls(in: root)
        let flower = Overture(frame: bounds)
        root.addSubview(flower, positioned: .below, relativeTo: ui.bar)
        flower.advance(0, bass: 0.4, mid: 0.6, treble: 0.3, reduced: false)
        flower.advance(1, bass: 0.2, mid: 0.4, treble: 0.5, reduced: true)
        precondition(flower.hitTest(NSPoint(x: bounds.midX, y: bounds.midY)) == nil)
        func box(_ view: NSView) -> NSRect { view.convert(view.bounds, to: root) }
        func check(_ views: [NSView]) {
            root.layoutSubtreeIfNeeded()
            for view in views {
                let frame = box(view)
                precondition(!view.isHiddenOrHasHiddenAncestor && frame.width > 0 && frame.height > 0,
                             "Invisible control \(view) in \(size)")
                precondition(root.bounds.contains(frame), "Offscreen control \(frame) in \(size)")
            }
        }
        check([ui.welcome, ui.enable, ui.bar, ui.fullscreen, ui.source, ui.hue])
        precondition(box(ui.hue).maxX < box(ui.source).minX && ui.hue.image != nil)
        let barHeight = box(ui.bar).height
        for active in [true, false] {
            ui.setHue(active: active, busy: true)
            check([ui.hue])
            precondition(ui.hue.title == "Hue…" && box(ui.bar).height == barHeight)
            ui.setHue(active: active, busy: false)
            check([ui.hue])
            let title = ui.hue.attributedTitle
            let arrow = title.attribute(.attachment, at: title.length - 1, effectiveRange: nil) as? NSTextAttachment
            guard let arrow, let font = ui.hue.font, arrow.image != nil else {
                preconditionFailure("Missing Hue menu chevron")
            }
            precondition(abs(arrow.bounds.midY - font.capHeight / 2) < 0.5)
            precondition(box(ui.bar).height == barHeight)
        }
        precondition(!box(ui.bar).intersects(box(ui.welcome)), "Welcome overlaps the bar in \(size)")
        precondition(!box(ui.fullscreen).intersects(box(ui.source)))
        precondition(ui.enable.keyEquivalent == "\r" && ui.source.accessibilityLabel() == "System Audio")
        ui.setRoom(true)
        check([ui.hue, ui.source, ui.fullscreen])
        precondition(ui.source.item(at: 0)?.title == "Microphone" && ui.source.item(at: 0)?.image != nil)
        precondition(ui.source.accessibilityLabel() == "Microphone")
        ui.setRoom(false)
        precondition(ui.source.item(at: 0)?.title == "System Audio")
        precondition(ui.status.isHidden && ui.readout.isHidden)
        let later = ui.lastUse + 6
        ui.update(later, in: window)
        precondition(!ui.hidden)
        ui.welcome.isHidden = true
        ui.notice("Waiting for audio on " + String(repeating: "Long device name ", count: 12), actions: true)
        check([ui.message, ui.retry, ui.settings, ui.status])
        precondition(box(ui.status).width <= root.bounds.width - 39.5)
        precondition(!box(ui.status).intersects(box(ui.bar)))
        ui.setFull(true)
        ui.setHue(active: true, busy: false)
        check([ui.hue, ui.source, ui.fullscreen])
        precondition(ui.fullscreen.title == "Exit Full Screen" && ui.fullscreen.image != nil)
        ui.notice("Preparing visuals…")
        check([ui.status, ui.message])
        precondition(ui.retry.isHidden && ui.settings.isHidden)
        ui.setFull(false)
        precondition(ui.fullscreen.title == "Full Screen")
        ui.notice(nil)
        precondition(ui.status.isHidden)
        window.pointer = NSPoint(x: ui.bar.frame.midX, y: ui.bar.frame.midY)
        ui.update(later, in: window)
        precondition(!ui.hidden)
        window.pointer = .zero
        ui.update(later, in: window)
        precondition(ui.hidden)
        ui.reveal()
        precondition(!ui.hidden && !ui.bar.isHidden && !window.isVisible)
        print("PASS \(width)x\(height) intro, long output name, retry, fullscreen labels, hover, fade and reveal")
    }
}
