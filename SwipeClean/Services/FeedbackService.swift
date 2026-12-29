import AVFoundation
import UIKit

@MainActor
final class FeedbackService {
    private var players: [String: AVAudioPlayer] = [:]
    private let settings: SettingsStore

    init(settings: SettingsStore) {
        self.settings = settings
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        for name in ["keep", "delete", "favorite", "undo", "success", "levelup"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "wav") {
                players[name] = try? AVAudioPlayer(contentsOf: url)
                players[name]?.prepareToPlay()
            }
        }
    }

    func play(_ name: String) {
        guard settings.soundsEnabled else { return }
        players[name]?.currentTime = 0
        players[name]?.play()
    }

    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard settings.hapticsEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }

    func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard settings.hapticsEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }

    func swipe(_ action: SwipeAction) {
        switch action {
        case .keep:
            play("keep")
            haptic(.light)
        case .delete:
            play("delete")
            haptic(.medium)
        case .favorite:
            play("favorite")
            haptic(.heavy)
        }
    }
}
