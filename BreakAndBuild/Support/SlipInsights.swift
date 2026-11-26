import Foundation

struct SlipInsight: Identifiable {
    enum Kind {
        case pattern, trigger, trend
    }

    let kind: Kind
    let icon: String
    let text: String
    /// Set on pattern insights so reminders can target the risky window.
    var riskWeekday: Int? = nil
    var riskBucket: SlipInsights.TimeBucket? = nil

    var id: String { text }
}

/// Pure pattern analysis over a tracker's break history, computed on-device.
/// Wording follows the tracker's mode (slips vs misses, runs vs streaks).
/// Insights only fire once there's enough data to say something honest —
/// never off a single bad day — and always show their counts.
enum SlipInsights {

    static let minimumSlips = 3

    static func compute(for tracker: Tracker, calendar: Calendar = .current) -> [SlipInsight] {
        var results: [SlipInsight] = []
        let mode = tracker.mode
        let slips = tracker.allSlips.sorted { $0.date < $1.date }

        if slips.count >= minimumSlips {
            if let pattern = patternInsight(slips: slips, mode: mode, calendar: calendar) {
                results.append(pattern)
            }
            if let trigger = triggerInsight(slips: slips, mode: mode) {
                results.append(trigger)
            }
        }
        if let trend = trendInsight(runs: slips.map(\.runLengthSeconds), mode: mode) {
            results.append(trend)
        }
        return Array(results.prefix(3))
    }

    // MARK: - Day and time clustering

    enum TimeBucket: CaseIterable {
        case morning, afternoon, evening, lateNight

        /// When a pattern-based nudge should land: just before the window opens.
        var nudgeHour: Int {
            switch self {
            case .morning: 8
            case .afternoon: 12
            case .evening: 17
            case .lateNight: 21
            }
        }

        static func containing(hour: Int) -> TimeBucket {
            switch hour {
            case 5..<12: .morning
            case 12..<17: .afternoon
            case 17..<22: .evening
            default: .lateNight
            }
        }

        var phrase: String {
            switch self {
            case .morning: "in the morning"
            case .afternoon: "in the afternoon"
            case .evening: "in the evening"
            case .lateNight: "late at night"
            }
        }

        var plural: String {
            switch self {
            case .morning: "mornings"
            case .afternoon: "afternoons"
            case .evening: "evenings"
            case .lateNight: "late nights"
            }
        }

        var icon: String {
            switch self {
            case .morning: "sunrise.fill"
            case .afternoon: "sun.max.fill"
            case .evening: "sunset.fill"
            case .lateNight: "moon.zzz.fill"
            }
        }
    }

    private static func patternInsight(slips: [Slip], mode: TrackerMode, calendar: Calendar) -> SlipInsight? {
        let total = slips.count
        let noun = mode.breakNounPlural
        let occurrences = slips.map { slip in
            (weekday: calendar.component(.weekday, from: slip.date),
             bucket: TimeBucket.containing(hour: calendar.component(.hour, from: slip.date)))
        }

        // Most specific first: same weekday AND same time of day.
        var cells: [String: (count: Int, weekday: Int, bucket: TimeBucket)] = [:]
        for entry in occurrences {
            cells["\(entry.weekday)-\(entry.bucket)", default: (0, entry.weekday, entry.bucket)].count += 1
        }
        if let best = cells.values.max(by: { $0.count < $1.count }),
           best.count >= 2, Double(best.count) / Double(total) >= 0.4 {
            let day = dayName(best.weekday, calendar: calendar)
            return SlipInsight(
                kind: .pattern, icon: "calendar.badge.clock",
                text: "\(best.count) of your \(total) \(noun) happened on \(day) \(best.bucket.plural).",
                riskWeekday: best.weekday, riskBucket: best.bucket
            )
        }

        // Weekday alone.
        var days: [Int: Int] = [:]
        for entry in occurrences { days[entry.weekday, default: 0] += 1 }
        if let best = days.max(by: { $0.value < $1.value }),
           best.value >= 2, Double(best.value) / Double(total) >= 0.5 {
            let day = dayName(best.key, calendar: calendar)
            return SlipInsight(
                kind: .pattern, icon: "calendar",
                text: "\(day)s are your hardest day — \(best.value) of \(total) \(noun).",
                riskWeekday: best.key
            )
        }

        // Time of day alone.
        var buckets: [TimeBucket: Int] = [:]
        for entry in occurrences { buckets[entry.bucket, default: 0] += 1 }
        if let best = buckets.max(by: { $0.value < $1.value }),
           best.value >= 2, Double(best.value) / Double(total) >= 0.5 {
            return SlipInsight(
                kind: .pattern, icon: best.key.icon,
                text: "Most of your \(noun) come \(best.key.phrase) — \(best.value) of \(total).",
                riskBucket: best.key
            )
        }
        return nil
    }

    private static func dayName(_ weekday: Int, calendar: Calendar) -> String {
        let symbols = calendar.weekdaySymbols
        return symbols[(weekday - 1) % symbols.count]
    }

    // MARK: - Triggers

    private static func triggerInsight(slips: [Slip], mode: TrackerMode) -> SlipInsight? {
        let tagged = slips.compactMap(\.trigger)
        guard tagged.count >= 3 else { return nil }

        var counts: [String: Int] = [:]
        for trigger in tagged { counts[trigger, default: 0] += 1 }

        guard let best = counts.max(by: { $0.value < $1.value }),
              best.value >= 2, Double(best.value) / Double(tagged.count) >= 0.4 else { return nil }

        let noun = mode.breakNounPlural
        let denominator = tagged.count == slips.count
            ? "your \(slips.count) \(noun)"
            : "the \(tagged.count) \(noun) you tagged"
        let verb = mode == .`break` ? "set off" : "got in the way of"
        return SlipInsight(
            kind: .trigger, icon: triggerIcon(best.key),
            text: "\(best.key) \(verb) \(best.value) of \(denominator)."
        )
    }

    private static func triggerIcon(_ trigger: String) -> String {
        switch trigger {
        case "Stress": "bolt.fill"
        case "Boredom": "zzz"
        case "Social": "person.2.fill"
        case "Craving": "flame.fill"
        case "Routine": "repeat"
        case "Celebration": "party.popper.fill"
        case "Tired": "moon.fill"
        default: "tag.fill"
        }
    }

    // MARK: - Run-length trend

    private static func trendInsight(runs: [TimeInterval], mode: TrackerMode) -> SlipInsight? {
        guard runs.count >= 3 else { return nil }

        let split = runs.count / 2
        let earlier = runs.prefix(split)
        let recent = runs.suffix(runs.count - split)
        let earlierAverage = earlier.reduce(0, +) / Double(earlier.count)
        let recentAverage = recent.reduce(0, +) / Double(recent.count)
        guard earlierAverage > 0 else { return nil }

        let ratio = recentAverage / earlierAverage
        if ratio >= 1.5 {
            let lead = mode == .`break` ? "Your runs are growing" : "Your streaks are getting longer"
            return SlipInsight(
                kind: .trend, icon: "chart.line.uptrend.xyaxis",
                text: "\(lead) — recently averaging \(RunFormat.spoken(recentAverage)), up from \(RunFormat.spoken(earlierAverage))."
            )
        }
        if ratio <= 0.6, let record = runs.max() {
            let lead = mode == .`break` ? "Recent runs have been shorter" : "Recent streaks have been shorter"
            return SlipInsight(
                kind: .trend, icon: "arrow.uturn.up",
                text: "\(lead) — your \(RunFormat.spoken(record)) record proves what you can do."
            )
        }
        return nil
    }
}
