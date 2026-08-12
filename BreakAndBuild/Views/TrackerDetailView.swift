import SwiftUI
import SwiftData
import WidgetKit

struct TrackerDetailView: View {
    let tracker: Tracker

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var showingSlipSheet = false
    @State private var confirmingDelete = false
    @State private var celebrating: Milestone?

    var body: some View {
        let tint = TrackerPalette.color(named: tracker.colorName)

        ScrollView {
            VStack(spacing: 16) {
                heroCard(tint: tint)
                checkInSection(tint: tint)
                statsRow
                milestoneCard(tint: tint)
                insightsSection(tint: tint)
                trendSection(tint: tint)
                slipButton(tint: tint)
                historySection
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .overlay {
            if let milestone = celebrating {
                MilestoneCelebrationView(milestone: milestone, trackerName: tracker.name, mode: tracker.mode, tint: tint) {
                    withAnimation(.easeOut(duration: 0.2)) {
                        celebrating = nil
                    }
                }
                .transition(.opacity)
            }
        }
        .onAppear { checkForNewMilestone() }
        .navigationTitle(tracker.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(role: .destructive) {
                        confirmingDelete = true
                    } label: {
                        Label("Delete counter", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingSlipSheet) {
            SlipCaptureView(tracker: tracker)
        }
        .confirmationDialog("Delete \(tracker.name)?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete counter and its history", role: .destructive) {
                let target = tracker
                dismiss()
                DispatchQueue.main.async {
                    context.delete(target)
                    WidgetCenter.shared.reloadAllTimelines()
                    ReminderScheduler.reschedule(context: context)
                }
            }
        }
    }

    @ViewBuilder
    private func heroCard(tint: Color) -> some View {
        if tracker.mode == .build {
            let stats = StreakEngine.stats(for: tracker)
            let unit = stats.currentUnits == 1 ? stats.unitSingular : stats.unitPlural
            heroBody(tint: tint, value: "\(stats.currentUnits)",
                     subline: tracker.mode.heroSubline(unit: unit, name: tracker.name),
                     pill: stats.encouragement) {
                if !stats.isDaily {
                    HStack(spacing: 6) {
                        ForEach(0..<stats.weeklyTarget, id: \.self) { index in
                            Circle()
                                .fill(index < stats.thisWeekCount ? .white : .white.opacity(0.3))
                                .frame(width: 9, height: 9)
                        }
                        Text("this week")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.leading, 4)
                    }
                    .padding(.top, 6)
                }
            }
        } else {
            TimelineView(.periodic(from: .now, by: 60)) { timeline in
                let stats = TrackerStats.of(tracker, asOf: timeline.date)
                let primary = RunFormat.primary(stats.currentRun)
                heroBody(tint: tint, value: primary.value,
                         subline: tracker.mode.heroSubline(unit: primary.unit, name: tracker.name),
                         pill: stats.encouragement(mode: tracker.mode)) { EmptyView() }
            }
        }
    }

    private func heroBody<Extra: View>(tint: Color, value: String, subline: String, pill: String,
                                       @ViewBuilder extra: () -> Extra) -> some View {
        VStack(spacing: 6) {
            Image(systemName: tracker.iconName)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white.opacity(0.9))
            Text(value)
                .font(.system(size: 76, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .contentTransition(.numericText())
            Text(subline)
                .font(.headline)
                .foregroundStyle(.white.opacity(0.85))
            extra()
            Text(pill)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(.white.opacity(0.16), in: Capsule())
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(colors: [tint, tint.opacity(0.6)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
        )
    }

    @ViewBuilder
    private func checkInSection(tint: Color) -> some View {
        if tracker.mode == .build {
            let done = tracker.isCheckedToday
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    _ = tracker.toggleCheckInToday()
                }
                WidgetCenter.shared.reloadAllTimelines()
                ReminderScheduler.reschedule(context: context)
                checkForNewMilestone()
            } label: {
                Label(done ? "Done today — tap to undo" : "I showed up today",
                      systemImage: done ? "checkmark.circle.fill" : "checkmark.circle")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(done ? Color(.systemGray5) : tint)
            .foregroundStyle(done ? AnyShapeStyle(.secondary) : AnyShapeStyle(.white))
        }
    }

    private var statsRow: some View {
        let mode = tracker.mode
        return HStack(spacing: 10) {
            if mode == .build {
                let stats = StreakEngine.stats(for: tracker)
                StatTile(title: mode.longestLabel, value: stats.spokenUnits(stats.longestUnits))
                StatTile(title: mode.resetLabel(count: stats.restartCount), value: "\(stats.restartCount)")
                StatTile(title: mode.avgLabel, value: stats.averageUnits.map(stats.spokenUnits) ?? "—")
            } else {
                let stats = TrackerStats.of(tracker)
                StatTile(title: mode.longestLabel, value: RunFormat.spoken(stats.longestRun))
                StatTile(title: mode.resetLabel(count: stats.resetCount), value: "\(stats.resetCount)")
                StatTile(title: mode.avgLabel, value: stats.averageGap.map(RunFormat.spoken) ?? "—")
            }
        }
    }

    /// Wall-clock length of the live run/chain — what the milestone ladder measures.
    private var currentSpan: TimeInterval {
        tracker.mode == .build
            ? StreakEngine.stats(for: tracker).currentSpan()
            : TrackerStats.of(tracker).currentRun
    }

    @ViewBuilder
    private func milestoneCard(tint: Color) -> some View {
        let run = currentSpan
        if let next = Milestone.next(afterRunOf: run) {
            let base = Milestone.reached(inRunOf: run)?.seconds ?? 0
            let fraction = min(1, max(0, (run - base) / (next.seconds - base)))
            let daysToGo = max(1, Int(ceil((next.seconds - run) / 86_400)))

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("Next milestone: \(next.title)", systemImage: "trophy")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("\(daysToGo)d to go")
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: fraction)
                    .tint(tint)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        } else {
            Label("Past every milestone — \(RunFormat.spoken(run)) and counting", systemImage: "trophy.fill")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    @ViewBuilder
    private func insightsSection(tint: Color) -> some View {
        let slipCount = tracker.slips.count
        let mode = tracker.mode
        if slipCount > 0 {
            let insights = SlipInsights.compute(for: tracker)
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(mode.insightsHeading)
                        .font(.headline)
                    Spacer()
                    Image(systemName: "sparkles")
                        .font(.subheadline)
                        .foregroundStyle(tint)
                }
                if slipCount < SlipInsights.minimumSlips {
                    InsightRow(icon: "sparkles", tint: tint,
                               text: "Every \(mode.breakNoun) you log sharpens the picture — \(SlipInsights.minimumSlips - slipCount) more and patterns start to appear.")
                } else if insights.isEmpty {
                    InsightRow(icon: "shuffle", tint: tint,
                               text: "No strong pattern yet — your \(mode.breakNounPlural) are spread out. That's data too.")
                } else {
                    ForEach(insights) { insight in
                        InsightRow(icon: insight.icon, tint: tint, text: insight.text)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    @ViewBuilder
    private func trendSection(tint: Color) -> some View {
        let entries = trendEntries
        if entries.count > 1 {
            VStack(alignment: .leading, spacing: 12) {
                Text(tracker.mode.trendHeading)
                    .font(.headline)
                Text(tracker.mode.trendCaption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                RunTrendView(entries: entries, tint: tint)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private var trendEntries: [TrendEntry] {
        if tracker.mode == .build {
            let stats = StreakEngine.stats(for: tracker)
            guard !stats.completedSegments.isEmpty else { return [] }
            return stats.completedSegments.suffix(5).map {
                TrendEntry(value: Double($0.units), label: stats.compactUnits($0.units), isCurrent: false)
            } + [TrendEntry(value: Double(stats.currentUnits),
                            label: stats.compactUnits(stats.currentUnits), isCurrent: true)]
        }
        let stats = TrackerStats.of(tracker)
        guard stats.resetCount > 0 else { return [] }
        return stats.trend.map {
            TrendEntry(value: $0.length, label: RunFormat.compact($0.length), isCurrent: $0.isCurrent)
        }
    }

    private func slipButton(tint: Color) -> some View {
        VStack(spacing: 8) {
            Button {
                showingSlipSheet = true
            } label: {
                Label(tracker.mode.resetButtonLabel, systemImage: "arrow.counterclockwise")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)

            Text(tracker.mode.resetButtonCaption)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 4)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("The story")
                .font(.headline)

            let slips = tracker.slips.sorted { $0.date > $1.date }
            if slips.isEmpty {
                Text(tracker.mode.emptyHistory)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(slips) { slip in
                    SlipRow(slip: slip, mode: tracker.mode)
                }
            }

            Label("Started tracking \(tracker.trackingStart.formatted(date: .long, time: .omitted))",
                  systemImage: "flag.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func checkForNewMilestone() {
        let reached = Milestone.reached(inRunOf: currentSpan)
        let reachedDays = reached?.days ?? 0
        if reachedDays < tracker.lastCelebratedMilestoneDays {
            // The streak shrank (a build chain broke without an annotation):
            // resync quietly so future milestones fire correctly.
            tracker.lastCelebratedMilestoneDays = reachedDays
            return
        }
        guard let milestone = reached, milestone.days > tracker.lastCelebratedMilestoneDays else { return }
        tracker.lastCelebratedMilestoneDays = milestone.days
        withAnimation {
            celebrating = milestone
        }
    }
}

struct SlipRow: View {
    let slip: Slip
    let mode: TrackerMode

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                if let mood = slip.mood {
                    Text(mood)
                }
                Text(slip.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text("ended a \(RunFormat.spoken(slip.runLengthSeconds)) \(mode.runNoun)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 6) {
                if let trigger = slip.trigger {
                    Text(trigger)
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color(.tertiarySystemFill), in: Capsule())
                }
                if let note = slip.note, !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .padding(.vertical, 6)
    }
}

#if DEBUG
#Preview {
    let container = DemoData.previewContainer
    let tracker = try! container.mainContext.fetch(FetchDescriptor<Tracker>(sortBy: [SortDescriptor(\.sortOrder)])).first!
    return NavigationStack {
        TrackerDetailView(tracker: tracker)
    }
    .modelContainer(container)
}
#endif
