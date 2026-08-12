import SwiftUI

/// One-time overlay when a counter crosses a milestone — a calm celebration,
/// not a confetti cannon.
struct MilestoneCelebrationView: View {
    let milestone: Milestone
    let trackerName: String
    let mode: TrackerMode
    let tint: Color
    let onDismiss: () -> Void

    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(tint.opacity(0.16))
                        .frame(width: 110, height: 110)
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 50))
                        .foregroundStyle(tint.gradient)
                        .symbolEffect(.bounce, value: appeared)
                }

                HStack(spacing: 18) {
                    Image(systemName: "sparkle")
                    Image(systemName: "sparkles")
                    Image(systemName: "sparkle")
                }
                .font(.caption)
                .foregroundStyle(tint.opacity(0.7))

                Text(milestone.title)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                Text("\(mode == .`break` ? "since" : "of") \(trackerName.lowercased())")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Text(milestone.flourish)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                Button {
                    onDismiss()
                } label: {
                    Text("Keep going")
                        .font(.headline)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(tint)
                .padding(.top, 6)
            }
            .padding(28)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(tint.opacity(0.3), lineWidth: 1)
            )
            .padding(.horizontal, 36)
            .scaleEffect(appeared ? 1 : 0.8)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) {
                appeared = true
            }
        }
    }
}
