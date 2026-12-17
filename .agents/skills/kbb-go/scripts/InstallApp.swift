// Install only after verify_release.py has confirmed the latest published DMG.
import AppKit

let files = FileManager.default
let bundleID = "com.smallbatchstudios.Psykadelia"
let destination = URL(fileURLWithPath: "/Applications/Psykadelia.app")

struct InstallError: Error, CustomStringConvertible {
    let description: String
    init(_ message: String) { description = message }
}

func run(_ executable: String, _ arguments: String...) throws {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: executable)
    task.arguments = arguments
    try task.run()
    task.waitUntilExit()
    guard task.terminationStatus == 0 else { throw InstallError("\(executable) failed") }
}

func version(_ app: URL) throws -> String {
    let attributes = try files.attributesOfItem(atPath: app.path)
    guard attributes[.type] as? FileAttributeType == .typeDirectory,
          let info = NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist")),
          info["CFBundleIdentifier"] as? String == bundleID,
          info["CFBundleExecutable"] as? String == "Psykadelia",
          let value = info["CFBundleShortVersionString"] as? String,
          value.range(of: #"^[0-9]+(\.[0-9]+){0,2}$"#, options: .regularExpression) != nil
    else { throw InstallError("Unexpected app or version at \(app.path)") }
    return value
}

func verify(_ app: URL, tag: String) throws {
    guard try "v" + version(app) == tag else { throw InstallError("Expected \(tag) at \(app.path)") }
    try run("/usr/bin/codesign", "--verify", "--deep", "--strict", "--all-architectures", app.path)
    let binary = app.appendingPathComponent("Contents/MacOS/Psykadelia")
    for arch in ["arm64", "x86_64"] {
        try run("/usr/bin/lipo", binary.path, "-verify_arch", arch)
    }
}

func install(_ source: URL, tag: String) throws {
    try verify(source, tag: tag)
    let updating = files.fileExists(atPath: destination.path)
    var previousID: NSNumber?
    if updating {
        previousID = try files.attributesOfItem(atPath: destination.path)[.systemFileNumber] as? NSNumber
        let current = try version(destination)
        guard ("v" + current).compare(tag, options: .numeric) != .orderedDescending else {
            throw InstallError("Keeping newer installed version \(current)")
        }
        if files.contentsEqual(atPath: source.path, andPath: destination.path) {
            try verify(destination, tag: tag)
            print("Already current: \(tag) at \(destination.path)")
            return
        }
    }

    let work = destination.deletingLastPathComponent().appendingPathComponent(".Psykadelia-\(UUID())")
    try files.createDirectory(at: work, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
    var keepBackup = false
    defer {
        if !keepBackup {
            do { try files.removeItem(at: work) }
            catch { fputs("Could not clean up \(work.path): \(error)\n", stderr) }
        }
    }
    let staged = work.appendingPathComponent("Psykadelia.app")
    try run("/usr/bin/ditto", source.path, staged.path)
    try verify(staged, tag: tag)

    let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        .filter { $0.bundleURL?.path == destination.path }
    for app in running {
        guard app.terminate() else { throw InstallError("Quit Psykadelia to finish updating") }
    }
    let deadline = Date().addingTimeInterval(10)
    while running.contains(where: { !$0.isTerminated }) {
        guard Date() < deadline else { throw InstallError("Psykadelia is still running") }
        RunLoop.current.run(until: Date().addingTimeInterval(0.1))
    }

    if updating {
        let currentID = try files.attributesOfItem(atPath: destination.path)[.systemFileNumber] as? NSNumber
        guard let previousID, currentID == previousID else {
            throw InstallError("The installed copy changed during staging")
        }
    }
    // An atomic swap keeps the previous app in staging until verification passes.
    let flags = UInt32(updating ? RENAME_SWAP : RENAME_EXCL)
    guard renamex_np(staged.path, destination.path, flags) == 0 else {
        throw InstallError("Could not install at \(destination.path): \(String(cString: strerror(errno)))")
    }
    do {
        try verify(destination, tag: tag)
        guard files.contentsEqual(atPath: source.path, andPath: destination.path) else {
            throw InstallError("Installed contents differ from the verified release")
        }
    } catch {
        if renamex_np(destination.path, staged.path, flags) != 0 {
            keepBackup = true
            throw InstallError("\(error). Rollback failed. Inspect \(work.path) and \(destination.path)")
        }
        throw error
    }
    print("\(updating ? "Updated" : "Installed") \(tag) at \(destination.path)")
    if !running.isEmpty {
        do { try run("/usr/bin/open", destination.path) }
        catch { throw InstallError("Installed \(tag), but could not reopen Psykadelia") }
    }
}

do {
    guard CommandLine.arguments.count == 3 else {
        throw InstallError("Usage: swift InstallApp.swift <mounted Psykadelia.app> vX.Y.Z")
    }
    try install(URL(fileURLWithPath: CommandLine.arguments[1]), tag: CommandLine.arguments[2])
} catch {
    fputs("Local update failed: \(error)\n", stderr)
    exit(1)
}
