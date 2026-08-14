import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Generates a short, warm "Momentum reflection" for a tracker. When Apple
/// Intelligence is available it uses Apple's on-device Foundation Models — nothing
/// leaves the phone — and everywhere else it falls back to a locally composed
/// reflection built from the same facts. Both paths are fully private.
enum InsightCoach {

    /// Whether on-device generation is available on this device right now.
    static var appleIntelligenceAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    @MainActor
    static func reflection(for tracker: Tracker) async -> String {
        let facts = factSheet(for: tracker)

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability {
                do {
                    let session = LanguageModelSession(instructions: coachInstructions)
                    let response = try await session.respond(to: prompt(for: facts))
                    let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !text.isEmpty { return text }
                } catch {
                    // Fall through to the local reflection.
                }
            }
        }
        #endif

        return localReflection(for: tracker)
    }

    // MARK: - Prompt

    private static let coachInstructions = """
    You are a warm, encouraging habit coach inside an app called Break & Build.
    Speak in the second person, plainly and kindly — never clinical, never shaming.
    Use ONLY the facts provided; never invent numbers, events, or details.
    Do NOT greet, introduce yourself, or use exclamation marks. Reply with at most
    three short sentences (about 45 words total): acknowledge their progress, reflect
    one honest pattern, and offer one small, doable next step. Plain prose only —
    no lists, no headings, no emoji.
    """

    private static func prompt(for facts: String) -> String {
        "Here is what I know about this person's habit journey:\n\(facts)\n\nWrite their reflection now."
    }

    @MainActor
    private static func factSheet(for tracker: Tracker) -> String {
        var lines: [String] = []
        let name = tracker.name

        if tracker.mode == .build {
            let s = StreakEngine.stats(for: tracker)
            let goal = s.isDaily ? "every day" : "\(tracker.weeklyTarget) days a week"
            lines.append("They are BUILDING the habit \"\(name)\" (goal: \(goal)).")
            lines.append("Current streak: \(s.spokenUnits(s.currentUnits)); longest ever: \(s.spokenUnits(s.longestUnits)); restarts: \(s.restartCount).")
            if !s.isDaily { lines.append("This week they have \(s.thisWeekCount) of \(tracker.weeklyTarget) check-ins.") }
        } else {
            let s = TrackerStats.of(tracker)
            lines.append("They are BREAKING (quitting) the habit \"\(name)\".")
            lines.append("Current run: \(RunFormat.spoken(s.currentRun)); longest ever: \(RunFormat.spoken(s.longestRun)); slips so far: \(s.resetCount).")
        }

        if let top = SlipInsights.compute(for: tracker).first {
            lines.append("A pattern in their data: \(top.text)")
        }
        if !tracker.whyText.isEmpty {
            lines.append("Their stated reason for doing this (their \"why\"): \(tracker.whyText)")
        }
        if tracker.urgesRidden > 0 {
            lines.append("They have ridden out \(tracker.urgesRidden) urge\(tracker.urgesRidden == 1 ? "" : "s") without slipping.")
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Local fallback

    @MainActor
    private static func localReflection(for tracker: Tracker) -> String {
        var parts: [String] = []
        let name = tracker.name.lowercased()

        if tracker.mode == .build {
            let s = StreakEngine.stats(for: tracker)
            parts.append("You're \(s.spokenUnits(s.currentUnits)) into \(name), and that didn't happen by accident.")
            if s.longestUnits > s.currentUnits {
                parts.append("Your record is \(s.spokenUnits(s.longestUnits)) — proof you can go further than today.")
            }
        } else {
            let s = TrackerStats.of(tracker)
            parts.append("You're at \(RunFormat.spoken(s.currentRun)) without \(name) — real progress, whatever today feels like.")
            if s.resetCount > 0 {
                parts.append("You've reset before and come back; that isn't failing, it's practicing.")
            }
        }

        if let top = SlipInsights.compute(for: tracker).first(where: { $0.kind != .trend }) {
            parts.append("Worth noticing: \(top.text)")
        }
        if !tracker.whyText.isEmpty {
            parts.append("And your reason still holds — \u{201C}\(tracker.whyText)\u{201D}.")
        }
        parts.append(tracker.mode == .build
            ? "Small next step: guard tomorrow's check-in before the day fills up."
            : "Small next step: next time the urge comes, ride it out for ten minutes before you decide.")

        return parts.joined(separator: " ")
    }
}
