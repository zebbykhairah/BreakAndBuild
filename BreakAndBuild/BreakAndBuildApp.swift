import SwiftUI
import SwiftData

@main
struct BreakAndBuildApp: App {
    private let container = BreakAndBuildApp.makeContainer()

    var body: some Scene {
        WindowGroup {
            HomeView()
        }
        .modelContainer(container)
    }

    /// The store lives in the shared app group (so the widget can read it) and is
    /// mirrored to the user's private CloudKit database when an iCloud account and
    /// the container are available. If CloudKit can't be set up (no account, or the
    /// capability isn't enabled yet) we fall back to a local-only store so the app
    /// still runs — data simply doesn't sync until iCloud is configured.
    private static func makeContainer() -> ModelContainer {
        let cloud = ModelConfiguration(groupContainer: .identifier(AppGroup.id), cloudKitDatabase: .automatic)
        if let container = try? ModelContainer(for: Tracker.self, Slip.self, CheckIn.self, configurations: cloud) {
            return container
        }
        let local = ModelConfiguration(groupContainer: .identifier(AppGroup.id), cloudKitDatabase: .none)
        do {
            return try ModelContainer(for: Tracker.self, Slip.self, CheckIn.self, configurations: local)
        } catch {
            fatalError("Could not create model container: \(error)")
        }
    }
}
