import Foundation
#if !os(Android)
import CoreGraphics
#endif

/// The drum pad's Add key, like Shift on the iPhone keyboard.
enum ScoreDrumAddMode: Sendable, Equatable {
    /// Pad taps enter at the cursor and move on.
    case off
    /// The next pad tap adds its drum to the current beat, then the key turns off.
    case once
    /// Every pad tap adds to the current beat until the key is tapped again.
    case locked
}

/// Values chosen by the player, kept separate from older engine replies in flight.
struct ScoreNoteInputIntent: Sendable {
    var enabled: Bool
    var rests: Bool
    var dotted: Bool
    var doubleDotted: Bool
    var duration: ScoreNoteDuration
    var voice: Int
    var chord: Bool

    init(_ state: ScoreEditingState, chord: Bool) {
        enabled = state.noteInputEnabled
        rests = state.noteInputInsertsRests
        dotted = state.noteInputIsDotted
        doubleDotted = state.noteInputIsDoubleDotted
        duration = state.duration
        voice = state.currentVoice
        self.chord = chord
    }
}

/// A queued reorder follows part identities even when a previous edit changes their indices.
struct ScoreInstrumentMove: Sendable {
    let partID: String
    let beforePartID: String?

    nonisolated init?(partIDs: [String], sourceIndex: Int, destinationIndex: Int) {
        guard partIDs.indices.contains(sourceIndex), (0...partIDs.count).contains(destinationIndex),
              destinationIndex != sourceIndex, destinationIndex != sourceIndex + 1 else { return nil }
        partID = partIDs[sourceIndex]
        var remaining = partIDs
        remaining.remove(at: sourceIndex)
        let insertion = destinationIndex > sourceIndex ? destinationIndex - 1 : destinationIndex
        beforePartID = insertion < remaining.count ? remaining[insertion] : nil
    }

    nonisolated func indices(in partIDs: [String]) -> (source: Int, destination: Int)? {
        guard let source = partIDs.firstIndex(of: partID) else { return nil }
        if let beforePartID {
            guard let destination = partIDs.firstIndex(of: beforePartID) else { return nil }
            return (source, destination)
        }
        return (source, partIDs.count)
    }
}

struct ScoreQueuedEditingCommand {
    let mutatesScore: Bool
    let auditionNote: Bool
    /// Pitches to preview after the edit instead of the selected note's chord (the drums tapped on
    /// the drum pad, which may not be what the engine leaves selected).
    var auditionPitches: [Int]? = nil
    let revealActiveNotation: Bool
    let action: (LiveScoreRenderSession) async throws -> ScoreEditingState
}

enum ScorePageTapInputKind {
    case direct
    case pencil
}

enum ScoreReaderToolCategory: String, CaseIterable {
    case select
    case notes
    case chord
    case lyrics
    case fingering
    case repeats
    case text
    case expression
    case layout
    case more
}

struct ScoreReaderToolModePolicy {
    enum PencilAction {
        case enterEditMode
        case chooseSelect
        case chooseNoteInput
    }

    static func category(
        afterSettingNoteInputEnabled noteInputEnabled: Bool,
        currentCategory: ScoreReaderToolCategory
    ) -> ScoreReaderToolCategory {
        if noteInputEnabled {
            return .notes
        }
        return currentCategory == .notes ? .select : currentCategory
    }

    static func allowsAutomaticPencilNoteEntry(after action: PencilAction) -> Bool {
        action != .chooseSelect
    }

    /// An explicit Note Entry choice also supports styluses reported as ordinary touches.
    /// Automatic Pencil entry keeps finger taps available for selection.
    static func insertsNoteAtPoint(enabled: Bool, inputKind: ScorePageTapInputKind,
                                   acceptsDirectTaps: Bool) -> Bool {
        enabled && (inputKind == .pencil || acceptsDirectTaps)
    }

    static func selectionLeavesNoteInput(_ selectionKind: ScoreSelectedElementKind?) -> Bool {
        selectionKind != nil
    }
}

enum ScoreReaderKeyboardShortcut {
    case undo
    case redo
    case copy
    case cut
    case paste
    case selectAll
    case delete
    case togglePlayback
    case clearSelection
    case selectPrevious
    case selectNext
    case toggleNoteInput
    case enterPitch(Int)
    /// A drum's own key on a percussion staff, as desktop MuseScore assigns them; Shift adds
    /// the drum to the current beat.
    case enterDrum(pitch: Int, adding: Bool)
    case applyDuration(ScoreNoteDuration)
    case enterRest
    case toggleDot
    case toggleTie
    case addSlur
    case selectVoice(Int)
    case movePitch(up: Bool)
    case shiftOctave(Int)
    case shiftSemitone(Int)
    /// Page Up and Page Down, as most page-turn pedals send.
    case previousPage
    case nextPage
}

/// A hardware key, as both platforms report it to the shortcut map.
enum ScoreReaderShortcutKey: Equatable {
    /// A printable key, lowercase ("a", "3", " ", ".", "+", "=").
    case character(String)
    case delete
    case escape
    case leftArrow
    case rightArrow
    case upArrow
    case downArrow
    case pageUp
    case pageDown
}

struct ScoreReaderShortcutModifiers: OptionSet {
    let rawValue: Int
    /// Command on iOS; Ctrl or Meta on Android.
    static let command = ScoreReaderShortcutModifiers(rawValue: 1 << 0)
    static let shift = ScoreReaderShortcutModifiers(rawValue: 1 << 1)
    static let alternate = ScoreReaderShortcutModifiers(rawValue: 1 << 2)
    static let control = ScoreReaderShortcutModifiers(rawValue: 1 << 3)
}

extension ScoreReaderKeyboardShortcut {
    /// The reader's hardware keyboard shortcuts.
    /// The shortcut for a key on a percussion staff. A key that is one of the kit's drum
    /// shortcuts enters that drum (Shift adds it to the current beat) and wins over the reader's
    /// own use of the key, as in desktop MuseScore. Any other key resolves as usual.
    static func resolve(_ key: ScoreReaderShortcutKey, modifiers: ScoreReaderShortcutModifiers,
                        drumShortcuts: [String: ScoreDrumPad]) -> ScoreReaderKeyboardShortcut? {
        if case let .character(character) = key, let pad = drumShortcuts[character.lowercased()],
           modifiers == [] || modifiers == .shift {
            return .enterDrum(pitch: pad.pitch, adding: modifiers == .shift)
        }
        return resolve(key, modifiers: modifiers)
    }

    /// A kit's drum shortcuts by key (lowercase), for `resolve(_:modifiers:drumShortcuts:)`.
    /// Only single-character shortcuts count; digits stay durations, as desktop won't assign them.
    static func drumShortcuts(for pads: [ScoreDrumPad]) -> [String: ScoreDrumPad] {
        var shortcuts: [String: ScoreDrumPad] = [:]
        for pad in pads {
            let key = pad.shortcut.lowercased()
            guard key.count == 1, let character = key.first, !character.isNumber, !character.isWhitespace,
                  shortcuts[key] == nil else { continue }
            shortcuts[key] = pad
        }
        return shortcuts
    }

    static func resolve(_ key: ScoreReaderShortcutKey, modifiers: ScoreReaderShortcutModifiers) -> ScoreReaderKeyboardShortcut? {
        switch (key, modifiers) {
        case (.character("z"), .command):
            return .undo
        case (.character("z"), [.command, .shift]), (.character("y"), .command):
            return .redo
        case (.character("c"), .command):
            return .copy
        case (.character("x"), .command):
            return .cut
        case (.character("v"), .command):
            return .paste
        case (.character("a"), .command):
            return .selectAll
        case (.delete, []):
            return .delete
        case (.character(" "), []):
            return .togglePlayback
        case (.escape, []):
            return .clearSelection
        case (.character("n"), []):
            return .toggleNoteInput
        case (.character("a"), []):
            return .enterPitch(9)
        case (.character("b"), []):
            return .enterPitch(11)
        case (.character("c"), []):
            return .enterPitch(0)
        case (.character("d"), []):
            return .enterPitch(2)
        case (.character("e"), []):
            return .enterPitch(4)
        case (.character("f"), []):
            return .enterPitch(5)
        case (.character("g"), []):
            return .enterPitch(7)
        case (.character("0"), []):
            return .enterRest
        case (.character("1"), []):
            return .applyDuration(.sixtyFourth)
        case (.character("2"), []):
            return .applyDuration(.thirtySecond)
        case (.character("3"), []):
            return .applyDuration(.sixteenth)
        case (.character("4"), []):
            return .applyDuration(.eighth)
        case (.character("5"), []):
            return .applyDuration(.quarter)
        case (.character("6"), []):
            return .applyDuration(.half)
        case (.character("7"), []):
            return .applyDuration(.whole)
        case (.character("."), []):
            return .toggleDot
        case (.character("+"), []), (.character("="), .shift):
            return .toggleTie
        case (.character("s"), []):
            return .addSlur
        case (.character("1"), .command):
            return .selectVoice(0)
        case (.character("2"), .command):
            return .selectVoice(1)
        case (.character("3"), .command):
            return .selectVoice(2)
        case (.character("4"), .command):
            return .selectVoice(3)
        case (.leftArrow, []):
            return .selectPrevious
        case (.rightArrow, []):
            return .selectNext
        case (.upArrow, []):
            return .movePitch(up: true)
        case (.downArrow, []):
            return .movePitch(up: false)
        case (.upArrow, .alternate):
            return .shiftOctave(1)
        case (.downArrow, .alternate):
            return .shiftOctave(-1)
        case (.upArrow, .command), (.upArrow, .shift):
            return .shiftSemitone(1)
        case (.downArrow, .command), (.downArrow, .shift):
            return .shiftSemitone(-1)
        case (.pageUp, []):
            return .previousPage
        case (.pageDown, []):
            return .nextPage
        default:
            return nil
        }
    }
}

enum ScoreAutoSystemBreaksMode: String, CaseIterable, Identifiable {
    case measuresPerSystem
    case lockCurrentLayout
    case removeExisting

    var id: String { rawValue }

    var title: String {
        switch self {
        case .measuresPerSystem: return AriaStrings.text("Measures per system")
        case .lockCurrentLayout: return AriaStrings.text("Lock current layout")
        case .removeExisting: return AriaStrings.text("Remove existing breaks")
        }
    }
}

struct ScoreAutoSystemBreaksRequest {
    let mode: ScoreAutoSystemBreaksMode
    let measuresPerSystem: Int
}

struct ScoreTransposeRequest {
    let mode: ScoreTransposeMode
    let direction: ScoreTransposeDirection
    let interval: Int
    let targetKey: Int
}

enum ScoreTransposeMode: Int, CaseIterable {
    case interval = 1
    case diatonic = 0
    case byKey = 2

    var title: String {
        switch self {
        case .diatonic:
            return AriaStrings.text("Diatonic")
        case .interval:
            return AriaStrings.text("Interval")
        case .byKey:
            return AriaStrings.text("To Key")
        }
    }
}

enum ScoreTransposeDirection: Int, CaseIterable {
    case up = 0
    case down = 1

    var title: String {
        switch self {
        case .up:
            return AriaStrings.text("Up")
        case .down:
            return AriaStrings.text("Down")
        }
    }
}

protocol ScoreReaderTransposeOption: Hashable {
    var title: String { get }
}

enum ScoreTransposeDiatonicStep: CaseIterable, ScoreReaderTransposeOption {
    case second
    case third
    case fourth
    case fifth
    case sixth
    case seventh
    case octave

    var title: String {
        switch self {
        case .second: return "2nd"
        case .third: return "3rd"
        case .fourth: return "4th"
        case .fifth: return "5th"
        case .sixth: return "6th"
        case .seventh: return "7th"
        case .octave: return AriaStrings.text("Octave")
        }
    }

    var coreInterval: Int {
        switch self {
        case .second: return 1
        case .third: return 2
        case .fourth: return 3
        case .fifth: return 4
        case .sixth: return 5
        case .seventh: return 6
        case .octave: return 25
        }
    }
}

enum ScoreTransposeInterval: CaseIterable, ScoreReaderTransposeOption {
    case minorSecond
    case majorSecond
    case minorThird
    case majorThird
    case perfectFourth
    case augmentedFourth
    case perfectFifth
    case minorSixth
    case majorSixth
    case minorSeventh
    case majorSeventh
    case diminishedOctave
    case perfectOctave

    var title: String {
        switch self {
        case .minorSecond: return AriaStrings.text("Minor 2nd")
        case .majorSecond: return AriaStrings.text("Major 2nd")
        case .minorThird: return AriaStrings.text("Minor 3rd")
        case .majorThird: return AriaStrings.text("Major 3rd")
        case .perfectFourth: return AriaStrings.text("Perfect 4th")
        case .augmentedFourth: return AriaStrings.text("Aug. 4th")
        case .perfectFifth: return AriaStrings.text("Perfect 5th")
        case .minorSixth: return AriaStrings.text("Minor 6th")
        case .majorSixth: return AriaStrings.text("Major 6th")
        case .minorSeventh: return AriaStrings.text("Minor 7th")
        case .majorSeventh: return AriaStrings.text("Major 7th")
        case .diminishedOctave: return AriaStrings.text("Dim. Octave")
        case .perfectOctave: return AriaStrings.text("Perfect Octave")
        }
    }

    var coreInterval: Int {
        switch self {
        case .minorSecond: return 3
        case .majorSecond: return 4
        case .minorThird: return 7
        case .majorThird: return 8
        case .perfectFourth: return 11
        case .augmentedFourth: return 12
        case .perfectFifth: return 14
        case .minorSixth: return 17
        case .majorSixth: return 18
        case .minorSeventh: return 21
        case .majorSeventh: return 22
        case .diminishedOctave: return 24
        case .perfectOctave: return 25
        }
    }
}

enum ScoreTransposeTargetKey: CaseIterable, ScoreReaderTransposeOption {
    case cMajor
    case gMajor
    case dMajor
    case aMajor
    case eMajor
    case bMajor
    case fSharpMajor
    case cSharpMajor
    case cFlatMajor
    case gFlatMajor
    case dFlatMajor
    case aFlatMajor
    case eFlatMajor
    case bFlatMajor
    case fMajor

    var title: String {
        switch self {
        case .cFlatMajor: return AriaStrings.text("Cb major / Ab minor")
        case .gFlatMajor: return AriaStrings.text("Gb major / Eb minor")
        case .dFlatMajor: return AriaStrings.text("Db major / Bb minor")
        case .aFlatMajor: return AriaStrings.text("Ab major / F minor")
        case .eFlatMajor: return AriaStrings.text("Eb major / C minor")
        case .bFlatMajor: return AriaStrings.text("Bb major / G minor")
        case .fMajor: return AriaStrings.text("F major / D minor")
        case .cMajor: return AriaStrings.text("C major / A minor")
        case .gMajor: return AriaStrings.text("G major / E minor")
        case .dMajor: return AriaStrings.text("D major / B minor")
        case .aMajor: return AriaStrings.text("A major / F# minor")
        case .eMajor: return AriaStrings.text("E major / C# minor")
        case .bMajor: return AriaStrings.text("B major / G# minor")
        case .fSharpMajor: return AriaStrings.text("F# major / D# minor")
        case .cSharpMajor: return AriaStrings.text("C# major / A# minor")
        }
    }

    var coreKey: Int {
        switch self {
        case .cMajor: return 0
        case .gMajor: return 1
        case .dMajor: return 2
        case .aMajor: return 3
        case .eMajor: return 4
        case .bMajor: return 5
        case .fSharpMajor: return 6
        case .cSharpMajor: return 7
        case .cFlatMajor: return -7
        case .gFlatMajor: return -6
        case .dFlatMajor: return -5
        case .aFlatMajor: return -4
        case .eFlatMajor: return -3
        case .bFlatMajor: return -2
        case .fMajor: return -1
        }
    }

    var compactTitle: String {
        switch self {
        case .cFlatMajor: return "Cb / Abm"
        case .gFlatMajor: return "Gb / Ebm"
        case .dFlatMajor: return "Db / Bbm"
        case .aFlatMajor: return "Ab / Fm"
        case .eFlatMajor: return "Eb / Cm"
        case .bFlatMajor: return "Bb / Gm"
        case .fMajor: return "F / Dm"
        case .cMajor: return "C / Am"
        case .gMajor: return "G / Em"
        case .dMajor: return "D / Bm"
        case .aMajor: return "A / F#m"
        case .eMajor: return "E / C#m"
        case .bMajor: return "B / G#m"
        case .fSharpMajor: return "F# / D#m"
        case .cSharpMajor: return "C# / A#m"
        }
    }

    init?(coreKey: Int) {
        guard let key = Self.allCases.first(where: { $0.coreKey == coreKey }) else {
            return nil
        }
        self = key
    }
}

@MainActor
extension ScoreReaderState {
    func loadEditingState() {
        guard supportsEditing, let liveRenderSession = session.liveRenderSession else {
            editingState = .inactive
            return
        }

        editingStateTask?.cancel()
        editingStateRevision += 1
        let revision = editingStateRevision
        editingStateTask = Task { @MainActor [weak self] in
            defer {
                if self?.editingStateRevision == revision {
                    self?.editingStateTask = nil
                }
            }

            do {
                var editingState = try await liveRenderSession.currentEditingState()
                guard
                    !Task.isCancelled,
                    let self,
                    self.editingStateRevision == revision
                else {
                    return
                }
                if !self.isEditingMode {
                    if editingState.noteInputEnabled {
                        editingState = try await liveRenderSession.setNoteInputEnabled(false)
                    }
                    editingState = try await liveRenderSession.clearSelection()
                }
                guard !Task.isCancelled, self.editingStateRevision == revision else {
                    return
                }
                self.applyEditingState(editingState)
            } catch {
                guard !Task.isCancelled else {
                    return
                }
                self?.editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func handlePageTap(
        pageIndex: Int,
        normalizedPoint: CGPoint,
        inputKind: ScorePageTapInputKind = .direct,
        selectionAction: ((ScoreSelectedElement?) -> Void)? = nil
    ) {
        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.point("tap_handler_begin")
        #endif
        #if os(Android) && ARIA_PHONE_AUDIT
        defer { AndroidInteractionTrace.point("tap_handler_end") }
        #endif

        guard
            supportsEditing,
            isEditingMode,
            let liveRenderSession = session.liveRenderSession,
            !isEditingActionInFlight
        else {
            return
        }

        let shouldInsert = editingState.noteInputEnabled
        let insertsAtPoint = ScoreReaderToolModePolicy.insertsNoteAtPoint(
            enabled: shouldInsert, inputKind: inputKind, acceptsDirectTaps: noteInputAcceptsDirectTaps
        )
        if !shouldInsert {
            // Set before the page change below, so moving to another page doesn't
            // re-center the list on the tapped bar.
            activeNotationRevealIsMinimal = true
        }
        updateSelection(to: pageIndex)
        if isExtendingSelection {
            extendSelection(pageIndex: pageIndex, normalizedPoint: normalizedPoint)
            return
        }
        let selectionHitRadiusScale = inputKind == .pencil ? 0.52 : 1.0
        let pendingAccidentalKind = self.pendingAccidentalKind
        // WYSIWYG: when inserting with the Pencil, commit at the spot the live
        // preview ghost was last shown (hover/fine-tune) instead of the tap's lift
        // point, which drifts as the tip lands. Falls back to the tap point.
        let pencilInsertionPoint: CGPoint = (shouldInsert && inputKind == .pencil)
            ? (committedPencilAimPoint(forPage: pageIndex, near: normalizedPoint) ?? normalizedPoint)
            : normalizedPoint
        if shouldInsert && inputKind == .pencil {
            clearPencilAimForModeTransition()
        }
        isEditingActionInFlight = true
        editingErrorMessage = nil

        Task { @MainActor [weak self] in
            #if os(Android) && ARIA_PHONE_AUDIT
            AndroidInteractionTrace.point("selection_main_task_start")
            #endif

            defer {
                self?.isEditingActionInFlight = false
            }

            do {
                let newState: ScoreEditingState
                if insertsAtPoint {
                    newState = try await liveRenderSession.insertNote(
                        pageIndex: pageIndex,
                        normalizedPoint: pencilInsertionPoint,
                        accidentalKind: pendingAccidentalKind
                    )
                } else if shouldInsert {
                    let selectedState = try await liveRenderSession.selectElement(
                        pageIndex: pageIndex,
                        normalizedPoint: normalizedPoint,
                        hitRadiusScale: selectionHitRadiusScale
                    )
                    if ScoreReaderToolModePolicy.selectionLeavesNoteInput(selectedState.selection?.kind) {
                        newState = try await liveRenderSession.setNoteInputEnabled(false)
                    } else {
                        newState = selectedState
                    }
                } else {
                    newState = try await liveRenderSession.selectElement(
                        pageIndex: pageIndex,
                        normalizedPoint: normalizedPoint,
                        hitRadiusScale: selectionHitRadiusScale
                    )
                }

                #if os(Android) && ARIA_PHONE_AUDIT
                AndroidInteractionTrace.point("selection_main_resumed")
                #endif
                if shouldInsert {
                    if newState.noteInputEnabled {
                        self?.hasContinuousNoteInputCursor = true
                        self?.lastKeyboardInputCanReceiveAccidental = false
                        self?.pendingAccidentalKind = nil
                        self?.pendingPreferFlats = false
                        self?.refreshAfterScoreMutation(with: newState, auditionNote: true, revealActiveNotation: true)
                    } else {
                        self?.hasContinuousNoteInputCursor = false
                        self?.lastKeyboardInputCanReceiveAccidental = false
                        self?.pendingAccidentalKind = nil
                        self?.pendingPreferFlats = false
                        self?.applyEditingState(newState)
                        // This tap left note entry by selecting something, so it sounds like any
                        // other selecting tap.
                        self?.auditionTappedSelection(in: newState)
                    }
                } else {
                    self?.hasContinuousNoteInputCursor = false
                    self?.lastKeyboardInputCanReceiveAccidental = false
                    self?.applyEditingState(newState)
                    self?.auditionTappedSelection(in: newState)
                    #if !os(Android)
                    // Bring a tapped bar out from under the bottom panel or top chrome.
                    if newState.selection != nil {
                        self?.revealActiveSelection(in: newState, onlyWhenObscured: true)
                    }
                    #endif
                }
                selectionAction?(newState.selection)
            } catch {
                self?.editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    /// Returns the last Pencil aim point if it's fresh, on the same page, and close
    /// enough to the tap to represent the same target; otherwise nil (use tap point).
    private func committedPencilAimPoint(forPage pageIndex: Int, near tapPoint: CGPoint) -> CGPoint? {
        guard
            let aim = lastPencilAimNormalizedPoint,
            lastPencilAimPageIndex == pageIndex,
            let timestamp = lastPencilAimTimestamp,
            Date().timeIntervalSince(timestamp) <= 0.4
        else {
            return nil
        }

        let dx = aim.x - tapPoint.x
        let dy = aim.y - tapPoint.y
        guard (dx * dx + dy * dy).squareRoot() <= 0.05 else {
            return nil
        }

        return aim
    }

    func clearPencilAimForModeTransition() {
        lastPencilAimNormalizedPoint = nil
        lastPencilAimPageIndex = nil
        lastPencilAimTimestamp = nil
    }

    func handlePencilNoteEntryFineTune(
        pageIndex: Int,
        startNormalizedPoint _: CGPoint,
        dropNormalizedPoint: CGPoint
    ) {
        guard
            supportsEditing,
            isEditingMode,
            let liveRenderSession = session.liveRenderSession,
            !isEditingActionInFlight
        else {
            return
        }

        updateSelection(to: pageIndex)
        let pendingAccidentalKind = self.pendingAccidentalKind
        isEditingActionInFlight = true
        editingErrorMessage = nil

        Task { @MainActor [weak self] in
            defer {
                self?.isEditingActionInFlight = false
            }

            do {
                let insertedState = try await liveRenderSession.insertNote(
                    pageIndex: pageIndex,
                    normalizedPoint: dropNormalizedPoint,
                    accidentalKind: pendingAccidentalKind
                )
                self?.hasContinuousNoteInputCursor = true
                self?.lastKeyboardInputCanReceiveAccidental = false
                self?.pendingAccidentalKind = nil
                self?.pendingPreferFlats = false
                self?.refreshAfterScoreMutation(with: insertedState, auditionNote: true, revealActiveNotation: true)
            } catch {
                self?.editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func updateNoteEntryPreview(pageIndex: Int, normalizedPoint: CGPoint?) {
        guard isEditingMode else {
            noteEntryPreviewTask?.cancel()
            noteEntryPreview = nil
            clearPencilAimForModeTransition()
            return
        }

        if let normalizedPoint {
            lastPencilAimNormalizedPoint = normalizedPoint
            lastPencilAimPageIndex = pageIndex
            lastPencilAimTimestamp = Date()
        }

        noteEntryPreviewRevision += 1
        let revision = noteEntryPreviewRevision
        noteEntryPreviewTask?.cancel()

        guard
            let normalizedPoint,
            editingState.noteInputEnabled,
            supportsEditing,
            let liveRenderSession = session.liveRenderSession
        else {
            noteEntryPreview = nil
            return
        }

        let duration = editingState.duration
        let isRest = editingState.noteInputInsertsRests
        let accidentalKind = pendingAccidentalKind
        noteEntryPreviewTask = Task { @MainActor [weak self] in
            do {
                let preview = try await liveRenderSession.noteEntryPreview(
                    pageIndex: pageIndex,
                    normalizedPoint: normalizedPoint,
                    duration: duration,
                    isRest: isRest,
                    accidentalKind: accidentalKind
                )
                guard !Task.isCancelled, self?.noteEntryPreviewRevision == revision else {
                    return
                }
                if let preview {
                    self?.noteEntryPreview = preview
                }
            } catch {
                guard !Task.isCancelled, self?.noteEntryPreviewRevision == revision else {
                    return
                }
            }
        }
    }

    /// Selects whole bars from the current selection to the bar at the point. Stays ready for
    /// another tap if the point isn't on a bar.
    func extendSelection(pageIndex: Int, normalizedPoint: CGPoint) {
        guard let liveRenderSession = session.liveRenderSession, !isEditingActionInFlight else {
            return
        }

        isEditingActionInFlight = true
        Task { @MainActor [weak self] in
            defer {
                self?.isEditingActionInFlight = false
            }

            do {
                let newState = try await liveRenderSession.extendSelection(pageIndex: pageIndex, point: normalizedPoint)
                self?.isExtendingSelection = false
                self?.applyEditingState(newState)
            } catch {
                self?.editingErrorMessage = nil
            }
        }
    }

    func selectMeasureRange(pageIndex: Int, startNormalizedPoint: CGPoint, endNormalizedPoint: CGPoint) {
        guard
            supportsEditing,
            isEditingMode,
            let liveRenderSession = session.liveRenderSession,
            !isEditingActionInFlight
        else {
            // Don't leave a preview on screen that looks like a selection that never happened.
            clearMeasureRangePreview()
            return
        }

        updateSelection(to: pageIndex)
        isEditingActionInFlight = true
        editingErrorMessage = nil

        Task { @MainActor [weak self] in
            defer {
                self?.isEditingActionInFlight = false
            }

            do {
                var newState = try await liveRenderSession.selectMeasureRange(
                    pageIndex: pageIndex,
                    startPoint: startNormalizedPoint,
                    endPoint: endNormalizedPoint
                )
                if newState.noteInputEnabled {
                    newState = try await liveRenderSession.setNoteInputEnabled(false)
                }
                self?.hasContinuousNoteInputCursor = false
                self?.noteInputWasActivatedByPencil = false
                self?.lastKeyboardInputCanReceiveAccidental = false
                self?.stackedChordInputEnabled = false
                self?.stackedChordInputChosen = false
                self?.updateNoteEntryPreview(pageIndex: pageIndex, normalizedPoint: nil)
                self?.applyEditingState(newState)
                self?.clearMeasureRangePreview()
            } catch {
                self?.editingErrorMessage = nil
                self?.clearMeasureRangePreview()
            }
        }
    }

    func previewMeasureRange(pageIndex: Int, startNormalizedPoint: CGPoint, endNormalizedPoint: CGPoint) {
        guard supportsEditing, isEditingMode, let liveRenderSession = session.liveRenderSession else {
            clearMeasureRangePreview()
            return
        }

        measureRangePreviewRevision += 1
        let revision = measureRangePreviewRevision
        measureRangePreviewTask?.cancel()
        measureRangePreviewTask = Task { @MainActor [weak self] in
            do {
                let previewState = try await liveRenderSession.previewMeasureRange(
                    pageIndex: pageIndex,
                    startPoint: startNormalizedPoint,
                    endPoint: endNormalizedPoint
                )
                guard !Task.isCancelled, self?.measureRangePreviewRevision == revision else {
                    return
                }
                self?.measureRangePreviewSelection = previewState.selection
            } catch {
                // Keep the last good preview while the finger passes over a spot with no measure,
                // so the highlight doesn't flicker away mid-drag.
            }
        }
    }

    func clearMeasureRangePreview() {
        measureRangePreviewRevision += 1
        measureRangePreviewTask?.cancel()
        measureRangePreviewTask = nil
        measureRangePreviewSelection = nil
    }

    func toggleNoteInput() {
        setNoteInputEnabled(!noteInputIntent.enabled)
    }

    func setNoteInputEnabled(_ enabled: Bool, acceptsDirectTaps: Bool = false) {
        guard supportsEditing, isEditingMode, session.liveRenderSession != nil else { return }
        var intent = noteInputIntent
        intent.enabled = enabled
        noteInputAcceptsDirectTaps = enabled && acceptsDirectTaps
        queuedNoteInputIntent = intent
        hasContinuousNoteInputCursor = enabled
        if !enabled {
            noteInputWasActivatedByPencil = false
            lastKeyboardInputCanReceiveAccidental = false
            stackedChordInputEnabled = false
            stackedChordInputChosen = false
            drumAddMode = .off
            queuedNoteInputIntent?.chord = false
            updateNoteEntryPreview(pageIndex: selectedPageIndex, normalizedPoint: nil)
        }
        let voice = intent.voice
        performEditingAction(mutatesScore: false, revealActiveNotation: enabled) { session in
            var state = try await session.setNoteInputEnabled(enabled)
            if enabled && state.currentVoice != voice { state = try await session.setCurrentVoice(voice) }
            return state
        }
    }

    func applyDuration(_ duration: ScoreNoteDuration) {
        guard supportsEditing, isEditingMode, session.liveRenderSession != nil else { return }
        var intent = noteInputIntent
        intent.duration = duration
        intent.dotted = false // The engine clears augmentation dots on a duration change.
        intent.doubleDotted = false
        queuedNoteInputIntent = intent
        performEditingAction(mutatesScore: editingState.selection != nil) { liveRenderSession in
            try await liveRenderSession.applyDuration(duration)
        }
    }

    func toggleRest() {
        guard supportsEditing, isEditingMode, session.liveRenderSession != nil else { return }
        var intent = noteInputIntent
        if !intent.rests { stackedChordInputEnabled = false; stackedChordInputChosen = false; intent.chord = false }
        let shouldEnterRestAtCursor = intent.enabled && !noteInputWasActivatedByPencil && !noteInputAcceptsDirectTaps
        if shouldEnterRestAtCursor { intent.rests = true }
        else { intent.rests.toggle() }
        queuedNoteInputIntent = intent
        performEditingAction(mutatesScore: intent.enabled || editingState.selection != nil) { session in
            if shouldEnterRestAtCursor { return try await session.enterRestAtCursor() }
            return try await session.toggleRest()
        }
    }

    func toggleDot() {
        guard supportsEditing, isEditingMode, session.liveRenderSession != nil else { return }
        var intent = noteInputIntent
        intent.dotted.toggle()
        if intent.dotted { intent.doubleDotted = false }
        queuedNoteInputIntent = intent
        performEditingAction(mutatesScore: editingState.selection != nil) { liveRenderSession in
            try await liveRenderSession.toggleDot()
        }
    }

    func toggleDoubleDot() {
        guard supportsEditing, isEditingMode, session.liveRenderSession != nil else { return }
        var intent = noteInputIntent
        intent.doubleDotted.toggle()
        if intent.doubleDotted { intent.dotted = false }
        queuedNoteInputIntent = intent
        performEditingAction(mutatesScore: editingState.selection != nil) { liveRenderSession in
            try await liveRenderSession.toggleDoubleDot()
        }
    }

    func addGraceNote(_ kind: ScoreGraceNoteKind) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.addGraceNote(kind)
        }
    }

    /// The buttons in the More Notes row above the note-entry toolbar.
    func applyMoreNoteTool(_ tool: ScoreReaderMoreNoteTool) {
        switch tool {
        case .duration(let duration):
            applyDuration(duration)
        case .doubleDot:
            toggleDoubleDot()
        case .grace(let kind):
            addGraceNote(kind)
        case .ornament(let key):
            addExpression(key)
        case .doubleAccidental(let sharp):
            performEditingAction(mutatesScore: true, auditionNote: true) { liveRenderSession in
                try await liveRenderSession.changeSelectedDoubleAccidental(sharp: sharp)
            }
        }
    }

    func toggleTie() {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.toggleTie()
        }
    }

    func addSlur() {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.addExpression("slur")
        }
    }

    func addTuplet(_ tupletCount: Int) {
        guard (2...9).contains(tupletCount) else {
            editingErrorMessage = AriaStrings.text("Choose a tuplet from 2 through 9.")
            return
        }

        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.addTuplet(tupletCount)
        }
    }

    func addText(_ textKind: String) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.addText(textKind)
        }
    }

    func prepareFingeringEntry() {
        performEditingAction(mutatesScore: false, revealActiveNotation: true) { liveRenderSession in
            try await liveRenderSession.setNoteInputEnabled(false)
        }
    }

    func setFingering(_ finger: Int) {
        guard (0...5).contains(finger), editingState.selection?.canEditFingering == true else { return }
        performEditingAction(mutatesScore: true, revealActiveNotation: true) { liveRenderSession in
            let editedState = try await liveRenderSession.setFingering(finger)
            guard let anchor = editedState.selection else { return editedState }
            let moveForward = finger > 0

            var previousState = editedState
            while true {
                try Task.checkCancellation()
                let nextState = try await liveRenderSession.selectAdjacentElement(next: moveForward)
                if nextState.selection?.kind == .note {
                    return nextState
                }
                guard let nextSelection = nextState.selection, nextSelection.kind == .rest,
                      previousState.selection.map({ !nextSelection.hasSameNavigationPosition(as: $0) }) ?? true else {
                    // At either boundary, stay on this note rather than leaving a rest selected.
                    return try await liveRenderSession.selectElement(
                        pageIndex: anchor.pageIndex,
                        normalizedPoint: anchor.normalizedRect.center
                    )
                }
                previousState = nextState
            }
        }
    }

    func prepareChordTextEntry() {
        performEditingAction(mutatesScore: false, revealActiveNotation: true) { liveRenderSession in
            _ = try await liveRenderSession.setNoteInputEnabled(false)
            return try await liveRenderSession.selectAttachedChordText()
        }
    }

    func prepareLyricsEntry() {
        performEditingAction(mutatesScore: true, revealActiveNotation: true) { liveRenderSession in
            _ = try await liveRenderSession.setNoteInputEnabled(false)
            return try await liveRenderSession.selectAttachedLyrics()
        }
    }

    func addChordText(_ chordText: String) {
        let trimmedChordText = chordText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedChordText.isEmpty else {
            editingErrorMessage = nil
            return
        }

        let anchorSelection = editingState.selection
        performEditingAction(mutatesScore: true, revealActiveNotation: true) { liveRenderSession in
            if anchorSelection?.kind != .chordText {
                _ = try await liveRenderSession.addText("Chord Text")
            }
            let editedState = try await liveRenderSession.setSelectedText(trimmedChordText)
            self.auditionSelectedChordSymbol(in: editedState)
            // setSelectedText leaves the chord symbol selected.
            return editedState
        }
    }

    func addChordTextAndSelectNext(_ chordText: String) {
        addChordTextAndSelectAdjacent(chordText, next: true)
    }

    func addChordTextAndSelectAdjacent(_ chordText: String, next: Bool) {
        let trimmedChordText = chordText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedChordText.isEmpty else {
            editingErrorMessage = nil
            return
        }

        let anchorSelection = editingState.selection
        performEditingAction(mutatesScore: true, revealActiveNotation: true) { liveRenderSession in
            if anchorSelection?.kind != .chordText {
                _ = try await liveRenderSession.addText("Chord Text")
            }
            let editedState = try await liveRenderSession.setSelectedText(trimmedChordText)
            self.auditionSelectedChordSymbol(in: editedState)
            do {
                _ = try await liveRenderSession.selectAdjacentElement(next: next)
                return try await liveRenderSession.selectAttachedChordText()
            } catch {
                // The chord is saved. Stay on it, so Enter replaces it rather than adding another.
                return editedState
            }
        }
    }

    /// Chord Entry erased to nothing: delete the chord symbol, then reselect its note so the
    /// panel keeps a position, and move on when `next` is given (nil stays put).
    func removeChordText(thenSelectNext next: Bool?) {
        guard let anchorSelection = editingState.selection, anchorSelection.kind == .chordText else {
            editingErrorMessage = nil
            return
        }

        performEditingAction(mutatesScore: true, revealActiveNotation: true) { liveRenderSession in
            let deletedState = try await liveRenderSession.deleteSelection()
            // MuseScore selects the note on the deleted chord's beat. Finding it by its old
            // position can miss once the layout has moved, so that is only the fallback.
            let noteState = deletedState.selection != nil
                ? deletedState
                : try await liveRenderSession.selectElement(
                    pageIndex: anchorSelection.pageIndex,
                    normalizedPoint: anchorSelection.attachmentPoint ?? anchorSelection.normalizedRect.center
                )
            guard let next, noteState.selection != nil else { return noteState }
            _ = try await liveRenderSession.selectAdjacentElement(next: next)
            return try await liveRenderSession.selectAttachedChordText()
        }
    }

    func selectAdjacentChordText(next: Bool) {
        performEditingAction(mutatesScore: false, revealActiveNotation: true) { liveRenderSession in
            _ = try await liveRenderSession.selectAdjacentElement(next: next)
            return try await liveRenderSession.selectAttachedChordText()
        }
    }

    func setSelectedText(_ text: String) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.setSelectedText(text)
        }
    }

    func addLyricsText(_ text: String, advanceToNextChord: Bool) {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty || advanceToNextChord else {
            editingErrorMessage = nil
            return
        }

        enqueueLyricsAction(revealActiveNotation: true) { liveRenderSession in
            try await liveRenderSession.addLyricsText(trimmedText, advanceToNextChord: advanceToNextChord)
        }
    }

    func addLyricsMelisma(_ text: String) {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        enqueueLyricsAction(revealActiveNotation: true) { liveRenderSession in
            try await liveRenderSession.addLyricsMelisma(trimmedText)
        }
    }

    func addLyricsHyphen(_ text: String) {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        enqueueLyricsAction(revealActiveNotation: true) { liveRenderSession in
            try await liveRenderSession.addLyricsHyphen(trimmedText)
        }
    }

    /// Leaving lyrics entry removes a lyric left empty, as desktop does when editing ends.
    func finishLyricsEntry() {
        enqueueLyricsAction(revealActiveNotation: false) { liveRenderSession in
            try await liveRenderSession.finishLyricsEntry()
        }
    }

    /// Moves lyrics entry to another verse (0 = verse 1) on the same note, as desktop's
    /// Ctrl+Up/Down. Typing on later notes stays on that verse.
    func selectLyricsVerse(_ verse: Int) {
        guard verse >= 0, verse < Self.maxLyricsVerses else {
            return
        }
        enqueueLyricsAction(revealActiveNotation: true) { liveRenderSession in
            try await liveRenderSession.selectLyricsVerse(verse)
        }
    }

    /// The engine's limit (kMaxLyricsVerses).
    static let maxLyricsVerses = 20

    /// Runs a lyric command after the previous one and after any other edit in flight (such as
    /// leaving note input when the lyrics panel closes), instead of dropping it.
    private func enqueueLyricsAction(
        revealActiveNotation: Bool,
        action: @escaping (LiveScoreRenderSession) async throws -> ScoreEditingState
    ) {
        performEditingAction(mutatesScore: true, revealActiveNotation: revealActiveNotation, action: action)
    }

    func addRepeatJump(_ repeatJumpKind: String) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.addRepeatJump(repeatJumpKind)
        }
    }

    func addExpression(_ expressionKind: String) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.addExpression(expressionKind)
        }
    }

    func retargetSelectedExpressionEndpoint(start: Bool, pageIndex: Int, normalizedPoint: CGPoint) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.retargetSelectedExpressionEndpoint(
                start: start,
                pageIndex: pageIndex,
                normalizedPoint: normalizedPoint
            )
        }
    }

    func dragSelectedChordText(pageIndex: Int, normalizedPoint: CGPoint) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.dragSelectedChordText(
                pageIndex: pageIndex,
                normalizedPoint: normalizedPoint
            )
        }
    }

    func dragSelectedMovableElement(pageIndex: Int, normalizedPoint: CGPoint) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.dragSelectedMovableElement(
                pageIndex: pageIndex,
                normalizedPoint: normalizedPoint
            )
        }
    }

    func addLayoutBreak(_ breakKind: String) {
        guard
            supportsEditing,
            isEditingMode,
            let liveRenderSession = session.liveRenderSession,
            !isEditingActionInFlight
        else {
            return
        }

        isEditingActionInFlight = true
        editingErrorMessage = nil

        Task { @MainActor [weak self] in
            defer {
                self?.isEditingActionInFlight = false
            }

            do {
                let newState = try await liveRenderSession.addLayoutBreak(breakKind)
                guard let self else {
                    return
                }

                self.removeCachedLayoutMarkers()
                self.refreshAfterScoreMutation(with: newState)
            } catch {
                self?.editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func removeLayoutBreak() {
        guard
            supportsEditing,
            isEditingMode,
            let liveRenderSession = session.liveRenderSession,
            !isEditingActionInFlight
        else {
            return
        }

        let removedSelection = editingState.selection
        isEditingActionInFlight = true
        editingErrorMessage = nil

        Task { @MainActor [weak self] in
            defer {
                self?.isEditingActionInFlight = false
            }

            do {
                let newState = try await liveRenderSession.removeLayoutBreak()
                guard let self else {
                    return
                }

                self.removeCachedLayoutMarkers()
                self.removeCachedLayoutMarker(for: removedSelection)
                self.refreshAfterScoreMutation(with: newState)
            } catch {
                self?.editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func addInstrument(_ instrument: NewScoreInstrument) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.addInstrument(instrument.instrumentID)
        }
    }

    func addInstruments(_ instruments: [NewScoreInstrument]) {
        let instrumentIDs = instruments.map(\.instrumentID)
        guard !instrumentIDs.isEmpty else {
            return
        }

        performEditingAction(mutatesScore: true) { liveRenderSession in
            var editState = try await liveRenderSession.addInstrument(instrumentIDs[0])
            for instrumentID in instrumentIDs.dropFirst() {
                editState = try await liveRenderSession.addInstrument(instrumentID)
            }
            return editState
        }
    }

    func removeSelectedInstrument() {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.removeSelectedInstrument()
        }
    }

    func removeInstrument(at partIndex: Int) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.removeInstrument(at: partIndex)
        }
    }

    func moveInstrument(_ move: ScoreInstrumentMove) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.moveInstrument(move)
        }
    }

    func setInstrumentVisible(at partIndex: Int, visible: Bool) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.setInstrumentVisible(at: partIndex, visible: visible)
        }
    }

    func changeClef(_ clefKind: String) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.changeClef(clefKind)
        }
    }

    func fillSelectionWithSlashes() {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.fillSelectionWithSlashes()
        }
    }

    func replaceSelectionWithRhythmicSlashes() {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.replaceSelectionWithRhythmicSlashes()
        }
    }

    func applyAutoSystemBreaks(_ request: ScoreAutoSystemBreaksRequest) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.applyAutoSystemBreaks(request)
        }
    }

    func updateStaffSpacing(_ staffDistanceSpatium: Double) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.updateStaffSpacing(staffDistanceSpatium)
        }
    }

    func updatePageLayout(_ value: ScorePageSettingsValue) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.updatePageLayout(value)
        }
    }

    func updateLayoutOptions(_ value: ScoreLayoutOptionsValue) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.updateLayoutOptions(value)
        }
    }

    func addTempo(_ value: TempoValue) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.addTempo(beatUnit: value.beatUnit, bpm: value.bpm, text: value.text)
        }
    }

    func updateTimeSignature(_ value: ScoreTimeSignatureValue, applyScope: ScoreSignatureApplyScope) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.updateTimeSignature(value, fromStart: applyScope == .fromStart)
        }
    }

    func updateKeySignature(_ value: ScoreKeySignatureValue, applyScope: ScoreSignatureApplyScope) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.updateKeySignature(value.keyValue, fromStart: applyScope == .fromStart)
        }
    }

    /// Throws instead of silently returning so the Score Setup sheet stays open and can show
    /// why nothing was saved.
    func updateScoreSetupMetadata(_ metadata: ScoreEditableMetadata) async throws {
        guard supportsEditing, let liveRenderSession = session.liveRenderSession else {
            throw ScoreDocumentServiceError.bridgeFailure(AriaStrings.text("This score cannot be edited."))
        }
        guard isEditingMode else {
            throw ScoreDocumentServiceError.bridgeFailure(AriaStrings.text("Switch to editing mode to change score info."))
        }
        guard !isEditingActionInFlight else {
            throw ScoreDocumentServiceError.bridgeFailure(AriaStrings.text("Another edit is still being applied. Try again in a moment."))
        }

        isEditingActionInFlight = true
        editingErrorMessage = nil
        defer {
            isEditingActionInFlight = false
        }

        let newState = try await liveRenderSession.updateMetadata(metadata)
        scoreMetadata = metadata
        refreshAfterScoreMutation(with: newState)
    }

    /// The score's metadata as the engine has it now, also stored in scoreMetadata.
    func loadScoreMetadata() async -> ScoreEditableMetadata {
        guard let liveRenderSession = session.liveRenderSession else {
            return scoreMetadata
        }
        let metadata = await liveRenderSession.currentMetadata()
        scoreMetadata = metadata
        return metadata
    }

    func refreshScoreMetadata() {
        guard let liveRenderSession = session.liveRenderSession else {
            return
        }

        scoreMetadataRefreshRevision += 1
        let revision = scoreMetadataRefreshRevision
        Task { @MainActor [weak self] in
            let metadata = await liveRenderSession.currentMetadata()
            guard let self, self.scoreMetadataRefreshRevision == revision else {
                return
            }
            self.scoreMetadata = metadata
        }
    }

    func deleteSelection() {
        guard editingState.selection != nil else {
            editingErrorMessage = nil
            return
        }

        if editingState.selection?.kind == .layoutBreak {
            removeLayoutBreak()
            return
        }

        // Removing a key or time signature changes every bar up to the next change.
        let selectionKind = editingState.selection?.kind
        let refreshScope: ScoreEditRefreshScope = selectionKind == .keySignature || selectionKind == .timeSignature ? .all : .local
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.deleteSelection(refreshScope: refreshScope)
        }
    }

    func clearSelectedMeasure() {
        guard editingState.selection?.kind == .measure else {
            editingErrorMessage = AriaStrings.text("Select a measure before clearing it.")
            return
        }

        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.clearSelectedMeasure()
        }
    }

    func selectCorruptionIssue(_ issue: ScoreCorruptionIssue) {
        guard
            let liveRenderSession = session.liveRenderSession,
            !isEditingActionInFlight
        else {
            return
        }

        isEditingActionInFlight = true
        editingErrorMessage = nil

        Task { @MainActor [weak self] in
            defer {
                self?.isEditingActionInFlight = false
            }

            do {
                let newState = try await liveRenderSession.selectCorruptionIssue(issue)
                self?.hasContinuousNoteInputCursor = false
                self?.lastKeyboardInputCanReceiveAccidental = false
                self?.applyEditingState(newState)
                if let selectedPageIndex = newState.selection?.pageIndex, self?.isValid(selectedPageIndex) == true {
                    self?.selectedPageIndex = selectedPageIndex
                }
            } catch {
                self?.editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func clearCorruptionIssue(_ issue: ScoreCorruptionIssue) {
        repairCorruptionIssue(issue, repair: .clear)
    }

    func repairCorruptionIssue(_ issue: ScoreCorruptionIssue, repair: ScoreCorruptionRepair) {
        guard
            issue.repairable,
            let liveRenderSession = session.liveRenderSession,
            !isEditingActionInFlight
        else {
            editingErrorMessage = issue.repairable ? nil : AriaStrings.text("This issue is not repairable from the current score view.")
            return
        }

        isEditingActionInFlight = true
        editingErrorMessage = nil

        Task { @MainActor [weak self] in
            defer {
                self?.isEditingActionInFlight = false
            }

            do {
                let (newState, report) = try await liveRenderSession.repairCorruptionIssue(issue, repair: repair)
                self?.corruptionReport = report
                self?.refreshAfterScoreMutation(with: newState)
            } catch {
                self?.editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func removeSelectedMeasure() {
        guard editingState.selection?.kind == .measure else {
            editingErrorMessage = AriaStrings.text("Select a measure before removing it.")
            return
        }

        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.removeSelectedMeasure()
        }
    }

    func addMeasure() {
        addMeasures(1)
    }

    func addMultipleMeasures() {
        addMeasures(4)
    }

    func addMeasures(_ count: Int) {
        guard editingState.selection?.kind == .measure else {
            editingErrorMessage = AriaStrings.text("Select a measure before adding measures.")
            return
        }

        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.addMeasures(count)
        }
    }

    /// Loads the first measure's current pickup state and opens the pickup editor.
    func presentPickupEditor(createNewMeasure: Bool = false) {
        guard
            supportsEditing,
            isEditingMode,
            let liveRenderSession = session.liveRenderSession,
            !isEditingActionInFlight
        else {
            return
        }

        editingErrorMessage = nil
        Task { @MainActor [weak self] in
            do {
                let state = try await liveRenderSession.firstMeasurePickupState()
                self?.pickupEditorContext = ScorePickupEditorContext(
                    isExistingPickup: state.isPickup,
                    createsNewMeasure: createNewMeasure && !state.isPickup,
                    nominalNumerator: state.nominalNumerator > 0 ? state.nominalNumerator : 4,
                    nominalDenominator: state.nominalDenominator > 0 ? state.nominalDenominator : 4,
                    currentNumerator: state.isPickup ? state.actualNumerator : 0,
                    currentDenominator: state.isPickup ? state.actualDenominator : 0
                )
            } catch {
                self?.editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func dismissPickupEditor() {
        pickupEditorContext = nil
    }

    func applyPickupMeasure(numerator: Int, denominator: Int) {
        let createsNewMeasure = pickupEditorContext?.createsNewMeasure == true
        pickupEditorContext = nil
        performEditingAction(mutatesScore: true) { liveRenderSession in
            if createsNewMeasure {
                try await liveRenderSession.createFirstPickupMeasure(numerator: numerator, denominator: denominator)
            } else {
                try await liveRenderSession.setFirstMeasurePickup(numerator: numerator, denominator: denominator)
            }
        }
    }

    func removePickupMeasure() {
        pickupEditorContext = nil
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.clearFirstMeasurePickup()
        }
    }

    func copySelectedMeasureRange() {
        guard editingState.selection != nil else {
            editingErrorMessage = AriaStrings.text("Select something in the score before copying.")
            return
        }

        performEditingAction(mutatesScore: false) { liveRenderSession in
            try await liveRenderSession.copySelectedMeasureRange()
        }
    }

    func cutSelectedMeasureRange() {
        guard editingState.selection != nil else {
            editingErrorMessage = AriaStrings.text("Select something in the score before cutting.")
            return
        }

        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.cutSelectedMeasureRange()
        }
    }

    func pasteMeasureRange() {
        guard editingState.selection != nil else {
            editingErrorMessage = AriaStrings.text("Select a paste destination in the score.")
            return
        }

        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.pasteMeasureRange()
        }
    }

    func selectAll() {
        performEditingAction(mutatesScore: false) { liveRenderSession in
            try await liveRenderSession.selectAll()
        }
    }

    func selectSimilar(sameStaff: Bool) {
        performEditingAction(mutatesScore: false) { liveRenderSession in
            try await liveRenderSession.selectSimilar(sameStaff: sameStaff)
        }
    }

    func clearSelection() {
        isExtendingSelection = false
        if editingState.noteInputEnabled || hasContinuousNoteInputCursor {
            setNoteInputEnabled(false)
            return
        }

        guard editingState.selection != nil else {
            editingErrorMessage = nil
            return
        }

        performEditingAction(mutatesScore: false) { liveRenderSession in
            try await liveRenderSession.clearSelection()
        }
    }

    func transposeSelectedMeasureRange(_ request: ScoreTransposeRequest) {
        guard let selection = editingState.selection,
              selection.kind == .measure || selection.kind == .note || selection.kind == .rest else {
            editingErrorMessage = AriaStrings.text("Select a note, rest, or measure before transposing.")
            return
        }

        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.transposeSelectedMeasureRange(request)
        }
    }

    func transposeScore(_ request: ScoreTransposeRequest) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.transposeScore(request)
        }
    }

    func scoreStartKey() async -> Int {
        guard let liveRenderSession = session.liveRenderSession else {
            return 0
        }
        return await liveRenderSession.scoreStartKey()
    }

    func movePitch(up: Bool) {
        performEditingAction(mutatesScore: true, auditionNote: true) { liveRenderSession in
            try await liveRenderSession.movePitch(up: up)
        }
    }

    func shiftPitchBySemitones(_ semitoneDelta: Int) {
        performEditingAction(mutatesScore: true, auditionNote: true) { liveRenderSession in
            try await liveRenderSession.shiftPitchBySemitones(semitoneDelta)
        }
    }

    func shiftPitchByOctaves(_ octaveDelta: Int) {
        performEditingAction(mutatesScore: true, auditionNote: true) { liveRenderSession in
            try await liveRenderSession.shiftPitchByOctaves(octaveDelta)
        }
    }

    func dragSelectedNote(pageIndex: Int, normalizedPoint: CGPoint) {
        guard
            supportsEditing,
            isEditingMode,
            let liveRenderSession = session.liveRenderSession,
            !isEditingActionInFlight
        else {
            return
        }

        isEditingActionInFlight = true
        editingErrorMessage = nil

        Task { @MainActor [weak self] in
            defer {
                self?.isEditingActionInFlight = false
            }

            do {
                if self?.editingState.noteInputEnabled == true {
                    let selectState = try await liveRenderSession.setNoteInputEnabled(false)
                    self?.hasContinuousNoteInputCursor = false
                    self?.lastKeyboardInputCanReceiveAccidental = false
                    self?.applyEditingState(selectState)
                }

                let draggedState = try await liveRenderSession.setSelectedPitch(
                    pageIndex: pageIndex,
                    normalizedPoint: normalizedPoint
                )
                self?.refreshAfterScoreMutation(with: draggedState, auditionNote: true)
            } catch {
                self?.editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func setSelectedPitchClass(_ pitchClass: Int, preferFlats: Bool) {
        performEditingAction(mutatesScore: true, auditionNote: true) { liveRenderSession in
            try await liveRenderSession.setSelectedPitchClass(pitchClass, preferFlats: preferFlats)
        }
    }

    func setSelectedMIDIPitch(_ midiPitch: Int, preferFlats: Bool) {
        performEditingAction(mutatesScore: true, auditionNote: true) { liveRenderSession in
            try await liveRenderSession.setSelectedMIDIPitch(midiPitch, preferFlats: preferFlats)
        }
    }

    func changeSelectedEnharmonicSpelling() {
        performEditingAction(mutatesScore: true, auditionNote: true) { liveRenderSession in
            try await liveRenderSession.changeSelectedEnharmonicSpelling()
        }
    }

    func changeSelectedAccidental(_ accidentalKind: ScoreAccidentalKind) {
        performEditingAction(mutatesScore: true, auditionNote: true) { liveRenderSession in
            try await liveRenderSession.changeSelectedAccidental(accidentalKind)
        }
    }

    // Flipping a stem is engraving-only, so it never auditions the selection.
    func flipSelectedStemDirection() {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            try await liveRenderSession.flipSelectedStemDirection()
        }
    }

    func instrumentReplacementContext() -> InstrumentReplacementContext? {
        guard let selection = editingState.selection,
              selection.kind == .instrumentName
                || selection.kind == .instrumentChange
                || selection.kind == .measure,
              let partID = selection.partID,
              let instrumentID = selection.instrumentID
        else {
            return nil
        }

        let startsAtSelectedMeasure = selection.kind == .instrumentChange || selection.kind == .measure
        return InstrumentReplacementContext(
            partID: partID,
            currentInstrumentID: instrumentID,
            currentInstrumentName: selection.instrumentName ?? AriaStrings.text("Instrument"),
            measureIndex: startsAtSelectedMeasure ? selection.measureIndex : lastSelectedMeasureIndex,
            tick: startsAtSelectedMeasure ? selection.tick : lastSelectedMeasureTick,
            defaultsToMeasureScope: startsAtSelectedMeasure
        )
    }

    func replaceInstrument(
        with instrument: NewScoreInstrument,
        context: InstrumentReplacementContext,
        scope: InstrumentReplacementScope
    ) {
        performEditingAction(mutatesScore: true) { liveRenderSession in
            switch scope {
            case .entireScore:
                return try await liveRenderSession.replacePartInstrument(
                    partID: context.partID,
                    instrumentID: instrument.instrumentID
                )
            case .fromMeasure:
                guard let tick = context.tick else {
                    throw ScoreDocumentServiceError.bridgeFailure(AriaStrings.text("Select a measure before changing the instrument from that point."))
                }
                return try await liveRenderSession.setInstrumentFromTick(
                    partID: context.partID,
                    tick: tick,
                    instrumentID: instrument.instrumentID
                )
            }
        }
    }

    func handleKeyboardPitchClass(_ pitchClass: Int, preferFlats: Bool) {
        guard isEditingMode else {
            return
        }

        pendingPitchClass = pitchClass
        pendingMIDIPitch = nil
        pendingPreferFlats = preferFlats
        pendingAccidentalKind = nil

        guard !editingState.noteInputEnabled else {
            editingErrorMessage = nil
            return
        }

        guard editingState.selection?.canChangePitch == true || editingState.selection?.kind == .rest || editingState.selection?.kind == .measure else {
            editingErrorMessage = nil
            return
        }

        setSelectedPitchClass(pitchClass, preferFlats: preferFlats)
    }

    func handleKeyboardPitch(_ pitchClass: Int, midiPitch: Int?, preferFlats: Bool, exactMIDIPitch: Bool = false) {
        guard supportsEditing, isEditingMode else { return }
        // Chord entry the user turned on adds the key to the selected note's chord (BUG-007);
        // note input starts at that chord, so the pitch is added rather than replacing it.
        let addsToSelectedChord = stackedChordInputChosen && editingState.selection?.kind == .note
        let replaceSelection = !addsToSelectedChord
            && ((shouldEditSelectedPitchBeforeContinuingKeyboardInput
                && editingState.selection?.canChangePitch == true)
            || (!noteInputIntent.enabled && !hasContinuousNoteInputCursor
                && (editingState.selection?.canChangePitch == true || editingState.selection?.kind == .rest
                    || editingState.selection?.kind == .measure)))
        var capturedIntent: ScoreNoteInputIntent?
        if addsToSelectedChord, !noteInputIntent.enabled, let selection = editingState.selection {
            // Note input starts at the selected chord with its value, as on desktop. Re-applying
            // the toolbar's earlier value showed a different one than the chord has (BUG-008).
            var intent = noteInputIntent
            intent.duration = selection.duration
            intent.dotted = selection.isDotted
            intent.doubleDotted = selection.isDoubleDotted
            capturedIntent = intent
        }
        enqueueKeyboardPitch(pitchClass: pitchClass, midiPitch: midiPitch, preferFlats: preferFlats,
            exactMIDIPitch: exactMIDIPitch, replaceSelection: replaceSelection, capturedIntent: capturedIntent)
    }

    func enableNoteInputThenInsertKeyboardPitch(pitchClass: Int, midiPitch: Int?, preferFlats: Bool, exactMIDIPitch: Bool = false) {
        enqueueKeyboardPitch(pitchClass: pitchClass, midiPitch: midiPitch, preferFlats: preferFlats,
            exactMIDIPitch: exactMIDIPitch, replaceSelection: false)
    }

    func toggleStackedChordInput() {
        guard isEditingMode else {
            return
        }
        stackedChordInputEnabled.toggle()
        stackedChordInputChosen = stackedChordInputEnabled
        if queuedNoteInputIntent != nil { queuedNoteInputIntent?.chord = stackedChordInputEnabled }
        if stackedChordInputEnabled && noteInputIntent.rests {
            toggleRest()
        }
    }

    func setCurrentVoice(_ voice: Int) {
        guard supportsEditing, isEditingMode, session.liveRenderSession != nil else { return }
        let clampedVoice = min(max(voice, 0), 3)
        guard clampedVoice != noteInputIntent.voice else {
            return
        }

        noteEntryPreviewRevision += 1
        noteEntryPreviewTask?.cancel()
        noteEntryPreview = nil
        var intent = noteInputIntent
        let changesSelectedVoice = !intent.enabled
            && (editingState.selection?.kind == .note || editingState.selection?.kind == .rest)
        intent.voice = clampedVoice
        queuedNoteInputIntent = intent
        performEditingAction(mutatesScore: changesSelectedVoice) { liveRenderSession in
            try await liveRenderSession.setCurrentVoice(clampedVoice)
        }
    }

    func startMIDIInput() {
        guard supportsEditing, isEditingMode else {
            return
        }

        activeMIDIPitches.removeAll()
        pendingMIDIChordPitches.removeAll()
        pendingMIDIInputIntent = nil
        midiChordCaptureTask?.cancel()
        midiChordCaptureTask = nil
        midiInputController.start()
    }

    func stopMIDIInput() {
        if isEditingMode { commitPendingMIDIChordCapture() }
        midiInputController.stop()
        activeMIDIPitches.removeAll()
        pendingMIDIChordPitches.removeAll()
        pendingMIDIInputIntent = nil
        midiChordCaptureTask?.cancel()
        midiChordCaptureTask = nil
    }

    func handleMIDINoteOn(_ midiPitch: Int) {
        guard isEditingMode, (0...127).contains(midiPitch) else {
            return
        }

        if activeMIDIPitches.isEmpty, !pendingMIDIChordPitches.isEmpty {
            commitPendingMIDIChordCapture()
        }

        if pendingMIDIChordPitches.isEmpty {
            let intent = noteInputIntent
            pendingMIDIInputIntent = intent
            pendingMIDIPreferFlats = pendingPreferFlats
            pendingMIDIReplacesSelection = (shouldEditSelectedPitchBeforeContinuingKeyboardInput
                && editingState.selection?.canChangePitch == true)
                || (!intent.enabled && !hasContinuousNoteInputCursor
                    && (editingState.selection?.canChangePitch == true || editingState.selection?.kind == .rest
                        || editingState.selection?.kind == .measure))
        }

        guard activeMIDIPitches.insert(midiPitch).inserted else {
            return
        }

        pendingMIDIChordPitches.insert(midiPitch)
        scheduleMIDIChordCaptureIfNeeded(after: midiChordMaxHoldDelay)
    }

    func handleMIDINoteOff(_ midiPitch: Int) {
        guard isEditingMode else {
            return
        }
        activeMIDIPitches.remove(midiPitch)
        if activeMIDIPitches.isEmpty, !pendingMIDIChordPitches.isEmpty {
            scheduleMIDIChordCapture(after: midiChordReleaseSettleDelay)
        }
    }

    func handleMIDIPitchInput(_ midiPitch: Int) {
        guard (0...127).contains(midiPitch) else {
            return
        }

        let pitchClass = normalizedPitchClass(midiPitch)
        handleKeyboardPitch(pitchClass, midiPitch: midiPitch, preferFlats: pendingPreferFlats, exactMIDIPitch: true)
    }

    private func scheduleMIDIChordCaptureIfNeeded(after delay: Duration) {
        guard midiChordCaptureTask == nil else {
            return
        }

        scheduleMIDIChordCapture(after: delay)
    }

    private func scheduleMIDIChordCapture(after delay: Duration) {
        midiChordCaptureTask?.cancel()
        midiChordCaptureTask = Task { @MainActor [weak self] in
            do { try await Task.sleep(for: delay) } catch { return }
            guard !Task.isCancelled else { return }
            self?.commitPendingMIDIChordCapture()
        }
    }

    func commitPendingMIDIChordCapture() {
        // A new press can flush the previous group before its release timer fires.
        midiChordCaptureTask?.cancel()
        let midiPitches = pendingMIDIChordPitches.sorted()
        let intent = pendingMIDIInputIntent ?? noteInputIntent
        let preferFlats = pendingMIDIPreferFlats
        pendingMIDIChordPitches.removeAll()
        pendingMIDIInputIntent = nil
        midiChordCaptureTask = nil
        guard !midiPitches.isEmpty else { return }
        if midiPitches.count == 1 {
            let pitch = midiPitches[0]
            let replace = pendingMIDIReplacesSelection
            enqueueKeyboardPitch(pitchClass: normalizedPitchClass(pitch), midiPitch: pitch,
                preferFlats: preferFlats, exactMIDIPitch: true, replaceSelection: replace, capturedIntent: intent)
        } else {
            insertMIDIChordAtCursor(midiPitches, preferFlats: preferFlats, capturedIntent: intent)
        }
    }

    private func insertMIDIChordAtCursor(_ midiPitches: [Int], preferFlats: Bool,
                                       capturedIntent: ScoreNoteInputIntent? = nil) {
        guard supportsEditing, isEditingMode, session.liveRenderSession != nil else { return }
        let pitches = midiPitches.filter { (0...127).contains($0) }
        guard !pitches.isEmpty else { return }
        let intent = capturedIntent ?? noteInputIntent
        var nextIntent = intent
        nextIntent.enabled = true
        nextIntent.rests = false
        nextIntent.chord = intent.chord && !intent.rests
        queuedNoteInputIntent = nextIntent
        let submittedIntent = nextIntent
        pendingMIDIPitch = pitches.first
        pendingPitchClass = pitches.first.map(normalizedPitchClass)
        pendingPreferFlats = preferFlats
        pendingAccidentalKind = nil
        hasContinuousNoteInputCursor = true
        lastKeyboardInputCanReceiveAccidental = true
        performEditingAction(mutatesScore: true, auditionNote: true, revealActiveNotation: true) { session in
            _ = try await Self.prepareNoteInput(submittedIntent, in: session)
            return try await session.insertMIDIChordAtCursor(pitches, preferFlats: preferFlats)
        }
    }

    /// The drum pad's Add key, like Shift on the iPhone keyboard: a tap arms it for the next pad
    /// tap, a quick second tap locks it, and a tap while armed or locked turns it off.
    func tapDrumAddKey() {
        let now = Date()
        switch drumAddMode {
        case .off:
            drumAddMode = .once
        case .once:
            if let lastTap = drumAddKeyLastTap, now.timeIntervalSince(lastTap) < 0.4 {
                drumAddMode = .locked
            } else {
                drumAddMode = .off
            }
        case .locked:
            drumAddMode = .off
        }
        drumAddKeyLastTap = now
    }

    /// Enters drums from the drum pad, all struck together. The engine splits them into one chord
    /// per drum-set voice at the same beat, enters them at the cursor and moves on.
    /// Adding (the Add key, or a long press on a pad) puts the drums on the current beat instead:
    /// the selected note's beat, or the last entered one. Each drum goes in its own kit voice.
    /// In Select mode with a drum note selected, a plain tap on a pad in the note's voice changes
    /// that note into the drum; a pad in another voice puts the drum on the same beat in its own
    /// voice (hi-hat selected + Bass Drum puts the kick under it in voice 2). Note input then turns
    /// on in that drum's voice and continues from the next beat.
    func enterDrums(_ drumPitches: [Int], adding: Bool = false) {
        guard supportsEditing, isEditingMode, session.liveRenderSession != nil else { return }
        let pitches = drumPitches.filter { (0...127).contains($0) }
        guard !pitches.isEmpty else { return }
        let addsToBeat = adding || drumAddMode != .off
        if drumAddMode == .once {
            drumAddMode = .off
        }
        var intent = noteInputIntent
        // Drum staves stack with the Add key, never with the Chord toggle.
        intent.chord = false
        let selection = editingState.selection
        let placesAtSelectedNote = !addsToBeat && !intent.enabled && !hasContinuousNoteInputCursor
            && selection?.kind == .note
        if !intent.enabled, let selection, selection.kind == .note || selection.kind == .rest {
            // Starting from a selected note or rest enters drums with its value, as the
            // duration toolbar shows it (and as the keyboard does, BUG-008).
            intent.duration = selection.duration
            intent.dotted = selection.isDotted
            intent.doubleDotted = selection.isDoubleDotted
        }
        var nextIntent = intent
        nextIntent.enabled = true
        nextIntent.rests = false
        let submittedIntent = nextIntent
        if placesAtSelectedNote, let drumVoice = editingState.drumPads.first(where: { $0.pitch == pitches[0] })?.voice {
            // Later taps continue in the tapped drum's voice, where the engine leaves the cursor.
            nextIntent.voice = drumVoice
        }
        queuedNoteInputIntent = nextIntent
        // Adding needs a beat to add to: the selected note's, or the last one entered.
        let addToCurrentChord = addsToBeat
            && (selection?.kind == .note || editingState.noteInputEnabled || hasContinuousNoteInputCursor)
        pendingAccidentalKind = nil
        hasContinuousNoteInputCursor = true
        lastKeyboardInputCanReceiveAccidental = false
        // Preview the drums tapped, not the selection: after an add the engine keeps the beat's
        // first note selected, so the selection would replay the old drum.
        performEditingAction(mutatesScore: true, auditionNote: true, auditionPitches: pitches,
                             revealActiveNotation: true) { session in
            _ = try await Self.prepareNoteInput(submittedIntent, in: session)
            if placesAtSelectedNote {
                return try await session.enterDrumsAtSelectedNote(pitches)
            }
            return try await session.insertDrumNotesAtCursor(pitches, addToCurrentChord: addToCurrentChord)
        }
    }

    func removeMIDIPitchFromCurrentChord(_ midiPitch: Int) {
        performEditingAction(mutatesScore: true, auditionNote: true, revealActiveNotation: true) { liveRenderSession in
            try await liveRenderSession.removeMIDIPitchFromCurrentChord(midiPitch)
        }
        hasContinuousNoteInputCursor = true
        lastKeyboardInputCanReceiveAccidental = false
    }

    private func normalizedPitchClass(_ midiPitch: Int) -> Int {
        let value = midiPitch % 12
        return value >= 0 ? value : value + 12
    }

    func changeSelectedPitchThenEnterNoteInput(pitchClass: Int, midiPitch: Int?, preferFlats: Bool, exactMIDIPitch: Bool = false) {
        enqueueKeyboardPitch(pitchClass: pitchClass, midiPitch: midiPitch, preferFlats: preferFlats,
            exactMIDIPitch: exactMIDIPitch, replaceSelection: true)
    }

    func prepareAccidental(_ accidentalKind: ScoreAccidentalKind) {
        if pendingAccidentalKind == accidentalKind {
            pendingAccidentalKind = nil
            pendingPreferFlats = false
        } else {
            pendingAccidentalKind = accidentalKind
            pendingPreferFlats = accidentalKind == .flat
        }
        editingErrorMessage = nil
    }

    func selectPreviousElement() {
        shouldEditSelectedPitchBeforeContinuingKeyboardInput = editingState.noteInputEnabled || hasContinuousNoteInputCursor
        lastKeyboardInputCanReceiveAccidental = false
        performEditingAction(mutatesScore: false) { liveRenderSession in
            try await liveRenderSession.selectAdjacentElement(next: false)
        }
    }

    func selectNextElement() {
        shouldEditSelectedPitchBeforeContinuingKeyboardInput = editingState.noteInputEnabled || hasContinuousNoteInputCursor
        lastKeyboardInputCanReceiveAccidental = false
        performEditingAction(mutatesScore: false, revealActiveNotation: true) { liveRenderSession in
            try await liveRenderSession.selectAdjacentElement(next: true)
        }
    }

    func undoEdit() {
        performEditingAction(mutatesScore: true) { [weak self] liveRenderSession in
            let state = try await liveRenderSession.undoEdit()
            self?.pendingEditingAnnouncement = AriaStrings.text("Undone")
            return state
        }
    }

    func redoEdit() {
        performEditingAction(mutatesScore: true) { [weak self] liveRenderSession in
            let state = try await liveRenderSession.redoEdit()
            self?.pendingEditingAnnouncement = AriaStrings.text("Redone")
            return state
        }
    }

    func saveEdits() {
        guard
            supportsEditing,
            isEditingMode,
            let liveRenderSession = session.liveRenderSession,
            !isEditingActionInFlight
        else {
            return
        }

        autosaveTask?.cancel()
        autosaveTask = nil
        isEditingActionInFlight = true
        editingErrorMessage = nil
        let destinationURL = session.document.url
        let saveRevision = autosaveRevision

        Task { @MainActor [weak self] in
            defer {
                self?.isEditingActionInFlight = false
            }

            do {
                try await self?.backUpOriginalBeforeFirstSave(of: destinationURL)
                try await liveRenderSession.save(to: destinationURL)
                if self?.autosaveRevision == saveRevision {
                    self?.hasUnsavedAutosaveChanges = false
                    self?.autosaveFailureMessage = nil
                }
            } catch {
                self?.recordSaveFailure(error)
                self?.editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func performEditingAction(
        mutatesScore: Bool,
        auditionNote: Bool = false,
        auditionPitches: [Int]? = nil,
        revealActiveNotation: Bool = false,
        action: @escaping (LiveScoreRenderSession) async throws -> ScoreEditingState
    ) {
        guard supportsEditing, isEditingMode, let liveRenderSession = session.liveRenderSession else { return }
        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidPhoneAuditLog.mark("command_enqueued", value: mutatesScore ? 1 : 0)
        #endif
        editingCommandQueue.append(ScoreQueuedEditingCommand(mutatesScore: mutatesScore,
            auditionNote: auditionNote, auditionPitches: auditionPitches,
            revealActiveNotation: revealActiveNotation, action: action))
        guard editingCommandTask == nil else { return }
        let waitsForExistingAction = isEditingActionInFlight
        if !waitsForExistingAction { isEditingActionInFlight = true }
        // Keep the reader/session alive until accepted commands and their refresh finish.
        editingCommandTask = Task { @MainActor [self] in
            if waitsForExistingAction {
                while isEditingActionInFlight {
                    try? await Task.sleep(for: .milliseconds(10))
                }
                isEditingActionInFlight = true
            }
            #if ARIA_EDIT_AUDIT && os(Android)
            await AndroidEditingAudit.capture(liveRenderSession, kind: "before")
            #endif
            var failure: String?
            var lastEngineState: ScoreEditingState?
            defer {
                if editingVisualRefreshDeferred {
                    editingVisualRefreshDeferred = false
                    invalidateRenderedPages(scope: .all,
                        focusedPageIndex: editingState.selection?.pageIndex ?? selectedPageIndex)
                }
                let requestedChordMode = queuedNoteInputIntent?.chord
                queuedNoteInputIntent = nil
                editingCommandTask = nil
                if let lastEngineState {
                    applyEditingState(lastEngineState)
                    if let requestedChordMode { stackedChordInputEnabled = requestedChordMode }
                }
                isEditingActionInFlight = false
                if let failure {
                    hasContinuousNoteInputCursor = lastEngineState?.noteInputEnabled ?? false
                    editingErrorMessage = failure
                }
            }
            while !editingCommandQueue.isEmpty {
                let command = editingCommandQueue.removeFirst()
                do {
                    #if os(Android) && ARIA_PHONE_AUDIT
                    AndroidPhoneAuditLog.mark("command_start", value: command.mutatesScore ? 1 : 0)
                    #endif
                    let newState = try await command.action(liveRenderSession)
                    #if os(Android) && ARIA_PHONE_AUDIT
                    AndroidPhoneAuditLog.mark("command_engine_done", value: newState.selection?.midiPitch ?? -1)
                    #endif
                    lastEngineState = newState
                    #if ARIA_EDIT_AUDIT && os(Android)
                    await AndroidEditingAudit.capture(liveRenderSession, kind: command.mutatesScore ? "mutation" : "state", state: newState)
                    #endif
                    if command.mutatesScore {
                        refreshAfterScoreMutation(with: newState, auditionNote: command.auditionNote,
                            auditionPitches: command.auditionPitches,
                            revealActiveNotation: command.revealActiveNotation)
                        #if os(Android) && ARIA_PHONE_AUDIT
                        AndroidPhoneAuditLog.mark("mutation_applied", value: newState.selection?.midiPitch ?? -1)
                        #endif
                    } else {
                        applyEditingState(newState)
                        if command.revealActiveNotation { revealActiveSelection(in: newState) }
                    }
                } catch {
                    #if os(Android) && ARIA_PHONE_AUDIT
                    AndroidPhoneAuditLog.mark("command_failed", value: 0)
                    #endif
                    failure = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                    if let state = try? await liveRenderSession.currentEditingState() {
                        lastEngineState = state
                        applyEditingState(state)
                    }
                }
            }
        }
    }

    private var noteInputIntent: ScoreNoteInputIntent {
        queuedNoteInputIntent ?? ScoreNoteInputIntent(editingState, chord: stackedChordInputEnabled)
    }

    private static func prepareNoteInput(_ intent: ScoreNoteInputIntent,
                                         in session: LiveScoreRenderSession) async throws -> ScoreEditingState {
        var state = try await session.currentEditingState()
        if !state.noteInputEnabled { state = try await session.setNoteInputEnabled(true) }
        if state.currentVoice != intent.voice { state = try await session.setCurrentVoice(intent.voice) }
        if state.duration != intent.duration { state = try await session.applyDuration(intent.duration) }
        if state.noteInputIsDotted != intent.dotted { state = try await session.toggleDot() }
        if state.noteInputIsDoubleDotted != intent.doubleDotted { state = try await session.toggleDoubleDot() }
        if state.noteInputInsertsRests != intent.rests { state = try await session.toggleRest() }
        return state
    }

    private func enqueueKeyboardPitch(pitchClass: Int, midiPitch: Int?, preferFlats: Bool,
                                      exactMIDIPitch: Bool, replaceSelection: Bool,
                                      capturedIntent: ScoreNoteInputIntent? = nil) {
        guard supportsEditing, isEditingMode, session.liveRenderSession != nil else { return }
        pendingPitchClass = pitchClass
        pendingMIDIPitch = midiPitch
        pendingPreferFlats = preferFlats
        pendingAccidentalKind = nil
        noteInputWasActivatedByPencil = false
        shouldEditSelectedPitchBeforeContinuingKeyboardInput = false
        let intent = capturedIntent ?? noteInputIntent
        var nextIntent = intent
        nextIntent.enabled = true
        nextIntent.rests = false
        nextIntent.chord = intent.chord && !intent.rests
        queuedNoteInputIntent = nextIntent
        let submittedIntent = nextIntent
        hasContinuousNoteInputCursor = true
        lastKeyboardInputCanReceiveAccidental = !replaceSelection
        let addToChord = intent.chord && !intent.rests
        performEditingAction(mutatesScore: true, auditionNote: true, revealActiveNotation: true) { session in
            #if os(Android)
            return try await session.applyCapturedKeyboardPitch(intent: submittedIntent,
                pitchClass: pitchClass, midiPitch: midiPitch, preferFlats: preferFlats,
                exactMIDIPitch: exactMIDIPitch, replaceSelection: replaceSelection,
                addToChord: addToChord)
            #else
            if replaceSelection {
                if exactMIDIPitch, let midiPitch {
                    _ = try await session.setSelectedMIDIPitch(midiPitch, preferFlats: preferFlats)
                } else {
                    _ = try await session.setSelectedPitchClass(pitchClass, preferFlats: preferFlats)
                }
                return try await Self.prepareNoteInput(submittedIntent, in: session)
            }
            _ = try await Self.prepareNoteInput(submittedIntent, in: session)
            if exactMIDIPitch, let midiPitch {
                return try await session.insertMIDIPitchAtCursor(midiPitch, preferFlats: preferFlats,
                    addToCurrentChord: addToChord)
            }
            return try await session.insertPitchAtCursor(pitchClass, preferFlats: preferFlats,
                addToCurrentChord: addToChord)
            #endif
        }
    }

    func applyEditingState(_ incomingState: ScoreEditingState) {
        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.point("apply_state_begin")
        #endif
        #if os(Android) && ARIA_PHONE_AUDIT
        defer { AndroidInteractionTrace.point("apply_state_end") }
        #endif

        var editingState = incomingState
        if editingCommandTask != nil, let intent = queuedNoteInputIntent {
            editingState.noteInputEnabled = intent.enabled
            editingState.noteInputInsertsRests = intent.rests
            editingState.noteInputIsDotted = intent.dotted
            editingState.noteInputIsDoubleDotted = intent.doubleDotted
            editingState.duration = intent.duration
            editingState.currentVoice = intent.voice
        }
        if let selection = editingState.selection,
           selection.kind != .instrumentName,
           let measureIndex = selection.measureIndex,
           let tick = selection.tick
        {
            updateLastSelectedMeasure(index: measureIndex, tick: tick)
        }

        let previousSelectionDescription = self.editingState.selection?.screenReaderText ?? ""
        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.point("editing_state_write_begin")
        #endif
        self.editingState = editingState
        announceEditingResult(previousSelectionDescription: previousSelectionDescription)
        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.point("editing_state_write_end")
        #endif

        #if os(Android)
        if isEditingMode, !editingState.activeStaffIsPercussion,
           let program = editingState.selection?.playbackProgram {

            #if os(Android) && ARIA_PHONE_AUDIT
            AndroidInteractionTrace.point("preview_prewarm_begin")
            #endif
            notePreviewController.prewarm(playbackProgram: program)
            #if os(Android) && ARIA_PHONE_AUDIT
            AndroidInteractionTrace.point("preview_prewarm_end")
            #endif

        }
        #endif
        if !editingState.scoreParts.isEmpty {

            #if os(Android) && ARIA_PHONE_AUDIT
            AndroidInteractionTrace.point("parts_update_begin")
            #endif
            updateScoreParts(editingState.scoreParts)
            #if os(Android) && ARIA_PHONE_AUDIT
            AndroidInteractionTrace.point("parts_update_end")
            #endif

        }
        let selectedChordPitchCount = editingState.selection?.chordMidiPitches.count ?? 0
        if editingCommandTask != nil, let intent = queuedNoteInputIntent {
            stackedChordInputEnabled = intent.chord
        } else {
            // A selected chord shows chord entry so its notes can be added to or removed;
            // otherwise chord entry stays as the user set it.
            // Not on drum staves, where most beats hold several drums: there chord entry is only
            // ever the user's choice.
            stackedChordInputEnabled = stackedChordInputChosen
                || (selectedChordPitchCount > 1 && !editingState.activeStaffIsPercussion)
        }
        if !editingState.noteInputEnabled {
            noteInputAcceptsDirectTaps = false
            noteEntryPreviewTask?.cancel()
            noteEntryPreview = nil
            lastKeyboardInputCanReceiveAccidental = false
        }
        if editingState.selection?.canChangePitch != true {
            shouldEditSelectedPitchBeforeContinuingKeyboardInput = false
        }
        editingErrorMessage = nil
    }

    /// VoiceOver users can't see the selection move, so it is spoken: the engine's description,
    /// as desktop MuseScore gives screen readers ("Note; Pitch: C4; Duration: Quarter;
    /// Measure: 3; Beat: 1; Staff 1 (Piano)"), after any pending word such as "Undone". Only
    /// when it changed, and not during playback, where it would talk over the music.
    private func announceEditingResult(previousSelectionDescription: String) {
        let pending = pendingEditingAnnouncement
        pendingEditingAnnouncement = nil
        guard AriaAccessibilityAnnouncer.isScreenReaderRunning else {
            return
        }
        let description = editingState.selection?.screenReaderText ?? ""
        let changedDescription = description != previousSelectionDescription && !playbackState.isPlaying
            ? description
            : ""
        let message = [pending ?? "", changedDescription]
            .filter { !$0.isEmpty }
            .joined(separator: ". ")
        AriaAccessibilityAnnouncer.announce(message)
    }

    func removeCachedLayoutMarker(for selection: ScoreSelectedElement?) {
        guard
            let selection,
            selection.kind == .layoutBreak,
            let layoutBreakKind = selection.layoutBreakKind,
            isValid(selection.pageIndex),
            let cachedPage = cachedPagesByIndex[selection.pageIndex],
            cachedPage.source == .liveMuseScoreRenderer
        else {
            return
        }

        let remainingMarkers = cachedPage.layoutMarkers.filter { marker in
            guard marker.kind == layoutBreakKind else {
                return true
            }

            return !normalizedRectsReferToSameMarker(marker.normalizedRect, selection.normalizedRect)
        }
        guard remainingMarkers.count != cachedPage.layoutMarkers.count else {
            return
        }

        cachedPagesByIndex[selection.pageIndex] = ScorePage(
            index: cachedPage.index,
            title: cachedPage.title,
            sourcePath: cachedPage.sourcePath,
            source: cachedPage.source,
            imageData: cachedPage.imageData,
            pdfData: cachedPage.pdfData,
            renderedSize: cachedPage.renderedSize,
            layoutMarkers: remainingMarkers
        )
    }

    func removeCachedLayoutMarkers() {
        for (pageIndex, cachedPage) in cachedPagesByIndex where cachedPage.source == .liveMuseScoreRenderer && !cachedPage.layoutMarkers.isEmpty {
            cachedPagesByIndex[pageIndex] = ScorePage(
                index: cachedPage.index,
                title: cachedPage.title,
                sourcePath: cachedPage.sourcePath,
                source: cachedPage.source,
                imageData: cachedPage.imageData,
                pdfData: cachedPage.pdfData,
                renderedSize: cachedPage.renderedSize,
                layoutMarkers: []
            )
        }
    }

    private func normalizedRectsReferToSameMarker(_ lhs: ScoreNormalizedRect, _ rhs: ScoreNormalizedRect) -> Bool {
        let dx = Double(lhs.center.x - rhs.center.x)
        let dy = Double(lhs.center.y - rhs.center.y)
        let centerDistance = hypot(dx, dy)
        let markerExtent = max(max(lhs.width, lhs.height), max(rhs.width, rhs.height))
        let tolerance = max(markerExtent, 0.018) * 1.75
        return centerDistance <= tolerance
    }

    /// Scores with problems can be edited; the list shrinks as edits fix them.
    func refreshCorruptionReport() {
        guard let liveRenderSession = session.liveRenderSession else { return }
        Task { @MainActor [weak self] in
            guard let report = try? await liveRenderSession.corruptionReport(),
                  let self, report != self.corruptionReport else { return }
            self.corruptionReport = report
        }
    }

    func refreshAfterScoreMutation(with editingState: ScoreEditingState, auditionNote: Bool = false,
                                   auditionPitches: [Int]? = nil, revealActiveNotation: Bool = false) {
        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.point("refresh_mutation_begin")
        #endif
        #if os(Android) && ARIA_PHONE_AUDIT
        defer { AndroidInteractionTrace.point("refresh_mutation_end") }
        #endif

        let startedAt = Date()
        holdSelectionForPageRedraw()
        applyEditingState(editingState)
        if corruptionReport.isCorrupted {
            refreshCorruptionReport()
        }
        let appliedAt = Date()
        if let auditionPitches, !auditionPitches.isEmpty {
            self.auditionPitches(auditionPitches, in: editingState)
        } else if auditionNote {
            auditionSelectedNote(in: editingState)
        }
        if let pageCount = editingState.pageCount {
            activePageCount = max(pageCount, 0)
            selectedPageIndex = ScoreReaderState.boundedIndex(selectedPageIndex, pageCount: activePageCount)
        }
        if revealActiveNotation {
            revealActiveSelection(in: editingState)
        } else if let selectedPageIndex = editingState.selection?.pageIndex, isValid(selectedPageIndex) {
            self.selectedPageIndex = selectedPageIndex
        }

        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.point("playback_invalidate_begin")
        #endif
        invalidatePlaybackAfterScoreMutation()
        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.point("playback_invalidate_end")
        #endif

        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.point("metadata_refresh_begin")
        #endif
        refreshScoreMetadata()
        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.point("metadata_refresh_end")
        #endif

        let playbackInvalidatedAt = Date()
        if !editingCommandQueue.isEmpty {
            editingVisualRefreshDeferred = true
        } else {
            let scope: ScoreEditRefreshScope = editingVisualRefreshDeferred ? .all : editingState.refreshScope
            editingVisualRefreshDeferred = false
            invalidateRenderedPages(scope: scope,
                focusedPageIndex: editingState.selection?.pageIndex ?? selectedPageIndex)
        }
        let pagesInvalidatedAt = Date()
        let saveDelay = autosaveDelay(for: editingState.refreshScope)
        scheduleAutosave(delay: saveDelay)
        let elapsed = Date().timeIntervalSince(startedAt)
        print(String(format: "Aria edit mutation applied: scope=%@ page=%d apply=%.3fs playbackInvalidate=%.3fs pageInvalidate=%.3fs total=%.3fs autosaveDelay=%@",
                     editingState.refreshScope.rawValue,
                     selectedPageIndex + 1,
                     appliedAt.timeIntervalSince(startedAt),
                     playbackInvalidatedAt.timeIntervalSince(appliedAt),
                     pagesInvalidatedAt.timeIntervalSince(playbackInvalidatedAt),
                     elapsed,
                     String(describing: saveDelay)))
    }

    func revealActiveSelection(in editingState: ScoreEditingState, onlyWhenObscured: Bool = false) {
        activeNotationRevealIsMinimal = onlyWhenObscured
        if let selectedPageIndex = editingState.selection?.pageIndex, isValid(selectedPageIndex) {
            self.selectedPageIndex = selectedPageIndex
        }
        activeNotationAutoScrollRevision += 1
    }

    func auditionSelectedNote(in editingState: ScoreEditingState) {
        guard editingState.selection?.kind == .note else {
            return
        }

        notePreviewController.play(
            midiPitches: editingState.selection?.chordMidiPitches,
            fallbackMIDIPitch: editingState.selection?.midiPitch,
            playbackBank: editingState.selection?.playbackBank,
            playbackProgram: editingState.selection?.playbackProgram,
            playbackSetupData: editingState.selection?.playbackSetupData
        )
    }

    /// A tap that selects a note plays that note with its instrument's sound, as desktop
    /// MuseScore does when a note is clicked; a tapped chord symbol plays its chord. Nothing
    /// plays while the score is playing, and the score is not changed.
    func auditionTappedSelection(in editingState: ScoreEditingState) {
        guard playbackState.status != .playing, !isPlaybackActionInFlight,
              let selection = editingState.selection else {
            return
        }
        switch selection.kind {
        case .note:
            if let midiPitch = selection.midiPitch {
                auditionMIDIPitch(midiPitch, in: editingState)
            }
        case .chordText:
            auditionSelectedChordSymbol(in: editingState)
        default:
            break
        }
    }

    func auditionSelectedChordSymbol(in editingState: ScoreEditingState) {
        guard
            playbackState.status != .playing,
            !isPlaybackActionInFlight,
            let selection = editingState.selection,
            selection.kind == .chordText,
            !selection.chordMidiPitches.isEmpty
        else {
            return
        }

        notePreviewController.play(
            midiPitches: selection.chordMidiPitches,
            fallbackMIDIPitch: nil,
            playbackBank: selection.playbackBank,
            playbackProgram: selection.playbackProgram,
            playbackSetupData: selection.playbackSetupData
        )
    }

    /// Plays the given pitches with the selected instrument's sound, after an edit that may leave
    /// something else selected: adding a kick to a hi-hat beat keeps the hi-hat selected.
    func auditionPitches(_ midiPitches: [Int], in editingState: ScoreEditingState) {
        notePreviewController.play(
            midiPitches: midiPitches,
            fallbackMIDIPitch: nil,
            playbackBank: editingState.selection?.playbackBank,
            playbackProgram: editingState.selection?.playbackProgram,
            playbackSetupData: editingState.selection?.playbackSetupData
        )
    }

    func auditionMIDIPitch(_ midiPitch: Int, in editingState: ScoreEditingState) {
        notePreviewController.play(
            midiPitches: nil,
            fallbackMIDIPitch: midiPitch,
            playbackBank: editingState.selection?.playbackBank,
            playbackProgram: editingState.selection?.playbackProgram,
            playbackSetupData: editingState.selection?.playbackSetupData
        )
    }
}
