import Foundation

@MainActor
final class ProgressStore: ObservableObject {
    @Published private(set) var reviewedIDs: Set<String>
    @Published private(set) var keptIDs: Set<String>
    @Published private(set) var favoriteIDs: Set<String>
    @Published private(set) var trash: [SwipeRecord]
    @Published private(set) var bytesFreed: Int64
    @Published private(set) var totalReviews: Int
    @Published private(set) var streak: StreakState
    @Published private(set) var deletesUsedToday: Int
    @Published private(set) var reviewsToday: Int

    private let defaults: UserDefaults
    private var deleteDay: String
    private var reviewDay: String

    private enum Keys {
        static let reviewed = "progress.reviewed"
        static let kept = "progress.kept"
        static let favorites = "progress.favorites"
        static let trash = "progress.trash"
        static let bytes = "progress.bytesFreed"
        static let reviews = "progress.totalReviews"
        static let streak = "progress.streak"
        static let deleteDay = "progress.deleteDay"
        static let deleteCount = "progress.deleteCount"
        static let reviewDay = "progress.reviewDay"
        static let reviewCount = "progress.reviewCount"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        reviewedIDs = Set(defaults.stringArray(forKey: Keys.reviewed) ?? [])
        keptIDs = Set(defaults.stringArray(forKey: Keys.kept) ?? [])
        favoriteIDs = Set(defaults.stringArray(forKey: Keys.favorites) ?? [])
        if let data = defaults.data(forKey: Keys.trash),
           let decoded = try? JSONDecoder().decode([SwipeRecord].self, from: data) {
            trash = decoded
        } else {
            trash = []
        }
        bytesFreed = Int64(defaults.object(forKey: Keys.bytes) as? Int ?? 0)
        if let stored = defaults.object(forKey: Keys.bytes) as? NSNumber {
            bytesFreed = stored.int64Value
        }
        totalReviews = defaults.integer(forKey: Keys.reviews)
        if let data = defaults.data(forKey: Keys.streak),
           let decoded = try? JSONDecoder().decode(StreakState.self, from: data) {
            streak = decoded
        } else {
            streak = .empty
        }
        deleteDay = defaults.string(forKey: Keys.deleteDay) ?? ""
        reviewDay = defaults.string(forKey: Keys.reviewDay) ?? ""
        let today = DailyLimit.dayStamp(for: Date())
        deletesUsedToday = DailyLimit.usedToday(
            storedDay: deleteDay,
            storedCount: defaults.integer(forKey: Keys.deleteCount),
            today: today
        )
        reviewsToday = DailyLimit.usedToday(
            storedDay: reviewDay,
            storedCount: defaults.integer(forKey: Keys.reviewCount),
            today: today
        )
    }

    var trashIDs: Set<String> { Set(trash.map(\.assetID)) }
    var trashBytes: Int64 { trash.reduce(0) { $0 + $1.byteSize } }

    func refreshDayBoundaries(now: Date = Date()) {
        let today = DailyLimit.dayStamp(for: now)
        deletesUsedToday = DailyLimit.usedToday(storedDay: deleteDay, storedCount: deletesUsedToday, today: today)
        reviewsToday = DailyLimit.usedToday(storedDay: reviewDay, storedCount: reviewsToday, today: today)
        if deleteDay != today { deleteDay = today }
        if reviewDay != today { reviewDay = today }
        persist()
    }

    func markReviewed(_ asset: LibraryAsset, action: SwipeAction) {
        refreshDayBoundaries()
        reviewedIDs.insert(asset.id)
        totalReviews += 1
        reviewsToday += 1
        reviewDay = DailyLimit.dayStamp(for: Date())
        switch action {
        case .keep:
            keptIDs.insert(asset.id)
            trash.removeAll { $0.assetID == asset.id }
        case .favorite:
            favoriteIDs.insert(asset.id)
            keptIDs.insert(asset.id)
            trash.removeAll { $0.assetID == asset.id }
        case .delete:
            keptIDs.remove(asset.id)
            if trash.contains(where: { $0.assetID == asset.id }) == false {
                trash.append(
                    SwipeRecord(
                        assetID: asset.id,
                        action: .delete,
                        byteSize: asset.byteSize,
                        monthID: asset.monthKey.id
                    )
                )
            }
        }
        streak = StreakEngine.recordActivity(on: DailyLimit.dayStamp(for: Date()), previous: streak)
        persist()
    }

    func undo(_ record: SwipeRecord) {
        reviewedIDs.remove(record.assetID)
        keptIDs.remove(record.assetID)
        favoriteIDs.remove(record.assetID)
        trash.removeAll { $0.assetID == record.assetID }
        totalReviews = max(0, totalReviews - 1)
        reviewsToday = max(0, reviewsToday - 1)
        persist()
    }

    func restoreFromTrash(ids: Set<String>) {
        trash.removeAll { ids.contains($0.assetID) }
        for id in ids {
            reviewedIDs.remove(id)
        }
        persist()
    }

    func confirmDeleted(ids: Set<String>, bytes: Int64) {
        refreshDayBoundaries()
        trash.removeAll { ids.contains($0.assetID) }
        bytesFreed += max(0, bytes)
        deletesUsedToday += ids.count
        deleteDay = DailyLimit.dayStamp(for: Date())
        persist()
    }

    func reviewedCount(inMonth monthID: String, assetIDs: [String]) -> Int {
        assetIDs.filter { reviewedIDs.contains($0) }.count
    }

    func displayedStreak(now: Date = Date()) -> Int {
        StreakEngine.displayedStreak(state: streak, today: DailyLimit.dayStamp(for: now))
    }

    private func persist() {
        defaults.set(Array(reviewedIDs), forKey: Keys.reviewed)
        defaults.set(Array(keptIDs), forKey: Keys.kept)
        defaults.set(Array(favoriteIDs), forKey: Keys.favorites)
        if let data = try? JSONEncoder().encode(trash) {
            defaults.set(data, forKey: Keys.trash)
        }
        defaults.set(NSNumber(value: bytesFreed), forKey: Keys.bytes)
        defaults.set(totalReviews, forKey: Keys.reviews)
        if let data = try? JSONEncoder().encode(streak) {
            defaults.set(data, forKey: Keys.streak)
        }
        defaults.set(deleteDay, forKey: Keys.deleteDay)
        defaults.set(deletesUsedToday, forKey: Keys.deleteCount)
        defaults.set(reviewDay, forKey: Keys.reviewDay)
        defaults.set(reviewsToday, forKey: Keys.reviewCount)
    }
}
