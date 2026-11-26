import Foundation
import SwiftData

/// A tracker is either a habit you're breaking (`.break`) or one you're building
/// (`.build`). The counting engine is identical for both — only the framing flips.
enum TrackerMode: String, Codable, CaseIterable, Identifiable {
    case `break`, build
    var id: String { rawValue }
}

@Model
final class Tracker {
    var name: String = ""
    var iconName: String = "leaf.fill"
    var colorName: String = "teal"
    /// Persisted mode; use `mode` to read/write as a `TrackerMode`.
    var modeRaw: String = TrackerMode.`break`.rawValue
    /// When the whole journey began — the user's original start/quit moment.
    var trackingStart: Date = Date.now
    /// Start of the current clean run/streak; equals `trackingStart` until the first break.
    var currentRunStart: Date = Date.now
    var createdAt: Date = Date.now
    var sortOrder: Int = 0
    /// Highest milestone (in days) already celebrated for the current run.
    var lastCelebratedMilestoneDays: Int = 0
    /// Highest milestone (in days) EVER reached — the trophy shelf's permanent
    /// record. Unlike `lastCelebratedMilestoneDays`, this is never reset on a slip.
    var bestMilestoneDays: Int = 0
    /// Build mode only: how many check-in days per week keep the streak alive.
    /// 7 = every day; anything lower switches the streak to weeks achieved.
    var weeklyTarget: Int = 7
    /// The Momentum (paid): the user's deeper reason, resurfaced at hard moments.
    var whyText: String = ""
    /// The Momentum (paid): urges ridden out without slipping.
    var urgesRidden: Int = 0
    /// Grace (daily build trackers only): earned streak-protection tokens. Never
    /// applies to break trackers — a "free pass" on quitting could rationalize a relapse.
    var graceBalance: Int = 0
    /// Lifetime grace tokens granted, so earning is idempotent across reconciles.
    var graceGranted: Int = 0
    /// Day-starts that a spent grace token protects — treated as check-ins.
    var gracedDays: [Date] = []

    // CloudKit requires every relationship to be optional, so these are `[T]?`.
    // Read through `allSlips` / `allCheckIns`; add through `addSlip` / `addCheckIn`.
    @Relationship(deleteRule: .cascade, inverse: \Slip.tracker)
    var slips: [Slip]? = []

    @Relationship(deleteRule: .cascade, inverse: \CheckIn.tracker)
    var checkIns: [CheckIn]? = []

    var allSlips: [Slip] { slips ?? [] }
    var allCheckIns: [CheckIn] { checkIns ?? [] }

    func addSlip(_ slip: Slip) { slips = allSlips + [slip] }
    func addCheckIn(_ checkIn: CheckIn) { checkIns = allCheckIns + [checkIn] }

    var mode: TrackerMode {
        get { TrackerMode(rawValue: modeRaw) ?? .`break` }
        set { modeRaw = newValue.rawValue }
    }

    init(name: String, iconName: String, colorName: String, mode: TrackerMode = .`break`,
         lastOccurrence: Date = .now, sortOrder: Int = 0) {
        self.name = name
        self.iconName = iconName
        self.colorName = colorName
        self.modeRaw = mode.rawValue
        self.trackingStart = lastOccurrence
        self.currentRunStart = lastOccurrence
        self.createdAt = .now
        self.sortOrder = sortOrder
    }

    /// Ends the current run/streak: records the break with its context and restarts the clock.
    /// Build trackers pass `runLength` explicitly (their streak comes from check-ins,
    /// not from `currentRunStart`).
    @discardableResult
    func recordSlip(trigger: String?, mood: String?, note: String?, at date: Date = .now,
                    runLength: TimeInterval? = nil) -> Slip {
        let length = runLength ?? max(0, date.timeIntervalSince(currentRunStart))
        let slip = Slip(date: date, trigger: trigger, mood: mood, note: note, runLengthSeconds: length)
        addSlip(slip)
        currentRunStart = date
        lastCelebratedMilestoneDays = 0
        return slip
    }

    /// Day-starts of every check-in, the input to `StreakEngine`.
    func checkedDays(calendar: Calendar = .current) -> Set<Date> {
        Set(allCheckIns.map { calendar.startOfDay(for: $0.day) })
    }

    var isCheckedToday: Bool {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return allCheckIns.contains { calendar.startOfDay(for: $0.day) == today }
    }

    /// Adds or removes today's check-in. Returns true if the day is now checked.
    @discardableResult
    func toggleCheckInToday(calendar: Calendar = .current) -> Bool {
        let today = calendar.startOfDay(for: .now)
        if let existing = allCheckIns.first(where: { calendar.startOfDay(for: $0.day) == today }) {
            checkIns?.removeAll { $0 === existing }
            existing.modelContext?.delete(existing)
            return false
        }
        addCheckIn(CheckIn(day: today))
        return true
    }

    // MARK: - Grace (daily build trackers only)

    /// Only daily build trackers earn/use grace — weekly targets already forgive
    /// rest days, and break trackers must never get a sanctioned lapse.
    var supportsGrace: Bool { mode == .build && weeklyTarget >= 7 }

    /// Check-ins including days protected by a spent token — the input to StreakEngine.
    func effectiveCheckedDays(calendar: Calendar = .current) -> Set<Date> {
        checkedDays(calendar: calendar).union(gracedDays.map { calendar.startOfDay(for: $0) })
    }

    /// Earn one token per 7 check-ins (an "objective": a week of showing up).
    /// Idempotent — `graceGranted` guards against re-granting, and undoing a
    /// check-in never claws a token back. Capped so they stay scarce.
    func reconcileGrace() {
        guard supportsGrace else { return }
        let earned = allCheckIns.count / 7
        if earned > graceGranted {
            graceBalance = min(3, graceBalance + (earned - graceGranted))
            graceGranted = earned
        }
    }

    /// Spends a token to protect `day`. Returns true on success.
    @discardableResult
    func spendGrace(on day: Date, calendar: Calendar = .current) -> Bool {
        let start = calendar.startOfDay(for: day)
        guard graceBalance > 0, !gracedDays.contains(where: { calendar.startOfDay(for: $0) == start }) else {
            return false
        }
        gracedDays.append(start)
        graceBalance -= 1
        return true
    }
}

/// One "I showed up" for one calendar day of a build tracker.
@Model
final class CheckIn {
    var day: Date = Date.now
    var tracker: Tracker?

    init(day: Date = .now) {
        self.day = day
    }
}

@Model
final class Slip {
    var date: Date = Date.now
    var trigger: String?
    var mood: String?
    var note: String?
    /// Length of the run/streak this break ended, captured at the moment of reset.
    var runLengthSeconds: Double = 0
    var tracker: Tracker?

    init(date: Date = .now, trigger: String? = nil, mood: String? = nil, note: String? = nil, runLengthSeconds: Double = 0) {
        self.date = date
        self.trigger = trigger
        self.mood = mood
        self.note = note
        self.runLengthSeconds = runLengthSeconds
    }
}
