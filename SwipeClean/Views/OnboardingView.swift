import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var model: AppModel
    @State private var page = 0
    @State private var requesting = false

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                onboardingPage(
                    symbol: "hand.draw.fill",
                    title: L10n.t("onboarding.1.title"),
                    body: L10n.t("onboarding.1.body"),
                    tint: Theme.accent
                ).tag(0)
                onboardingPage(
                    symbol: "calendar",
                    title: L10n.t("onboarding.2.title"),
                    body: L10n.t("onboarding.2.body"),
                    tint: Theme.accent
                ).tag(1)
                onboardingPage(
                    symbol: "lock.shield.fill",
                    title: L10n.t("onboarding.3.title"),
                    body: L10n.t("onboarding.3.body"),
                    tint: Theme.success
                ).tag(2)
                permissionPage.tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            Button(page < 3 ? L10n.t("onboarding.next") : L10n.t("onboarding.allow")) {
                if page < 3 {
                    withAnimation { page += 1 }
                } else {
                    Task { await requestAndFinish() }
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
            .disabled(requesting)
            .accessibilityIdentifier("onboardingContinue")

            if page == 3 {
                Button(L10n.t("onboarding.later")) {
                    model.finishOnboarding()
                }
                .font(Theme.rounded(.subheadline))
                .foregroundStyle(Theme.sub)
                .padding(.bottom, 20)
            } else {
                Color.clear.frame(height: 36)
            }
        }
        .screenBackground()
        .foregroundStyle(Theme.text)
    }

    private func onboardingPage(symbol: String, title: String, body: String, tint: Color) -> some View {
        VStack(spacing: 22) {
            Spacer()
            ZStack {
                Circle().fill(tint.opacity(0.22)).frame(width: 148, height: 148)
                Image(systemName: symbol)
                    .font(.system(size: 58, weight: .bold))
                    .foregroundStyle(tint)
            }
            Text(verbatim: AppConfig.localizedDisplayName)
                .font(Theme.rounded(.caption, weight: .bold))
                .foregroundStyle(Theme.gold)
                .textCase(.uppercase)
            Text(title)
                .font(Theme.display(34, relativeTo: .largeTitle))
                .multilineTextAlignment(.center)
            Text(body)
                .font(Theme.rounded(.body, weight: .medium))
                .foregroundStyle(Theme.sub)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            Spacer()
        }
        .accessibilityElement(children: .combine)
    }

    private var permissionPage: some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(Theme.gold)
            Text(L10n.t("onboarding.permission.title"))
                .font(Theme.display(32, relativeTo: .largeTitle))
                .multilineTextAlignment(.center)
            Text(L10n.t("onboarding.permission.body"))
                .font(Theme.rounded(.body, weight: .medium))
                .foregroundStyle(Theme.sub)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            Spacer()
        }
    }

    private func requestAndFinish() async {
        requesting = true
        defer { requesting = false }
        _ = await model.library.requestAccess()
        await model.library.loadLibrary()
        model.finishOnboarding()
    }
}
