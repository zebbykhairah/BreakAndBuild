import Foundation

/// When to ask for an App Store rating: right after the user dismisses a milestone
/// celebration (a moment they feel good about the app), from the 1-week milestone on,
/// and at most once per app version. iOS adds its own limit (3 prompts a year) and may
/// decide not to show the prompt at all, so this is only ever a request.
enum ReviewPrompt {
    static let minimumMilestoneDays = 7
    private static let lastVersionKey = "reviewPrompt.lastVersion"

    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    /// Whether to ask after this milestone. Records the ask, so it returns true once per version.
    static func shouldAsk(afterMilestoneDays days: Int, defaults: UserDefaults = .standard) -> Bool {
        #if DEBUG
        if LaunchFlags.screenshotMode { return false }
        #endif
        guard days >= minimumMilestoneDays else { return false }
        let version = currentVersion
        guard defaults.string(forKey: lastVersionKey) != version else { return false }
        defaults.set(version, forKey: lastVersionKey)
        return true
    }
}
