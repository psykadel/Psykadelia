import Foundation
import Bridge

/// All HAL lifecycle operations run on one serial queue. A stale completion
/// cannot replace a newer choice, including a switch back to "Follow Mac".
final class Session {
    enum State {
        case off, connecting, missing, running(Output), failed(String)
    }

    private let queue = DispatchQueue(label: "com.smallbatchstudios.Psykadelia.tap", qos: .userInitiated)
    private let capture: Capture
    private var generation = 0
    private var pending = false
    private var suspended = false
    private(set) var enabled = false
    private(set) var devices: [Output] = []
    private(set) var state = State.off
    private(set) var pinned = UserDefaults.standard.string(forKey: "sourceUID")
    var changed: (() -> Void)?

    init(_ input: OpaquePointer) { capture = Capture(input: input) }

    func start() {
        enabled = true
        UserDefaults.standard.set(true, forKey: "requestedCapture")
        refresh(force: true)
    }
    func select(_ uid: String?) {
        pinned = uid
        UserDefaults.standard.set(uid, forKey: "sourceUID")
        refresh(force: true)
    }
    func refresh(force: Bool = false) {
        guard !suspended, !pending || force else { return }
        if force {
            generation += 1
            if enabled { state = .connecting; changed?() }
        }
        let ticket = generation, selected = pinned, active = enabled
        let failed: Bool
        if case .failed = state { failed = true } else { failed = false }
        pending = true
        queue.async { [weak self, capture] in
            let devices = Output.all()
            let current = Output.current
            let chosen = devices.first { selected == nil ? $0.id == current : $0.uid == selected }
            let result: State?
            if !active { result = .off }
            else if let chosen {
                if !force && failed { result = nil }
                else if !force && capture.output == chosen { result = .running(chosen) }
                else {
                    do { try capture.start(chosen); result = .running(chosen) }
                    catch let e as CaptureError { result = .failed(e.message) }
                    catch { result = .failed("Check system audio access and try again.") }
                }
            } else {
                capture.stop()
                result = .missing
            }
            DispatchQueue.main.async { [weak self] in
                guard let self, ticket == self.generation else { return }
                self.pending = false
                self.devices = devices
                if let result { self.state = result }
                self.changed?()
            }
        }
    }
    func sleep() {
        suspended = true
        generation += 1
        pending = false
        queue.async { [capture] in capture.stop() }
    }
    func wake() { suspended = false; refresh(force: true) }
    func stop() {
        suspended = true
        generation += 1
        queue.sync { capture.stop() }
    }
}
