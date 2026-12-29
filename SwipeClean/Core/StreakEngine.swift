import Foundation

struct StreakState: Equatable, Codable {
    var current: Int
    var best: Int
    var lastActiveDay: String?

    static let empty = StreakState(current: 0, best: 0, lastActiveDay: nil)
}

enum StreakEngine {
    /// Records activity for `day` (`yyyy-MM-dd`). Same-day activity does not increase the streak.
    /// A gap of more than one calendar day resets the current streak to 1.
    static func recordActivity(on day: String, previous: StreakState, calendar: Calendar = Calendar(identifier: .gregorian)) -> StreakState {
        if previous.lastActiveDay == day {
            return previous
        }
        var next = previous
        if let last = previous.lastActiveDay, isNextDay(after: last, day: day, calendar: calendar) {
            next.current = previous.current + 1
        } else {
            next.current = 1
        }
        next.best = max(previous.best, next.current)
        next.lastActiveDay = day
        return next
    }

    /// If the user skipped yesterday and has not acted today, the visible streak is 0.
    static func displayedStreak(state: StreakState, today: String, calendar: Calendar = Calendar(identifier: .gregorian)) -> Int {
        guard let last = state.lastActiveDay else { return 0 }
        if last == today { return state.current }
        if isNextDay(after: last, day: today, calendar: calendar) { return state.current }
        return 0
    }

    static func isNextDay(after previous: String, day: String, calendar: Calendar) -> Bool {
        guard let previousDate = date(from: previous, calendar: calendar),
              let dayDate = date(from: day, calendar: calendar) else { return false }
        guard let next = calendar.date(byAdding: .day, value: 1, to: previousDate) else { return false }
        return calendar.isDate(next, inSameDayAs: dayDate)
    }

    static func date(from stamp: String, calendar: Calendar) -> Date? {
        let parts = stamp.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var components = DateComponents()
        components.year = parts[0]
        components.month = parts[1]
        components.day = parts[2]
        return calendar.date(from: components)
    }
}
