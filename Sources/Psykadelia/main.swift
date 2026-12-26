import AppKit
import Bridge
import QuartzCore

final class Canvas: NSView {
    override func makeBackingLayer() -> CALayer { CAMetalLayer() }
    override var isOpaque: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override var mouseDownCanMoveWindow: Bool { true }
    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        if event.clickCount == 2 { window?.toggleFullScreen(nil) }
    }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 && window?.styleMask.contains(.fullScreen) == true {
            window?.toggleFullScreen(nil)
        } else { super.keyDown(with: event) }
    }
}

final class App: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let input = createMeter()!
    private lazy var session = Session(input)
    private let canvas = Canvas()
    private var renderer: OpaquePointer?
    private var preparing = true
    private var setupStart = 0.0
    private var setupEnd = 0.0
    private var overture: Overture?
    private var link: CADisplayLink?
    private var window: NSWindow!
    private var ui: Controls!
    private var lighting: HuePicker!
    private var monitor: Any?
    private var timer: Timer?
    private var termination: DispatchSourceSignal?
    private var style = TideStyle(motion: 1, curl: 1, hue: 0, bloom: 1, trails: 1, waves: 1)
    private var effects: [NSMenuItem] = []
    private let fixture = CommandLine.arguments.contains("--synthetic")
    private let stats = CommandLine.arguments.contains("--diagnostics") ? Diagnostics() : nil
    private var syntheticClock: SyntheticClock?
    private var lastSound = -Double.infinity
    private var lastDraw = 0.0
    private var phase = 0.0
    private var lastMenu: [AudioEndpoint]?
    private var lastPinned: String?
    private var lastRoom = false
    private var lastEnabled = false
    private var animationFailed = false
    private var full: Bool { window.styleMask.contains(.fullScreen) }
    private var reduced: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 700),
                          styleMask: [.titled, .resizable, .closable, .miniaturizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        window.delegate = self
        window.title = "Psykadelia"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = NSColor(calibratedRed: 0.017, green: 0.018, blue: 0.065, alpha: 1)
        window.contentMinSize = NSSize(width: 570, height: 405)
        window.collectionBehavior = [.fullScreenPrimary]
        window.acceptsMouseMovedEvents = true
        window.isReleasedWhenClosed = false
        let root = NSView(frame: window.contentView!.bounds)
        window.contentView = root
        canvas.frame = root.bounds
        canvas.autoresizingMask = [.width, .height]
        canvas.wantsLayer = true
        root.addSubview(canvas)
        ui = Controls(in: root)
        lighting = HuePicker(ui: ui, input: input)
        configureControls()
        window.center()
        window.setFrameAutosaveName("Psykadelia")
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(canvas)
        NSApp.activate(ignoringOtherApps: true)
        setupStart = CACurrentMediaTime()
        guard let layer = canvas.layer as? CAMetalLayer,
              let r = tide_renderer(Unmanaged.passUnretained(layer).toOpaque()) else {
            let alert = NSAlert()
            alert.messageText = "Psykadelia needs Metal"
            alert.informativeText = "The renderer couldn’t start. Please reopen Psykadelia on a Mac with Apple silicon."
            alert.runModal()
            NSApp.terminate(nil)
            return
        }
        setupEnd = CACurrentMediaTime()
        renderer = r
        signal(SIGTERM, SIG_IGN)
        termination = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        termination?.setEventHandler { NSApp.terminate(nil) }
        termination?.resume()
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(sleepNow), name: NSWorkspace.willSleepNotification, object: nil)
        nc.addObserver(self, selector: #selector(wakeNow), name: NSWorkspace.didWakeNotification, object: nil)
        session.changed = { [weak self] in self?.updateStatus() }
        if fixture {
            syntheticClock = SyntheticClock(input: input)
            ui.welcome.isHidden = true
            ui.source.isEnabled = false
            ui.notice("Synthetic audio  ·  Playback disabled")
        } else if UserDefaults.standard.bool(forKey: "requestedCapture") || CommandLine.arguments.contains("--listen") {
            begin()
        } else { session.refresh() }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self, !self.fixture else { return }
            self.session.refresh()
        }
        link = canvas.displayLink(target: self, selector: #selector(tick))
        link?.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        link?.add(to: .main, forMode: .common)
        if CommandLine.arguments.dropFirst().contains(where: { $0 == "-fullscreen" || $0 == "--fullscreen" }) {
            DispatchQueue.main.async { self.window.toggleFullScreen(nil) }
        }
    }

    private func configureControls() {
        ui.fullscreen.target = self
        ui.fullscreen.action = #selector(toggle)
        ui.settings.target = self
        ui.settings.action = #selector(privacy)
        for button in [ui.enable, ui.retry] { button.target = self; button.action = #selector(begin) }
        ui.readout.isHidden = stats == nil
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDown, .keyDown, .scrollWheel]) { [weak self] e in
            self?.ui.reveal()
            if let self, e.type == .keyDown, e.keyCode == 53, self.full {
                self.toggle()
                return nil
            }
            return e
        }
    }

    private func buildMenu() {
        let main = NSMenu()
        let app = NSMenu()
        let view = NSMenu(title: "View")
        main.addItem(withTitle: "Psykadelia", action: nil, keyEquivalent: "").submenu = app
        main.addItem(withTitle: "View", action: nil, keyEquivalent: "").submenu = view
        app.addItem(withTitle: "About Psykadelia", action: #selector(NSApp.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        app.addItem(.separator())
        app.addItem(withTitle: "Hide Psykadelia", action: #selector(NSApp.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "Quit Psykadelia", action: #selector(NSApp.terminate(_:)), keyEquivalent: "q")
        let full = view.addItem(withTitle: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        full.keyEquivalentModifierMask = [.control, .command]
        view.addItem(withTitle: "Show Controls", action: #selector(showControls), keyEquivalent: "k").target = self
        view.addItem(.separator())
        let context = NSMenu()
        canvas.menu = context
        let labels = ["Petal Curl", "Shift Palette", "Bloom", "Long Trails",
                      "Scene Only", "Wave Duet", "Wave Solo"]
        for menu in [view, context] {
            for (tag, name) in labels.enumerated() {
                if tag == 4 { menu.addItem(.separator()) }
                let item = menu.addItem(withTitle: name, action: #selector(tune(_:)), keyEquivalent: String(tag+1))
                item.target = self
                item.tag = tag
                effects.append(item)
            }
        }
        syncEffects()
        view.addItem(.separator())
        view.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        NSApp.mainMenu = main
    }
    private func syncEffects() {
        let flags = [style.curl > 0, style.hue != 0, style.bloom > 0, style.trails > 0.5]
        for item in effects {
            let active = item.tag < 4 ? flags[item.tag] : item.tag - 4 == Int(style.waves)
            item.state = active ? .on : .off
        }
    }
    @objc private func tune(_ item: NSMenuItem) {
        let active = item.state == .off
        switch item.tag {
        case 0: style.curl = active ? 1 : 0
        case 1: style.hue = active ? .pi : 0
        case 2: style.bloom = active ? 1 : 0
        case 3: style.trails = active ? 1 : 0.45
        default: style.waves = UInt32(item.tag - 4)
        }
        syncEffects()
    }
    @objc private func showControls() { ui.reveal(); window.makeFirstResponder(ui.source) }
    @objc private func begin() {
        ui.welcome.isHidden = true
        ui.hue.isEnabled = !fixture
        window.makeFirstResponder(canvas)
        session.start()
    }
    @objc private func sleepNow() { lighting.suspend(); link?.isPaused = true; session.sleep() }
    @objc private func wakeNow() { link?.isPaused = false; if !fixture { session.wake() } }
    @objc private func privacy() {
        let pane = session.room ? "Privacy_Microphone" : "Privacy_ScreenCapture"
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?" + pane)!)
    }
    @objc private func toggle() { window.toggleFullScreen(nil); window.makeFirstResponder(canvas) }
    @objc private func choose(_ item: NSMenuItem) {
        session.select(item.representedObject as? String)
        window.makeFirstResponder(canvas)
        ui.reveal()
    }
    @objc private func toggleRoom() {
        guard !fixture else { return }
        session.toggleRoom()
        ui.welcome.isHidden = session.enabled
        ui.hue.isEnabled = session.enabled
        if !session.enabled { lighting.close(); ui.setHue(active: false, busy: false) }
        window.makeFirstResponder(canvas)
        ui.reveal()
    }
    private func sources() {
        guard lastMenu != session.devices || lastPinned != session.pinned ||
              lastRoom != session.room || lastEnabled != session.enabled else { return }
        lastMenu = session.devices
        lastPinned = session.pinned
        lastEnabled = session.enabled
        lastRoom = session.room
        ui.setRoom(session.room)
        let menu = ui.source.menu!
        while menu.numberOfItems > 1 { menu.removeItem(at: 1) }
        func add(_ name: String, _ uid: String?) {
            let item = menu.addItem(withTitle: name, action: #selector(choose(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = uid
            item.state = !session.room && session.pinned == uid ? .on : .off
        }
        if session.enabled {
            add("Follow Mac Output", nil)
        } else {
            menu.addItem(withTitle: "Enable System Audio", action: #selector(begin), keyEquivalent: "").target = self
        }
        let room = menu.addItem(withTitle: "Listen to the Room", action: #selector(toggleRoom), keyEquivalent: "")
        room.target = self
        room.state = session.room ? .on : .off
        guard session.enabled else { return }
        menu.addItem(.separator())
        for output in session.devices { add(output.name, output.uid) }
        if let pinned = session.pinned, !session.devices.contains(where: { $0.uid == pinned }) {
            add("Unavailable Output", pinned)
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: session.room ? "Retry Microphone" : "Retry System Audio",
                     action: #selector(begin), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Privacy Settings…", action: #selector(privacy), keyEquivalent: "").target = self
    }
    private func updateStatus() {
        sources()
        guard !animationFailed else { return }
        switch session.state {
        case .off: ui.notice(nil)
        case .connecting: ui.notice(session.room ? "Connecting to the microphone…" : "Connecting to system audio…")
        case .missing: ui.notice(session.room ? "Choose a microphone in Sound settings." :
                                 "Output disconnected. Choose another in System Audio.", actions: true)
        case .failed(let msg): ui.notice(msg, actions: true)
        case .running(let output):
            if !fixture { lighting.restoreIfNeeded() }
            if preparing, overture != nil {
                ui.notice("Preparing visuals…")
                return
            }
            let idle = CACurrentMediaTime() - lastSound > 2
            ui.source.toolTip = "Listening on " + output.name
            ui.notice(idle ? "Waiting for audio on \(output.name)" : nil, actions: idle)
        }
    }
    private func metalFailed() {
        animationFailed = true
        overture?.removeFromSuperview()
        overture = nil
        ui.welcome.isHidden = true
        ui.source.isEnabled = false
        ui.notice("Metal stopped. Reopen Psykadelia to restart.")
        session.stop()
    }

    private func prepare(_ renderer: OpaquePointer, at now: Double, meter: Meter) -> Bool {
        let status = tide_ready(renderer)
        guard status >= 0 else { metalFailed(); return false }
        if status == 0 {
            // Most warm launches go straight to the live composition.
            if now - setupEnd > 0.18, let root = canvas.superview {
                if overture == nil {
                    let emblem = Overture(frame: canvas.frame)
                    root.addSubview(emblem, positioned: .above, relativeTo: canvas)
                    overture = emblem
                    if !fixture { updateStatus() }
                }
                overture?.advance(now, bass: Double(meter.bass), mid: Double(meter.mid),
                                  treble: Double(meter.treble), reduced: reduced)
            }
            return false
        }
        preparing = false
        if stats != nil {
            print(String(format: "metal_setup_ms=%.2f metal_ready_ms=%.2f",
                         (setupEnd - setupStart) * 1000, (now - setupStart) * 1000))
            fflush(stdout)
        }
        if !fixture { updateStatus() }
        return true
    }

    @objc private func tick() {
        lighting.poll()
        guard let renderer, !animationFailed, window.occlusionState.contains(.visible) else { return }
        let now = CACurrentMediaTime()
        let meter = tide_meter(input)
        if max(meter.left,meter.right) > 0.0001 {
            if now-lastSound > 2 && !fixture { lastSound = now; updateStatus() }
            lastSound = now
        }
        ui.update(now, in: window)
        let size = canvas.convertToBacking(canvas.bounds).size
        guard size.width > 1, size.height > 1 else { return }
        if preparing, !prepare(renderer, at: now, meter: meter) { return }
        let dt = min(0.1,now-lastDraw)
        lastDraw = now
        style.motion = reduced ? 0 : 1
        phase += dt * (reduced ? 0 : (0.23 + 0.96 * Double(meter.energy)))
        let stamp = tide_draw(renderer, input, UInt32(size.width), UInt32(size.height), Float(phase), style)
        guard stamp >= 0 else { metalFailed(); return }
        if let emblem = overture {
            overture = nil
            NSAnimationContext.runAnimationGroup { context in
                context.duration = reduced ? 0 : 0.24
                emblem.animator().alphaValue = 0
            } completionHandler: { emblem.removeFromSuperview() }
        }
        if let report = stats?.record(start: now, stamp: stamp, meter: meter, size: size, fullscreen: full) {
            ui.readout.stringValue = report
        }
    }
    func windowDidBecomeKey(_ notification: Notification) { ui?.reveal() }
    func windowDidResignKey(_ notification: Notification) { NSCursor.setHiddenUntilMouseMoves(false) }
    func windowDidEnterFullScreen(_ notification: Notification) { ui.setFull(true) }
    func windowDidExitFullScreen(_ notification: Notification) { ui.setFull(false) }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ notification: Notification) {
        lighting?.close()
        timer?.invalidate()
        syntheticClock?.stop()
        link?.invalidate()
        if let monitor { NSEvent.removeMonitor(monitor) }
        session.stop()
        if let renderer { tide_close(renderer) }
        tide_free(input)
    }
}

let app = NSApplication.shared
let delegate = App()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
