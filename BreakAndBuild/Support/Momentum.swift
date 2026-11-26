import SwiftUI
import StoreKit
import Observation

/// StoreKit 2 store + entitlement for the paid tier, "The Momentum."
///
/// `isUnlocked` is derived from verified `Transaction.currentEntitlements` (any of the
/// three products) and kept live by a `Transaction.updates` listener, with a cached
/// value in UserDefaults so gated UI doesn't flash on cold launch. To test purchases in
/// the simulator, run from Xcode with the `Momentum.storekit` configuration selected in
/// the scheme (Run ▸ Options ▸ StoreKit Configuration).
@MainActor
@Observable
final class Momentum {
    static let shared = Momentum()

    nonisolated static let yearlyID = "com.zebbykhairah.BreakAndBuild.momentum.yearly"
    nonisolated static let monthlyID = "com.zebbykhairah.BreakAndBuild.momentum.monthly"
    nonisolated static let lifetimeID = "com.zebbykhairah.BreakAndBuild.momentum.lifetime"
    nonisolated static let allProductIDs = [yearlyID, monthlyID, lifetimeID]

    private static let cacheKey = "momentum.unlocked"

    private(set) var products: [Product] = []
    private(set) var isUnlocked = false
    /// True once a product load has been attempted and returned nothing (e.g. no
    /// StoreKit config in the simulator) — the paywall falls back to static prices.
    private(set) var productsUnavailable = false
    /// Whether the yearly plan's free trial applies to this Apple ID. False once the
    /// trial (or any intro offer in the group) has been used, so the paywall stops
    /// promising a trial the user won't get.
    private(set) var trialAvailable = true

    #if DEBUG
    private let debugOverride: Bool?
    #endif
    private var updatesListener: Task<Void, Never>?

    private init() {
        isUnlocked = UserDefaults.standard.bool(forKey: Self.cacheKey)
        #if DEBUG
        if CommandLine.arguments.contains("-momentumUnlocked") { debugOverride = true }
        else if CommandLine.arguments.contains("-momentumLocked") { debugOverride = false }
        else { debugOverride = nil }
        if let debugOverride { isUnlocked = debugOverride }
        #endif

        updatesListener = Task { [weak self] in
            for await update in Transaction.updates {
                guard case .verified(let transaction) = update else { continue }
                await transaction.finish()
                await self?.refresh()
            }
        }
        Task { await refresh() }
    }

    // MARK: - Products

    func loadProducts() async {
        do {
            let loaded = try await Product.products(for: Self.allProductIDs)
            products = loaded.sorted { rank($0.id) < rank($1.id) }
            productsUnavailable = loaded.isEmpty
            if let subscription = product(for: .annual)?.subscription {
                trialAvailable = subscription.introductoryOffer?.paymentMode == .freeTrial
                    ? await subscription.isEligibleForIntroOffer
                    : false
            }
        } catch {
            productsUnavailable = true
        }
    }

    private func rank(_ id: String) -> Int {
        switch id {
        case Self.yearlyID: 0
        case Self.monthlyID: 1
        default: 2
        }
    }

    func product(for plan: Plan) -> Product? {
        products.first { $0.id == plan.productID }
    }

    /// A localized price string, falling back to a static value when products
    /// haven't loaded (e.g. no StoreKit configuration active).
    func priceLabel(for plan: Plan) -> String {
        guard let product = product(for: plan) else { return plan.fallbackPrice }
        switch plan {
        case .annual: return "\(product.displayPrice) / yr"
        case .monthly: return "\(product.displayPrice) / mo"
        case .lifetime: return product.displayPrice
        }
    }

    var annualHasFreeTrial: Bool {
        product(for: .annual)?.subscription?.introductoryOffer?.paymentMode == .freeTrial
    }

    // MARK: - Entitlement

    func refresh() async {
        await loadProducts()
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               Self.allProductIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                unlocked = true
            }
        }
        setUnlocked(unlocked)
    }

    private func setUnlocked(_ value: Bool) {
        #if DEBUG
        if let debugOverride { isUnlocked = debugOverride; return }
        #endif
        isUnlocked = value
        UserDefaults.standard.set(value, forKey: Self.cacheKey)
    }

    // MARK: - Purchase / restore

    enum PurchaseOutcome: Equatable {
        case success, pending, cancelled, failed(String)
    }

    func purchase(_ plan: Plan) async -> PurchaseOutcome {
        guard let product = product(for: plan) else {
            return .failed("This purchase isn't available right now.")
        }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    setUnlocked(true)
                    return .success
                case .unverified:
                    return .failed("That purchase couldn't be verified.")
                }
            case .pending:
                return .pending
            case .userCancelled:
                return .cancelled
            @unknown default:
                return .failed("Something went wrong.")
            }
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    /// Re-syncs purchases with the App Store. Returns whether The Momentum is unlocked afterwards.
    @discardableResult
    func restore() async -> Bool {
        try? await AppStore.sync()
        await refresh()
        return isUnlocked
    }

    func subtitle(for plan: Plan) -> String? {
        if plan == .annual && !trialAvailable { return "Best value" }
        return plan.subtitle
    }

    // MARK: - Plans

    enum Plan: String, CaseIterable, Identifiable {
        case annual, monthly, lifetime
        var id: String { rawValue }

        var productID: String {
            switch self {
            case .annual: Momentum.yearlyID
            case .monthly: Momentum.monthlyID
            case .lifetime: Momentum.lifetimeID
            }
        }
        var title: String {
            switch self {
            case .annual: "Yearly"
            case .monthly: "Monthly"
            case .lifetime: "Lifetime"
            }
        }
        var subtitle: String? {
            switch self {
            case .annual: "7-day free trial · best value"
            case .monthly: nil
            case .lifetime: "Pay once, yours forever"
            }
        }
        var fallbackPrice: String {
            switch self {
            case .annual: "$24.99 / yr"
            case .monthly: "$3.99 / mo"
            case .lifetime: "$49.99"
            }
        }
    }
}
