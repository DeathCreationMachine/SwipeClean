import Foundation

enum DailyLimit {
    static let freeDeletesPerDay = AppConfig.freeDeletesPerDay

    /// Remaining deletes for today. `nil` means unlimited (Pro).
    static func remaining(usedToday: Int, isPro: Bool, limit: Int = freeDeletesPerDay) -> Int? {
        if isPro { return nil }
        return max(0, limit - max(0, usedToday))
    }

    static func canDelete(count: Int, usedToday: Int, isPro: Bool, limit: Int = freeDeletesPerDay) -> Bool {
        guard count > 0 else { return true }
        if isPro { return true }
        return max(0, usedToday) + count <= limit
    }

    static func allowedCount(requested: Int, usedToday: Int, isPro: Bool, limit: Int = freeDeletesPerDay) -> Int {
        let wanted = max(0, requested)
        if isPro { return wanted }
        let left = remaining(usedToday: usedToday, isPro: false, limit: limit) ?? 0
        return min(wanted, left)
    }

    /// Day stamp in the given calendar, used to reset the free quota at local midnight.
    static func dayStamp(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func usedToday(storedDay: String?, storedCount: Int, today: String) -> Int {
        storedDay == today ? max(0, storedCount) : 0
    }
}
