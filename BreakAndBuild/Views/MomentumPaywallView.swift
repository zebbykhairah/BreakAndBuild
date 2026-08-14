import SwiftUI

struct MomentumPaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selected: Momentum.Plan = .annual
    @State private var working = false
    @State private var errorMessage: String?

    private var momentum: Momentum { .shared }
    private let accent = LinearGradient(colors: [Color(red: 0.078, green: 0.722, blue: 0.651),
                                                 Color(red: 0.29, green: 0.937, blue: 0.769)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing)

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header
                features
                plans
                cta
                footnote
                #if DEBUG
                debugLine
                #endif
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 28)
        }
        .background(Color(.systemGroupedBackground))
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.secondary)
            }
            .padding(14)
        }
        .task { await momentum.loadProducts() }
        .alert("Purchase", isPresented: Binding(get: { errorMessage != nil },
                                                set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "bolt.heart.fill")
                .font(.system(size: 46))
                .foregroundStyle(accent)
                .padding(.bottom, 2)
            Text("The Momentum")
                .font(.system(size: 30, weight: .bold, design: .rounded))
            Text("Your coach for the hard moments — private, and on your side.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
        }
        .padding(.top, 44)
    }

    private var features: some View {
        VStack(spacing: 12) {
            feature("heart.text.square.fill", "Your Why",
                    "Record the real reason you started — and let it find you right when the urge hits.")
            feature("wind", "Ride It Out",
                    "In-the-moment support when a craving strikes: breathe, remember, and let it pass.")
            feature("sparkles", "Momentum Reflections",
                    "Personal insight into your patterns, generated privately on your device.")
            feature("trophy.fill", "Trophy Shelf",
                    "Every milestone you reach, kept forever — a slip never takes a trophy back.")
        }
    }

    private func feature(_ icon: String, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(accent)
                .frame(width: 34, height: 34)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(body).font(.subheadline).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    private var plans: some View {
        VStack(spacing: 10) {
            ForEach(Momentum.Plan.allCases) { plan in
                Button { selected = plan } label: { planRow(plan) }
                    .buttonStyle(.plain)
            }
        }
        .padding(.top, 4)
    }

    private func planRow(_ plan: Momentum.Plan) -> some View {
        let isOn = selected == plan
        return HStack(spacing: 12) {
            Image(systemName: isOn ? "largecircle.fill.circle" : "circle")
                .font(.title3)
                .foregroundStyle(isOn ? AnyShapeStyle(accent) : AnyShapeStyle(Color.secondary))
            VStack(alignment: .leading, spacing: 2) {
                Text(plan.title).font(.headline)
                if let sub = plan.subtitle {
                    Text(sub).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(momentum.priceLabel(for: plan)).font(.subheadline.weight(.semibold)).monospacedDigit()
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isOn ? Color(red: 0.078, green: 0.722, blue: 0.651) : .clear, lineWidth: 2)
        )
    }

    private var cta: some View {
        VStack(spacing: 10) {
            Button {
                working = true
                Task {
                    let outcome = await momentum.purchase(selected)
                    working = false
                    switch outcome {
                    case .success: dismiss()
                    case .cancelled: break
                    case .pending: errorMessage = "Your purchase is pending approval. You'll get access once it clears."
                    case .failed(let message): errorMessage = message
                    }
                }
            } label: {
                Group {
                    if working { ProgressView().tint(.white) }
                    else { Text(selected == .annual ? "Start free trial" : "Unlock The Momentum") }
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .foregroundStyle(.white)
                .background(accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .disabled(working)

            Button("Restore purchase") {
                Task { await momentum.restore() }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding(.top, 4)
    }

    private var footnote: some View {
        Text("Reflections are generated on your device with Apple Intelligence where available — nothing leaves your phone. Cancel anytime.")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
    }

    #if DEBUG
    // Temporary diagnostic: green = StoreKit config is active and products loaded;
    // red = no products (config not being applied). Remove before release.
    private var debugLine: some View {
        let count = momentum.products.count
        return Text(count == 0
                    ? "⚠️ StoreKit: 0 products — config not active"
                    : "✅ StoreKit: \(count) products loaded")
            .font(.caption2.monospaced())
            .foregroundStyle(count == 0 ? .red : .green)
            .padding(8)
            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 8))
    }
    #endif
}
