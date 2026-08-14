import SwiftData

/// One place that opens the shared app-group store, so the app, the widget's
/// timeline provider, and widget intents all read/write the same database:
/// CloudKit-mirrored when available, local-only otherwise.
enum SharedStore {
    static func container() -> ModelContainer? {
        let cloud = ModelConfiguration(groupContainer: .identifier(AppGroup.id), cloudKitDatabase: .automatic)
        if let container = try? ModelContainer(for: Tracker.self, Slip.self, CheckIn.self, configurations: cloud) {
            return container
        }
        let local = ModelConfiguration(groupContainer: .identifier(AppGroup.id), cloudKitDatabase: .none)
        return try? ModelContainer(for: Tracker.self, Slip.self, CheckIn.self, configurations: local)
    }
}
