import Foundation

enum MediaKind: String, Codable {
    case photo
    case video
}

struct LibraryAsset: Identifiable, Hashable {
    var id: String
    var createdAt: Date
    var pixelWidth: Int
    var pixelHeight: Int
    var kind: MediaKind
    var isScreenshot: Bool
    var isFavorite: Bool
    var duration: TimeInterval
    var byteSize: Int64
    var burstIdentifier: String?
    var isSelfie: Bool

    var monthKey: MonthKey { MonthKey.from(date: createdAt) }
}

enum PileKind: Hashable, Identifiable {
    case month(MonthKey)
    case screenshots
    case duplicates
    case bigVideos
    case selfies
    case random
    case onThisDay

    var id: String {
        switch self {
        case .month(let key): return "month-\(key.id)"
        case .screenshots: return "screenshots"
        case .duplicates: return "duplicates"
        case .bigVideos: return "bigVideos"
        case .selfies: return "selfies"
        case .random: return "random"
        case .onThisDay: return "onThisDay"
        }
    }

    var isProOnly: Bool {
        switch self {
        case .duplicates, .bigVideos: return true
        default: return false
        }
    }
}

struct SwipeRecord: Codable, Equatable {
    var assetID: String
    var action: SwipeAction
    var byteSize: Int64
    var monthID: String
}

struct MonthProgress: Equatable {
    var key: MonthKey
    var total: Int
    var reviewed: Int
    var bytes: Int64

    var fraction: Double { MonthGrouping.progress(reviewed: reviewed, total: total) }
}
