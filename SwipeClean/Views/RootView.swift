import SwiftUI
import UIKit

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var language: LanguageStore

    var body: some View {
        Group {
            if model.settings.hasCompletedOnboarding {
                HomeView()
            } else {
                OnboardingView()
            }
        }
        .environment(\.locale, language.locale)
        .environment(\.layoutDirection, language.layoutDirection)
        .sheet(isPresented: $model.showPaywall) {
            PaywallView()
                .environmentObject(model)
                .environmentObject(language)
                .environment(\.locale, language.locale)
                .environment(\.layoutDirection, language.layoutDirection)
        }
        .overlay {
            if let celebration = model.celebration {
                CelebrationOverlay(celebration: celebration) {
                    model.celebration = nil
                }
            }
        }
        .task {
            if model.settings.hasCompletedOnboarding {
                await model.library.loadLibrary()
                if model.library.access == .limited || model.library.access == .authorized {
                    await model.library.enrichSelfiesIfNeeded()
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            Task { await model.purchases.refresh() }
        }
        .alert(L10n.t("paywall.thanks"), isPresented: $model.purchaseThankYou) {
            Button(L10n.t("common.nice"), role: .cancel) {}
        }
    }
}
