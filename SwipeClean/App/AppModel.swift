import Combine
import Foundation
import Photos
import PhotosUI
import StoreKit
import SwiftUI
import UIKit

@MainActor
final class AppModel: ObservableObject {
    let settings: SettingsStore
    let language: LanguageStore
    let progress: ProgressStore
    let library: PhotoLibraryService
    let purchases: PurchaseStore
    let feedback: FeedbackService

    @Published var showPaywall = false
    @Published var paywallReason: PaywallReason = .onboarding
    @Published var celebration: Celebration?
    @Published var sessionBytesFreed: Int64 = 0
    @Published var purchaseThankYou = false
    var sessionPresentedPaywall = false
    private var cancellables = Set<AnyCancellable>()

    enum PaywallReason {
        case onboarding
        case limit
        case proPile
        case settings
    }

    struct Celebration: Equatable {
        var title: String
        var subtitle: String
        var leveledUp: Bool
    }

    init(
        settings: SettingsStore? = nil,
        language: LanguageStore? = nil,
        progress: ProgressStore? = nil,
        library: PhotoLibraryService? = nil,
        purchases: PurchaseStore? = nil
    ) {
        let settings = settings ?? SettingsStore()
        let language = language ?? .shared
        let progress = progress ?? ProgressStore()
        let library = library ?? PhotoLibraryService()
        let purchases = purchases ?? PurchaseStore()
        self.settings = settings
        self.language = language
        self.progress = progress
        self.library = library
        self.purchases = purchases
        self.feedback = FeedbackService(settings: settings)
        settings.recordLaunch()
        if LaunchMode.isDemo {
            settings.hasCompletedOnboarding = true
        }
        purchases.configureIfNeeded()
        for child in [settings.objectWillChange, language.objectWillChange, progress.objectWillChange, library.objectWillChange, purchases.objectWillChange] {
            child.sink { [weak self] _ in
                self?.objectWillChange.send()
            }.store(in: &cancellables)
        }
    }

    var isPro: Bool { purchases.isPro }

    var remainingDeletes: Int? {
        DailyLimit.remaining(usedToday: progress.deletesUsedToday, isPro: isPro)
    }

    func presentPaywall(_ reason: PaywallReason) {
        paywallReason = reason
        sessionPresentedPaywall = true
        showPaywall = true
    }

    func finishOnboarding() {
        settings.hasCompletedOnboarding = true
        if isPro == false && settings.hasSeenPaywallAfterOnboarding == false {
            settings.hasSeenPaywallAfterOnboarding = true
            presentPaywall(.onboarding)
        }
    }

    func canOpen(_ pile: PileKind) -> Bool {
        if pile.isProOnly && isPro == false {
            presentPaywall(.proPile)
            return false
        }
        return true
    }

    func canMarkDelete() -> Bool {
        if DailyLimit.canDelete(count: 1, usedToday: progress.deletesUsedToday + progress.trash.count, isPro: isPro) {
            return true
        }
        presentPaywall(.limit)
        return false
    }

    func applySwipe(_ asset: LibraryAsset, action: SwipeAction) async {
        if action == .delete && canMarkDelete() == false { return }
        let previousReviews = progress.totalReviews
        progress.markReviewed(asset, action: action)
        feedback.swipe(action)
        if action == .favorite {
            await library.setFavorite(id: asset.id, favorite: true)
        }
        if LevelProgress.didLevelUp(previousReviews: previousReviews, newReviews: progress.totalReviews) {
            feedback.play("levelup")
            feedback.notify(.success)
            celebration = Celebration(
                title: L10n.t("celebrate.levelUp"),
                subtitle: L10n.t("celebrate.level", LevelProgress.level(forReviews: progress.totalReviews)),
                leveledUp: true
            )
        } else if progress.reviewsToday == AppConfig.dailyGoalReviews {
            feedback.play("success")
            celebration = Celebration(
                title: L10n.t("celebrate.goal"),
                subtitle: L10n.t("celebrate.goalBody"),
                leveledUp: false
            )
        }
    }

    func undo(_ record: SwipeRecord) {
        progress.undo(record)
        feedback.play("undo")
        feedback.haptic(.light)
    }

    func confirmTrashDelete(requestReview: RequestReviewAction?) async {
        progress.refreshDayBoundaries()
        let allowed = DailyLimit.allowedCount(
            requested: progress.trash.count,
            usedToday: progress.deletesUsedToday,
            isPro: isPro
        )
        if allowed == 0 {
            presentPaywall(.limit)
            return
        }
        let slice = Array(progress.trash.prefix(allowed))
        let ids = slice.map(\.assetID)
        let bytes = slice.reduce(Int64(0)) { $0 + $1.byteSize }
        do {
            try await library.deleteAssets(ids: ids)
            progress.confirmDeleted(ids: Set(ids), bytes: bytes)
            sessionBytesFreed += bytes
            feedback.play("success")
            feedback.notify(.success)
            celebration = Celebration(
                title: L10n.t("celebrate.freed"),
                subtitle: ByteFormat.string(from: bytes),
                leveledUp: false
            )
            await library.loadLibrary()
            maybeRequestReview(requestReview)
            if allowed < progress.trash.count + allowed && isPro == false {
                // Remaining items stay in trash; quota is now exhausted.
            }
            if isPro == false && progress.trash.isEmpty == false {
                presentPaywall(.limit)
            }
        } catch {
            library.lastError = error.localizedDescription
        }
    }

    func maybeRequestReview(_ requestReview: RequestReviewAction?) {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        guard LaunchMode.isDemo == false else { return }
        guard sessionPresentedPaywall == false else { return }
        guard settings.reviewPromptedVersion != version else { return }
        guard ReviewPromptPolicy.shouldRequest(
            launchCount: settings.launchCount,
            bytesFreedThisSession: sessionBytesFreed,
            alreadyPrompted: false
        ) else { return }
        settings.hasRequestedReview = true
        settings.reviewPromptedVersion = version
        requestReview?()
    }

    func openLimitedPicker() {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
                ?? scene.windows.first?.rootViewController else { return }
        var presenter = root
        while let next = presenter.presentedViewController { presenter = next }
        PHPhotoLibrary.shared().presentLimitedLibraryPicker(from: presenter)
    }
}
