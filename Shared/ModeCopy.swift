import Foundation

/// Every string that differs between a break tracker and a build tracker,
/// in one place. The break event is a *slip* when breaking a habit and a
/// *missed day* when building one; the unbroken stretch is a *run* vs a *streak*.
/// Comparisons test `.build` so the reserved word `break` never needs backticks.
extension TrackerMode {
    // Core nouns
    var breakNoun: String { self == .build ? "miss" : "slip" }
    var breakNounPlural: String { self == .build ? "misses" : "slips" }
    var runNoun: String { self == .build ? "streak" : "run" }
    var runNounPlural: String { self == .build ? "streaks" : "runs" }
    var resetNoun: String { self == .build ? "restart" : "reset" }

    // Add flow
    var addModeLabel: String { self == .build ? "Build a habit" : "Break a habit" }
    var addNamePrompt: String { self == .build ? "What are you building?" : "What are you leaving behind?" }
    var suggestionFooter: String {
        self == .build ? "Pick something to build, or write your own."
                       : "Pick something to leave behind, or write your own."
    }
    var startDateLabel: String { self == .build ? "When did you start?" : "Last time it happened" }
    var startDateFooter: String {
        self == .build ? "Your streak starts here. Backdate it if you began a while ago."
                       : "Your clock starts here. Backdate it if it's been a while."
    }

    // Hero counter sub-line, e.g. "days since sugar" / "days of reading"
    func heroSubline(unit: String, name: String) -> String {
        self == .build ? "\(unit) of \(name.lowercased())" : "\(unit) since \(name.lowercased())"
    }

    // Reset button + capture sheet
    var resetButtonLabel: String { self == .build ? "I missed a day" : "I slipped" }
    var resetButtonCaption: String {
        self == .build ? "Missing a day restarts the streak — everything you've built stays on the board."
                       : "Logging a slip restarts the clock — everything you've built stays on the board."
    }
    var captureSubtitle: String {
        self == .build ? "Log it, learn from it, restart the streak. Nothing you've built disappears."
                       : "Log it, learn from it, restart the clock. Nothing you've built disappears."
    }
    var captureTriggerPrompt: String { self == .build ? "What got in the way?" : "What set it off?" }
    var captureNotePlaceholder: String {
        self == .build ? "e.g. worked late, ran out of time" : "e.g. office birthday cake got me"
    }
    var captureConfirmLabel: String { self == .build ? "Log miss & restart streak" : "Log slip & restart clock" }

    // Trophy shelf
    var trophyPermanenceLine: String {
        self == .build ? "Missing a day restarts the streak — never the shelf."
                       : "A slip restarts the clock — never the shelf."
    }

    // Afterglow (post-reset)
    var afterglowTitle: String { self == .build ? "Streak reset — not erased." : "Clock restarted." }
    func afterglowLead(ended: String) -> String {
        self == .build ? "That streak reached \(ended). It's on the board now — every day of it counted."
                       : "That run lasted \(ended). It's on the board now — data, not defeat."
    }
    func comebackLine(longest: String, wasRecord: Bool) -> String {
        if wasRecord {
            return self == .build ? "That was your longest streak yet — the bar just moved up."
                                  : "That was your longest run yet — the bar just moved up."
        }
        return "Your record of \(longest) is waiting for you."
    }

    // Stat tile labels
    var longestLabel: String { self == .build ? "Longest streak" : "Longest run" }
    func resetLabel(count: Int) -> String {
        let base = self == .build ? "Restart" : "Reset"
        return count == 1 ? base : base + "s"
    }
    var avgLabel: String { self == .build ? "Avg streak" : "Avg between" }
    var avgBetweenLabel: String { self == .build ? "Average between misses" : "Average between slips" }

    // Sections
    var insightsHeading: String { self == .build ? "What your misses say" : "What your slips say" }
    var trendHeading: String { self == .build ? "Your streaks" : "Your runs" }
    var trendCaption: String {
        self == .build ? "Each bar is a streak you built. The goal isn't perfection — it's bars that grow."
                       : "Each bar is a clean run. The goal isn't a perfect streak — it's bars that grow."
    }
    var emptyHistory: String {
        self == .build ? "No misses logged. If one happens, you'll know what to do."
                       : "No slips logged. If one happens, you'll know what to do."
    }

    // Card subtitle (home)
    var cardCleanSubtitle: String {
        self == .build ? "No misses yet — going strong" : "No slips since you started"
    }
}
