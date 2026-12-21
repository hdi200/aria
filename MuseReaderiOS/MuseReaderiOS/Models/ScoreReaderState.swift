//
//  ScoreReaderState.swift
//  MuseReaderiOS
//
//

import Observation
#if os(Android)
// Skip's Observation bridge, so Android's UI redraws when these properties change.
import SkipFuse
#endif
import Foundation
import UIKit

enum ScoreReaderInteractionMode: Equatable {
    case view
    case edit
    case leavingEdit

    var allowsScoreEditing: Bool {
        self == .edit
    }

    var isViewOnly: Bool {
        self != .edit
    }
}

enum ScoreReaderReadingStyle: String, CaseIterable, Codable {
    case pageTurn
    case continuousScroll

    var title: String {
        switch self {
        case .pageTurn:
            return "Page Turn"
        case .continuousScroll:
            return "Continuous Scroll"
        }
    }

    var systemImage: String {
        switch self {
        case .pageTurn:
            return "rectangle.portrait.on.rectangle.portrait"
        case .continuousScroll:
            return "scroll"
        }
    }
}

struct ScoreReaderRememberedState: Codable, Equatable {
    var pageIndex = 0
    var selectedPartID = "full-score"
    var zoomScale = 1.0
    var readingStyle = ScoreReaderReadingStyle.pageTurn
    var playbackFollowEnabled = true
    var viewTransposeKey: Int? = nil
}

struct ScoreReaderRememberedStateStore {
    private let userDefaults: UserDefaults
    private let keyPrefix = "ScoreReaderRememberedState."

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    func state(for scoreID: String) -> ScoreReaderRememberedState {
        guard
            let data = userDefaults.data(forKey: keyPrefix + scoreID),
            let state = try? JSONDecoder().decode(ScoreReaderRememberedState.self, from: data)
        else {
            return ScoreReaderRememberedState()
        }
        return state
    }

    func save(_ state: ScoreReaderRememberedState, for scoreID: String) {
        guard let data = try? JSONEncoder().encode(state) else {
            return
        }
        userDefaults.set(data, forKey: keyPrefix + scoreID)
    }
}

@MainActor
@Observable
final class ScoreMixerLevelMonitor {
    private(set) var levels: [String: Float] = [:]

    func update(_ levels: [String: Float]) {
        self.levels = levels
    }
}

@MainActor
@Observable
final class ScoreReaderState {
    let session: ScoreSession

    var selectedPageIndex: Int
    var cachedPagesByIndex: [Int: ScorePage]
    var loadingPageIndices: Set<Int> = []
    var pageErrorMessages: [Int: String] = [:]
    #if os(Android)
    // Only status/capability/duration invalidate the reader. The accurate audio clock
    // remains available to logic, while its UI consumers observe the small child model.
    @ObservationIgnored private var currentPlaybackState: ScorePlaybackState = .unavailable
    let androidPlaybackVisualState = AndroidPlaybackVisualState()
    var playbackState: ScorePlaybackState {
        get {
            access(keyPath: \.playbackState)
            return currentPlaybackState
        }
        set {
            let old = currentPlaybackState
            if old.status != newValue.status || old.isAvailable != newValue.isAvailable
                || old.durationSeconds != newValue.durationSeconds {
                withMutation(keyPath: \.playbackState) { currentPlaybackState = newValue }
            } else {
                currentPlaybackState = newValue
            }
            androidPlaybackVisualState.publishClock(newValue)
            let controls = Self.playbackControls(of: newValue)
            if playbackControlsState != controls {
                playbackControlsState = controls
            }
        }
    }
    /// What the top bar's play, stop, metronome and mixer buttons need: availability and
    /// status, with no position or duration. Every edit resets the duration to 0 and the next
    /// warmup sets it again, so watching `playbackState` rebuilt the whole top bar after each
    /// edit, though it only shows the duration through `androidPlaybackVisualState`.
    private(set) var playbackControlsState: ScorePlaybackState = .unavailable

    private static func playbackControls(of state: ScorePlaybackState) -> ScorePlaybackState {
        ScorePlaybackState(isAvailable: state.isAvailable, status: state.status,
                           positionSeconds: 0, durationSeconds: 0)
    }
    #else
    var playbackState: ScorePlaybackState
    /// iOS shows the time in the top bar itself, so its controls follow the full state.
    var playbackControlsState: ScorePlaybackState { playbackState }
    #endif
    /// Nothing shows this on screen, so VoiceOver users at least hear it.
    var playbackErrorMessage: String? {
        didSet {
            if let playbackErrorMessage, playbackErrorMessage != oldValue {
                AriaAccessibilityAnnouncer.announce(playbackErrorMessage, queued: true)
            }
        }
    }
    var isPlaybackActionInFlight = false
    var playbackPreparationMessage: String?
    #if os(Android)
    @ObservationIgnored private var currentPlaybackHighlight: ScorePlaybackMeasureHighlight?
    var playbackMeasureHighlight: ScorePlaybackMeasureHighlight? {
        get {
            access(keyPath: \.playbackMeasureHighlight)
            return currentPlaybackHighlight
        }
        set {
            // Scrolling/following only depends on the measure rectangle, not progress.
            let old = currentPlaybackHighlight
            if old?.pageIndex != newValue?.pageIndex || old?.normalizedRect != newValue?.normalizedRect {
                withMutation(keyPath: \.playbackMeasureHighlight) { currentPlaybackHighlight = newValue }
            } else {
                currentPlaybackHighlight = newValue
            }
            androidPlaybackVisualState.publishHighlight(newValue)
        }
    }
    #else
    var playbackMeasureHighlight: ScorePlaybackMeasureHighlight?
    #endif
    var playFromHereTarget: ScorePlayFromHereTarget?
    var playbackLoopRange: ScorePlaybackLoopRange?
    var playbackLoopIsActive = false
    /// The next tap on a bar, on any page, sets the View-mode loop's last bar (IOS-079).
    var isExtendingPlaybackLoop = false
    /// The playback position last followed while looping, to notice the jump back to the start.
    @ObservationIgnored var playbackLoopLastFollowPosition: TimeInterval?
    var mixerSettings = ScoreMixerSettings()
    /// What plays while a mixer fader is still moving; nil when it matches `mixerSettings`.
    @ObservationIgnored var previewedMixerSettings: ScoreMixerSettings?
    /// Whether playback has a chord symbol channel, which the mixer then shows.
    var hasChordSymbolPlayback = false
    /// The next tap on a bar, on any page, extends the selection to it (MuseScore's Shift-click).
    var isExtendingSelection = false
    var metronomeEnabled = false
    var countInEnabled = UserDefaults.standard.bool(forKey: "ScoreReader.countInEnabled")
    /// Bars of count-in (1 or 2) when count-in is on.
    var countInBars = max(1, min(2, UserDefaults.standard.integer(forKey: "ScoreReader.countInBars")))
    /// Practice speed for this score (1 = written tempo), remembered per score.
    var practiceSpeed: Double = 1
    var appliedPracticeSpeed: Double = 1
    var practiceSpeedTask: Task<Void, Never>?
    /// Playback swing for this score (Playback & Practice), remembered per score.
    var playbackSwing: ScorePlaybackSwing = .asWritten
    /// Whether the score has its own swing (a swing text or the style's swing).
    var scoreHasSwing = false
    /// The running tempo ramp on the loop, if any.
    var tempoRamp: ScoreTempoRamp?
    /// Written tempo (quarter notes per minute) at the loop's first bar, else at the playback
    /// position; shown × practice speed in Playback & Practice and Tempo Ramp. 0 if unknown.
    var writtenTempoBpm: Double = 0
    var writtenTempoMeasureIndex: Int?
    var tempoRampLastPosition: Double = 0
    /// True while a ramp step re-renders and restarts its own loop, which clears the loop on
    /// the way; any other clearing of the loop ends the ramp.
    var isRestartingTempoRamp = false
    /// A ramp step restarts the loop; only the first start plays the count-in.
    var tempoRampSuppressesCountIn = false
    var isCountingIn = false
    var countInBeatNumber: Int?
    var editingState: ScoreEditingState = .inactive
    /// Said before the next selection's description, such as "Undone"; see applyEditingState.
    @ObservationIgnored var pendingEditingAnnouncement: String?
    var measureRangePreviewSelection: ScoreSelectedElement?
    var editingErrorMessage: String?
    var autosaveFailureMessage: String? {
        didSet {
            if autosaveFailureMessage == nil {
                saveNeedsChordSymbolRemovalApproval = false
            } else if let autosaveFailureMessage, autosaveFailureMessage != oldValue {
                // The banner at the top of the score; VoiceOver does not read it by itself.
                AriaAccessibilityAnnouncer.announce(
                    AriaStrings.text("Not Saved") + ". " + autosaveFailureMessage,
                    queued: true
                )
            }
        }
    }
    /// The last save paused because every chord symbol was removed from the full score.
    var saveNeedsChordSymbolRemovalApproval = false
    var hasUnsavedAutosaveChanges = false
    #if os(Android)
    /// Views don't watch this on Android: a note edit takes ~15 ms, but Android draws the next
    /// ~100 ms frame before it clears, so every note flashed the controls disabled and dimmed.
    @ObservationIgnored var isEditingActionInFlight = false {
        didSet {
            if isEditingActionInFlight != oldValue {
                updateAndroidEditingBusyLook()
            }
        }
    }
    /// Turns on only once an edit has run longer than `androidEditingBusyLookDelay`, like iOS.
    private(set) var showsEditingBusyLook = false
    @ObservationIgnored private var androidEditingBusyLookTask: Task<Void, Never>?
    private static let androidEditingBusyLookDelay: UInt64 = 200_000_000
    /// Turns on once an edit has run 0.6 s: a system or page break re-lays out the rest of the
    /// score, about 2 s on a Galaxy Tab A9+, and dimmed controls alone looked like a freeze.
    /// Read only by `ScoreReaderEditingProgressHUD`.
    private(set) var showsEditingProgress = false
    private static let androidEditingProgressExtraDelay: UInt64 = 400_000_000
    #else
    var isEditingActionInFlight = false
    /// What views use to disable and dim editing controls.
    var showsEditingBusyLook: Bool { isEditingActionInFlight }
    #endif
    @ObservationIgnored var editingCommandQueue: [ScoreQueuedEditingCommand] = []
    @ObservationIgnored var editingCommandTask: Task<Void, Never>?
    @ObservationIgnored var queuedNoteInputIntent: ScoreNoteInputIntent?
    @ObservationIgnored var editingVisualRefreshDeferred = false
    @ObservationIgnored var pendingMIDIInputIntent: ScoreNoteInputIntent?
    @ObservationIgnored var pendingMIDIPreferFlats = false
    @ObservationIgnored var pendingMIDIReplacesSelection = false
    //! NOTE Live score info. session.document is a snapshot from when the score was opened,
    //! so it goes stale after metadata edits, on-page title edits, and undo/redo.
    var scoreMetadata: ScoreEditableMetadata
    var scoreMetadataRefreshRevision = 0
    private(set) var scoreParts: [ScorePart]
    var pendingPitchClass: Int?
    var pendingMIDIPitch: Int?
    var pendingPreferFlats = false
    var pendingAccidentalKind: ScoreAccidentalKind?
    var stackedChordInputEnabled = false
    /// Chord entry the user turned on with the Chord button. It stays on when another note is
    /// selected; without this, selecting a single note turned it off and the next pitch key
    /// replaced that note instead of adding to it (BUG-007).
    var stackedChordInputChosen = false
    /// The drum pad's Add key, which works like Shift on the iPhone keyboard: armed once, the
    /// next pad tap adds its drum to the current beat; locked, every tap does.
    var drumAddMode: ScoreDrumAddMode = .off
    var drumAddKeyLastTap: Date?
    var noteEntryPreview: ScoreNoteEntryPreview?
    var activeNotationAutoScrollRevision = 0
    /// True when the next auto-scroll should move the page only if the selected bar is
    /// hidden (a Select-mode tap), instead of centering it as note entry does.
    var activeNotationRevealIsMinimal = false
    var activePageCount: Int
    var concertPitchEnabled = false
    var hasConcertPitchRelevantTransposition = false
    var viewTransposeSourceKey: ScoreTransposeTargetKey?
    var viewTransposeKey: ScoreTransposeTargetKey?
    /// The temporary View mode key in use when Edit was entered; reapplied on return.
    var viewTransposeKeyBeforeEdit: ScoreTransposeTargetKey?
    var isViewTransposeActionInFlight = false
    var viewTransposeErrorMessage: String?
    var corruptionReport: ScoreCorruptionReport
    var isCorruptionNoticeDismissed = false
    /// Set once the untouched original of a score with problems is in Aria Backups.
    var hasBackedUpOriginalWithProblems = false
    var pickupEditorContext: ScorePickupEditorContext?
    private(set) var lastSelectedMeasureIndex: Int?
    private(set) var lastSelectedMeasureTick: Int64?
    private(set) var interactionMode: ScoreReaderInteractionMode
    var playbackFollowIsSuspended = false
    var playbackFollowEnabled = true

    let preferredDPI: Int
    let playbackController: NativePlaybackController?
    let mixerLevelMonitor = ScoreMixerLevelMonitor()
    let notePreviewController = NativeNotePreviewController()
    let midiInputController = MIDIInputController()
    let prefetchDistance = 1
    let playbackMonitorInterval = Duration.milliseconds(25)
    let midiChordReleaseSettleDelay = Duration.milliseconds(35)
    let midiChordMaxHoldDelay = Duration.milliseconds(700)
    @ObservationIgnored var loadTasks: [Int: Task<Void, Never>] = [:]
    var staleLivePageIndices: Set<Int> = []
    /// The selection that was on screen when an edit started. Pages that still show their
    /// pre-edit render keep drawing it, so the highlight stays on the notes under it; each page
    /// switches to the new selection together with its new render.
    var selectionHeldForPageRedraw: ScoreSelectionHold?
    @ObservationIgnored var playbackMonitorTask: Task<Void, Never>?
    @ObservationIgnored var playbackContextTask: Task<Void, Never>?
    @ObservationIgnored var playbackWarmupTask: Task<Void, Error>?
    @ObservationIgnored var autosaveTask: Task<Void, Never>?
    @ObservationIgnored var backgroundRecoveryTask: Task<Void, Never>?
    @ObservationIgnored var backgroundTaskIdentifier: UIBackgroundTaskIdentifier = .invalid
    let recoveryStore = ScoreRecoveryStore()
    @ObservationIgnored var deferredPagePrefetchTask: Task<Void, Never>?
    @ObservationIgnored var editingStateTask: Task<Void, Never>?
    @ObservationIgnored var noteEntryPreviewTask: Task<Void, Never>?
    @ObservationIgnored var measureRangePreviewTask: Task<Void, Never>?
    var editingStateRevision = 0
    var noteEntryPreviewRevision = 0
    var measureRangePreviewRevision = 0
    var autosaveRevision = 0
    var playbackWarmupRevision = 0
    var playbackMeasureRegions: [ScorePlaybackMeasureRegion] = []
    var playbackWasExplicitlyStopped = false
    var pendingPlaybackSelectionStartPoint: CGPoint?
    var pendingPlaybackSelectionEndPoint: CGPoint?
    var pendingPlaybackSelectionPageIndex: Int?
    var activeScorePartIndex: Int? {
        didSet {
            if oldValue != activeScorePartIndex { reloadMixerForActiveView() }
        }
    }
    var pendingScorePartIndex: Int?
    var partSelectionRevision = 0
    @ObservationIgnored var partSelectionTask: Task<Void, Never>?
    var partSelectionErrorMessage: String?
    var hasContinuousNoteInputCursor = false
    var noteInputWasActivatedByPencil = false
    var noteInputAcceptsDirectTaps = false
    var shouldEditSelectedPitchBeforeContinuingKeyboardInput = false
    var lastKeyboardInputCanReceiveAccidental = false
    var activeMIDIPitches: Set<Int> = []
    var pendingMIDIChordPitches: Set<Int> = []
    @ObservationIgnored var midiChordCaptureTask: Task<Void, Never>?

    // Tracks the most recent Pencil aim (hover/fine-tune) so a note-entry tap can
    // commit exactly where the live preview ghost was shown, rather than the tap's
    // lift point, which drifts a few points as the tip comes down.
    var lastPencilAimNormalizedPoint: CGPoint?
    var lastPencilAimPageIndex: Int?
    var lastPencilAimTimestamp: Date?

    var pageCount: Int {
        activePageCount
    }

    var pageIndices: [Int] {
        Array(0..<pageCount)
    }

    var currentPage: ScorePage? {
        cachedPagesByIndex[selectedPageIndex]
    }

    func updateScoreParts(_ parts: [ScorePart]) {
        guard scoreParts != parts else {
            return
        }
        scoreParts = parts
    }

    func updateLastSelectedMeasure(index: Int, tick: Int64) {
        lastSelectedMeasureIndex = index
        lastSelectedMeasureTick = tick
    }

    var currentPageLabel: String {
        guard pageCount > 0 else {
            return "Reader Unavailable"
        }

        return "Page \(selectedPageIndex + 1) of \(pageCount)"
    }

    var currentSourceName: String {
        currentPage?.sourceName ?? session.renderPipeline.summaryLabel
    }

    /// Scores with problems open for editing too, like desktop's "Open anyway".
    var supportsEditing: Bool {
        session.capabilities.supportsEditing
    }

    var supportsPlayback: Bool {
        session.capabilities.supportsPlayback
    }

    var isEditingMode: Bool {
        interactionMode.allowsScoreEditing
    }

    var scoreTitle: String {
        scoreMetadata.title.trimmedToNil ?? session.document.displayName
    }

    var shouldFollowPlayback: Bool {
        playbackFollowEnabled && !playbackFollowIsSuspended
    }

    /// The problems notice shows until it is closed or every problem is fixed.
    var isRepairingCorruption: Bool {
        session.liveRenderSession != nil && corruptionReport.isCorrupted && !isCorruptionNoticeDismissed
    }

    init(
        session: ScoreSession,
        initialPageIndex: Int,
        initialInteractionMode: ScoreReaderInteractionMode = .view,
        initialViewTransposeKey: Int? = nil,
        preferredDPI: Int = 144
    ) {
        self.session = session
        self.preferredDPI = preferredDPI
        self.interactionMode = session.capabilities.supportsEditing
            ? initialInteractionMode
            : .view
        self.activePageCount = session.pageCount
        self.selectedPageIndex = ScoreReaderState.boundedIndex(initialPageIndex, pageCount: session.pageCount)
        self.scoreParts = session.document.parts
        self.scoreMetadata = ScoreEditableMetadata(document: session.document)
        self.cachedPagesByIndex = initialInteractionMode == .view && initialViewTransposeKey != nil
            ? [:]
            : Dictionary(uniqueKeysWithValues: session.previewPages.map { ($0.index, $0) })
        self.corruptionReport = session.corruptionReport
        self.playbackController = session.capabilities.supportsPlayback ? NativePlaybackController() : nil
        self.mixerSettings = ScoreMixerSettingsStore().load(scoreID: session.document.id)
        self.playbackState = session.capabilities.supportsPlayback
            ? ScorePlaybackState(isAvailable: true, status: .stopped, positionSeconds: 0, durationSeconds: 0)
            : .unavailable
        self.playbackController?.setMixerSettings(mixerSettings)
        self.playbackController?.setMeterLevelHandler { [weak self] levels in
            self?.mixerLevelMonitor.update(levels)
        }
        self.playbackController?.setStemIDsHandler { [weak self] stemIDs in
            let hasChordSymbols = stemIDs.contains(NativePlaybackController.chordSymbolsStemID)
            if self?.hasChordSymbolPlayback != hasChordSymbols {
                self?.hasChordSymbolPlayback = hasChordSymbols
            }
        }
        midiInputController.noteOnHandler = { [weak self] midiPitch in
            Task { @MainActor [weak self] in
                self?.handleMIDINoteOn(midiPitch)
            }
        }
        midiInputController.noteOffHandler = { [weak self] midiPitch in
            Task { @MainActor [weak self] in
                self?.handleMIDINoteOff(midiPitch)
            }
        }
    }

    /// `onModeChange` runs in the same update that switches to Edit, so whatever the view sets
    /// there (the phone edit zoom) is drawn with the switch instead of rebuilding the reader again.
    func enterEditMode(onModeChange: (() -> Void)? = nil) {
        guard
            supportsEditing,
            interactionMode == .view,
            let liveRenderSession = session.liveRenderSession,
            !isViewTransposeActionInFlight
        else {
            return
        }

        editingErrorMessage = nil
        clearPlaybackLoop()
        stopMIDIInput()
        isEditingActionInFlight = true
        Task { @MainActor [weak self] in
            defer {
                self?.isEditingActionInFlight = false
            }
            do {
                if self?.viewTransposeKey != self?.viewTransposeSourceKey {
                    let updatedPageCount = try await liveRenderSession.clearViewTranspose()
                    guard let self else {
                        return
                    }
                    // Editing works on the score as written; View mode gets this key back on return.
                    self.viewTransposeKeyBeforeEdit = self.viewTransposeKey
                    self.viewTransposeKey = self.viewTransposeSourceKey
                    self.refreshAfterViewTranspose(pageCount: updatedPageCount, preparesPlayback: false)
                }
                self?.interactionMode = .edit
                onModeChange?()
                var state = try await liveRenderSession.setNoteInputEnabled(false)
                state = try await liveRenderSession.clearSelection()
                self?.applyEditingState(state)
                self?.startMIDIInput()
            } catch {
                self?.interactionMode = .view
                self?.editingState = .inactive
                self?.stopMIDIInput()
                self?.editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func suspendPlaybackFollow() {
        guard interactionMode == .view, playbackFollowEnabled, playbackState.status == .playing else {
            return
        }
        playbackFollowIsSuspended = true
    }

    func resumePlaybackFollow() {
        playbackFollowIsSuspended = false
        if let playbackMeasureHighlight {
            updateSelection(to: playbackMeasureHighlight.pageIndex)
        }
    }

    func prepareInitialInteractionMode() async {
        guard supportsEditing, let liveRenderSession = session.liveRenderSession else {
            interactionMode = .view
            editingState = .inactive
            stopMIDIInput()
            return
        }

        if interactionMode == .edit {
            stopMIDIInput()
            do {
                var state = try await liveRenderSession.setNoteInputEnabled(false)
                state = try await liveRenderSession.clearSelection()
                applyEditingState(state)
                startMIDIInput()
            } catch {
                interactionMode = .view
                editingState = .inactive
                stopMIDIInput()
                editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
            return
        }

        stopMIDIInput()
        do {
            var state = try await liveRenderSession.currentEditingState()
            if state.noteInputEnabled {
                state = try await liveRenderSession.setNoteInputEnabled(false)
            }
            state = try await liveRenderSession.clearSelection()
            applyEditingState(state)
        } catch {
            editingState = .inactive
            editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    @discardableResult
    func finishEditingAndEnterViewMode() async -> Bool {
        if isEditingMode { stopMIDIInput() }
        await editingCommandTask?.value
        guard supportsEditing else {
            interactionMode = .view
            return true
        }
        guard interactionMode == .edit, !isEditingActionInFlight else {
            return interactionMode == .view
        }

        interactionMode = .leavingEdit
        stopMIDIInput()
        clearMeasureRangePreview()
        clearPencilAimForModeTransition()
        noteEntryPreviewTask?.cancel()
        noteEntryPreviewTask = nil
        noteEntryPreview = nil
        pendingAccidentalKind = nil
        pendingPitchClass = nil
        pendingMIDIPitch = nil
        stackedChordInputEnabled = false
        stackedChordInputChosen = false
        drumAddMode = .off
        pickupEditorContext = nil

        var transitionSucceeded = true
        if let liveRenderSession = session.liveRenderSession {
            do {
                if editingState.noteInputEnabled || hasContinuousNoteInputCursor {
                    let state = try await liveRenderSession.setNoteInputEnabled(false)
                    applyEditingState(state)
                }
                let state = try await liveRenderSession.clearSelection()
                applyEditingState(state)
                hasContinuousNoteInputCursor = false
                noteInputWasActivatedByPencil = false
            } catch {
                transitionSucceeded = false
                editingErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                editingState = .inactive
            }
        }

        let saveSucceeded = transitionSucceeded ? await savePendingChanges() : false
        if transitionSucceeded, let liveRenderSession = session.liveRenderSession {
            let coreKey = await liveRenderSession.scoreStartKey()
            if let key = ScoreTransposeTargetKey(coreKey: coreKey) {
                viewTransposeSourceKey = key
                viewTransposeKey = key
                // Restore the temporary key the reader chose before editing (BUG-013).
                if let temporaryKey = viewTransposeKeyBeforeEdit, temporaryKey != key,
                   let pageCount = try? await liveRenderSession.setViewTransposeKey(temporaryKey.coreKey) {
                    viewTransposeKey = temporaryKey
                    refreshAfterViewTranspose(pageCount: pageCount, preparesPlayback: false)
                }
            }
        }
        viewTransposeKeyBeforeEdit = nil
        interactionMode = .view
        refreshMeasureRegionsAfterEditing()
        return transitionSucceeded && saveSucceeded
    }

    deinit {
        loadTasks.values.forEach { $0.cancel() }
        playbackMonitorTask?.cancel()
        playbackContextTask?.cancel()
        playbackWarmupTask?.cancel()
        partSelectionTask?.cancel()
        autosaveTask?.cancel()
        backgroundRecoveryTask?.cancel()
        deferredPagePrefetchTask?.cancel()
        editingStateTask?.cancel()
        noteEntryPreviewTask?.cancel()
        measureRangePreviewTask?.cancel()
        midiChordCaptureTask?.cancel()
        #if os(Android)
        androidEditingBusyLookTask?.cancel()
        #endif
    }

    #if os(Android)
    private func updateAndroidEditingBusyLook() {
        androidEditingBusyLookTask?.cancel()
        androidEditingBusyLookTask = nil
        guard isEditingActionInFlight else {
            if showsEditingBusyLook {
                showsEditingBusyLook = false
            }
            if showsEditingProgress {
                showsEditingProgress = false
            }
            return
        }
        androidEditingBusyLookTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: Self.androidEditingBusyLookDelay)
            guard !Task.isCancelled, let self, self.isEditingActionInFlight else {
                return
            }
            self.showsEditingBusyLook = true
            try? await Task.sleep(nanoseconds: Self.androidEditingProgressExtraDelay)
            guard !Task.isCancelled, self.isEditingActionInFlight else {
                return
            }
            self.showsEditingProgress = true
        }
    }
    #endif

    func page(at index: Int) -> ScorePage? {
        cachedPagesByIndex[index]
    }

    func isLoadingPage(_ index: Int) -> Bool {
        loadingPageIndices.contains(index)
    }

    func pageErrorMessage(for index: Int) -> String? {
        pageErrorMessages[index]
    }

    func playbackMeasureHighlight(for pageIndex: Int) -> ScorePlaybackMeasureHighlight? {
        guard playbackMeasureHighlight?.pageIndex == pageIndex else {
            return nil
        }

        return playbackMeasureHighlight
    }

    func playFromHereTarget(for pageIndex: Int) -> ScorePlayFromHereTarget? {
        guard playFromHereTarget?.pageIndex == pageIndex else {
            return nil
        }

        return playFromHereTarget
    }

    /// The loop, if part of it is on this page.
    func playbackLoopRange(for pageIndex: Int) -> ScorePlaybackLoopRange? {
        guard let playbackLoopRange, playbackLoopRange.contains(pageIndex: pageIndex) else {
            return nil
        }

        return playbackLoopRange
    }

    /// The one page that shows the loop's buttons: the page being read, or the loop's
    /// nearest page to it, so a loop over several pages (or a two-page spread) shows them once.
    func playbackLoopControlsPageIndex(for range: ScorePlaybackLoopRange) -> Int {
        if range.contains(pageIndex: selectedPageIndex) {
            return selectedPageIndex
        }
        return selectedPageIndex < range.startPageIndex ? range.startPageIndex : range.endPageIndex
    }

    func noteEntryPreview(for pageIndex: Int) -> ScoreNoteEntryPreview? {
        guard noteEntryPreview?.pageIndex == pageIndex else {
            return nil
        }

        return noteEntryPreview
    }

    func selectedElement(for pageIndex: Int) -> ScoreSelectedElement? {
        guard isEditingMode else {
            return nil
        }

        if measureRangePreviewSelection?.pageIndex == pageIndex {
            return measureRangePreviewSelection
        }

        guard let selection = editingState.selection else {
            return nil
        }

        return selection.pageIndex == pageIndex ? selection : selection.highlightOnly(onPage: pageIndex)
    }

    /// The selection to draw on a page. While the page still shows its render from before the
    /// latest edit, that is the selection from before the edit: the new one's position comes
    /// from the new layout and would sit off the notes of the old render. Scrolling to the
    /// active bar still uses `selectedElement(for:)`.
    func drawnSelectedElement(for pageIndex: Int) -> ScoreSelectedElement? {
        let current = selectedElement(for: pageIndex)
        guard
            current != nil,
            measureRangePreviewSelection?.pageIndex != pageIndex,
            let hold = selectionHeldForPageRedraw,
            pageAwaitsEditRedraw(pageIndex)
        else {
            return current
        }

        guard let held = hold.selection else {
            return nil
        }
        return held.pageIndex == pageIndex ? held : held.highlightOnly(onPage: pageIndex)
    }

    /// True while a page on screen shows its render from before the latest edit.
    func pageAwaitsEditRedraw(_ pageIndex: Int) -> Bool {
        if editingVisualRefreshDeferred {
            return true
        }
        return staleLivePageIndices.contains(pageIndex)
            && cachedPagesByIndex[pageIndex] != nil
            && pageErrorMessages[pageIndex] == nil
    }

    /// Called before an edit's new state is applied: keeps the selection now on screen for
    /// pages that will show their old render until they are redrawn.
    func holdSelectionForPageRedraw() {
        let shown = editingState.selection
        if let hold = selectionHeldForPageRedraw,
           let shownPageIndex = shown?.pageIndex ?? hold.selection?.pageIndex,
           pageAwaitsEditRedraw(shownPageIndex) {
            // That page hasn't been redrawn since the last edit, so it still shows the held one.
            return
        }
        selectionHeldForPageRedraw = ScoreSelectionHold(selection: shown)
    }
}

/// A selection kept on screen while pages are redrawn after an edit (nil: nothing was selected).
struct ScoreSelectionHold: Equatable {
    let selection: ScoreSelectedElement?
}
