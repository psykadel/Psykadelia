import CoreAudio
import Bridge
import Foundation

private let system = AudioObjectID(kAudioObjectSystemObject)
private func address(_ selector: AudioObjectPropertySelector,
                     _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
}
private func read<T>(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector, _ initial: T,
                     scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> T? {
    var key = address(selector, scope), result = initial
    var size = UInt32(MemoryLayout<T>.size)
    let status = withUnsafeMutablePointer(to: &result) {
        AudioObjectGetPropertyData(id, &key, 0, nil, &size, $0)
    }
    return status == noErr ? result : nil
}
private func string(_ id: AudioObjectID, _ key: AudioObjectPropertySelector) -> String? {
    guard let value = read(id, key, Optional<Unmanaged<CFString>>.none) ?? nil else { return nil }
    return value.takeRetainedValue() as String
}
struct AudioEndpoint: Equatable {
    let id: AudioObjectID
    let uid: String
    let name: String
    let rate: Double
    let microphone: Bool

    static var defaultOutput: AudioObjectID { read(system, kAudioHardwarePropertyDefaultOutputDevice, UInt32(0)) ?? 0 }
    static var defaultInput: AudioEndpoint? {
        guard let id = read(system, kAudioHardwarePropertyDefaultInputDevice, UInt32(0)), id != 0 else { return nil }
        return endpoint(id, microphone: true)
    }
    private static func endpoint(_ id: AudioObjectID, microphone: Bool) -> AudioEndpoint? {
        var streams = address(kAudioDevicePropertyStreams, microphone ? kAudioObjectPropertyScopeInput : kAudioObjectPropertyScopeOutput)
        var bytes: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &streams, 0, nil, &bytes) == 0, bytes > 0,
              read(id, kAudioDevicePropertyDeviceIsAlive, UInt32(0)) == 1,
              let uid = string(id, kAudioDevicePropertyDeviceUID), !uid.hasPrefix("Psykadelia-"),
              let name = string(id, kAudioObjectPropertyName) else { return nil }
        return AudioEndpoint(id: id, uid: uid, name: name,
                             rate: read(id, kAudioDevicePropertyNominalSampleRate, 0.0) ?? 0,
                             microphone: microphone)
    }
    static func outputs() -> [AudioEndpoint] {
        var key = address(kAudioHardwarePropertyDevices)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &key, 0, nil, &size) == 0, size > 0 else { return [] }
        var devices = [AudioObjectID](repeating: 0, count: Int(size)/4)
        guard AudioObjectGetPropertyData(system, &key, 0, nil, &size, &devices) == 0 else { return [] }
        return devices.compactMap { endpoint($0, microphone: false) }.sorted { $0.name < $1.name }
    }
}
struct CaptureError: Error {
    let step: String
    let status: OSStatus
    var message: String {
        if status == kAudioDevicePermissionsError {
            return "Allow system audio in Privacy & Security, then retry."
        }
        return "\(step) (\(status)). Check access or choose another output."
    }
}
private func check(_ result: OSStatus, _ step: String) throws {
    if result != noErr { throw CaptureError(step: step, status: result) }
}

final class Capture {
    private var tap: AudioObjectID = 0
    private var aggregate: AudioObjectID = 0
    private var device: AudioObjectID = 0
    private var procedure: AudioDeviceIOProcID?
    private let context = UnsafeMutablePointer<TapContext>.allocate(capacity: 1)
    private(set) var endpoint: AudioEndpoint?

    init(input: OpaquePointer) {
        var clock = mach_timebase_info_data_t()
        mach_timebase_info(&clock)
        context.initialize(to: TapContext(input: input, format: .init(),
                                          secondsPerTick: Double(clock.numer)/Double(clock.denom)*1e-9))
    }
    deinit { stop(); context.deinitialize(count: 1); context.deallocate() }
    func stop() {
        if let procedure {
            AudioDeviceStop(device, procedure)
            AudioDeviceDestroyIOProcID(device, procedure)
        }
        procedure = nil
        device = 0
        // Only the private aggregate created for system audio belongs to us.
        if aggregate != 0 { AudioHardwareDestroyAggregateDevice(aggregate); aggregate = 0 }
        if tap != 0 { AudioHardwareDestroyProcessTap(tap); tap = 0 }
        endpoint = nil
    }
    func start(_ source: AudioEndpoint) throws {
        stop()
        defer { if endpoint == nil { stop() } }
        if source.microphone {
            device = source.id
        } else {
            try attachOutput(source)
            device = aggregate
        }
        var format = read(device, kAudioDevicePropertyStreamFormat, AudioStreamBasicDescription(),
                          scope: kAudioObjectPropertyScopeInput)
        if format == nil, tap != 0 { format = read(tap, kAudioTapPropertyFormat, AudioStreamBasicDescription()) }
        guard let format, supportedPCM(format) else {
            throw CaptureError(step: "Unsupported audio format", status: kAudioDeviceUnsupportedFormatError)
        }
        context.pointee.format = format
        try check(attachMeter(device, context, &procedure), "Couldn’t attach meter")
        try check(AudioDeviceStart(device, procedure), "Couldn’t start audio")
        endpoint = source
    }
    private func attachOutput(_ source: AudioEndpoint) throws {
        let desc = CATapDescription(excludingProcesses: [], deviceUID: source.uid, stream: 0)
        desc.name = "Psykadelia"
        desc.isPrivate = true
        desc.muteBehavior = .unmuted
        try check(AudioHardwareCreateProcessTap(desc, &tap), "Couldn’t open system audio")
        let config: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Psykadelia",
            kAudioAggregateDeviceUIDKey: "Psykadelia-" + UUID().uuidString,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: desc.uuid.uuidString,
                                               kAudioSubTapDriftCompensationKey: true] as [String: Any]]
        ]
        try check(AudioHardwareCreateAggregateDevice(config as CFDictionary, &aggregate), "Couldn’t attach output")
    }
}
