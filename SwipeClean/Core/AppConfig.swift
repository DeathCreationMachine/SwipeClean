import Foundation

/// Single Swift source for the user-facing app name and store identifiers.
/// The Home Screen name also lives in Info.plist `CFBundleDisplayName` (kept in sync with `displayName`).
enum AppConfig {
    static let displayName = "SwipeBloom"
    static let displayNameArabic = "سوايب بلوم"

    /// Brand shown inside the app; follows the in-app language (Arabic UI shows the Arabic name).
    @MainActor
    static var localizedDisplayName: String {
        LanguageStore.shared.isArabic ? displayNameArabic : displayName
    }
    static let ownerBrand = "SQUiDSAiF"
    static let supportEmail = "squidsaifsupport@gmail.com"
    static let bundleID = "com.khalidsaif.swipeclean"

    static let privacyPolicyURL = URL(string: "https://deathcreationmachine.github.io/SwipeClean/privacy.html")!
    static let supportURL = URL(string: "https://deathcreationmachine.github.io/SwipeClean/support.html")!
    static let termsOfUseURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    static let revenueCatAPIKeyInfoPlistKey = "RC_API_KEY"
    static let entitlementID = "pro"

    static let weeklyProductID = "com.khalidsaif.swipeclean.pro.weekly"
    static let yearlyProductID = "com.khalidsaif.swipeclean.pro.yearly"
    static let lifetimeProductID = "com.khalidsaif.swipeclean.pro.lifetime"
    static let productIDs = [weeklyProductID, yearlyProductID, lifetimeProductID]

    static let freeDeletesPerDay = 15
    static let dailyGoalReviews = 20
    static let ratingBytesThreshold: Int64 = 500 * 1024 * 1024
    static let bigVideoBytesThreshold: Int64 = 50 * 1024 * 1024
    static let randomPileLimit = 40

    static var revenueCatAPIKey: String {
        (Bundle.main.object(forInfoDictionaryKey: revenueCatAPIKeyInfoPlistKey) as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    static var hasUsableRevenueCatKey: Bool {
        let key = revenueCatAPIKey
        return key.hasPrefix("appl_") && !key.uppercased().contains("PLACEHOLDER") && !key.contains("YOUR_")
    }
}
