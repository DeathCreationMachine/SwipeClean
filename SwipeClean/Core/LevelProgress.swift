import Foundation

enum LevelProgress {
    /// XP from reviewing photos. Every 50 reviews is a new level, starting at level 1.
    static func level(forReviews reviews: Int) -> Int {
        max(1, (max(0, reviews) / 50) + 1)
    }

    static func reviewsIntoLevel(_ reviews: Int) -> Int {
        max(0, reviews) % 50
    }

    static func progress(forReviews reviews: Int) -> Double {
        Double(reviewsIntoLevel(reviews)) / 50.0
    }

    static func didLevelUp(previousReviews: Int, newReviews: Int) -> Bool {
        level(forReviews: newReviews) > level(forReviews: previousReviews)
    }
}
