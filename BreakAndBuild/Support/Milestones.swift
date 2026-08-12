import Foundation

struct Milestone: Equatable, Identifiable {
    let days: Int
    let title: String
    let flourish: String

    var id: Int { days }
    var seconds: TimeInterval { Double(days) * 86_400 }

    static let ladder: [Milestone] = [
        .init(days: 1, title: "First day", flourish: "The hardest one is behind you."),
        .init(days: 3, title: "3 days", flourish: "The itch is loudest right now — and you're still here."),
        .init(days: 7, title: "1 week", flourish: "A full week, earned one day at a time."),
        .init(days: 14, title: "2 weeks", flourish: "Fourteen days. This is starting to look like you."),
        .init(days: 30, title: "1 month", flourish: "A whole month. That's not luck — that's a decision, repeated."),
        .init(days: 60, title: "2 months", flourish: "Two months in. The old habit is losing its grip."),
        .init(days: 90, title: "90 days", flourish: "Ninety days — the milestone people write books about."),
        .init(days: 180, title: "6 months", flourish: "Half a year. Quietly remarkable."),
        .init(days: 365, title: "1 year", flourish: "One full year. Remember who started this."),
    ]

    /// Highest milestone the current run has already passed.
    static func reached(inRunOf run: TimeInterval) -> Milestone? {
        ladder.last { $0.seconds <= run }
    }

    /// The next milestone ahead of the current run, if any remain.
    static func next(afterRunOf run: TimeInterval) -> Milestone? {
        ladder.first { $0.seconds > run }
    }
}
