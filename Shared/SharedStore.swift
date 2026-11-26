import Foundation
import SwiftData

/// One place that opens the shared app-group store, so the app, the widget's
/// timeline provider, and widget intents all read/write the same database.
///
/// - One container per process: every caller gets the same instance. Opening the
///   store repeatedly would start a second CloudKit mirror on the same file
///   ("BUG IN CLIENT OF CLOUDKIT: Registering a handler … already registered").
/// - Only the app mirrors to CloudKit (falling back to local-only if iCloud isn't
///   available). The widget extension opens the same file without mirroring, so only
///   one process ever syncs; its writes are pushed by the app on its next sync.
enum SharedStore {
    private static let models: [any PersistentModel.Type] = [Tracker.self, Slip.self, CheckIn.self]

    private static let shared: ModelContainer? = {
        let schema = Schema(models)
        let isExtension = Bundle.main.bundleURL.pathExtension == "appex"
        if !isExtension {
            let cloud = ModelConfiguration(schema: schema, groupContainer: .identifier(AppGroup.id), cloudKitDatabase: .automatic)
            if let container = try? ModelContainer(for: schema, configurations: cloud) {
                return container
            }
        }
        let local = ModelConfiguration(schema: schema, groupContainer: .identifier(AppGroup.id), cloudKitDatabase: .none)
        return try? ModelContainer(for: schema, configurations: local)
    }()

    static func container() -> ModelContainer? { shared }
}
