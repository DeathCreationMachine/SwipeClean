import SwiftUI
import UIKit

enum Theme {
    static let accent = Color(red: 1.00, green: 0.357, blue: 0.451)
    static let success = Color(red: 0.18, green: 0.72, blue: 0.52)
    static let gold = Color(red: 1.00, green: 0.78, blue: 0.30)
    static let ink = Color(red: 0.09, green: 0.10, blue: 0.14)

    static let bg = adaptive(
        dark: UIColor(red: 0.07, green: 0.08, blue: 0.11, alpha: 1),
        light: UIColor(red: 0.98, green: 0.96, blue: 0.94, alpha: 1)
    )
    static let surface = adaptive(
        dark: UIColor(red: 0.13, green: 0.14, blue: 0.18, alpha: 1),
        light: UIColor(red: 1, green: 1, blue: 1, alpha: 1)
    )
    static let text = adaptive(
        dark: .white,
        light: UIColor(red: 0.09, green: 0.10, blue: 0.14, alpha: 1)
    )
    static let sub = adaptive(
        dark: UIColor(white: 1, alpha: 0.64),
        light: UIColor(red: 0.09, green: 0.10, blue: 0.14, alpha: 0.62)
    )
    static let line = adaptive(
        dark: UIColor(white: 1, alpha: 0.12),
        light: UIColor(white: 0, alpha: 0.10)
    )

    static let radius: CGFloat = 18

    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .system(size: size, weight: .heavy, design: .rounded)
    }

    static func rounded(_ style: Font.TextStyle, weight: Font.Weight = .semibold) -> Font {
        .system(style, design: .rounded).weight(weight)
    }

    private static func adaptive(dark: UIColor, light: UIColor) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .light ? light : dark })
    }
}

struct ScreenBackground: ViewModifier {
    func body(content: Content) -> some View {
        content.background(Theme.bg.ignoresSafeArea())
    }
}

extension View {
    func screenBackground() -> some View {
        modifier(ScreenBackground())
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var fill: Color = Theme.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.rounded(.headline, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
            .background(fill.opacity(configuration.isPressed ? 0.82 : 1), in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 1)
            )
    }
}

extension View {
    func cardBackground() -> some View {
        modifier(CardBackground())
    }
}
