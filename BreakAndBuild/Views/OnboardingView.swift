import SwiftUI

struct OnboardingView: View {
    let onFinish: () -> Void

    @State private var page = 0
    private let pages = OnboardingPage.all

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                if page < pages.count - 1 {
                    Button("Skip", action: onFinish)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                }
            }
            .frame(height: 44)

            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                    OnboardingPageView(page: item)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            HStack(spacing: 8) {
                ForEach(pages.indices, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? pages[page].tint : Color.secondary.opacity(0.3))
                        .frame(width: index == page ? 22 : 8, height: 8)
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: page)
                }
            }
            .padding(.bottom, 24)

            Button {
                if page < pages.count - 1 {
                    withAnimation { page += 1 }
                } else {
                    onFinish()
                }
            } label: {
                Text(page < pages.count - 1 ? "Continue" : "Get started")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .tint(pages[page].tint)
            .padding(.horizontal, 28)
            .padding(.bottom, 24)
        }
        .background(Color(.systemBackground).ignoresSafeArea())
    }
}

struct OnboardingPage {
    enum Illustration { case bars, modes, reset, privacy }

    let illustration: Illustration
    let title: String
    let subtitle: String
    let tint: Color

    static let all: [OnboardingPage] = [
        .init(illustration: .bars, tintTitle: "teal",
              title: "Change, one day at a time.",
              subtitle: "Break & Build turns the habit you're changing into a number you can watch grow."),
        .init(illustration: .modes, tintTitle: "indigo",
              title: "Break the bad.\nBuild the good.",
              subtitle: "Count the days since you quit something — or build a streak by showing up. Same app, two directions."),
        .init(illustration: .reset, tintTitle: "orange",
              title: "A slip isn't the end.",
              subtitle: "Reset in one tap. Your longest run, your history, and what you've learned all stay on the board."),
        .init(illustration: .privacy, tintTitle: "green",
              title: "Yours alone.",
              subtitle: "Everything lives on your iPhone. No account, no sign-up, nothing leaves the device."),
    ]

    private init(illustration: Illustration, tintTitle: String, title: String, subtitle: String) {
        self.illustration = illustration
        self.title = title
        self.subtitle = subtitle
        self.tint = TrackerPalette.color(named: tintTitle)
    }
}

struct OnboardingPageView: View {
    let page: OnboardingPage

    var body: some View {
        VStack(spacing: 36) {
            Spacer(minLength: 0)
            illustration
                .frame(height: 240)
            VStack(spacing: 14) {
                Text(page.title)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Text(page.subtitle)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 8)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var illustration: some View {
        switch page.illustration {
        case .bars: barsIllustration
        case .modes: modesIllustration
        case .reset: symbolIllustration("arrow.counterclockwise")
        case .privacy: symbolIllustration("lock.shield.fill")
        }
    }

    private func symbolIllustration(_ name: String) -> some View {
        ZStack {
            Circle().fill(page.tint.opacity(0.14)).frame(width: 200, height: 200)
            Image(systemName: name)
                .font(.system(size: 84, weight: .semibold))
                .foregroundStyle(page.tint.gradient)
        }
    }

    private var barsIllustration: some View {
        HStack(alignment: .bottom, spacing: 16) {
            ForEach(Array([70.0, 110.0, 160.0, 220.0].enumerated()), id: \.offset) { index, height in
                Capsule()
                    .fill(index == 3 ? AnyShapeStyle(page.tint.gradient)
                                     : AnyShapeStyle(page.tint.opacity(0.25 + Double(index) * 0.2)))
                    .frame(width: 34, height: height)
            }
        }
        .overlay(alignment: .top) {
            Image(systemName: "sparkle")
                .font(.title3)
                .foregroundStyle(.yellow)
                .offset(x: 55, y: -6)
        }
    }

    private var modesIllustration: some View {
        HStack(spacing: 14) {
            miniCard(icon: "cube.fill", name: "Sugar", value: "18", unit: "days", tint: .pink)
            miniCard(icon: "book.fill", name: "Reading", value: "16", unit: "streak", tint: .blue)
        }
    }

    private func miniCard(icon: String, name: String, value: String, unit: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(tint.gradient, in: Circle())
            Text(value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
            Text("\(unit)")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(name)
                .font(.subheadline.weight(.semibold))
        }
        .frame(width: 120, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(tint.opacity(0.2), lineWidth: 1))
    }
}
