import Foundation
import Observation

/// Tells the user when a newer version of the app is on the App Store, since iOS
/// installs automatic updates on its own schedule (or not at all if they're off).
///
/// Asks Apple's public App Store lookup for the latest version number, at most every
/// 12 hours. The request carries only the app's ID (and the device's region, to ask the
/// right storefront); no user data. A dismissed version isn't shown again; the next one is.
@MainActor
@Observable
final class UpdateChecker {
    static let shared = UpdateChecker()

    static let appStoreID = "6800616062"
    private static let checkInterval: TimeInterval = 12 * 3600
    private static let lastCheckKey = "updateCheck.lastCheck"
    private static let latestVersionKey = "updateCheck.latestVersion"
    private static let dismissedVersionKey = "updateCheck.dismissedVersion"

    /// The newer App Store version to offer, or nil when there's nothing to show.
    private(set) var availableVersion: String?
    private(set) var storeURL = URL(string: "https://apps.apple.com/app/id\(UpdateChecker.appStoreID)")!

    private let defaults = UserDefaults.standard

    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    func checkIfNeeded() async {
        #if DEBUG
        if CommandLine.arguments.contains("-showUpdateBanner") { availableVersion = "99.0"; return }
        if LaunchFlags.screenshotMode { return }
        #endif
        // Show what we already know straight away; refresh it if the last check is old.
        if let cached = defaults.string(forKey: Self.latestVersionKey) { apply(latest: cached) }

        let lastCheck = defaults.object(forKey: Self.lastCheckKey) as? Date ?? .distantPast
        guard Date.now.timeIntervalSince(lastCheck) > Self.checkInterval else { return }
        defaults.set(Date.now, forKey: Self.lastCheckKey)

        guard let latest = await fetchLatestVersion() else { return }
        defaults.set(latest, forKey: Self.latestVersionKey)
        apply(latest: latest)
    }

    func dismiss() {
        if let availableVersion { defaults.set(availableVersion, forKey: Self.dismissedVersionKey) }
        availableVersion = nil
    }

    private func apply(latest: String) {
        let isNewer = Self.isVersion(latest, newerThan: Self.currentVersion)
        let dismissed = defaults.string(forKey: Self.dismissedVersionKey) == latest
        availableVersion = isNewer && !dismissed ? latest : nil
    }

    private func fetchLatestVersion() async -> String? {
        var components = URLComponents(string: "https://itunes.apple.com/lookup")!
        var query = [URLQueryItem(name: "id", value: Self.appStoreID)]
        if let region = Locale.current.region?.identifier, region.count == 2 {
            query.append(URLQueryItem(name: "country", value: region.lowercased()))
        }
        components.queryItems = query
        let request = URLRequest(url: components.url!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let result = try? JSONDecoder().decode(Lookup.self, from: data).results.first else { return nil }

        // Don't offer an update this device's iOS can't install.
        if let minimumOS = result.minimumOsVersion {
            let os = ProcessInfo.processInfo.operatingSystemVersion
            let current = "\(os.majorVersion).\(os.minorVersion).\(os.patchVersion)"
            if Self.isVersion(minimumOS, newerThan: current) { return nil }
        }
        if let link = result.trackViewUrl, let url = URL(string: link) { storeURL = url }
        return result.version
    }

    private struct Lookup: Decodable {
        struct Result: Decodable {
            let version: String
            let minimumOsVersion: String?
            let trackViewUrl: String?
        }
        let results: [Result]
    }

    /// Numeric, component-wise comparison: "2.10" is newer than "2.9", "2.1" equals "2.1.0".
    nonisolated static func isVersion(_ a: String, newerThan b: String) -> Bool {
        let lhs = a.split(separator: ".").map { Int($0) ?? 0 }
        let rhs = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(lhs.count, rhs.count) {
            let x = i < lhs.count ? lhs[i] : 0, y = i < rhs.count ? rhs[i] : 0
            if x != y { return x > y }
        }
        return false
    }
}
