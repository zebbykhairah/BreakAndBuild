import SwiftUI
import WidgetKit

/// The in-the-moment "I've got your back" flow for The Momentum: breathe, remember
/// your why, weigh what's at stake, then choose — ride it out (a logged win) or be
/// honest that you slipped (routes to the reset flow, no shame).
struct UrgeSupportView: View {
    let tracker: Tracker
    var onSlipped: () -> Void = {}

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private enum Stage { case breathe, why, stakes, choice, done }
    @State private var stage: Stage = .breathe
    @State private var breatheScale: CGFloat = 0.55

    var body: some View {
        let tint = TrackerPalette.color(named: tracker.colorName)
        VStack(spacing: 26) {
            switch stage {
            case .breathe: breatheStage(tint)
            case .why: whyStage(tint)
            case .stakes: stakesStage(tint)
            case .choice: choiceStage(tint)
            case .done: doneStage(tint)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .presentationDragIndicator(.visible)
        .animation(.easeInOut, value: stage)
    }

    // MARK: - Stages

    private func breatheStage(_ tint: Color) -> some View {
        VStack(spacing: 24) {
            Spacer()
            Text("The urge will pass.")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            ZStack {
                Circle().fill(tint.opacity(0.15)).frame(width: 220, height: 220)
                Circle()
                    .fill(tint.gradient)
                    .frame(width: 200, height: 200)
                    .scaleEffect(breatheScale)
                Text(breatheScale > 0.8 ? "Breathe in" : "and out")
                    .font(.headline)
                    .foregroundStyle(.white)
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                    breatheScale = 1.0
                }
            }
            Text("Ride it out with a few slow breaths. You don't have to decide anything yet.")
                .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Spacer()
            continueButton("I'm breathing", tint) { stage = .why }
        }
    }

    private func whyStage(_ tint: Color) -> some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: "heart.text.square.fill")
                .font(.system(size: 54)).foregroundStyle(tint.gradient)
            Text("Remember why you started")
                .font(.title2.bold()).multilineTextAlignment(.center)
            Text(tracker.whyText.isEmpty
                 ? "You began this for a reason worth holding onto right now."
                 : "\u{201C}\(tracker.whyText)\u{201D}")
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(tracker.whyText.isEmpty ? .secondary : .primary)
                .padding(.horizontal, 8)
            Spacer()
            continueButton("That still matters", tint) { stage = .stakes }
        }
    }

    private func stakesStage(_ tint: Color) -> some View {
        VStack(spacing: 20) {
            Spacer()
            Text(stakesValue)
                .font(.system(size: 60, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
                .monospacedDigit()
            Text(stakesCaption)
                .font(.title3).multilineTextAlignment(.center).padding(.horizontal, 8)
            if tracker.urgesRidden > 0 {
                Text("You've ridden out \(tracker.urgesRidden) urge\(tracker.urgesRidden == 1 ? "" : "s") before. You can do it again.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            Spacer()
            continueButton("I don't want to trade that", tint) { stage = .choice }
        }
    }

    private func choiceStage(_ tint: Color) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Text("How are you feeling now?")
                .font(.title2.bold()).multilineTextAlignment(.center)
            Text("However this goes, you showed up for yourself by opening this.")
                .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Spacer()
            Button {
                tracker.urgesRidden += 1
                WidgetCenter.shared.reloadAllTimelines()
                stage = .done
            } label: {
                Label("I rode it out", systemImage: "checkmark.circle.fill")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent).tint(tint)

            Button {
                dismiss()
                onSlipped()
            } label: {
                Text("I slipped — log it")
                    .font(.subheadline).frame(maxWidth: .infinity).padding(.vertical, 4)
            }
            .foregroundStyle(.secondary)
        }
    }

    private func doneStage(_ tint: Color) -> some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64)).foregroundStyle(tint.gradient)
            Text("That's a win.")
                .font(.largeTitle.bold())
            Text("You wanted to and you didn't. That's exactly how momentum is built — you've now ridden out \(tracker.urgesRidden) urge\(tracker.urgesRidden == 1 ? "" : "s").")
                .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(.horizontal, 8)
            Spacer()
            continueButton("Back to it", tint) { dismiss() }
        }
    }

    // MARK: - Helpers

    private func continueButton(_ title: String, _ tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
        }
        .buttonStyle(.borderedProminent).tint(tint)
    }

    private var stakesValue: String {
        if tracker.mode == .build {
            let s = StreakEngine.stats(for: tracker)
            return s.spokenUnits(s.currentUnits)
        }
        return RunFormat.spoken(TrackerStats.of(tracker).currentRun)
    }

    private var stakesCaption: String {
        tracker.mode == .build
            ? "You've built this streak day by day. It's worth more than the next few minutes."
            : "That's how far you've come. It's worth more than the next few minutes."
    }
}
