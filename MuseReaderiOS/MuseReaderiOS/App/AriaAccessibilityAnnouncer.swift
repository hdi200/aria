import Foundation
#if !os(Android)
import UIKit
#endif

/// Speaks short messages to VoiceOver users: results that only show on the score (a new
/// selection, an undo) or in a banner that VoiceOver would not read by itself.
@MainActor
enum AriaAccessibilityAnnouncer {
    static var isScreenReaderRunning: Bool {
        #if os(Android)
        // TalkBack is not wired up yet: it needs a Kotlin call (View.announceForAccessibility).
        return false
        #else
        return UIAccessibility.isVoiceOverRunning
        #endif
    }

    /// - Parameter queued: false (the default) interrupts what VoiceOver is saying, so stepping
    ///   quickly through notes speaks only the latest one. true waits for it, for messages
    ///   that must not be lost, such as errors.
    static func announce(_ message: String, queued: Bool = false) {
        let message = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty, isScreenReaderRunning else {
            return
        }
        #if !os(Android)
        let announcement = NSAttributedString(
            string: message,
            attributes: [.accessibilitySpeechQueueAnnouncement: queued]
        )
        UIAccessibility.post(notification: .announcement, argument: announcement)
        #endif
    }
}
