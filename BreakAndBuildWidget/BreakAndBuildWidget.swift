import WidgetKit
import SwiftUI
import SwiftData

/// Plain value snapshot of a tracker, safe to hold in timeline entries. Both modes
/// stay time-aware across entries: break trackers recompute from `currentRunStart`,
/// build trackers recompute their streak from `checkInDays` — so day/week rollovers
/// show up without the app having to push a reload.
struct TrackerSnapshot {
    let name: String
    let iconName: String
    let colorName: String
    let mode: TrackerMode
    let currentRunStart: Date
    let checkInDays: Set<Date>
    let weeklyTarget: Int
    let longestRun: TimeInterval
    let resetCount: Int
    /// Base64-encoded persistent ID for the check-in intent; build trackers only.
    let intentID: String?

    private func buildStats(asOf date: Date) -> BuildStats {
        StreakEngine.stats(checkedDays: checkInDays, weeklyTarget: weeklyTarget, asOf: date)
    }

    func display(asOf date: Date) -> (value: String, unit: String) {
        if mode == .build {
            let stats = buildStats(asOf: date)
            let unit = stats.currentUnits == 1 ? stats.unitSingular : stats.unitPlural
            return ("\(stats.currentUnits)", unit)
        }
        let primary = RunFormat.primary(date.timeIntervalSince(currentRunStart))
        return (primary.value, primary.unit)
    }

    func buildSubtitle(asOf date: Date) -> String? {
        guard mode == .build else { return nil }
        let stats = buildStats(asOf: date)
        return stats.isDaily
            ? (stats.checkedToday ? "done today ✓" : "not yet today")
            : "this week \(stats.thisWeekCount)/\(stats.weeklyTarget)"
    }

    func isCheckedToday(asOf date: Date) -> Bool {
        mode == .build && buildStats(asOf: date).checkedToday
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
            checkInDays: [], weeklyTarget: 7,
            longestRun: 19 * 86_400, resetCount: 3, intentID: nil
        ),
    ])
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DaysEntry {
        .placeholder
    }

    func snapshot(for configuration: SelectTrackerIntent, in context: Context) async -> DaysEntry {
        let trackers = loadTrackers(selection: configuration.tracker)
        return trackers.isEmpty ? .placeholder : DaysEntry(date: .now, trackers: trackers)
    }

    func timeline(for configuration: SelectTrackerIntent, in context: Context) async -> Timeline<DaysEntry> {
        let trackers = loadTrackers(selection: configuration.tracker)
        let now = Date.now
        // Hourly entries so day counts roll over without waking the extension.
        let entries = (0..<24).map { hour in
            DaysEntry(date: Calendar.current.date(byAdding: .hour, value: hour, to: now) ?? now, trackers: trackers)
        }
        return Timeline(entries: entries, policy: .atEnd)
    }

    /// All trackers as snapshots, with the configured one (if any) moved to the
    /// front — the small/lock-screen families show the first, medium the first three.
    private func loadTrackers(selection: TrackerEntity?) -> [TrackerSnapshot] {
        guard let container = SharedStore.container() else { return [] }
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<Tracker>(sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt)])
        var trackers = (try? context.fetch(descriptor)) ?? []
        if let selectedID = selection?.id,
           let index = trackers.firstIndex(where: { $0.intentID == selectedID }) {
            trackers.insert(trackers.remove(at: index), at: 0)
        }
        return trackers.map { tracker in
            if tracker.mode == .build {
                return TrackerSnapshot(
                    name: tracker.name, iconName: tracker.iconName, colorName: tracker.colorName,
                    mode: .build, currentRunStart: tracker.currentRunStart,
                    checkInDays: tracker.effectiveCheckedDays(), weeklyTarget: tracker.weeklyTarget,
                    longestRun: 0, resetCount: 0, intentID: tracker.intentID
                )
            }
            let stats = TrackerStats.of(tracker)
            return TrackerSnapshot(
                name: tracker.name, iconName: tracker.iconName, colorName: tracker.colorName,
                mode: tracker.mode, currentRunStart: tracker.currentRunStart,
                checkInDays: [], weeklyTarget: 7,
                longestRun: stats.longestRun, resetCount: stats.resetCount,
                intentID: tracker.intentID
            )
        }
    }
}

struct BreakAndBuildWidget: Widget {
    let kind = "BreakAndBuildWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectTrackerIntent.self, provider: Provider()) { entry in
            BreakAndBuildWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Break & Build")
        .description("Your streaks, always in sight. Edit the widget to pick a tracker.")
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

/// Tappable check-in circle for build trackers — the whole point of the
/// interactive widget: log today without opening the app.
struct WidgetCheckButton: View {
    let tracker: TrackerSnapshot
    let asOf: Date
    var size: CGFloat = 26

    var body: some View {
        if tracker.mode == .build, let intentID = tracker.intentID {
            let tint = TrackerPalette.color(named: tracker.colorName)
            let done = tracker.isCheckedToday(asOf: asOf)
            Button(intent: ToggleCheckInIntent(trackerID: intentID)) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle.dashed")
                    .font(.system(size: size, weight: .medium))
                    .foregroundStyle(done ? AnyShapeStyle(tint.gradient) : AnyShapeStyle(Color.secondary.opacity(0.6)))
            }
            .buttonStyle(.plain)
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
            HStack(alignment: .top) {
                Image(systemName: tracker.iconName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(tint.gradient, in: Circle())
                Spacer(minLength: 0)
                WidgetCheckButton(tracker: tracker, asOf: asOf)
            }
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
            WidgetCheckButton(tracker: tracker, asOf: asOf, size: 20)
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
                if let subtitle = tracker.buildSubtitle(asOf: asOf) {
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
