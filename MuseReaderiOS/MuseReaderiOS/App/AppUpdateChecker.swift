import Foundation
#if canImport(UIKit) && !os(Android)
import UIKit
#endif
#if os(Android)
import SkipFuse
#endif

/// A newer store version this device can install.
struct AppUpdateOffer: Equatable, Sendable {
    /// What "Close" remembers, so the banner comes back only for a later version.
    let id: String
}

/// Looks for a newer Aria in the store once per launch: Google Play's in-app update check on
/// Android (AriaAppUpdate.kt), the App Store's public lookup on iOS. Nothing about the user is sent.
enum AppUpdateChecker {
    nonisolated static let appStoreID = "6779437781"
    nonisolated private static let dismissedKey = "Aria.DismissedAppUpdate"

    static func availableUpdate() async -> AppUpdateOffer? {
        guard let offer = await storeOffer() else {
            return nil
        }
        return UserDefaults.standard.string(forKey: dismissedKey) == offer.id ? nil : offer
    }

    static func dismiss(_ offer: AppUpdateOffer) {
        UserDefaults.standard.set(offer.id, forKey: dismissedKey)
    }

    #if os(Android)
    private static func storeOffer() async -> AppUpdateOffer? {
        // Blocks on Play's answer, so it runs off the main thread.
        let versionCode: Int = await Task.detached(priority: .utility) {
            do {
                let update = try AnyDynamicObject(className: "aria.skip.AriaAppUpdate")
                let code: Int? = try update.availableVersionCode()
                return code ?? 0
            } catch {
                print("Aria update check failed: \(error)")
                return 0
            }
        }.value
        return versionCode > 0 ? AppUpdateOffer(id: "android:\(versionCode)") : nil
    }

    @MainActor
    static func startUpdate() {
        do {
            let update = try AnyDynamicObject(className: "aria.skip.AriaAppUpdate")
            try update.start() as Void
        } catch {
            print("Aria update start failed: \(error)")
        }
    }
    #else
    private struct LookupResponse: Decodable {
        struct Result: Decodable {
            let version: String
            let minimumOsVersion: String?
        }
        let results: [Result]
    }

    private static func storeOffer() async -> AppUpdateOffer? {
        guard let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
            return nil
        }
        var components = URLComponents(string: "https://itunes.apple.com/lookup")
        components?.queryItems = [URLQueryItem(name: "id", value: appStoreID)]
        if let region = Locale.current.region?.identifier {
            components?.queryItems?.append(URLQueryItem(name: "country", value: region.lowercased()))
        }
        guard let url = components?.url else {
            return nil
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.httpMethod = "GET"
        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let store = (try? JSONDecoder().decode(LookupResponse.self, from: data))?.results.first,
              isVersion(store.version, newerThan: current)
        else {
            return nil
        }
        // A version this device's system can't run isn't offered.
        if let minimum = store.minimumOsVersion,
           isVersion(minimum, newerThan: systemVersion) {
            return nil
        }
        return AppUpdateOffer(id: "ios:\(store.version)")
    }

    private static var systemVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }

    @MainActor
    static func startUpdate() {
        guard let url = URL(string: "itms-apps://apps.apple.com/app/id\(appStoreID)") else {
            return
        }
        UIApplication.shared.open(url)
    }
    #endif

    /// Compares dotted versions number by number ("7.10" is newer than "7.9.2").
    nonisolated static func isVersion(_ candidate: String, newerThan current: String) -> Bool {
        let lhs = candidate.split(separator: ".").map { Int($0) ?? 0 }
        let rhs = current.split(separator: ".").map { Int($0) ?? 0 }
        for index in 0..<max(lhs.count, rhs.count) {
            let a = index < lhs.count ? lhs[index] : 0
            let b = index < rhs.count ? rhs[index] : 0
            if a != b {
                return a > b
            }
        }
        return false
    }
}
