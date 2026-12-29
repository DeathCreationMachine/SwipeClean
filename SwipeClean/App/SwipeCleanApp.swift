import SwiftUI

@main
struct SwipeCleanApp: App {
    @StateObject private var model = AppModel()
    @StateObject private var language = LanguageStore.shared

    private var colorScheme: ColorScheme? {
        switch model.settings.appearance {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(language)
                .environment(\.locale, language.locale)
                .environment(\.layoutDirection, language.layoutDirection)
                .preferredColorScheme(colorScheme)
        }
    }
}
