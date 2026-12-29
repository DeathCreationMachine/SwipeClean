import SwiftUI
import Photos
import UIKit

struct AssetImageView: View {
    let assetID: String
    @EnvironmentObject private var model: AppModel
    @State private var image: UIImage?
    @State private var requestID: PHImageRequestID?

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Theme.surface
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                } else {
                    ProgressView().tint(Theme.accent)
                }
            }
            .onAppear { load(size: geo.size) }
            .onChange(of: assetID) { _, _ in load(size: geo.size) }
            .onDisappear {
                if let requestID { model.library.cancelImageRequest(requestID) }
            }
        }
    }

    private func load(size: CGSize) {
        if let requestID { model.library.cancelImageRequest(requestID) }
        image = nil
        let scale = UIScreen.main.scale
        let target = CGSize(width: max(size.width, 1) * scale, height: max(size.height, 1) * scale)
        requestID = model.library.requestImage(for: assetID, size: target) { loaded in
            image = loaded
        }
    }
}
