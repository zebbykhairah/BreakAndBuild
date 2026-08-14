import AppIntents
import SwiftData
import WidgetKit
import Foundation

/// Logs (or undoes) today's check-in for a build tracker, straight from the
/// widget — runs in the widget process against the shared app-group store.
/// The tracker is addressed by its base64-encoded `PersistentIdentifier`.
struct ToggleCheckInIntent: AppIntent {
    static let title: LocalizedStringResource = "Check In"
    static let description = IntentDescription("Log today's check-in for a Break & Build tracker.")

    @Parameter(title: "Tracker ID")
    var trackerID: String

    init() {}

    init(trackerID: String) {
        self.trackerID = trackerID
    }

    func perform() async throws -> some IntentResult {
        guard let container = SharedStore.container(),
              let data = Data(base64Encoded: trackerID),
              let id = try? JSONDecoder().decode(PersistentIdentifier.self, from: data) else {
            return .result()
        }
        let context = ModelContext(container)
        let trackers = (try? context.fetch(FetchDescriptor<Tracker>())) ?? []
        guard let tracker = trackers.first(where: { $0.persistentModelID == id }),
              tracker.mode == .build else {
            return .result()
        }
        tracker.toggleCheckInToday()
        try? context.save()
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

extension Tracker {
    /// Stable handle for widget intents: the persistent ID, encoded for transport.
    var intentID: String? {
        (try? JSONEncoder().encode(persistentModelID))?.base64EncodedString()
    }
}
