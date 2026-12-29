import Foundation

enum OnThisDay {
    static func matches(_ date: Date, today: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> Bool {
        let a = calendar.dateComponents([.month, .day, .year], from: date)
        let b = calendar.dateComponents([.month, .day, .year], from: today)
        return a.month == b.month && a.day == b.day && a.year != b.year
    }
}
