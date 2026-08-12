import SwiftUI
import WidgetKit

/// The heart of the app: logging a slip is fast, judgment-free, and ends by
/// showing the user everything a reset can't take away.
struct SlipCaptureView: View {
    let tracker: Tracker

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private enum Stage {
        case capture
        case afterglow(endedRun: TimeInterval)
    }

    @State private var stage: Stage = .capture
    @State private var trigger: String?
    @State private var mood: String?
    @State private var note = ""

    private static let triggers = ["Stress", "Boredom", "Social", "Craving", "Routine", "Celebration", "Tired"]
    private static let moods = ["😖", "😔", "😐", "🙂", "😌"]

    var body: some View {
        let tint = TrackerPalette.color(named: tracker.colorName)

        ScrollView {
            switch stage {
            case .capture:
                captureForm(tint: tint)
            case .afterglow(let endedRun):
                AfterglowView(tracker: tracker, endedRunLength: endedRun, tint: tint) {
                    dismiss()
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder
    private func captureForm(tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 6) {
                Text("It happens.")
                    .font(.largeTitle.bold())
                Text(tracker.mode.captureSubtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 28)

            VStack(alignment: .leading, spacing: 10) {
                Text(tracker.mode.captureTriggerPrompt)
                    .font(.headline)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                    ForEach(Self.triggers, id: \.self) { t in
                        Chip(label: t, isSelected: trigger == t, tint: tint) {
                            trigger = (trigger == t) ? nil : t
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("How do you feel?")
                    .font(.headline)
                HStack(spacing: 12) {
                    ForEach(Self.moods, id: \.self) { m in
                        Button {
                            mood = (mood == m) ? nil : m
                        } label: {
                            Text(m)
                                .font(.system(size: 30))
                                .padding(8)
                                .background(Circle().fill(mood == m ? tint.opacity(0.22) : .clear))
                                .overlay(Circle().strokeBorder(mood == m ? tint : .clear, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Worth remembering?")
                    .font(.headline)
                TextField(tracker.mode.captureNotePlaceholder, text: $note, axis: .vertical)
                    .lineLimit(2...4)
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            VStack(spacing: 10) {
                Button {
                    save(withDetails: true)
                } label: {
                    Text(tracker.mode.captureConfirmLabel)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(tint)

                Button("Skip the details — just restart") {
                    save(withDetails: false)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 28)
    }

    private func save(withDetails: Bool) {
        let endedRun: TimeInterval
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTrigger = withDetails ? trigger : nil
        let cleanMood = withDetails ? mood : nil
        let cleanNote = withDetails && !trimmedNote.isEmpty ? trimmedNote : nil

        if tracker.mode == .build {
            // Build streaks live in check-ins; this records the story of the break
            // with the streak length the engine measured.
            let stats = StreakEngine.stats(for: tracker)
            let span = stats.currentSpan()
            endedRun = span > 0 ? span : (stats.completedSegments.last?.span ?? 0)
            tracker.recordSlip(trigger: cleanTrigger, mood: cleanMood, note: cleanNote, runLength: endedRun)
        } else {
            endedRun = TrackerStats.of(tracker).currentRun
            tracker.recordSlip(trigger: cleanTrigger, mood: cleanMood, note: cleanNote)
        }
        WidgetCenter.shared.reloadAllTimelines()
        ReminderScheduler.reschedule(context: context)
        withAnimation {
            stage = .afterglow(endedRun: endedRun)
        }
    }
}

/// Shown right after a reset: everything the slip could not take away.
struct AfterglowView: View {
    let tracker: Tracker
    let endedRunLength: TimeInterval
    let tint: Color
    let onDone: () -> Void

    var body: some View {
        let stats = TrackerStats.of(tracker)

        VStack(spacing: 18) {
            Image(systemName: "arrow.counterclockwise.circle.fill")
                .font(.system(size: 54))
                .foregroundStyle(tint.gradient)
                .padding(.top, 36)

            Text(tracker.mode.afterglowTitle)
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)

            Text(tracker.mode.afterglowLead(ended: RunFormat.spoken(endedRunLength)))
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            VStack(spacing: 0) {
                if tracker.mode == .build {
                    let buildStats = StreakEngine.stats(for: tracker)
                    survivedRow(icon: "trophy.fill", title: tracker.mode.longestLabel,
                                value: buildStats.spokenUnits(buildStats.longestUnits), note: "Still yours.")
                    Divider().padding(.leading, 52)
                    survivedRow(icon: "chart.bar.fill", title: "Restarts",
                                value: "\(buildStats.restartCount)", note: "All part of the story.")
                } else {
                    survivedRow(icon: "trophy.fill", title: tracker.mode.longestLabel,
                                value: RunFormat.spoken(stats.longestRun), note: "Still yours.")
                    Divider().padding(.leading, 52)
                    survivedRow(icon: "chart.bar.fill", title: tracker.mode.avgBetweenLabel,
                                value: stats.averageGap.map(RunFormat.spoken) ?? "—", note: averageNote(stats))
                }
                Divider().padding(.leading, 52)
                survivedRow(icon: "flag.fill", title: "On this journey",
                            value: RunFormat.spoken(Date.now.timeIntervalSince(tracker.trackingStart)),
                            note: "Since \(tracker.trackingStart.formatted(date: .abbreviated, time: .omitted))")
            }
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(.horizontal, 20)

            if let insight = SlipInsights.compute(for: tracker).first(where: { $0.kind != .trend }) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: insight.icon)
                        .font(.subheadline)
                        .foregroundStyle(tint)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Pattern spotted")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(insight.text)
                            .font(.footnote.weight(.medium))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 20)
            }

            Text(comebackLine(stats))
                .font(.footnote.weight(.medium))
                .foregroundStyle(tint)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            Button {
                onDone()
            } label: {
                Text("Back to it")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(tint)
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
        .padding(.bottom, 28)
    }

    private func survivedRow(icon: String, title: String, value: String, note: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .monospacedDigit()
            }
            Spacer()
            Text(note)
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 110, alignment: .trailing)
        }
        .padding(12)
    }

    private func averageNote(_ stats: TrackerStats) -> String {
        let previous = stats.completedRuns.dropLast()
        guard !previous.isEmpty else { return "First data point." }
        let previousAverage = previous.reduce(0, +) / Double(previous.count)
        return endedRunLength > previousAverage ? "Your gaps are growing." : "Every gap teaches you something."
    }

    private func comebackLine(_ stats: TrackerStats) -> String {
        if tracker.mode == .build {
            let buildStats = StreakEngine.stats(for: tracker)
            return tracker.mode.comebackLine(longest: buildStats.spokenUnits(buildStats.longestUnits),
                                             wasRecord: false)
        }
        let wasRecord = endedRunLength >= (stats.completedRuns.max() ?? 0)
        return tracker.mode.comebackLine(longest: RunFormat.spoken(stats.longestRun), wasRecord: wasRecord)
    }
}
