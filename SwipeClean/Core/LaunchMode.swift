import Foundation

enum LaunchMode {
    static var isDemo: Bool {
        ProcessInfo.processInfo.arguments.contains("-demo")
    }
}

enum AppearanceChoice: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .system: return "appearance.system"
        case .light: return "appearance.light"
        case .dark: return "appearance.dark"
        }
    }
}
