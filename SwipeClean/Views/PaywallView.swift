import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedID = AppConfig.yearlyProductID

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(L10n.t("paywall.title"))
                        .font(Theme.display(34, relativeTo: .largeTitle))
                        .foregroundStyle(Theme.text)
                    Text(reasonText)
                        .font(Theme.rounded(.body, weight: .medium))
                        .foregroundStyle(Theme.sub)

                    perk("infinity", L10n.t("paywall.perk.unlimited"))
                    perk("square.on.square", L10n.t("paywall.perk.duplicates"))
                    perk("film", L10n.t("paywall.perk.videos"))
                    perk("lock.shield", L10n.t("paywall.perk.privacy"))

                    ForEach(model.purchases.packages) { package in
                        planRow(package)
                    }

                    Button {
                        Task {
                            if await model.purchases.purchase(productID: selectedID) {
                                model.purchaseThankYou = true
                                dismiss()
                            }
                        }
                    } label: {
                        if model.purchases.busy {
                            ProgressView().tint(.white)
                        } else {
                            Text(L10n.t("paywall.continue"))
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(model.purchases.busy)
                    .accessibilityIdentifier("subscribeButton")

                    Button(L10n.t("paywall.restore")) {
                        Task { await model.purchases.restore() }
                    }
                    .font(Theme.rounded(.subheadline, weight: .bold))
                    .foregroundStyle(Theme.gold)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("restoreButton")

                    if let error = model.purchases.lastError {
                        Text(error).font(Theme.rounded(.caption)).foregroundStyle(Theme.accent)
                    }

                    Text(legalText)
                        .font(.caption2)
                        .foregroundStyle(Theme.sub)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 16) {
                        Link(L10n.t("paywall.terms"), destination: AppConfig.termsOfUseURL)
                        Link(L10n.t("paywall.privacy"), destination: AppConfig.privacyPolicyURL)
                    }
                    .font(Theme.rounded(.caption, weight: .bold))
                    .foregroundStyle(Theme.gold)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 20)
                }
                .padding(20)
            }
            .screenBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("common.close")) { dismiss() }
                        .foregroundStyle(Theme.text)
                }
            }
            .task { await model.purchases.refresh() }
        }
    }

    private var reasonText: String {
        switch model.paywallReason {
        case .limit: return L10n.t("paywall.reason.limit")
        case .proPile: return L10n.t("paywall.reason.proPile")
        default: return L10n.t("paywall.reason.default")
        }
    }

    private func perk(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundStyle(Theme.gold).frame(width: 24)
            Text(text).font(Theme.rounded(.body, weight: .semibold)).foregroundStyle(Theme.text)
        }
    }

    private func planRow(_ package: PaywallPackage) -> some View {
        let selected = selectedID == package.id
        return Button { selectedID = package.id } label: {
            HStack {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(selected ? Theme.accent : Theme.sub)
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t(package.titleKey)).font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.text)
                    if let trial = package.trialText, package.isLifetime == false {
                        Text(trial).font(Theme.rounded(.caption, weight: .bold)).foregroundStyle(Theme.success)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(package.price).font(Theme.display(22, relativeTo: .title3)).foregroundStyle(Theme.text)
                    Text(L10n.t(package.periodKey)).font(Theme.rounded(.caption)).foregroundStyle(Theme.sub)
                }
            }
            .padding(14)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(selected ? Theme.accent : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private var legalText: String {
        let weekly = model.purchases.packages.first { $0.id == AppConfig.weeklyProductID }?.price ?? "—"
        let yearly = model.purchases.packages.first { $0.id == AppConfig.yearlyProductID }?.price ?? "—"
        return L10n.t("paywall.legal", weekly, yearly)
    }
}
