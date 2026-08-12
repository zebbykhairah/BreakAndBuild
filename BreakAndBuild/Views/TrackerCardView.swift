import SwiftUI

struct TrackerCardView: View {
    let tracker: Tracker

    var body: some View {
        let tint = TrackerPalette.color(named: tracker.colorName)
        let display = display()

        HStack(spacing: 14) {
            Image(systemName: tracker.iconName)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(tint.gradient, in: Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(tracker.name)
                    .font(.headline)
                    .lineLimit(1)
                Text(display.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 0) {
                Text(display.value)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(tint)
                Text(display.unit)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            // Leave room for the check-in circle overlaid by the home screen.
            .padding(.trailing, tracker.mode == .build ? 46 : 0)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(tint.opacity(0.18), lineWidth: 1)
        )
    }

    private func display() -> (value: String, unit: String, subtitle: String) {
        if tracker.mode == .build {
            let stats = StreakEngine.stats(for: tracker)
            let unit = stats.currentUnits == 1 ? stats.unitSingular : stats.unitPlural
            return ("\(stats.currentUnits)", unit, buildSubtitle(stats))
        }
        let stats = TrackerStats.of(tracker)
        let primary = RunFormat.primary(stats.currentRun)
        return (primary.value, primary.unit, breakSubtitle(stats))
    }

    private func buildSubtitle(_ stats: BuildStats) -> String {
        var parts: [String] = []
        if stats.isDaily {
            parts.append(stats.checkedToday ? "Done today" : "Not yet today")
        } else {
            parts.append("This week \(stats.thisWeekCount)/\(stats.weeklyTarget)")
        }
        if stats.isRecord {
            parts.append("record streak")
        } else if stats.longestUnits > stats.currentUnits {
            parts.append("longest \(stats.compactUnits(stats.longestUnits))")
        }
        return parts.joined(separator: " · ")
    }

    private func breakSubtitle(_ stats: TrackerStats) -> String {
        let mode = tracker.mode
        if stats.resetCount == 0 { return mode.cardCleanSubtitle }
        if stats.isRecordRun { return "Record \(mode.runNoun) — longest ever" }
        return "Longest \(RunFormat.compact(stats.longestRun)) · \(stats.resetCount) \(mode.resetNoun)\(stats.resetCount == 1 ? "" : "s")"
    }
}
