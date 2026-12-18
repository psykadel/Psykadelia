import AppKit

private func symbol(_ name: String, _ caption: String) -> NSImage {
    NSImage(systemSymbolName: name, accessibilityDescription: caption) ?? NSImage()
}

private func label(_ text: String, size: CGFloat, weight: NSFont.Weight = .medium) -> NSTextField {
    let field = NSTextField(labelWithString: text)
    field.font = .systemFont(ofSize: size, weight: weight)
    return field
}

final class Glass: NSVisualEffectView {
    init(radius: CGFloat) {
        super.init(frame: .zero)
        material = .hudWindow
        blendingMode = .withinWindow
        state = .active
        wantsLayer = true
        layer?.cornerRadius = radius
        layer?.cornerCurve = .continuous
        layer?.borderWidth = 0.7
        layer?.borderColor = NSColor.white.withAlphaComponent(0.15).cgColor
        layer?.masksToBounds = true
        translatesAutoresizingMaskIntoConstraints = false
    }
    required init?(coder: NSCoder) { fatalError() }

    func install(_ stack: NSStackView, x: CGFloat, y: CGFloat) {
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: x),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -x),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: y),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -y)
        ])
    }
}

final class Controls {
    let bar = Glass(radius: 25)
    let welcome = Glass(radius: 26)
    let status = Glass(radius: 16)
    let source = NSPopUpButton(frame: .zero, pullsDown: true)
    let hue = NSButton(title: "Hue", target: nil, action: nil)
    let fullscreen = NSButton(title: "Full Screen", target: nil, action: nil)
    let enable = NSButton(title: "Enable System Audio", target: nil, action: nil)
    let retry = NSButton(title: "Retry", target: nil, action: nil)
    let settings = NSButton(title: "Privacy Settings", target: nil, action: nil)
    let message = label("", size: 12)
    let readout = label("", size: 11)
    var lastUse = CACurrentMediaTime()
    var hidden = false

    init(in view: NSView) {
        for panel in [bar, welcome, status] { view.addSubview(panel) }
        source.isBordered = false
        source.font = .systemFont(ofSize: 13, weight: .medium)
        source.addItem(withTitle: "System Audio")
        setRoom(false)
        hue.isBordered = false
        hue.font = source.font
        hue.imagePosition = .imageLeading
        hue.setAccessibilityLabel("Philips Hue")
        hue.widthAnchor.constraint(equalToConstant: 78).isActive = true
        setHue(active: false, busy: false)
        fullscreen.isBordered = false
        fullscreen.image = symbol("arrow.up.left.and.arrow.down.right", "Enter full screen")
        fullscreen.imagePosition = .imageLeading
        fullscreen.font = source.font
        func divider() -> NSBox {
            let line = NSBox()
            line.boxType = .separator
            line.widthAnchor.constraint(equalToConstant: 1).isActive = true
            line.heightAnchor.constraint(equalToConstant: 18).isActive = true
            return line
        }
        let row = NSStackView(views: [hue, divider(), source, divider(), fullscreen])
        row.spacing = 16
        row.alignment = .centerY
        bar.install(row, x: 22, y: 14)

        let glyph = NSImageView(image: symbol("circle.hexagongrid", "Psykadelia"))
        glyph.symbolConfiguration = .init(pointSize: 32, weight: .medium)
        glyph.contentTintColor = .systemTeal
        let title = label("Psykadelia", size: 25, weight: .semibold)
        let detail = label("Play music on this Mac to bring the scenes to life.\nAllow system audio when macOS asks.\nYour audio stays in memory. No microphone needed.", size: 13, weight: .regular)
        detail.textColor = .secondaryLabelColor
        detail.alignment = .center
        detail.maximumNumberOfLines = 3
        detail.cell?.wraps = true
        detail.preferredMaxLayoutWidth = 380
        enable.bezelStyle = .rounded
        enable.controlSize = .large
        enable.keyEquivalent = "\r"
        enable.bezelColor = .systemTeal
        let intro = NSStackView(views: [glyph, title, detail, enable])
        intro.orientation = .vertical
        intro.alignment = .centerX
        intro.spacing = 12
        intro.setCustomSpacing(19, after: detail)
        welcome.install(intro, x: 32, y: 24)
        message.lineBreakMode = .byTruncatingMiddle
        message.maximumNumberOfLines = 1
        message.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        for b in [retry, settings] { b.controlSize = .small; b.bezelStyle = .rounded }
        let notice = NSStackView(views: [message, retry, settings])
        notice.spacing = 9
        status.install(notice, x: 15, y: 7)
        status.isHidden = true

        readout.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        readout.textColor = .systemTeal
        readout.isHidden = true
        readout.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(readout)
        NSLayoutConstraint.activate([
            bar.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            bar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -28),
            welcome.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            welcome.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -15),
            status.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            status.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -40),
            status.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            readout.bottomAnchor.constraint(equalTo: bar.topAnchor, constant: -10),
            readout.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }
    func setRoom(_ room: Bool) {
        let title = room ? "Microphone" : "System Audio"
        source.setAccessibilityLabel(title)
        source.item(at: 0)?.title = title
        source.item(at: 0)?.image = symbol(room ? "mic" : "speaker.wave.3", title)
        source.toolTip = room ? "Listening to the room" : "System Audio"
    }
    func setHue(active: Bool, busy: Bool) {
        hue.image = symbol(active ? "sun.max" : "lightbulb", "Philips Hue")
        hue.contentTintColor = active ? .systemTeal : .labelColor
        let title = NSMutableAttributedString(string: busy ? "Hue…" : "Hue ")
        if !busy, let font = hue.font,
           let image = symbol("chevron.down", "").withSymbolConfiguration(.init(pointSize: 8, weight: .bold)) {
            // Center on the capital H instead of the text baseline.
            let arrow = NSTextAttachment()
            arrow.image = image
            arrow.bounds = NSRect(origin: NSPoint(x: 0, y: (font.capHeight - image.size.height) / 2),
                                  size: image.size)
            title.append(NSAttributedString(attachment: arrow))
        }
        hue.attributedTitle = title
        hue.toolTip = active ? "Philips Hue syncing" : "Philips Hue"
    }
    func reveal() {
        lastUse = CACurrentMediaTime()
        if hidden {
            NSCursor.setHiddenUntilMouseMoves(false)
            hidden = false
            bar.isHidden = false
            NSAnimationContext.runAnimationGroup { context in
                context.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.16
                bar.animator().alphaValue = 1
            }
        }
    }
    func update(_ now: Double, in window: NSWindow) {
        guard !hidden, welcome.isHidden, now - lastUse > 2.7,
              window.styleMask.contains(.fullScreen) || !bar.frame.contains(window.mouseLocationOutsideOfEventStream),
              !((window.firstResponder as? NSView)?.isDescendant(of: bar) ?? false) else { return }
        hidden = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.35
            bar.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            guard let self, self.hidden else { return }
            self.bar.isHidden = true
            if let window = self.bar.window, window.isKeyWindow,
               window.styleMask.contains(.fullScreen), window.frame.contains(NSEvent.mouseLocation) {
                NSCursor.setHiddenUntilMouseMoves(true)
            }
        }
    }
    func notice(_ text: String?, actions: Bool = false) {
        message.stringValue = text ?? ""
        status.isHidden = text == nil
        retry.isHidden = !actions
        settings.isHidden = !actions
    }
    func setFull(_ full: Bool) {
        if !full { NSCursor.setHiddenUntilMouseMoves(false) }
        fullscreen.title = full ? "Exit Full Screen" : "Full Screen"
        fullscreen.image = symbol(full ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right", fullscreen.title)
    }
}
