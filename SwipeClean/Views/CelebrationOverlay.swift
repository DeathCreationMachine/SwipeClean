import SwiftUI

struct CelebrationOverlay: View {
    let celebration: AppModel.Celebration
    var onDismiss: () -> Void
    @State private var animate = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
                .onTapGesture(perform: onDismiss)
            ConfettiView(animate: animate)
            VStack(spacing: 12) {
                Image(systemName: celebration.leveledUp ? "star.circle.fill" : "sparkles")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.gold)
                Text(celebration.title)
                    .font(Theme.display(28))
                    .foregroundStyle(Theme.text)
                Text(celebration.subtitle)
                    .font(Theme.rounded(.title3, weight: .bold))
                    .foregroundStyle(Theme.success)
                Button(L10n.t("common.nice"), action: onDismiss)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 8)
            }
            .padding(24)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(28)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.2)) { animate = true }
        }
        .accessibilityAddTraits(.isModal)
    }
}

struct ConfettiView: View {
    var animate: Bool
    private let colors: [Color] = [Theme.accent, Theme.gold, Theme.success, Theme.accent, Theme.accent]

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<42 {
                    let x = CGFloat((i * 47) % Int(max(size.width, 1)))
                    let speed = 40 + Double(i % 7) * 18
                    let y = animate ? CGFloat((t * speed).truncatingRemainder(dividingBy: Double(size.height + 40))) : -20
                    let rect = CGRect(x: x, y: y, width: 8, height: 12)
                    context.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(colors[i % colors.count]))
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
