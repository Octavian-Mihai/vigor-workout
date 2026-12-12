import Foundation
import os

/// Records how long each step of app start takes, measured from the moment iOS created the process.
/// Shown in Settings > Launch timing, and written to the unified log (subsystem "Vigor", category "launch").
/// "app init" is the time iOS spent loading the app before any VIGOR code ran.
enum LaunchMetrics {
    private static let logger = Logger(subsystem: "Vigor", category: "launch")
    static let storageKey = "launchMetrics.lastLaunch"
    private static let lock = NSLock()
    nonisolated(unsafe) private static var marks: [(name: String, ms: Int)] = []

    private static let processStart: Date? = {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&mib, 4, &info, &size, nil, 0) == 0 else { return nil }
        let start = info.kp_proc.p_un.__p_starttime
        return Date(timeIntervalSince1970: TimeInterval(start.tv_sec) + TimeInterval(start.tv_usec) / 1_000_000)
    }()

    /// Records a step once; later calls with the same name are ignored.
    @discardableResult
    static func mark(_ name: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard !marks.contains(where: { $0.name == name }) else { return false }
        let ms = Int(((processStart.map { Date().timeIntervalSince($0) }) ?? 0) * 1000)
        marks.append((name, ms))
        logger.info("\(name, privacy: .public): \(ms) ms")
        UserDefaults.standard.set(marks.map { "\($0.name)|\($0.ms)" }, forKey: storageKey)
        return true
    }

    /// Lines of "name", milliseconds since launch, for the Settings screen.
    static func saved() -> [(name: String, ms: Int)] {
        (UserDefaults.standard.stringArray(forKey: storageKey) ?? []).compactMap { line in
            let parts = line.split(separator: "|", maxSplits: 1).map(String.init)
            guard parts.count == 2, let ms = Int(parts[1]) else { return nil }
            return (parts[0], ms)
        }
    }
}
