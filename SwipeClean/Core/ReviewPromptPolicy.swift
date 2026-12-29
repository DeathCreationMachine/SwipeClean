import Foundation

enum ReviewPromptPolicy {
    /// Ask for a rating only after a happy moment, never on first launch.
    static func shouldRequest(
        launchCount: Int,
        bytesFreedThisSession: Int64,
        alreadyPrompted: Bool,
        threshold: Int64 = AppConfig.ratingBytesThreshold
    ) -> Bool {
        guard launchCount > 1 else { return false }
        guard alreadyPrompted == false else { return false }
        return bytesFreedThisSession >= threshold
    }
}
