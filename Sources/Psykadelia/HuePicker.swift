import AppKit
import Bridge
import QuartzCore

// Only display strings and stable menu indices cross the native UI boundary.
final class HuePicker: NSObject {
    private struct View: Decodable {
        struct Row: Decodable {
            let text: String
            let checked: Bool
        }
        let rows: [Row]
        let active: Bool
        let popup: Bool
        let prompt: String
        let message: String
    }

    private let ui: Controls
    private let input: OpaquePointer
    private var controller: OpaquePointer?
    private var view: View?
    private var busy = false
    private var presenting = false
    private var attemptedRestore = false

    init(ui: Controls, input: OpaquePointer) {
        self.ui = ui
        self.input = input
        super.init()
        ui.hue.isEnabled = false
        ui.hue.target = self
        ui.hue.action = #selector(openPicker)
    }

    func restoreIfNeeded() {
        guard !attemptedRestore, controller == nil else { return }
        connect(resume: true)
    }

    private func connect(resume: Bool) {
        attemptedRestore = true
        let preferences = UserDefaults.standard.string(forKey: "huePreferences")
        controller = tide_hue_open(input, preferences, resume ? 1 : 0) { json in
            guard let json else { return }
            UserDefaults.standard.set(String(cString: json), forKey: "huePreferences")
        }
        busy = controller != nil
        ui.setHue(active: false, busy: busy)
    }

    @objc private func openPicker() {
        guard !busy, !presenting else { return }
        guard let view, !view.rows.isEmpty else {
            close()
            connect(resume: false)
            return
        }
        if !view.prompt.isEmpty {
            alert(view.prompt, pairing: true)
            return
        }
        presenting = true
        let menu = NSMenu()
        for (index, row) in view.rows.enumerated() {
            if row.text.isEmpty {
                menu.addItem(.separator())
            } else {
                let item = menu.addItem(withTitle: row.text, action: #selector(choose(_:)), keyEquivalent: "")
                item.tag = index
                item.target = self
                item.state = row.checked ? .on : .off
            }
        }
        let y = ui.hue.isFlipped ? ui.hue.bounds.minY - menu.size.height - 10
                                : ui.hue.bounds.maxY + menu.size.height + 10
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: y), in: ui.hue)
        presenting = false
        ui.reveal()
    }

    private func alert(_ message: String, pairing: Bool) {
        guard let window = ui.hue.window else { return }
        let alert = NSAlert()
        alert.messageText = pairing ? "Connect Philips Hue" : "Philips Hue"
        alert.informativeText = message
        alert.addButton(withTitle: pairing ? "Connect" : "OK")
        if pairing { alert.addButton(withTitle: "Cancel") }
        presenting = true
        alert.beginSheetModal(for: window) { [weak self] result in
            self?.presenting = false
            if pairing && result == .alertFirstButtonReturn { self?.send(0) }
        }
    }

    @objc private func choose(_ item: NSMenuItem) { send(item.tag) }

    private func send(_ index: Int) {
        guard let controller else { return }
        busy = true
        ui.setHue(active: view?.active ?? false, busy: true)
        tide_hue_choose(controller, index)
    }

    func poll() {
        guard let controller else { return }
        if busy || presenting { ui.lastUse = CACurrentMediaTime() }
        guard !presenting, let text = tide_hue_poll(controller) else { return }
        defer { tide_hue_release(text) }
        busy = false
        view = try? JSONDecoder().decode(View.self, from: Data(bytes: text, count: strlen(text)))
        ui.setHue(active: view?.active ?? false, busy: false)
        guard let view, ui.hue.window?.isKeyWindow == true else { return }
        if !view.message.isEmpty {
            alert(view.message, pairing: false)
        } else if view.popup || !view.prompt.isEmpty {
            ui.reveal()
            openPicker()
        }
    }

    func suspend() {
        if let controller { tide_hue_suspend(controller) }
    }

    func close() {
        if let controller { tide_hue_close(controller) }
        controller = nil
        view = nil
        busy = false
    }
}
