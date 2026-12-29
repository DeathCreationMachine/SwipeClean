import Foundation
import Photos
import UIKit
import ImageIO

enum PhotoAccess: Equatable {
    case notDetermined
    case denied
    case limited
    case authorized
}

@MainActor
final class PhotoLibraryService: ObservableObject {
    @Published private(set) var access: PhotoAccess = .notDetermined
    @Published private(set) var assets: [LibraryAsset] = []
    @Published private(set) var isLoading = false
    @Published var lastError: String?

    private let imageManager = PHCachingImageManager()
    private var selfieCache: [String: Bool] = [:]

    init() {
        refreshAccess()
    }

    func refreshAccess() {
        if LaunchMode.isDemo {
            access = .authorized
            return
        }
        access = Self.map(PHPhotoLibrary.authorizationStatus(for: .readWrite))
    }

    func requestAccess() async -> PhotoAccess {
        if LaunchMode.isDemo {
            access = .authorized
            return access
        }
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        access = Self.map(status)
        return access
    }

    func loadLibrary() async {
        refreshAccess()
        if LaunchMode.isDemo {
            assets = DemoLibrary.assets()
            return
        }
        guard access == .authorized || access == .limited else {
            assets = []
            return
        }
        isLoading = true
        defer { isLoading = false }

        let fetched: [LibraryAsset] = await Task.detached(priority: .userInitiated) {
            Self.fetchAssets()
        }.value
        assets = fetched
    }

    func assets(for pile: PileKind, reviewed: Set<String>, trash: Set<String>) -> [LibraryAsset] {
        let visible = assets.filter { trash.contains($0.id) == false }
        switch pile {
        case .month(let key):
            return visible.filter { $0.monthKey == key && reviewed.contains($0.id) == false }
        case .screenshots:
            return visible.filter { $0.isScreenshot && reviewed.contains($0.id) == false }
        case .duplicates:
            let candidates = visible.map {
                DuplicateCandidate(
                    id: $0.id,
                    pixelWidth: $0.pixelWidth,
                    pixelHeight: $0.pixelHeight,
                    createdAt: $0.createdAt,
                    byteSize: $0.byteSize,
                    burstIdentifier: $0.burstIdentifier,
                    isFavorite: $0.isFavorite
                )
            }
            let extraIDs = Set(DuplicateGrouping.extras(in: DuplicateGrouping.groups(from: candidates)).map(\.id))
            return visible.filter { extraIDs.contains($0.id) && reviewed.contains($0.id) == false }
        case .bigVideos:
            return visible
                .filter { $0.kind == .video && $0.byteSize >= AppConfig.bigVideoBytesThreshold }
                .sorted { $0.byteSize > $1.byteSize }
        case .selfies:
            return visible.filter { $0.isSelfie && reviewed.contains($0.id) == false }
        case .random:
            let pool = visible.filter { reviewed.contains($0.id) == false }
            return Array(pool.shuffled().prefix(AppConfig.randomPileLimit))
        case .onThisDay:
            let today = Date()
            return visible.filter { OnThisDay.matches($0.createdAt, today: today) && reviewed.contains($0.id) == false }
        }
    }

    func monthProgress(reviewed: Set<String>) -> [MonthProgress] {
        let grouped = Dictionary(grouping: assets, by: \.monthKey)
        return grouped.keys.sorted(by: >).map { key in
            let items = grouped[key] ?? []
            let reviewedCount = items.filter { reviewed.contains($0.id) }.count
            let bytes = items.reduce(Int64(0)) { $0 + $1.byteSize }
            return MonthProgress(key: key, total: items.count, reviewed: reviewedCount, bytes: bytes)
        }
    }

    func requestImage(for id: String, size: CGSize, completion: @escaping (UIImage?) -> Void) -> PHImageRequestID? {
        if LaunchMode.isDemo || id.hasPrefix("demo-") {
            completion(DemoLibrary.image(for: id, size: size))
            return nil
        }
        let result = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
        guard let asset = result.firstObject else {
            completion(nil)
            return nil
        }
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true
        return imageManager.requestImage(
            for: asset,
            targetSize: size,
            contentMode: .aspectFill,
            options: options
        ) { image, _ in
            DispatchQueue.main.async { completion(image) }
        }
    }

    func cancelImageRequest(_ id: PHImageRequestID) {
        imageManager.cancelImageRequest(id)
    }

    func deleteAssets(ids: [String]) async throws {
        if LaunchMode.isDemo {
            assets.removeAll { ids.contains($0.id) }
            return
        }
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil)
        var collected: [PHAsset] = []
        fetch.enumerateObjects { asset, _, _ in collected.append(asset) }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.deleteAssets(collected as NSArray)
        }
    }

    func setFavorite(id: String, favorite: Bool) async {
        if LaunchMode.isDemo {
            if let index = assets.firstIndex(where: { $0.id == id }) {
                assets[index].isFavorite = favorite
            }
            return
        }
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
        guard let asset = fetch.firstObject else { return }
        try? await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest(for: asset).isFavorite = favorite
        }
    }

    func enrichSelfiesIfNeeded() async {
        let pending = assets.filter { $0.kind == .photo && $0.isScreenshot == false && selfieCache[$0.id] == nil }
        guard pending.isEmpty == false else { return }
        for asset in pending.prefix(400) {
            let flag = await Self.detectSelfie(assetID: asset.id)
            selfieCache[asset.id] = flag
            if let index = assets.firstIndex(where: { $0.id == asset.id }) {
                assets[index].isSelfie = flag
            }
        }
    }

    private static func map(_ status: PHAuthorizationStatus) -> PhotoAccess {
        switch status {
        case .authorized: return .authorized
        case .limited: return .limited
        case .denied, .restricted: return .denied
        default: return .notDetermined
        }
    }

    nonisolated private static func fetchAssets() -> [LibraryAsset] {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.includeHiddenAssets = false
        let result = PHAsset.fetchAssets(with: options)
        var items: [LibraryAsset] = []
        items.reserveCapacity(result.count)
        result.enumerateObjects { asset, _, _ in
            let kind: MediaKind = asset.mediaType == .video ? .video : .photo
            items.append(
                LibraryAsset(
                    id: asset.localIdentifier,
                    createdAt: asset.creationDate ?? Date.distantPast,
                    pixelWidth: asset.pixelWidth,
                    pixelHeight: asset.pixelHeight,
                    kind: kind,
                    isScreenshot: asset.mediaSubtypes.contains(.photoScreenshot),
                    isFavorite: asset.isFavorite,
                    duration: asset.duration,
                    byteSize: fileSize(of: asset),
                    burstIdentifier: asset.burstIdentifier,
                    isSelfie: false
                )
            )
        }
        return items
    }

    nonisolated private static func fileSize(of asset: PHAsset) -> Int64 {
        let resources = PHAssetResource.assetResources(for: asset)
        var total: Int64 = 0
        for resource in resources {
            if let size = resource.value(forKey: "fileSize") as? CLong {
                total += Int64(size)
            } else if let size = resource.value(forKey: "fileSize") as? Int64 {
                total += size
            }
        }
        if total > 0 { return total }
        if asset.mediaType == .video {
            return Int64(max(asset.duration, 1) * 1_500_000)
        }
        return Int64(max(asset.pixelWidth, 1) * max(asset.pixelHeight, 1) / 4)
    }

    nonisolated private static func detectSelfie(assetID: String) async -> Bool {
        await withCheckedContinuation { continuation in
            let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [assetID], options: nil)
            guard let asset = fetch.firstObject else {
                continuation.resume(returning: false)
                return
            }
            let options = PHImageRequestOptions()
            options.isNetworkAccessAllowed = false
            options.deliveryMode = .fastFormat
            options.resizeMode = .fast
            PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { data, _, _, _ in
                continuation.resume(returning: lensLooksLikeFrontCamera(data))
            }
        }
    }

    nonisolated private static func lensLooksLikeFrontCamera(_ data: Data?) -> Bool {
        guard let data,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return false
        }
        let exif = props[kCGImagePropertyExifDictionary as String] as? [String: Any]
        let lens = (exif?[kCGImagePropertyExifLensModel as String] as? String) ?? ""
        let aux = props[kCGImagePropertyExifAuxDictionary as String] as? [String: Any]
        let auxLens = (aux?[kCGImagePropertyExifAuxLensModel as String] as? String) ?? ""
        let combined = (lens + " " + auxLens).lowercased()
        return combined.contains("front")
    }
}
