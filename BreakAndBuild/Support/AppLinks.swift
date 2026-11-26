import Foundation

/// Public web pages (GitHub Pages, from `docs/`) and the legal links App Review
/// requires in the purchase flow for auto-renewable subscriptions.
enum AppLinks {
    static let support = URL(string: "https://zebbykhairah.github.io/BreakAndBuild/")!
    static let privacyPolicy = URL(string: "https://zebbykhairah.github.io/BreakAndBuild/privacy.html")!
    /// Apple's Standard EULA — the app uses it rather than a custom license.
    static let termsOfUse = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
}
