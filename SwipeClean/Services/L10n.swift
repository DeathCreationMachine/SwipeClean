import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case en
    case ar

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .system: return "language.system"
        case .en: return "language.english"
        case .ar: return "language.arabic"
        }
    }
}

@MainActor
final class LanguageStore: ObservableObject {
    static let shared = LanguageStore()
    static let storageKey = "appLanguageOverride"

    @Published var choice: AppLanguage {
        didSet { persist() }
    }

    init() {
        let raw = UserDefaults.standard.string(forKey: Self.storageKey) ?? AppLanguage.system.rawValue
        choice = AppLanguage(rawValue: raw) ?? .system
    }

    var resolvedCode: String {
        switch choice {
        case .en: return "en"
        case .ar: return "ar"
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            return preferred.hasPrefix("ar") ? "ar" : "en"
        }
    }

    var locale: Locale { Locale(identifier: resolvedCode) }

    var isArabic: Bool { resolvedCode == "ar" }

    var layoutDirection: LayoutDirection { isArabic ? .rightToLeft : .leftToRight }

    func set(_ language: AppLanguage) {
        choice = language
    }

    private func persist() {
        UserDefaults.standard.set(choice.rawValue, forKey: Self.storageKey)
        if choice == .system {
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        } else {
            UserDefaults.standard.set([choice.rawValue], forKey: "AppleLanguages")
        }
    }
}

enum L10n {
    @MainActor
    static var locale: Locale { LanguageStore.shared.locale }

    @MainActor
    static func t(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), locale: locale)
    }

    @MainActor
    static func t(_ key: String, _ arguments: CVarArg...) -> String {
        let format = t(key)
        return String(format: format, locale: locale, arguments: arguments)
    }
}

extension Text {
    @MainActor
    init(l10n key: String) {
        self.init(L10n.t(key))
    }
}
