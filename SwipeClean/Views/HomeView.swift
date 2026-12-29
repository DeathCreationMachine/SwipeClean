import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var language: LanguageStore
    @State private var path: [PileKind] = []
    @State private var showSettings = false
    @State private var showTrash = false

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if LaunchMode.isDemo {
                        Text(L10n.t("demo.banner"))
                            .font(Theme.rounded(.caption, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .padding(10)
                            .frame(maxWidth: .infinity)
                            .background(Theme.gold, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    header
                    statsRow
                    if model.library.access == .limited { limitedBanner }
                    if model.library.access == .denied { deniedBanner }
                    if model.progress.trash.isEmpty == false { trashBanner }
                    smartPiles
                    months
                }
                .padding(20)
            }
            .screenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(verbatim: AppConfig.localizedDisplayName)
                        .font(Theme.rounded(.headline, weight: .heavy))
                        .foregroundStyle(Theme.text)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape.fill").foregroundStyle(Theme.text)
                    }
                    .accessibilityLabel(L10n.t("settings.title"))
                }
            }
            .navigationDestination(for: PileKind.self) { pile in
                SwipeSessionView(pile: pile)
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(model)
                    .environmentObject(language)
            }
            .sheet(isPresented: $showTrash) {
                TrashReviewView()
                    .environmentObject(model)
                    .environmentObject(language)
            }
            .refreshable { await model.library.loadLibrary() }
        }
        .tint(Theme.accent)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("home.freed"))
                .font(Theme.rounded(.subheadline))
                .foregroundStyle(Theme.sub)
            Text(ByteFormat.string(from: model.progress.bytesFreed))
                .font(Theme.display(44, relativeTo: .largeTitle))
                .foregroundStyle(Theme.text)
                .accessibilityLabel(L10n.t("home.freed") + " " + ByteFormat.string(from: model.progress.bytesFreed))
            Text(L10n.t("home.tagline"))
                .font(Theme.rounded(.body, weight: .medium))
                .foregroundStyle(Theme.sub)
        }
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            statCard(title: L10n.t("home.streak"), value: "\(model.progress.displayedStreak())", symbol: "flame.fill", tint: Theme.accent)
            statCard(title: L10n.t("home.goal"), value: "\(model.progress.reviewsToday)/\(AppConfig.dailyGoalReviews)", symbol: "target", tint: Theme.gold)
            statCard(title: L10n.t("home.level"), value: "\(LevelProgress.level(forReviews: model.progress.totalReviews))", symbol: "star.fill", tint: Theme.success)
        }
    }

    private func statCard(title: String, value: String, symbol: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol).foregroundStyle(tint)
            Text(value).font(Theme.display(22, relativeTo: .title2)).foregroundStyle(Theme.text)
            Text(title).font(Theme.rounded(.caption)).foregroundStyle(Theme.sub)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .cardBackground()
        .accessibilityElement(children: .combine)
    }

    private var limitedBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("home.limited.title")).font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.text)
            Text(L10n.t("home.limited.body")).font(Theme.rounded(.subheadline, weight: .medium)).foregroundStyle(Theme.sub)
            Button(L10n.t("home.limited.action")) { model.openLimitedPicker() }
                .font(Theme.rounded(.subheadline, weight: .bold))
                .foregroundStyle(Theme.gold)
        }
        .padding(16)
        .background(Theme.accent.opacity(0.28), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var deniedBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("home.denied.title")).font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.text)
            Text(L10n.t("home.denied.body")).font(Theme.rounded(.subheadline, weight: .medium)).foregroundStyle(Theme.sub)
            Button(L10n.t("home.denied.action")) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .font(Theme.rounded(.subheadline, weight: .bold))
            .foregroundStyle(Theme.gold)
        }
        .padding(16)
        .background(Theme.accent.opacity(0.22), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var trashBanner: some View {
        Button { showTrash = true } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t("home.trash.title")).font(Theme.rounded(.headline, weight: .bold))
                    Text(L10n.t("home.trash.body", model.progress.trash.count, ByteFormat.string(from: model.progress.trashBytes)))
                        .font(Theme.rounded(.caption))
                        .foregroundStyle(.white.opacity(0.86))
                }
                Spacer()
                Image(systemName: "trash.fill")
            }
            .foregroundStyle(.white)
            .padding(16)
            .background(Theme.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .accessibilityIdentifier("reviewTrashButton")
    }

    private var smartPiles: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.t("home.piles")).font(Theme.rounded(.title3, weight: .heavy)).foregroundStyle(Theme.text)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                pileButton(.screenshots, title: L10n.t("pile.screenshots"), symbol: "camera.viewfinder", tint: Theme.gold)
                pileButton(.selfies, title: L10n.t("pile.selfies"), symbol: "person.crop.square", tint: Theme.accent)
                pileButton(.onThisDay, title: L10n.t("pile.onThisDay"), symbol: "clock.arrow.circlepath", tint: Theme.success)
                pileButton(.random, title: L10n.t("pile.random"), symbol: "shuffle", tint: Theme.accent)
                pileButton(.duplicates, title: L10n.t("pile.duplicates"), symbol: "square.on.square", tint: Theme.accent, pro: true)
                pileButton(.bigVideos, title: L10n.t("pile.bigVideos"), symbol: "film", tint: Theme.gold, pro: true)
            }
        }
    }

    private func pileButton(_ pile: PileKind, title: String, symbol: String, tint: Color, pro: Bool = false) -> some View {
        Button {
            if model.canOpen(pile) { path.append(pile) }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: symbol).foregroundStyle(tint)
                    Spacer()
                    if pro && model.isPro == false {
                        Text(L10n.t("pro.badge"))
                            .font(Theme.rounded(.caption2, weight: .heavy))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Theme.gold, in: Capsule())
                            .foregroundStyle(Theme.ink)
                    }
                }
                Text(title).font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.text)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
            .cardBackground()
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(title)
    }

    private var months: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.t("home.months")).font(Theme.rounded(.title3, weight: .heavy)).foregroundStyle(Theme.text)
            if model.library.isLoading {
                ProgressView().tint(Theme.accent).frame(maxWidth: .infinity)
            } else if model.library.monthProgress(reviewed: model.progress.reviewedIDs).isEmpty {
                Text(L10n.t("home.empty"))
                    .font(Theme.rounded(.body, weight: .medium))
                    .foregroundStyle(Theme.sub)
            } else {
                ForEach(model.library.monthProgress(reviewed: model.progress.reviewedIDs), id: \.key) { month in
                    Button {
                        path.append(.month(month.key))
                    } label: {
                        monthRow(month)
                    }
                }
            }
        }
    }

    private func monthRow(_ month: MonthProgress) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(monthTitle(month.key)).font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.text)
                Spacer()
                Text("\(month.reviewed)/\(month.total)")
                    .font(Theme.rounded(.subheadline))
                    .foregroundStyle(Theme.sub)
            }
            ProgressView(value: month.fraction)
                .tint(Theme.success)
            Text(ByteFormat.string(from: month.bytes))
                .font(Theme.rounded(.caption))
                .foregroundStyle(Theme.sub)
        }
        .padding(14)
        .cardBackground()
    }

    private func monthTitle(_ key: MonthKey) -> String {
        var components = DateComponents()
        components.year = key.year
        components.month = key.month
        components.day = 1
        let date = Calendar(identifier: .gregorian).date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.locale = language.locale
        formatter.setLocalizedDateFormatFromTemplate("MMMM yyyy")
        return formatter.string(from: date)
    }
}
