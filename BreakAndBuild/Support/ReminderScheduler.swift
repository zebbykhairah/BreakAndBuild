import Foundation
import SwiftData
import UserNotifications

/// Schedules every notification the app sends. All local, all opt-in, and the
/// full pending set is rebuilt after any data change so it never goes stale.
@MainActor
enum ReminderScheduler {
    static let milestonesKey = "reminders.milestones"
    static let nudgesKey = "reminders.nudges"
    static let dailyWinKey = "reminders.dailyWin"

    static var milestonesEnabled: Bool { UserDefaults.standard.bool(forKey: milestonesKey) }
    static var nudgesEnabled: Bool { UserDefaults.standard.bool(forKey: nudgesKey) }
    static var dailyWinEnabled: Bool { UserDefaults.standard.bool(forKey: dailyWinKey) }

    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        case .denied:
            return false
        default:
            return true
        }
    }

    static func reschedule(context: ModelContext) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard milestonesEnabled || nudgesEnabled || dailyWinEnabled else { return }

        if dailyWinEnabled { scheduleDailyWin(center: center) }

        let trackers = (try? context.fetch(FetchDescriptor<Tracker>())) ?? []
        for tracker in trackers {
            if milestonesEnabled { scheduleMilestones(for: tracker, center: center) }
            if nudgesEnabled { scheduleRiskNudge(for: tracker, center: center) }
        }
    }

    /// One warm evening nudge (8 pm) inviting the daily win tap — the beat that
    /// gives passive break counters a reason to open the app every day.
    private static func scheduleDailyWin(center: UNUserNotificationCenter) {
        var components = DateComponents()
        components.hour = 20
        components.minute = 0

        let content = UNMutableNotificationContent()
        content.title = "Still standing?"
        content.body = "Take 30 seconds to bank today's win."
        content.sound = .default

        center.add(UNNotificationRequest(
            identifier: "dailyWin",
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        ))
    }

    private static func scheduleMilestones(for tracker: Tracker, center: UNUserNotificationCenter) {
        let chainStart: Date
        let run: TimeInterval
        if tracker.mode == .build {
            let stats = StreakEngine.stats(for: tracker)
            guard let start = stats.currentChainStart else { return }
            chainStart = start
            run = stats.currentSpan()
        } else {
            chainStart = tracker.currentRunStart
            run = TrackerStats.of(tracker).currentRun
        }
        for milestone in Milestone.ladder.filter({ $0.seconds > run }).prefix(3) {
            let fireDate = politeDate(chainStart.addingTimeInterval(milestone.seconds))
            guard fireDate > .now else { continue }

            let content = UNMutableNotificationContent()
            content.title = "\(tracker.name): \(milestone.title) 🎉"
            content.body = milestone.flourish
            content.sound = .default

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute], from: fireDate
            )
            center.add(UNNotificationRequest(
                identifier: "milestone-\(milestone.days)-\(UUID().uuidString)",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            ))
        }
    }

    private static func scheduleRiskNudge(for tracker: Tracker, center: UNUserNotificationCenter) {
        let insights = SlipInsights.compute(for: tracker)
        guard let risk = insights.first(where: { $0.riskWeekday != nil }),
              let weekday = risk.riskWeekday else { return }

        var components = DateComponents()
        components.weekday = weekday
        components.hour = risk.riskBucket?.nudgeHour ?? 17
        components.minute = 0

        let tail = tracker.mode == .`break`
            ? " A little extra care today goes a long way."
            : " A good day to show up anyway."
        let content = UNMutableNotificationContent()
        content.title = "\(tracker.name): gentle heads-up"
        content.body = risk.text + tail
        content.sound = .default

        center.add(UNNotificationRequest(
            identifier: "nudge-\(UUID().uuidString)",
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        ))
    }

    /// Quiet hours: nothing lands before 9 am or after 9 pm — late milestones
    /// slide to the next morning (late is fine for a celebration; early is not).
    private static func politeDate(_ date: Date) -> Date {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        if hour < 9 {
            return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: date) ?? date
        }
        if hour >= 21 {
            let nextDay = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: nextDay) ?? date
        }
        return date
    }
}
