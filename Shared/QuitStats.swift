import Foundation

/// Pure metrics for one tracker. Everything here survives a reset — that's the product.
struct TrackerStats {
    let currentRun: TimeInterval
    /// Completed run lengths, oldest first.
    let completedRuns: [TimeInterval]

    static func of(_ tracker: Tracker, asOf now: Date = .now) -> TrackerStats {
        let runs = tracker.allSlips.sorted { $0.date < $1.date }.map(\.runLengthSeconds)
        return TrackerStats(currentRun: max(0, now.timeIntervalSince(tracker.currentRunStart)), completedRuns: runs)
    }

    var resetCount: Int { completedRuns.count }
    var longestRun: TimeInterval { max(currentRun, completedRuns.max() ?? 0) }
    var isRecordRun: Bool { resetCount > 0 && currentRun >= (completedRuns.max() ?? 0) }
    var averageGap: TimeInterval? {
        completedRuns.isEmpty ? nil : completedRuns.reduce(0, +) / Double(completedRuns.count)
    }
    var isAboveAverage: Bool { averageGap.map { currentRun > $0 } ?? false }

    /// Up to the last five completed runs plus the current one — the trend the user sees.
    var trend: [(length: TimeInterval, isCurrent: Bool)] {
        completedRuns.suffix(5).map { ($0, false) } + [(currentRun, true)]
    }

    func encouragement(mode: TrackerMode) -> String {
        if resetCount == 0 {
            if mode == .`break` {
                return currentRun < 86_400 ? "Fresh start. Every hour counts." : "Clean run since day one. Keep going."
            }
            return currentRun < 86_400 ? "Day one. Show up again tomorrow." : "Every day of this streak counts. Keep going."
        }
        if isRecordRun {
            return mode == .`break` ? "This is your longest run ever." : "This is your longest streak ever."
        }
        if isAboveAverage {
            return mode == .`break` ? "You're past your average gap — the record is in reach."
                                 : "You're past your average streak — the record is in reach."
        }
        return "Your longest \(mode.runNoun) — \(RunFormat.spoken(longestRun)) — still stands."
    }
}

enum RunFormat {
    static func days(_ t: TimeInterval) -> Int { Int(t / 86_400) }

    /// Primary counter value and unit, e.g. ("23", "days") or ("16", "hours").
    static func primary(_ t: TimeInterval) -> (value: String, unit: String) {
        if t >= 86_400 {
            let d = days(t)
            return ("\(d)", d == 1 ? "day" : "days")
        }
        if t >= 3_600 {
            let h = Int(t / 3_600)
            return ("\(h)", h == 1 ? "hour" : "hours")
        }
        let m = max(0, Int(t / 60))
        return ("\(m)", m == 1 ? "minute" : "minutes")
    }

    static func compact(_ t: TimeInterval) -> String {
        let p = primary(t)
        return p.value + String(p.unit.prefix(1))
    }

    static func spoken(_ t: TimeInterval) -> String {
        let p = primary(t)
        return "\(p.value) \(p.unit)"
    }
}
