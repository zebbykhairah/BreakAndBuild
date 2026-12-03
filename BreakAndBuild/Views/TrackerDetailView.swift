import SwiftUI
import SwiftData
import WidgetKit
import StoreKit

struct TrackerDetailView: View {
    let tracker: Tracker

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview
    @State private var showingSlipSheet = false
    @State private var confirmingDelete = false
    @State private var celebrating: Milestone?
    @State private var showingUrge = false
    @State private var showingPaywall = false
    @State private var editingWhy = false
    @State private var whyDraft = ""
    @State private var reflection: String?
    @State private var isReflecting = false
    @State private var didDebugPresent = false
    @State private var selectedTrophy: Milestone?

    private var momentum: Momentum { .shared }

    var body: some View {
        let tint = TrackerPalette.color(named: tracker.colorName)

        ScrollViewReader { proxy in
        ScrollView {
            VStack(spacing: 16) {
                heroCard(tint: tint)
                checkInSection(tint: tint)
                graceCard(tint: tint)
                statsRow
                momentumCard(tint: tint)
                milestoneCard(tint: tint)
                trophyShelf(tint: tint).id("trophies")
                insightsSection(tint: tint)
                trendSection(tint: tint)
                slipButton(tint: tint)
                historySection
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
        #if DEBUG
        .task {
            if LaunchFlags.scrollToTrophies {
                try? await Task.sleep(for: .milliseconds(400))
                proxy.scrollTo("trophies", anchor: .top)
            }
        }
        #endif
        }
        .background(Color(.systemGroupedBackground))
        .overlay {
            if let milestone = celebrating {
                MilestoneCelebrationView(milestone: milestone, trackerName: tracker.name, mode: tracker.mode, tint: tint) {
                    withAnimation(.easeOut(duration: 0.2)) {
                        celebrating = nil
                    }
                    // A good moment to ask for a rating (see ReviewPrompt for the rules).
                    if ReviewPrompt.shouldAsk(afterMilestoneDays: milestone.days) {
                        Task {
                            try? await Task.sleep(for: .seconds(1))
                            requestReview()
                        }
                    }
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            tracker.reconcileGrace()
            checkForNewMilestone()
            #if DEBUG
            if !didDebugPresent {
                didDebugPresent = true
                if LaunchFlags.showPaywall { showingPaywall = true }
                if LaunchFlags.showUrge { showingUrge = true }
                if LaunchFlags.showReflection { generateReflection() }
            }
            #endif
        }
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
        .sheet(isPresented: $showingUrge) {
            UrgeSupportView(tracker: tracker) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { showingSlipSheet = true }
            }
        }
        .sheet(isPresented: $showingPaywall) { MomentumPaywallView() }
        .sheet(item: $selectedTrophy) { trophyDetail($0) }
        .sheet(isPresented: $editingWhy) { whyEditor }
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

    private func checkInSection(tint: Color) -> some View {
        let done = tracker.isCheckedToday
        let isBuild = tracker.mode == .build
        return VStack(spacing: 6) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    _ = tracker.toggleCheckInToday()
                }
                WidgetCenter.shared.reloadAllTimelines()
                ReminderScheduler.reschedule(context: context)
                if isBuild {
                    tracker.reconcileGrace()
                    checkForNewMilestone()
                }
            } label: {
                Label(checkInTitle(done: done, isBuild: isBuild),
                      systemImage: done ? (isBuild ? "checkmark.circle.fill" : "checkmark.seal.fill")
                                        : (isBuild ? "checkmark.circle" : "checkmark.seal"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(done ? Color(.systemGray5) : tint)
            .foregroundStyle(done ? AnyShapeStyle(.secondary) : AnyShapeStyle(.white))

            if !isBuild {
                Text(done ? "Another day you chose yourself." : "Bank today's win — 30 seconds, and it's yours.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func checkInTitle(done: Bool, isBuild: Bool) -> String {
        if isBuild { return done ? "Done today — tap to undo" : "I showed up today" }
        return done ? "Still standing today — tap to undo" : "Still standing today"
    }

    // MARK: - Grace (earned streak protection; daily build trackers only)

    @ViewBuilder
    private func graceCard(tint: Color) -> some View {
        if tracker.supportsGrace {
            if let missDay = StreakEngine.recoverableMissDay(for: tracker), tracker.graceBalance > 0 {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        Image(systemName: "shield.lefthalf.filled")
                            .font(.title3).foregroundStyle(tint)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("You missed yesterday").font(.subheadline.weight(.semibold))
                            Text("Use a grace token to keep this streak alive — you earned it.")
                                .font(.caption).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            _ = tracker.spendGrace(on: missDay)
                        }
                        WidgetCenter.shared.reloadAllTimelines()
                        ReminderScheduler.reschedule(context: context)
                        checkForNewMilestone()
                    } label: {
                        Label("Protect my streak · \(tracker.graceBalance) grace token\(tracker.graceBalance == 1 ? "" : "s") left",
                              systemImage: "shield.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(tint)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(tint.opacity(0.3), lineWidth: 1))
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "shield.lefthalf.filled").foregroundStyle(tint)
                    Text(tracker.graceBalance == 0
                         ? "No grace tokens yet — earn one every 7 check-ins to protect a missed day."
                         : "\(tracker.graceBalance) grace token\(tracker.graceBalance == 1 ? "" : "s") banked · saves your streak if you miss a day.")
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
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
        let slipCount = tracker.allSlips.count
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
                if momentum.isUnlocked { showingUrge = true } else { showingPaywall = true }
            } label: {
                Label("Feeling the urge? Ride it out",
                      systemImage: momentum.isUnlocked ? "wind" : "lock.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.bordered)
            .tint(momentum.isUnlocked ? tint : .secondary)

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

    // MARK: - The Momentum (paid)

    @ViewBuilder
    private func momentumCard(tint: Color) -> some View {
        if momentum.isUnlocked {
            VStack(alignment: .leading, spacing: 14) {
                Button {
                    whyDraft = tracker.whyText
                    editingWhy = true
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "heart.text.square.fill")
                            .font(.title3).foregroundStyle(.pink)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Your why").font(.caption).foregroundStyle(.secondary)
                            Text(tracker.whyText.isEmpty ? "Add the reason you started" : "\u{201C}\(tracker.whyText)\u{201D}")
                                .font(.subheadline)
                                .foregroundStyle(tracker.whyText.isEmpty ? .secondary : .primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "pencil").font(.caption).foregroundStyle(.tertiary)
                    }
                }
                .buttonStyle(.plain)

                Divider()

                if let reflection {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "sparkles").foregroundStyle(tint)
                        Text(reflection).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    }
                    Button { generateReflection() } label: {
                        Label("Reflect again", systemImage: "arrow.clockwise").font(.caption)
                    }
                } else {
                    Button { generateReflection() } label: {
                        HStack(spacing: 6) {
                            if isReflecting { ProgressView().controlSize(.small) }
                            else { Image(systemName: "sparkles") }
                            Text(isReflecting ? "Reflecting…" : "Reflect with Momentum")
                        }
                        .font(.subheadline.weight(.medium))
                    }
                    .disabled(isReflecting)
                }

                Text(InsightCoach.appleIntelligenceAvailable
                     ? "Generated privately on your device with Apple Intelligence."
                     : "Generated privately on your device.")
                    .font(.caption2).foregroundStyle(.tertiary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        } else {
            Button { showingPaywall = true } label: {
                HStack(spacing: 14) {
                    Image(systemName: "bolt.heart.fill")
                        .font(.title2)
                        .foregroundStyle(LinearGradient(colors: [tint, tint.opacity(0.6)],
                                                        startPoint: .top, endPoint: .bottom))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Unlock The Momentum").font(.headline).foregroundStyle(.primary)
                        Text("Your why, urge support, private reflections, and a trophy shelf.")
                            .font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.tertiary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(tint.opacity(0.25), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    private var whyEditor: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("The reason that pulls you through…", text: $whyDraft, axis: .vertical)
                        .lineLimit(3...6)
                } header: {
                    Text("Your why")
                } footer: {
                    Text("The Momentum resurfaces this when you're most at risk — and when you tap \u{201C}Ride it out.\u{201D}")
                }
            }
            .navigationTitle("Your why")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { editingWhy = false } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        tracker.whyText = whyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        editingWhy = false
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Trophy shelf (The Momentum)
    // Driven by `Tracker.bestMilestoneDays`, the highest milestone ever reached. Unlike
    // `lastCelebratedMilestoneDays` it is never lowered by a slip, so trophies are permanent.

    private var earnedTrophies: [Milestone] {
        Milestone.ladder.filter { $0.days <= tracker.bestMilestoneDays }
    }

    @ViewBuilder
    private func trophyShelf(tint: Color) -> some View {
        let earnedCount = earnedTrophies.count
        if momentum.isUnlocked {
            let nextDays = Milestone.ladder.first { $0.days > tracker.bestMilestoneDays }?.days
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Trophies").font(.headline)
                    Spacer()
                    Text("\(earnedCount) of \(Milestone.ladder.count)")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                Text(earnedCount == 0
                     ? "Your first trophy lands after one day — and it stays, whatever happens."
                     : tracker.mode.trophyPermanenceLine)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 14) {
                    ForEach(Milestone.ladder) { milestone in
                        let earned = milestone.days <= tracker.bestMilestoneDays
                        if earned {
                            Button { selectedTrophy = milestone } label: {
                                trophySlot(milestone, tint: tint) {
                                    BadgeAnimationView(days: milestone.days, size: 76, tint: tint)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(milestone.title) trophy, earned")
                        } else {
                            trophySlot(milestone, tint: tint, dimmed: true) {
                                lockedTrophy(milestone, tint: tint, isNext: milestone.days == nextDays)
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(milestone.days == nextDays
                                                ? "\(milestone.title) trophy, up next"
                                                : "\(milestone.title) trophy, not yet earned")
                        }
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        } else {
            Button { showingPaywall = true } label: {
                HStack(spacing: 14) {
                    Image(systemName: "trophy.fill")
                        .font(.title2)
                        .foregroundStyle(LinearGradient(colors: [tint, tint.opacity(0.6)],
                                                        startPoint: .top, endPoint: .bottom))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Trophy shelf").font(.headline).foregroundStyle(.primary)
                        Text(earnedCount == 0
                             ? "Earn a trophy at every milestone — and keep it, even after a \(tracker.mode.breakNoun)."
                             : "You've earned \(earnedCount) \(earnedCount == 1 ? "trophy" : "trophies") here. Unlock The Momentum to see your shelf.")
                            .font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "lock.fill").font(.footnote).foregroundStyle(.tertiary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func trophySlot<Badge: View>(_ milestone: Milestone, tint: Color, dimmed: Bool = false,
                                         @ViewBuilder badge: () -> Badge) -> some View {
        VStack(spacing: 4) {
            badge()
                .frame(width: 76, height: 76)
            Text(milestone.title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(dimmed ? .secondary : .primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    private func lockedTrophy(_ milestone: Milestone, tint: Color, isNext: Bool) -> some View {
        ZStack {
            Circle()
                .fill(isNext ? tint.opacity(0.10) : Color(.tertiarySystemFill))
            Circle()
                .strokeBorder(isNext ? tint.opacity(0.6) : Color.secondary.opacity(0.25),
                              style: StrokeStyle(lineWidth: 1.5, dash: isNext ? [] : [4, 4]))
            VStack(spacing: 2) {
                Text(milestone.shortLabel)
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(isNext ? tint : .secondary)
                if isNext {
                    Text("Next").font(.caption2).foregroundStyle(tint)
                } else {
                    Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.tertiary)
                }
            }
        }
        .padding(8)
    }

    private func trophyDetail(_ milestone: Milestone) -> some View {
        let tint = TrackerPalette.color(named: tracker.colorName)
        return VStack(spacing: 12) {
            BadgeAnimationView(days: milestone.days, size: 200, tint: tint)
            Text(milestone.title).font(.title2.weight(.bold))
            Text(milestone.flourish)
                .font(.body)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text(tracker.mode.trophyPermanenceLine)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func generateReflection() {
        isReflecting = true
        Task {
            let text = await InsightCoach.reflection(for: tracker)
            reflection = text
            isReflecting = false
        }
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("The story")
                .font(.headline)

            let slips = tracker.allSlips.sorted { $0.date > $1.date }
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
        // Permanent trophy record — the peak survives every slip.
        if reachedDays > tracker.bestMilestoneDays {
            tracker.bestMilestoneDays = reachedDays
        }
        if reachedDays < tracker.lastCelebratedMilestoneDays {
            // The streak shrank (a build chain broke without an annotation):
            // resync quietly so future milestones fire correctly.
            tracker.lastCelebratedMilestoneDays = reachedDays
            return
        }
        guard let milestone = reached, milestone.days > tracker.lastCelebratedMilestoneDays else { return }
        tracker.lastCelebratedMilestoneDays = milestone.days
        #if DEBUG
        if LaunchFlags.screenshotMode { return }
        #endif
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
