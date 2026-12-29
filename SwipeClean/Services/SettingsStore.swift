import Foundation
import Combine

@MainActor
final class SettingsStore: ObservableObject {
    @Published var soundsEnabled: Bool {
        didSet { UserDefaults.standard.set(soundsEnabled, forKey: Keys.sounds) }
    }
    @Published var hapticsEnabled: Bool {
        didSet { UserDefaults.standard.set(hapticsEnabled, forKey: Keys.haptics) }
    }
    @Published var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.onboarding) }
    }
    @Published var hasSeenPaywallAfterOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasSeenPaywallAfterOnboarding, forKey: Keys.paywall) }
    }
    @Published var launchCount: Int {
        didSet { UserDefaults.standard.set(launchCount, forKey: Keys.launches) }
    }
    @Published var hasRequestedReview: Bool {
        didSet { UserDefaults.standard.set(hasRequestedReview, forKey: Keys.review) }
    }
    @Published var appearance: AppearanceChoice {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: Keys.appearance) }
    }
    @Published var reviewPromptedVersion: String {
        didSet { UserDefaults.standard.set(reviewPromptedVersion, forKey: Keys.reviewVersion) }
    }

    private enum Keys {
        static let sounds = "settings.sounds"
        static let haptics = "settings.haptics"
        static let onboarding = "settings.onboarding"
        static let paywall = "settings.paywallAfterOnboarding"
        static let launches = "settings.launchCount"
        static let review = "settings.requestedReview"
        static let appearance = "settings.appearance"
        static let reviewVersion = "settings.reviewVersion"
    }

    init() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: Keys.sounds) == nil { defaults.set(true, forKey: Keys.sounds) }
        if defaults.object(forKey: Keys.haptics) == nil { defaults.set(true, forKey: Keys.haptics) }
        soundsEnabled = defaults.bool(forKey: Keys.sounds)
        hapticsEnabled = defaults.bool(forKey: Keys.haptics)
        hasCompletedOnboarding = defaults.bool(forKey: Keys.onboarding)
        hasSeenPaywallAfterOnboarding = defaults.bool(forKey: Keys.paywall)
        launchCount = defaults.integer(forKey: Keys.launches)
        hasRequestedReview = defaults.bool(forKey: Keys.review)
        appearance = AppearanceChoice(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        reviewPromptedVersion = defaults.string(forKey: Keys.reviewVersion) ?? ""
    }

    func recordLaunch() {
        launchCount += 1
    }
}
