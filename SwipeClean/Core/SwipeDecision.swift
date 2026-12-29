import Foundation
import CoreGraphics

enum SwipeAction: String, Codable, Equatable {
    case delete
    case keep
    case favorite
}

enum SwipeDecision {
    static let horizontalThreshold: CGFloat = 110
    static let verticalThreshold: CGFloat = 120

    /// Physical directions stay the same in RTL: left deletes, right keeps, up favorites.
    static func action(translation: CGSize) -> SwipeAction? {
        let dx = translation.width
        let dy = translation.height
        if dy < -verticalThreshold && abs(dy) > abs(dx) {
            return .favorite
        }
        if dx <= -horizontalThreshold && abs(dx) >= abs(dy) {
            return .delete
        }
        if dx >= horizontalThreshold && abs(dx) >= abs(dy) {
            return .keep
        }
        return nil
    }
}
