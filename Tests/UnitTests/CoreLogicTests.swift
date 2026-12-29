import XCTest
@testable import SwipeClean

final class CoreLogicTests: XCTestCase {
    func testByteFormatting() {
        XCTAssertEqual(ByteFormat.string(from: 0), "0 B")
        XCTAssertEqual(ByteFormat.string(from: 512), "512 B")
        XCTAssertEqual(ByteFormat.string(from: 1024), "1 KB")
        XCTAssertEqual(ByteFormat.string(from: 1536), "1.5 KB")
        XCTAssertEqual(ByteFormat.string(from: 1_048_576), "1 MB")
        XCTAssertEqual(ByteFormat.string(from: 1_073_741_824), "1 GB")
        XCTAssertEqual(ByteFormat.gigabytes(from: 1_073_741_824), 1.0, accuracy: 0.0001)
    }

    func testMonthGroupingNewestFirst() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let items = [
            DatedItem(id: "a", date: date(2026, 1, 4, calendar)),
            DatedItem(id: "b", date: date(2025, 12, 20, calendar)),
            DatedItem(id: "c", date: date(2026, 1, 18, calendar)),
        ]
        let groups = MonthGrouping.group(items, calendar: calendar)
        XCTAssertEqual(groups.map(\.0), [MonthKey(year: 2026, month: 1), MonthKey(year: 2025, month: 12)])
        XCTAssertEqual(groups[0].1.map(\.id), ["a", "c"])
        XCTAssertEqual(MonthGrouping.progress(reviewed: 2, total: 8), 0.25, accuracy: 0.0001)
        XCTAssertEqual(MonthGrouping.progress(reviewed: 0, total: 0), 0)
    }

    func testDailyLimit() {
        XCTAssertEqual(DailyLimit.remaining(usedToday: 4, isPro: false), 11)
        XCTAssertNil(DailyLimit.remaining(usedToday: 4, isPro: true))
        XCTAssertTrue(DailyLimit.canDelete(count: 15, usedToday: 0, isPro: false))
        XCTAssertFalse(DailyLimit.canDelete(count: 1, usedToday: 15, isPro: false))
        XCTAssertTrue(DailyLimit.canDelete(count: 40, usedToday: 15, isPro: true))
        XCTAssertEqual(DailyLimit.allowedCount(requested: 9, usedToday: 12, isPro: false), 3)
        XCTAssertEqual(DailyLimit.usedToday(storedDay: "2026-12-28", storedCount: 9, today: "2026-12-29"), 0)
        XCTAssertEqual(DailyLimit.usedToday(storedDay: "2026-12-29", storedCount: 9, today: "2026-12-29"), 9)
    }

    func testStreaks() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        var state = StreakState.empty
        state = StreakEngine.recordActivity(on: "2026-12-27", previous: state, calendar: calendar)
        XCTAssertEqual(state.current, 1)
        state = StreakEngine.recordActivity(on: "2026-12-27", previous: state, calendar: calendar)
        XCTAssertEqual(state.current, 1)
        state = StreakEngine.recordActivity(on: "2026-12-28", previous: state, calendar: calendar)
        XCTAssertEqual(state.current, 2)
        XCTAssertEqual(state.best, 2)
        XCTAssertEqual(StreakEngine.displayedStreak(state: state, today: "2026-12-29", calendar: calendar), 2)
        XCTAssertEqual(StreakEngine.displayedStreak(state: state, today: "2026-12-30", calendar: calendar), 0)
        state = StreakEngine.recordActivity(on: "2026-12-30", previous: state, calendar: calendar)
        XCTAssertEqual(state.current, 1)
        XCTAssertEqual(state.best, 2)
    }

    func testSwipeDecisionUsesPhysicalDirections() {
        XCTAssertEqual(SwipeDecision.action(translation: CGSize(width: -140, height: 10)), .delete)
        XCTAssertEqual(SwipeDecision.action(translation: CGSize(width: 140, height: -8)), .keep)
        XCTAssertEqual(SwipeDecision.action(translation: CGSize(width: 10, height: -160)), .favorite)
        XCTAssertNil(SwipeDecision.action(translation: CGSize(width: 20, height: 10)))
    }

    func testDuplicateGroupingAndReviewPolicy() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let items = [
            DuplicateCandidate(id: "keep", pixelWidth: 100, pixelHeight: 100, createdAt: now, byteSize: 2000, burstIdentifier: nil, isFavorite: true),
            DuplicateCandidate(id: "extra", pixelWidth: 100, pixelHeight: 100, createdAt: now.addingTimeInterval(0.4), byteSize: 1980, burstIdentifier: nil, isFavorite: false),
            DuplicateCandidate(id: "other", pixelWidth: 80, pixelHeight: 80, createdAt: now, byteSize: 900, burstIdentifier: nil, isFavorite: false),
        ]
        let groups = DuplicateGrouping.groups(from: items)
        XCTAssertEqual(groups.count, 1)
        XCTAssertEqual(groups[0].first?.id, "keep")
        XCTAssertEqual(DuplicateGrouping.extras(in: groups).map(\.id), ["extra"])

        XCTAssertFalse(ReviewPromptPolicy.shouldRequest(launchCount: 1, bytesFreedThisSession: 600_000_000, alreadyPrompted: false))
        XCTAssertTrue(ReviewPromptPolicy.shouldRequest(launchCount: 2, bytesFreedThisSession: 600_000_000, alreadyPrompted: false))
        XCTAssertFalse(ReviewPromptPolicy.shouldRequest(launchCount: 3, bytesFreedThisSession: 600_000_000, alreadyPrompted: true))
        XCTAssertEqual(LevelProgress.level(forReviews: 0), 1)
        XCTAssertEqual(LevelProgress.level(forReviews: 50), 2)
        XCTAssertTrue(LevelProgress.didLevelUp(previousReviews: 49, newReviews: 50))
    }

    func testOnThisDayIgnoresCurrentYear() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = date(2026, 12, 29, calendar)
        XCTAssertTrue(OnThisDay.matches(date(2024, 12, 29, calendar), today: today, calendar: calendar))
        XCTAssertFalse(OnThisDay.matches(date(2026, 12, 29, calendar), today: today, calendar: calendar))
        XCTAssertFalse(OnThisDay.matches(date(2024, 12, 28, calendar), today: today, calendar: calendar))
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }
}
