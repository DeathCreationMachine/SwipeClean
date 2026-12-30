import SwiftUI
import StoreKit
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var language: LanguageStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(L10n.t("settings.language"), selection: $language.choice) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(L10n.t(lang.titleKey)).tag(lang)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text(L10n.t("settings.language"))
                } footer: {
                    Text(L10n.t("settings.language.footer"))
                }

                Section(L10n.t("settings.appearance")) {
                    Picker(L10n.t("settings.appearance"), selection: Binding(get: { model.settings.appearance }, set: { model.settings.appearance = $0 })) {
                        ForEach(AppearanceChoice.allCases) { choice in
                            Text(L10n.t(choice.titleKey)).tag(choice)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section(L10n.t("settings.feel")) {
                    Toggle(L10n.t("settings.sounds"), isOn: Binding(get: { model.settings.soundsEnabled }, set: { model.settings.soundsEnabled = $0 }))
                    Toggle(L10n.t("settings.haptics"), isOn: Binding(get: { model.settings.hapticsEnabled }, set: { model.settings.hapticsEnabled = $0 }))
                }

                Section(L10n.t("settings.pro")) {
                    if model.isPro {
                        Text(L10n.t("settings.proActive")).foregroundStyle(Theme.success)
                    } else {
                        Button(L10n.t("settings.upgrade")) { model.presentPaywall(.settings) }
                    }
                    Button(L10n.t("paywall.restore")) {
                        Task { await model.purchases.restore() }
                    }
                }

                Section(L10n.t("settings.support")) {
                    Button(L10n.t("settings.feedback")) { sendFeedback() }
                    Link(L10n.t("paywall.privacy"), destination: AppConfig.privacyPolicyURL)
                    Link(L10n.t("paywall.terms"), destination: AppConfig.termsOfUseURL)
                    Link(L10n.t("settings.supportPage"), destination: AppConfig.supportURL)
                    Button(L10n.t("settings.rate")) { requestReview() }
                }

                Section {
                    Text(L10n.t("settings.privacyNote"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text("© \(AppConfig.ownerBrand)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(L10n.t("settings.title"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.t("common.close")) { dismiss() }
                }
            }
        }
    }

    private func sendFeedback() {
        let subject = "\(AppConfig.displayName) feedback"
        let encoded = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? subject
        if let url = URL(string: "mailto:\(AppConfig.supportEmail)?subject=\(encoded)") {
            UIApplication.shared.open(url)
        }
    }
}
