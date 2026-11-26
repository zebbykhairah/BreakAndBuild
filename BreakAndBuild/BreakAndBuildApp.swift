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

    /// The store lives in the shared app group (so the widget and its intents use
    /// the same database), CloudKit-mirrored when available — see `SharedStore`.
    private static func makeContainer() -> ModelContainer {
        #if DEBUG
        if CloudKitSchema.requested { CloudKitSchema.initialize() }
        #endif
        guard let container = SharedStore.container() else {
            fatalError("Could not create model container")
        }
        return container
    }
}
