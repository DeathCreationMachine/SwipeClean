import SwiftUI

struct SwipeSessionView: View {
    let pile: PileKind
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var deck: [LibraryAsset] = []
    @State private var history: [(LibraryAsset, SwipeRecord)] = []
    @State private var drag: CGSize = .zero
    @State private var isFlying = false

    var body: some View {
        VStack(spacing: 16) {
            header
            ZStack {
                if deck.isEmpty {
                    emptyState
                } else {
                    ForEach(Array(deck.prefix(3).enumerated()), id: \.element.id) { index, asset in
                        card(asset, index: index)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 18)

            actionRow
            hint
        }
        .padding(.bottom, 12)
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(pileTitle).font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.text)
            }
        }
        .onAppear { reloadDeck() }
        .task {
            if pile == .selfies { await model.library.enrichSelfiesIfNeeded(); reloadDeck() }
        }
    }

    private var header: some View {
        HStack {
            Text(L10n.t("swipe.remaining", deck.count))
                .font(Theme.rounded(.subheadline, weight: .bold))
                .foregroundStyle(Theme.sub)
            Spacer()
            if let remaining = model.remainingDeletes {
                Text(L10n.t("swipe.quota", remaining))
                    .font(Theme.rounded(.caption, weight: .bold))
                    .foregroundStyle(Theme.gold)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private func card(_ asset: LibraryAsset, index: Int) -> some View {
        let isTop = index == 0
        let offset = isTop ? drag : .zero
        return ZStack(alignment: .top) {
            AssetImageView(assetID: asset.id)
            stampOverlay
            VStack {
                Spacer()
                HStack {
                    Text(asset.kind == .video ? L10n.t("swipe.video") : L10n.t("swipe.photo"))
                    Spacer()
                    Text(ByteFormat.string(from: asset.byteSize))
                }
                .font(Theme.rounded(.caption, weight: .bold))
                .foregroundStyle(Theme.text)
                .padding(12)
                .background(.black.opacity(0.35))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.28), radius: 18, y: 10)
        .scaleEffect(isTop ? 1 : 1 - CGFloat(index) * 0.04)
        .offset(y: CGFloat(index) * 10)
        .offset(offset)
        .rotationEffect(.degrees(isTop ? Double(drag.width / 18) : 0))
        .gesture(isTop ? dragGesture(for: asset) : nil)
        .allowsHitTesting(isTop && isFlying == false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.t("swipe.cardLabel"))
        .accessibilityAction(named: L10n.t("swipe.delete")) { commit(.delete, asset: asset) }
        .accessibilityAction(named: L10n.t("swipe.keep")) { commit(.keep, asset: asset) }
        .accessibilityAction(named: L10n.t("swipe.favorite")) { commit(.favorite, asset: asset) }
    }

    private var stampOverlay: some View {
        HStack {
            stamp(L10n.t("swipe.delete"), color: Theme.accent, visible: drag.width < -40)
            Spacer()
            stamp(L10n.t("swipe.keep"), color: Theme.success, visible: drag.width > 40)
        }
        .padding(18)
        .overlay(alignment: .top) {
            stamp(L10n.t("swipe.favorite"), color: Theme.gold, visible: drag.height < -50)
                .padding(.top, 18)
        }
    }

    private func stamp(_ text: String, color: Color, visible: Bool) -> some View {
        Text(text)
            .font(Theme.rounded(.title3, weight: .heavy))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(color, lineWidth: 3))
            .opacity(visible ? 1 : 0)
            .rotationEffect(.degrees(text == L10n.t("swipe.delete") ? -12 : 12))
    }

    private func dragGesture(for asset: LibraryAsset) -> some Gesture {
        DragGesture()
            .onChanged { value in
                drag = value.translation
            }
            .onEnded { value in
                if let action = SwipeDecision.action(translation: value.translation) {
                    flyAway(action, asset: asset)
                } else {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) {
                        drag = .zero
                    }
                }
            }
    }

    private var actionRow: some View {
        // Keep physical left/right meaning even when the rest of the UI is RTL.
        HStack(spacing: 18) {
            circleButton("trash.fill", Theme.accent, L10n.t("swipe.delete")) {
                if let asset = deck.first { flyAway(.delete, asset: asset) }
            }
            circleButton("arrow.uturn.backward", .white.opacity(0.85), L10n.t("swipe.undo")) {
                undoLast()
            }
            circleButton("heart.fill", Theme.gold, L10n.t("swipe.favorite")) {
                if let asset = deck.first { flyAway(.favorite, asset: asset) }
            }
            circleButton("checkmark", Theme.success, L10n.t("swipe.keep")) {
                if let asset = deck.first { flyAway(.keep, asset: asset) }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .padding(.horizontal, 20)
    }

    private func circleButton(_ symbol: String, _ color: Color, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(color == .white.opacity(0.85) ? Theme.ink : .white)
                .frame(width: 58, height: 58)
                .background(color.opacity(color == .white.opacity(0.85) ? 1 : 0.95), in: Circle())
        }
        .accessibilityLabel(label)
        .disabled(deck.isEmpty && symbol != "arrow.uturn.backward")
    }

    private var hint: some View {
        Text(L10n.t("swipe.hint"))
            .font(Theme.rounded(.caption, weight: .semibold))
            .foregroundStyle(Theme.sub)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 48))
                .foregroundStyle(Theme.success)
            Text(L10n.t("swipe.done")).font(Theme.display(28)).foregroundStyle(Theme.text)
            Text(L10n.t("swipe.doneBody")).font(Theme.rounded(.body)).foregroundStyle(Theme.sub)
            if model.progress.trash.isEmpty == false {
                Text(L10n.t("swipe.reviewTrashHint"))
                    .font(Theme.rounded(.subheadline, weight: .semibold))
                    .foregroundStyle(Theme.gold)
            }
        }
        .padding()
    }

    private var pileTitle: String {
        switch pile {
        case .month(let key):
            var components = DateComponents()
            components.year = key.year
            components.month = key.month
            components.day = 1
            let date = Calendar(identifier: .gregorian).date(from: components) ?? Date()
            let formatter = DateFormatter()
            formatter.locale = LanguageStore.shared.locale
            formatter.setLocalizedDateFormatFromTemplate("MMMM yyyy")
            return formatter.string(from: date)
        case .screenshots: return L10n.t("pile.screenshots")
        case .duplicates: return L10n.t("pile.duplicates")
        case .bigVideos: return L10n.t("pile.bigVideos")
        case .selfies: return L10n.t("pile.selfies")
        case .random: return L10n.t("pile.random")
        case .onThisDay: return L10n.t("pile.onThisDay")
        }
    }

    private func reloadDeck() {
        deck = model.library.assets(
            for: pile,
            reviewed: model.progress.reviewedIDs,
            trash: model.progress.trashIDs
        )
    }

    private func flyAway(_ action: SwipeAction, asset: LibraryAsset) {
        if action == .delete && model.canMarkDelete() == false {
            withAnimation(.spring()) { drag = .zero }
            return
        }
        isFlying = true
        let target: CGSize
        switch action {
        case .delete: target = CGSize(width: -520, height: drag.height)
        case .keep: target = CGSize(width: 520, height: drag.height)
        case .favorite: target = CGSize(width: drag.width, height: -720)
        }
        if reduceMotion {
            commit(action, asset: asset)
            return
        }
        withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
            drag = target
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            commit(action, asset: asset)
        }
    }

    private func commit(_ action: SwipeAction, asset: LibraryAsset) {
        Task {
            await model.applySwipe(asset, action: action)
            let record = SwipeRecord(assetID: asset.id, action: action, byteSize: asset.byteSize, monthID: asset.monthKey.id)
            history.append((asset, record))
            deck.removeAll { $0.id == asset.id }
            drag = .zero
            isFlying = false
        }
    }

    private func undoLast() {
        guard let last = history.popLast() else { return }
        model.undo(last.1)
        deck.insert(last.0, at: 0)
        drag = .zero
    }
}
