import AppIntents
import SwiftData
import Foundation

/// A tracker as the widget-configuration UI sees it: pickable in "Edit Widget."
/// `id` is the same encoded persistent ID the check-in intent uses.
struct TrackerEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tracker"
    static let defaultQuery = TrackerEntityQuery()

    let id: String
    let name: String
    let modeLabel: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(modeLabel)")
    }
}

struct TrackerEntityQuery: EntityQuery {
    func entities(for identifiers: [TrackerEntity.ID]) async throws -> [TrackerEntity] {
        allEntities().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [TrackerEntity] {
        allEntities()
    }

    func defaultResult() async -> TrackerEntity? {
        allEntities().first
    }

    private func allEntities() -> [TrackerEntity] {
        guard let container = SharedStore.container() else { return [] }
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<Tracker>(sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt)])
        let trackers = (try? context.fetch(descriptor)) ?? []
        return trackers.compactMap { tracker in
            guard let id = tracker.intentID else { return nil }
            return TrackerEntity(id: id, name: tracker.name,
                                 modeLabel: tracker.mode == .build ? "Build" : "Break")
        }
    }
}

/// The widget's configuration: which tracker to lead with.
struct SelectTrackerIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Choose Tracker"
    static let description = IntentDescription("Pick which tracker this widget shows.")

    @Parameter(title: "Tracker")
    var tracker: TrackerEntity?

    init() {}
}
