import Foundation

/// Streak state for a build tracker, derived entirely from check-in days.
/// Daily targets (7/week) count consecutive days; lower targets count
/// consecutive weeks that hit the target, with the current week staying
/// alive while the target is still mathematically reachable.
struct BuildStats {
    struct Segment {
        let units: Int
        let span: TimeInterval
    }

    let weeklyTarget: Int
    /// "day" or "week"
    let unitSingular: String
    let currentUnits: Int
    /// Wall-clock start of the live chain (for milestones); nil when no live chain.
    let currentChainStart: Date?
    /// Finished chains, oldest first.
    let completedSegments: [Segment]
    let checkedToday: Bool
    let thisWeekCount: Int
    /// Weekly targets only: false once this week can no longer hit the target.
    let currentWeekAlive: Bool

    var isDaily: Bool { weeklyTarget >= 7 }
    var unitPlural: String { unitSingular + "s" }
    func spokenUnits(_ n: Int) -> String { "\(n) \(n == 1 ? unitSingular : unitPlural)" }
    func compactUnits(_ n: Int) -> String { "\(n)\(unitSingular.prefix(1))" }

    var longestUnits: Int { max(currentUnits, completedSegments.map(\.units).max() ?? 0) }
    var restartCount: Int { completedSegments.count }
    var averageUnits: Int? {
        guard !completedSegments.isEmpty else { return nil }
        let total = completedSegments.map(\.units).reduce(0, +)
        return Int((Double(total) / Double(completedSegments.count)).rounded())
    }
    var isRecord: Bool {
        currentUnits > 0 && !completedSegments.isEmpty
            && currentUnits >= (completedSegments.map(\.units).max() ?? 0)
    }

    func currentSpan(asOf now: Date = .now) -> TimeInterval {
        currentChainStart.map { max(0, now.timeIntervalSince($0)) } ?? 0
    }

    var encouragement: String {
        if !isDaily && !currentWeekAlive {
            return "This week got away — next week is a fresh start."
        }
        if currentUnits == 0 && !checkedToday {
            return completedSegments.isEmpty
                ? "Day one is one tap away."
                : "Fresh start — today can be day one."
        }
        if isRecord { return "This is your longest streak ever." }
        if checkedToday { return "Showed up today. That's the whole game." }
        return isDaily ? "Check in today to keep it alive." : "Check in today to stay on pace."
    }
}

enum StreakEngine {

    static func stats(for tracker: Tracker, asOf now: Date = .now,
                      calendar: Calendar = .current) -> BuildStats {
        stats(checkedDays: tracker.effectiveCheckedDays(calendar: calendar),
              weeklyTarget: tracker.weeklyTarget, asOf: now, calendar: calendar)
    }

    /// For a daily build tracker: yesterday's date if it's a single missing day that
    /// just broke an otherwise-live chain — the one gap a grace token can bridge.
    /// Returns nil when the streak is intact, the gap is larger than one day, or grace
    /// doesn't apply. (Weekly targets and break trackers never qualify.)
    static func recoverableMissDay(for tracker: Tracker, asOf now: Date = .now,
                                   calendar: Calendar = .current) -> Date? {
        guard tracker.supportsGrace else { return nil }
        let today = calendar.startOfDay(for: now)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
              let dayBefore = calendar.date(byAdding: .day, value: -2, to: today) else { return nil }
        let effective = tracker.effectiveCheckedDays(calendar: calendar)
        // Offer only when yesterday is the lone missing day after a real chain.
        guard !effective.contains(yesterday), effective.contains(dayBefore) else { return nil }
        return yesterday
    }

    static func stats(checkedDays: Set<Date>, weeklyTarget: Int, asOf now: Date = .now,
                      calendar: Calendar = .current) -> BuildStats {
        let today = calendar.startOfDay(for: now)
        let checkedToday = checkedDays.contains(today)
        let week = calendar.dateInterval(of: .weekOfYear, for: today)
        let thisWeekCount = week.map { w in
            checkedDays.filter { $0 >= w.start && $0 < w.end }.count
        } ?? 0

        if weeklyTarget >= 7 {
            return dailyStats(checkedDays: checkedDays, today: today,
                              checkedToday: checkedToday, thisWeekCount: thisWeekCount,
                              calendar: calendar)
        }
        return weeklyStats(checkedDays: checkedDays, target: max(1, weeklyTarget), today: today,
                           checkedToday: checkedToday, thisWeekCount: thisWeekCount,
                           calendar: calendar)
    }

    // MARK: - Daily (target = 7): consecutive checked days

    private static func dailyStats(checkedDays: Set<Date>, today: Date, checkedToday: Bool,
                                   thisWeekCount: Int, calendar: Calendar) -> BuildStats {
        let groups = consecutiveGroups(of: checkedDays.sorted(), stepUnit: .day, calendar: calendar)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else {
            return BuildStats(weeklyTarget: 7, unitSingular: "day", currentUnits: 0,
                              currentChainStart: nil, completedSegments: [],
                              checkedToday: checkedToday, thisWeekCount: thisWeekCount,
                              currentWeekAlive: true)
        }

        var currentUnits = 0
        var chainStart: Date?
        var completed: [BuildStats.Segment] = []

        for (index, group) in groups.enumerated() {
            // The last group is alive if it reaches yesterday or today —
            // an unchecked today is merely pending, not a break.
            let isLive = index == groups.count - 1 && (group.last ?? .distantPast) >= yesterday
            if isLive {
                currentUnits = group.count
                chainStart = group.first
            } else {
                completed.append(.init(units: group.count, span: Double(group.count) * 86_400))
            }
        }

        return BuildStats(weeklyTarget: 7, unitSingular: "day", currentUnits: currentUnits,
                          currentChainStart: chainStart, completedSegments: completed,
                          checkedToday: checkedToday, thisWeekCount: thisWeekCount,
                          currentWeekAlive: true)
    }

    // MARK: - Weekly (target < 7): consecutive weeks hitting the target

    private static func weeklyStats(checkedDays: Set<Date>, target: Int, today: Date,
                                    checkedToday: Bool, thisWeekCount: Int,
                                    calendar: Calendar) -> BuildStats {
        func result(units: Int, start: Date?, completed: [BuildStats.Segment], alive: Bool) -> BuildStats {
            BuildStats(weeklyTarget: target, unitSingular: "week", currentUnits: units,
                       currentChainStart: start, completedSegments: completed,
                       checkedToday: checkedToday, thisWeekCount: thisWeekCount,
                       currentWeekAlive: alive)
        }

        guard let currentWeek = calendar.dateInterval(of: .weekOfYear, for: today) else {
            return result(units: 0, start: nil, completed: [], alive: true)
        }

        // Check-ins per week, keyed by week start.
        var weekCounts: [Date: Int] = [:]
        for day in checkedDays {
            if let start = calendar.dateInterval(of: .weekOfYear, for: day)?.start {
                weekCounts[start, default: 0] += 1
            }
        }

        // Unchecked days from today through the end of the week — the room left to hit the target.
        var unusedRemaining = 0
        var cursor = today
        while cursor < currentWeek.end {
            if !checkedDays.contains(cursor) { unusedRemaining += 1 }
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        let currentAchieved = thisWeekCount >= target
        let currentAlive = currentAchieved || thisWeekCount + unusedRemaining >= target

        // Consecutive achieved weeks ending just before the current week.
        var achievedBack = 0
        var walker = calendar.date(byAdding: .weekOfYear, value: -1, to: currentWeek.start)
        while let w = walker, (weekCounts[w] ?? 0) >= target {
            achievedBack += 1
            walker = calendar.date(byAdding: .weekOfYear, value: -1, to: w)
        }

        var currentUnits = 0
        var chainStart: Date?
        if currentAlive {
            currentUnits = achievedBack + (currentAchieved ? 1 : 0)
            if achievedBack > 0 {
                chainStart = calendar.date(byAdding: .weekOfYear, value: -achievedBack, to: currentWeek.start)
            } else {
                // Chain so far lives only in this week; anchor at its first check-in.
                chainStart = checkedDays.filter { $0 >= currentWeek.start && $0 < currentWeek.end }.min()
            }
        }

        // Completed segments: consecutive achieved-week groups before the current
        // week, excluding the group feeding the live chain.
        let achievedWeekStarts = weekCounts
            .filter { $0.value >= target && $0.key < currentWeek.start }
            .keys.sorted()
        let groups = consecutiveGroups(of: achievedWeekStarts, stepUnit: .weekOfYear, calendar: calendar)
        var completed: [BuildStats.Segment] = []
        for group in groups {
            let feedsLiveChain = currentAlive && achievedBack > 0
                && calendar.date(byAdding: .weekOfYear, value: 1, to: group.last ?? .distantPast) == currentWeek.start
            if feedsLiveChain { continue }
            completed.append(.init(units: group.count, span: Double(group.count) * 7 * 86_400))
        }

        return result(units: currentUnits, start: chainStart, completed: completed, alive: currentAlive)
    }

    /// Groups sorted dates into runs where each element is exactly one `stepUnit`
    /// after the previous.
    private static func consecutiveGroups(of sorted: [Date], stepUnit: Calendar.Component,
                                          calendar: Calendar) -> [[Date]] {
        var groups: [[Date]] = []
        for date in sorted {
            if let last = groups.last?.last,
               calendar.date(byAdding: stepUnit, value: 1, to: last) == date {
                groups[groups.count - 1].append(date)
            } else {
                groups.append([date])
            }
        }
        return groups
    }
}
