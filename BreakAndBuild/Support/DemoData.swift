#if DEBUG
import Foundation
import SwiftData

enum LaunchFlags {
    static var seedDemo: Bool { CommandLine.arguments.contains("-seedDemoData") }
    static var openFirstTracker: Bool { CommandLine.arguments.contains("-openFirstTracker") }
    static var openBuild: Bool { CommandLine.arguments.contains("-openBuildTracker") }
    static var showOnboarding: Bool { CommandLine.arguments.contains("-showOnboarding") }
    static var showPaywall: Bool { CommandLine.arguments.contains("-showPaywall") }
    static var showUrge: Bool { CommandLine.arguments.contains("-showUrge") }
    static var showReflection: Bool { CommandLine.arguments.contains("-showReflection") }
    static var openGrace: Bool { CommandLine.arguments.contains("-openGrace") }
    /// App Store captures: no milestone pop-ups, and demo data tuned to look lived-in.
    static var screenshotMode: Bool { CommandLine.arguments.contains("-screenshotMode") }
    /// Opens the detail screen scrolled to the trophy shelf.
    static var scrollToTrophies: Bool { CommandLine.arguments.contains("-scrollToTrophies") }
}

@MainActor
enum DemoData {
    static func seed(into context: ModelContext) {
        // Demo data implies a returning user — skip onboarding.
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")

        try? context.delete(model: CheckIn.self)
        try? context.delete(model: Slip.self)
        try? context.delete(model: Tracker.self)

        let day: TimeInterval = 86_400
        let now = Date.now
        let calendar = Calendar.current

        // Break tracker with slip history.
        let sugar = Tracker(name: "Sugar", iconName: "cube.fill", colorName: "pink", mode: .`break`,
                            lastOccurrence: now.addingTimeInterval(-60 * day), sortOrder: 0)
        context.insert(sugar)
        addRuns([9, 14, 18], to: sugar, details: [
            (15, "Routine", "😔", "Office birthday cake — didn't even think about it"),
            (16, "Stress", "😖", "Deadline week"),
            (15, "Social", "🙂", "Wedding weekend. Worth it, honestly."),
        ])
        sugar.whyText = "I don't want to feel controlled by cravings anymore — and I want my kids to see me choose better."
        // An earlier run once cleared a month — the trophy stays even though the
        // current run is shorter, demonstrating that trophies are permanent.
        sugar.bestMilestoneDays = 30

        // Build tracker, 4×/week: an older 3-week segment, a failed week, and a
        // live 4-week chain with this week in progress.
        let workout = Tracker(name: "Workout", iconName: "figure.run", colorName: "orange", mode: .build,
                              lastOccurrence: now.addingTimeInterval(-70 * day), sortOrder: 1)
        workout.weeklyTarget = 4
        context.insert(workout)
        seedWeeklyCheckIns(for: workout, target: 4, calendar: calendar, now: now)
        workout.recordSlip(trigger: "Tired", mood: "😔", note: "That week everything piled up",
                           at: now.addingTimeInterval(-33 * day), runLength: 3 * 7 * day)
        workout.whyText = "Strong body, clearer head. I want to be someone who shows up for himself."
        workout.urgesRidden = 3

        // Break tracker.
        let scrolling = Tracker(name: "Doomscrolling", iconName: "iphone", colorName: "indigo", mode: .`break`,
                                lastOccurrence: now.addingTimeInterval(-45 * day), sortOrder: 2)
        context.insert(scrolling)
        addRuns([5, 21, 9], to: scrolling, details: [
            (23, "Boredom", "😐", nil),
            (23, "Stress", "😔", "Bad news spiral at 1am"),
            (22, "Tired", "😐", nil),
        ])

        // Build tracker, daily: a clean 16-day streak, today still pending.
        let reading = Tracker(name: "Reading", iconName: "book.fill", colorName: "blue", mode: .build,
                              lastOccurrence: now.addingTimeInterval(-16 * day), sortOrder: 3)
        context.insert(reading)
        let todayStart = calendar.startOfDay(for: now)
        // Checked the last 16 days EXCEPT yesterday — a fresh single-day gap that a
        // grace token can save (offsets 2…17; offset 1 = yesterday, deliberately missing).
        // Screenshot mode instead shows a live 16-day streak (yesterday checked).
        for offset in (LaunchFlags.screenshotMode ? 1...16 : 2...17) {
            if let d = calendar.date(byAdding: .day, value: -offset, to: todayStart) {
                reading.addCheckIn(CheckIn(day: d))
            }
        }
        reading.whyText = "Trade the endless scroll for something that actually fills me up."
        reading.reconcileGrace()
        workout.reconcileGrace()

        try? context.save()
    }

    /// Weekly demo shape: weeks -8…-6 achieved (a completed 3-week segment),
    /// week -5 failed, weeks -4…-1 achieved (the live chain), and the current
    /// week partially done but always still winnable as of today.
    private static func seedWeeklyCheckIns(for tracker: Tracker, target: Int,
                                           calendar: Calendar, now: Date) {
        guard let currentWeek = calendar.dateInterval(of: .weekOfYear, for: now) else { return }
        let todayStart = calendar.startOfDay(for: now)

        func addCheckIn(weekOffset: Int, dayIndex: Int) {
            if let weekStart = calendar.date(byAdding: .weekOfYear, value: weekOffset, to: currentWeek.start),
               let d = calendar.date(byAdding: .day, value: dayIndex, to: weekStart) {
                tracker.addCheckIn(CheckIn(day: calendar.startOfDay(for: d)))
            }
        }

        for weekOffset in [-8, -7, -6] {
            for dayIndex in [0, 1, 3, 5] { addCheckIn(weekOffset: weekOffset, dayIndex: dayIndex) }
        }
        addCheckIn(weekOffset: -5, dayIndex: 2)
        for weekOffset in [-4, -3, -2, -1] {
            for dayIndex in [0, 1, 3, 5] { addCheckIn(weekOffset: weekOffset, dayIndex: dayIndex) }
        }

        // Enough early-week check-ins (all before today) that the target stays
        // reachable regardless of which weekday "today" lands on.
        let dayIndexOfToday = calendar.dateComponents([.day], from: currentWeek.start, to: todayStart).day ?? 0
        let checksThisWeek = min(dayIndexOfToday, max(2, dayIndexOfToday - (7 - target) + 1))
        for dayIndex in 0..<max(0, checksThisWeek) { addCheckIn(weekOffset: 0, dayIndex: dayIndex) }
    }

    private static func addRuns(_ runsInDays: [Double], to tracker: Tracker,
                                details: [(hour: Int, trigger: String?, mood: String?, note: String?)]) {
        let calendar = Calendar.current
        var cursor = tracker.trackingStart
        for (i, runDays) in runsInDays.enumerated() {
            var slipDate = cursor.addingTimeInterval(runDays * 86_400)
            let detail = i < details.count ? details[i] : (hour: 20, trigger: nil, mood: nil, note: nil)
            slipDate = calendar.date(bySettingHour: detail.hour, minute: 24, second: 0, of: slipDate) ?? slipDate
            let slip = Slip(date: slipDate, trigger: detail.trigger, mood: detail.mood, note: detail.note,
                            runLengthSeconds: slipDate.timeIntervalSince(cursor))
            tracker.addSlip(slip)
            cursor = slipDate
        }
        tracker.currentRunStart = cursor
    }

    static var previewContainer: ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: Tracker.self, Slip.self, CheckIn.self, configurations: config)
        seed(into: container.mainContext)
        return container
    }
}
#endif
