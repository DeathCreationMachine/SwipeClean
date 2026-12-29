import Foundation

struct DuplicateCandidate: Equatable {
    var id: String
    var pixelWidth: Int
    var pixelHeight: Int
    var createdAt: Date
    var byteSize: Int64
    var burstIdentifier: String?
    var isFavorite: Bool
}

enum DuplicateGrouping {
    /// Groups likely duplicates / near-duplicates.
    /// A group is kept only when it has 2 or more items. The suggested keeper is a favorite, else the largest file.
    static func groups(from items: [DuplicateCandidate], similarWindow: TimeInterval = 2.5) -> [[DuplicateCandidate]] {
        var remaining = items
        var result: [[DuplicateCandidate]] = []

        // Burst groups first.
        let bursts = Dictionary(grouping: remaining.filter { ($0.burstIdentifier ?? "").isEmpty == false }) {
            $0.burstIdentifier ?? ""
        }
        var claimed = Set<String>()
        for (_, members) in bursts where members.count >= 2 {
            result.append(sortedKeepersFirst(members))
            members.forEach { claimed.insert($0.id) }
        }
        remaining.removeAll { claimed.contains($0.id) }

        remaining.sort { $0.createdAt < $1.createdAt }
        var used = Set<String>()
        for i in remaining.indices {
            let seed = remaining[i]
            if used.contains(seed.id) { continue }
            var group = [seed]
            for j in remaining.indices where j > i {
                let other = remaining[j]
                if used.contains(other.id) { continue }
                if other.createdAt.timeIntervalSince(seed.createdAt) > similarWindow { break }
                if isSimilar(seed, other) {
                    group.append(other)
                }
            }
            if group.count >= 2 {
                group.forEach { used.insert($0.id) }
                result.append(sortedKeepersFirst(group))
            }
        }
        return result
    }

    static func extras(in groups: [[DuplicateCandidate]]) -> [DuplicateCandidate] {
        groups.flatMap { Array($0.dropFirst()) }
    }

    static func isSimilar(_ a: DuplicateCandidate, _ b: DuplicateCandidate) -> Bool {
        guard a.pixelWidth == b.pixelWidth, a.pixelHeight == b.pixelHeight else { return false }
        if a.byteSize > 0, b.byteSize > 0 {
            let larger = max(a.byteSize, b.byteSize)
            let delta = abs(a.byteSize - b.byteSize)
            if Double(delta) / Double(larger) <= 0.08 { return true }
        }
        return abs(a.createdAt.timeIntervalSince(b.createdAt)) <= 1.0
    }

    private static func sortedKeepersFirst(_ items: [DuplicateCandidate]) -> [DuplicateCandidate] {
        items.sorted { lhs, rhs in
            if lhs.isFavorite != rhs.isFavorite { return lhs.isFavorite && !rhs.isFavorite }
            if lhs.byteSize != rhs.byteSize { return lhs.byteSize > rhs.byteSize }
            return lhs.createdAt < rhs.createdAt
        }
    }
}
