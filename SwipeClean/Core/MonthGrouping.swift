import Foundation

struct MonthKey: Hashable, Comparable, Codable {
    var year: Int
    var month: Int

    var id: String { String(format: "%04d-%02d", year, month) }

    static func < (lhs: MonthKey, rhs: MonthKey) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        return lhs.month < rhs.month
    }

    static func from(date: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> MonthKey {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return MonthKey(year: parts.year ?? 1970, month: parts.month ?? 1)
    }
}

struct DatedItem: Equatable {
    var id: String
    var date: Date
}

enum MonthGrouping {
    /// Groups items by calendar month, newest month first. Items inside a month keep input order.
    static func group(_ items: [DatedItem], calendar: Calendar = Calendar(identifier: .gregorian)) -> [(MonthKey, [DatedItem])] {
        var buckets: [MonthKey: [DatedItem]] = [:]
        for item in items {
            let key = MonthKey.from(date: item.date, calendar: calendar)
            buckets[key, default: []].append(item)
        }
        return buckets.keys.sorted(by: >).map { ($0, buckets[$0] ?? []) }
    }

    static func progress(reviewed: Int, total: Int) -> Double {
        guard total > 0 else { return 0 }
        return min(1, max(0, Double(reviewed) / Double(total)))
    }
}
