import SwiftUI
import StoreKit

struct TrashReviewView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview
    @State private var selected: Set<String> = []
    @State private var deleting = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if model.progress.trash.isEmpty {
                    Spacer()
                    Text(L10n.t("trash.empty")).font(Theme.rounded(.title3, weight: .bold)).foregroundStyle(Theme.text)
                    Spacer()
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                            ForEach(model.progress.trash, id: \.assetID) { record in
                                trashCell(record)
                            }
                        }
                        .padding(16)
                    }
                    footer
                }
            }
            .screenBackground()
            .navigationTitle(L10n.t("trash.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("common.close")) { dismiss() }
                }
            }
            .onAppear { selected = model.progress.trashIDs }
        }
    }

    private func trashCell(_ record: SwipeRecord) -> some View {
        let isOn = selected.contains(record.assetID)
        return Button {
            if isOn { selected.remove(record.assetID) } else { selected.insert(record.assetID) }
        } label: {
            ZStack(alignment: .topTrailing) {
                AssetImageView(assetID: record.assetID)
                    .frame(height: 110)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .opacity(isOn ? 1 : 0.45)
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isOn ? Theme.accent : .white)
                    .padding(6)
            }
        }
        .accessibilityLabel(ByteFormat.string(from: record.byteSize))
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Text(L10n.t("trash.summary", selected.count, ByteFormat.string(from: selectedBytes)))
                .font(Theme.rounded(.subheadline, weight: .semibold))
                .foregroundStyle(Theme.text)
            Text(L10n.t("trash.systemConfirm"))
                .font(Theme.rounded(.caption))
                .foregroundStyle(Theme.sub)
                .multilineTextAlignment(.center)
            Button {
                Task { await deleteSelected() }
            } label: {
                if deleting { ProgressView().tint(.white) } else { Text(L10n.t("trash.delete")) }
            }
            .buttonStyle(PrimaryButtonStyle(fill: Theme.accent))
            .disabled(selected.isEmpty || deleting)
            .accessibilityIdentifier("confirmDeleteButton")

            Button(L10n.t("trash.restoreSelected")) {
                model.progress.restoreFromTrash(ids: selected)
                selected = []
            }
            .font(Theme.rounded(.subheadline, weight: .bold))
            .foregroundStyle(Theme.gold)
            .disabled(selected.isEmpty)
        }
        .padding(16)
        .background(.black.opacity(0.25))
    }

    private var selectedBytes: Int64 {
        model.progress.trash.filter { selected.contains($0.assetID) }.reduce(0) { $0 + $1.byteSize }
    }

    private func deleteSelected() async {
        deleting = true
        defer { deleting = false }
        let keep = model.progress.trashIDs.subtracting(selected)
        model.progress.restoreFromTrash(ids: keep)
        await model.confirmTrashDelete(requestReview: requestReview)
        selected = model.progress.trashIDs
        if model.progress.trash.isEmpty { dismiss() }
    }
}
