import Foundation
import UIKit

enum DemoLibrary {
    static func assets(now: Date = Date(), calendar: Calendar = Calendar(identifier: .gregorian)) -> [LibraryAsset] {
        var items: [LibraryAsset] = []
        for monthOffset in 0..<4 {
            guard let monthDate = calendar.date(byAdding: .month, value: -monthOffset, to: now) else { continue }
            for index in 0..<8 {
                let created = calendar.date(byAdding: .day, value: -index, to: monthDate) ?? monthDate
                items.append(
                    LibraryAsset(
                        id: "demo-\(monthOffset)-\(index)",
                        createdAt: created,
                        pixelWidth: 1200,
                        pixelHeight: 1600,
                        kind: index == 7 ? .video : .photo,
                        isScreenshot: index == 1,
                        isFavorite: index == 0,
                        duration: index == 7 ? 42 : 0,
                        byteSize: index == 7 ? 86_000_000 : Int64(1_800_000 + index * 120_000),
                        burstIdentifier: index < 2 && monthOffset == 0 ? "demo-burst" : nil,
                        isSelfie: index == 2
                    )
                )
            }
        }
        if let lastYear = calendar.date(byAdding: .year, value: -1, to: now) {
            items.append(
                LibraryAsset(
                    id: "demo-onthisday",
                    createdAt: lastYear,
                    pixelWidth: 1200,
                    pixelHeight: 1600,
                    kind: .photo,
                    isScreenshot: false,
                    isFavorite: false,
                    duration: 0,
                    byteSize: 2_400_000,
                    burstIdentifier: nil,
                    isSelfie: false
                )
            )
        }
        return items
    }

    static func image(for id: String, size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: max(size.width, 8), height: max(size.height, 8)))
        return renderer.image { context in
            let hash = abs(id.hashValue)
            let hue = CGFloat(hash % 360) / 360.0
            UIColor(hue: hue, saturation: 0.45, brightness: 0.82, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: renderer.format.bounds.size))
            UIColor(white: 1, alpha: 0.18).setFill()
            context.fill(CGRect(x: 24, y: 24, width: renderer.format.bounds.width - 48, height: renderer.format.bounds.height * 0.42))
        }
    }
}
