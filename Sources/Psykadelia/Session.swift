import Foundation
import AVFoundation
import Bridge

/// All HAL lifecycle operations run on one serial queue. A stale completion
/// cannot replace a newer choice, including a switch back to "Follow Mac".
final class Session {
    enum State {
        case off, connecting, missing, running(AudioEndpoint), failed(String)
    }

    private let queue = DispatchQueue(label: "com.smallbatchstudios.Psykadelia.tap", qos: .userInitiated)
    private let capture: Capture
    private var generation = 0
    private var pending = false
    private var suspended = false
    private var systemEnabled = false
    var enabled: Bool { systemEnabled || room }
    private(set) var devices: [AudioEndpoint] = []
    private(set) var state = State.off
    private(set) var pinned = UserDefaults.standard.string(forKey: "sourceUID")
    private(set) var room = false
    var changed: (() -> Void)?

    init(_ input: OpaquePointer) { capture = Capture(input: input) }

    func start() {
        if !room {
            systemEnabled = true
            UserDefaults.standard.set(true, forKey: "requestedCapture")
        }
        refresh(force: true)
    }
    func toggleRoom() {
        room.toggle()
        refresh(force: true)
    }
    func select(_ uid: String?) {
        room = false
        pinned = uid
        UserDefaults.standard.set(uid, forKey: "sourceUID")
        start()
    }
    func refresh(force: Bool = false) {
        guard !suspended, !pending || force else { return }
        if force {
            generation += 1
            state = enabled ? .connecting : .off
            changed?()
        }
        let ticket = generation, selected = pinned, active = enabled, microphone = room
        let failed: Bool
        if case .failed = state { failed = true } else { failed = false }
        pending = true
        // Only a room selection can request microphone access. A permission
        // response arriving after the user switches back must do nothing.
        let permission = microphone ? AVCaptureDevice.authorizationStatus(for: .audio) : .authorized
        if permission == .notDetermined {
            queue.async { [capture] in capture.stop() }
            AVCaptureDevice.requestAccess(for: .audio) { [weak self] _ in
                DispatchQueue.main.async { [weak self] in
                    guard let self, ticket == self.generation, self.room else { return }
                    self.refresh(force: true)
                }
            }
            return
        }
        queue.async { [weak self, capture] in
            if force { capture.stop() }
            let devices = AudioEndpoint.outputs()
            let chosen: AudioEndpoint?
            if microphone {
                chosen = permission == .authorized ? AudioEndpoint.defaultInput : nil
            } else {
                let current = AudioEndpoint.defaultOutput
                chosen = devices.first { selected == nil ? $0.id == current : $0.uid == selected }
            }
            let result: State?
            if !active { result = .off }
            else if permission != .authorized {
                capture.stop()
                result = .failed("Allow microphone access in Privacy & Security, then retry.")
            }
            else if let chosen {
                if !force && failed { result = nil }
                else if !force && capture.endpoint == chosen { result = .running(chosen) }
                else {
                    do { try capture.start(chosen); result = .running(chosen) }
                    catch {
                        if microphone { result = .failed("Check the microphone in Sound settings and retry.") }
                        else if let e = error as? CaptureError { result = .failed(e.message) }
                        else { result = .failed("Check system audio access and try again.") }
                    }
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
