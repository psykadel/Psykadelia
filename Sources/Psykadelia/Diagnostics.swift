import Foundation
import Bridge
import QuartzCore

// Opt-in performance counters only. Never print or store samples or spectra.
final class Diagnostics {
    private var interval = [Double]()
    private var submission = [Double]()
    private var age = [Double]()
    private var analysis = [Double]()
    private var prev = 0.0
    private var since = 0.0
    private var previousFrames: UInt64 = 0
    private var previousDrops: UInt64 = 0
    private var stale = 0

    static func percentile(_ values: [Double], _ q: Double) -> Double {
        let sorted = values.sorted()
        if sorted.isEmpty { return 0 }
        return sorted[Int((Double(sorted.count - 1) * q).rounded())]
    }

    func record(start: Double, stamp: Double, meter: Meter, size: CGSize, fullscreen: Bool) -> String? {
        let now = CACurrentMediaTime()
        if prev > 0 { interval.append(1000 * (start - prev)) }
        if since == 0 { since = start }
        prev = start
        submission.append(1000 * (now - start))
        if stamp > 0 {
            age.append((now - stamp) * 1000)
            if now - stamp >= 1 { stale += 1 }
        }
        analysis.append(Double(meter.analysis_us))
        guard now - since >= 2 else { return nil }
        let fps = Double(submission.count) / (now - since)
        let p = Self.percentile
        let channel = max(meter.left, meter.right)
        let headline = String(format: "%.0f fps   ·   %+.1f dBFS   ·   %.1f ms to submit",
                              fps, 20 * log10(max(channel, 0.00001)), p(submission,0.5))
        let detail = String(format: "fps=%.2f interval_ms_p50=%.2f p95=%.2f p99=%.2f submit_ms_p50=%.2f p95=%.2f age_ms_p50=%.2f p95=%.2f analysis_us_p50=%.1f L=%.5f R=%.5f",
                            fps,p(interval,0.5),p(interval,0.95),p(interval,0.99),p(submission,0.5),p(submission,0.95),
                            p(age,0.5),p(age,0.95),p(analysis,0.5),meter.left,meter.right)
        let tail = String(format: "submit_ms_p99=%.2f age_ms_p99=%.2f max_interval_ms=%.2f",
                          p(submission,0.99),p(age,0.99),interval.max() ?? 0)
        let late = interval.filter { $0 > 25 }.count
        print("\(Int(size.width))x\(Int(size.height)) full=\(fullscreen) \(detail) samples=\(meter.frames - previousFrames) drops=\(meter.dropped - previousDrops) \(tail) over25=\(late) stale=\(stale)")
        fflush(stdout)
        previousFrames = meter.frames
        previousDrops = meter.dropped
        stale = 0
        since = now
        interval.removeAll(keepingCapacity: true)
        submission.removeAll(keepingCapacity: true)
        analysis.removeAll(keepingCapacity: true)
        age.removeAll(keepingCapacity: true)
        return headline
    }
}

// Test-only producer. Like the capture callback, it runs independently of
// the display link. A late wake catches up using complete 256-frame hops.
final class SyntheticClock {
    private let audio = DispatchQueue(label: "Psykadelia.silent-fixture", qos: .userInitiated)
    private let timer: DispatchSourceTimer

    init(input: OpaquePointer) {
        timer = DispatchSource.makeTimerSource(queue: audio)
        let start = CACurrentMediaTime()
        var cursor: UInt64 = 0
        timer.setEventHandler {
            let elapsed = max(0, CACurrentMediaTime() - start)
            let until = UInt64(elapsed * 48_000) / 256 * 256
            guard until > cursor else { return }
            // Never flood the queue with obsolete samples after macOS wakes.
            let n = min(until - cursor, 4096)
            tide_fixture(input, until - n, UInt32(n), start + Double(until) / 48_000)
            cursor = until
        }
        timer.schedule(deadline: .now(), repeating: .nanoseconds(5_333_334), leeway: .microseconds(120))
        timer.resume()
    }

    func stop() {
        timer.cancel()
        audio.sync {} // Drain any active event before the host releases Input.
    }
}
