import WidgetKit
import SwiftUI
import SwiftData

/// Plain value snapshot of a tracker, safe to hold in timeline entries.
/// Break trackers keep `currentRunStart` so day counts roll over per entry;
/// build trackers carry precomputed streak text (check-ins only change via
/// the app, which reloads timelines on every change).
struct TrackerSnapshot {
    let name: String
    let iconName: String
    let colorName: String
    let mode: TrackerMode
    let currentRunStart: Date
    let buildValue: String?
    let buildUnit: String?
    let buildSubtitle: String?
    let longestRun: TimeInterval
    let resetCount: Int

    func display(asOf date: Date) -> (value: String, unit: String) {
        if let buildValue, let buildUnit { return (buildValue, buildUnit) }
        let primary = RunFormat.primary(date.timeIntervalSince(currentRunStart))
        return (primary.value, primary.unit)
    }

    var unitConnector: String { mode == .build ? "of" : "since" }
}

struct DaysEntry: TimelineEntry {
    let date: Date
    let trackers: [TrackerSnapshot]

    static let placeholder = DaysEntry(date: .now, trackers: [
        TrackerSnapshot(
            name: "Sugar", iconName: "cube.fill", colorName: "pink", mode: .`break`,
            currentRunStart: Date.now.addingTimeInterval(-19 * 86_400),
            buildValue: nil, buildUnit: nil, buildSubtitle: nil,
            longestRun: 19 * 86_400, resetCount: 3
        ),
    ])
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> DaysEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (DaysEntry) -> Void) {
        let trackers = loadTrackers()
        completion(trackers.isEmpty ? .placeholder : DaysEntry(date: .now, trackers: trackers))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DaysEntry>) -> Void) {
        let trackers = loadTrackers()
        let now = Date.now
        // Hourly entries so day counts roll over without waking the extension.
        let entries = (0..<24).map { hour in
            DaysEntry(date: Calendar.current.date(byAdding: .hour, value: hour, to: now) ?? now, trackers: trackers)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func loadTrackers() -> [TrackerSnapshot] {
        // Match the app: read the app-group store, CloudKit-mirrored when available,
        // else local-only. Either way the widget only reads.
        let cloud = ModelConfiguration(groupContainer: .identifier(AppGroup.id), cloudKitDatabase: .automatic)
        let local = ModelConfiguration(groupContainer: .identifier(AppGroup.id), cloudKitDatabase: .none)
        guard let container = (try? ModelContainer(for: Tracker.self, Slip.self, CheckIn.self, configurations: cloud))
            ?? (try? ModelContainer(for: Tracker.self, Slip.self, CheckIn.self, configurations: local)) else {
            return []
        }
        let context = ModelContext(container)
        var descriptor = FetchDescriptor<Tracker>(sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 3
        let trackers = (try? context.fetch(descriptor)) ?? []
        return trackers.map { tracker in
            if tracker.mode == .build {
                let stats = StreakEngine.stats(for: tracker)
                let unit = stats.currentUnits == 1 ? stats.unitSingular : stats.unitPlural
                let subtitle = stats.isDaily
                    ? (stats.checkedToday ? "done today ✓" : "not yet today")
                    : "this week \(stats.thisWeekCount)/\(stats.weeklyTarget)"
                return TrackerSnapshot(
                    name: tracker.name, iconName: tracker.iconName, colorName: tracker.colorName,
                    mode: .build, currentRunStart: tracker.currentRunStart,
                    buildValue: "\(stats.currentUnits)", buildUnit: unit, buildSubtitle: subtitle,
                    longestRun: Double(stats.longestUnits) * 86_400, resetCount: stats.restartCount
                )
            }
            let stats = TrackerStats.of(tracker)
            return TrackerSnapshot(
                name: tracker.name, iconName: tracker.iconName, colorName: tracker.colorName,
                mode: tracker.mode, currentRunStart: tracker.currentRunStart,
                buildValue: nil, buildUnit: nil, buildSubtitle: nil,
                longestRun: stats.longestRun, resetCount: stats.resetCount
            )
        }
    }
}

struct BreakAndBuildWidget: Widget {
    let kind = "BreakAndBuildWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            BreakAndBuildWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Break & Build")
        .description("Your streaks, always in sight.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

struct BreakAndBuildWidgetEntryView: View {
    let entry: DaysEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if let first = entry.trackers.first {
                switch family {
                case .accessoryCircular:
                    CircularWidgetView(tracker: first, asOf: entry.date)
                case .accessoryRectangular:
                    RectangularWidgetView(tracker: first, asOf: entry.date)
                case .systemMedium:
                    MediumWidgetView(trackers: entry.trackers, asOf: entry.date)
                default:
                    SmallWidgetView(tracker: first, asOf: entry.date)
                }
            } else {
                Text("Open Break & Build to start your first tracker.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .containerBackground(for: .widget) {
            Color(.systemBackground)
        }
    }
}

struct SmallWidgetView: View {
    let tracker: TrackerSnapshot
    let asOf: Date

    var body: some View {
        let tint = TrackerPalette.color(named: tracker.colorName)
        let display = tracker.display(asOf: asOf)

        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: tracker.iconName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(tint.gradient, in: Circle())
            Spacer(minLength: 4)
            Text(display.value)
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(tint)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text("\(display.unit) \(tracker.unitConnector)")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(tracker.name)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

struct MediumWidgetView: View {
    let trackers: [TrackerSnapshot]
    let asOf: Date

    var body: some View {
        HStack(spacing: 12) {
            ForEach(Array(trackers.prefix(3).enumerated()), id: \.offset) { _, tracker in
                MediumColumnView(tracker: tracker, asOf: asOf)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct MediumColumnView: View {
    let tracker: TrackerSnapshot
    let asOf: Date

    var body: some View {
        let tint = TrackerPalette.color(named: tracker.colorName)
        let display = tracker.display(asOf: asOf)

        VStack(spacing: 3) {
            Image(systemName: tracker.iconName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(tint.gradient, in: Circle())
            Text(display.value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(tint)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text(display.unit)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(tracker.name)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }
}

struct CircularWidgetView: View {
    let tracker: TrackerSnapshot
    let asOf: Date

    var body: some View {
        let display = tracker.display(asOf: asOf)

        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Text(display.value)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.5)
                Text(display.unit)
                    .font(.system(size: 10))
            }
            .padding(4)
        }
    }
}

struct RectangularWidgetView: View {
    let tracker: TrackerSnapshot
    let asOf: Date

    var body: some View {
        let display = tracker.display(asOf: asOf)

        VStack(alignment: .leading, spacing: 1) {
            Text(tracker.name)
                .font(.headline)
                .lineLimit(1)
            Text("\(display.value) \(display.unit)")
                .font(.system(.title2, design: .rounded, weight: .bold))
                .monospacedDigit()
            Group {
                if let subtitle = tracker.buildSubtitle {
                    Text(subtitle)
                } else if tracker.resetCount > 0 {
                    Text("longest \(RunFormat.compact(tracker.longestRun))")
                } else {
                    Text("clean since day one")
                }
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
