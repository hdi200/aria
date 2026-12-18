import Foundation
#if os(Android)
import SkipFuse
#else
import UIKit
#endif

/// Speaks short messages to VoiceOver users: results that only show on the score (a new
/// selection, an undo) or in a banner that VoiceOver would not read by itself. On Android,
/// to TalkBack users (AriaAccessibility.kt).
@MainActor
enum AriaAccessibilityAnnouncer {
    #if os(Android)
    private static let android = try? AnyDynamicObject(className: "aria.skip.AriaAccessibility")
    #endif

    static var isScreenReaderRunning: Bool {
        #if os(Android)
        guard let android else {
            return false
        }
        let running: Bool? = try? android.isScreenReaderRunning()
        return running ?? false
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
        #if os(Android)
        do {
            try android?.announce(message, queued) as Void?
        } catch {
            print("Aria announcement failed: \(error)")
        }
        #else
        let announcement = NSAttributedString(
            string: message,
            attributes: [.accessibilitySpeechQueueAnnouncement: queued]
        )
        UIAccessibility.post(notification: .announcement, argument: announcement)
        #endif
    }
}
