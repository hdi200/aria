// Android's MIDIInputController: the same API as the iOS one
// (Services/MIDIInputController.swift, CoreMIDI), with Android MIDI (AriaMidi.kt).

// Not limited to Android: the Skip project's own iOS build (a build step only; the iOS
// app is MuseReaderiOS/Aria.xcodeproj) compiles it in place of the held-back iOS file.
import Foundation
import SkipFuse

final class MIDIInputController {
    var noteOnHandler: ((Int) -> Void)?
    var noteOffHandler: ((Int) -> Void)?

    private var pollTask: Task<Void, Never>?

    func start() {
        guard pollTask == nil else {
            return
        }
        guard (try? Self.midi()?.start() as Bool?) == true else {
            return
        }
        // Kotlin queues the notes; collect them often enough to feel immediate while a
        // keyboard is connected. Without one, look for one four times a second: every 8 ms
        // kept the main thread waking up all through edit mode for nothing.
        pollTask = Task { @MainActor [weak self] in
            var isListening = false
            var ticksUntilCheck = 0
            while !Task.isCancelled {
                if ticksUntilCheck == 0 {
                    isListening = (try? Self.midi()?.isListening() as Bool?) == true
                    ticksUntilCheck = isListening ? 30 : 1
                }
                ticksUntilCheck -= 1
                if isListening {
                    self?.deliverNotes()
                }
                try? await Task.sleep(for: .milliseconds(isListening ? 8 : 250))
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
        try? Self.midi()?.stop() as Void?
    }

    deinit {
        pollTask?.cancel()
    }

    private func deliverNotes() {
        guard let events = try? Self.midi()?.takeNotes() as String?, !events.isEmpty else {
            return
        }
        for event in events.split(separator: ",") {
            guard let pitch = Int(event.dropLast()) else { continue }
            if event.hasSuffix("+") {
                noteOnHandler?(pitch)
            } else {
                noteOffHandler?(pitch)
            }
        }
    }

    private static func midi() -> AnyDynamicObject? {
        try? AnyDynamicObject(className: "aria.skip.AriaMidi")
    }
}
