import Foundation
#if !os(Android)
import CoreGraphics
#endif

/// A swing feel, as desktop MuseScore's swing settings: eighths or sixteenths, and the share
/// of each pair the first note takes (50–75%; desktop's default is 60%).
nonisolated struct ScoreSwingFeel: Hashable, Sendable {
    var unit: Int
    var ratio: Int

    static let standard = ScoreSwingFeel(unit: 8, ratio: 60)
    /// The feels offered by holding Swing.
    static let choices: [ScoreSwingFeel] = [8, 16].flatMap { unit in
        [55, 60, 66, 75].map { ScoreSwingFeel(unit: unit, ratio: $0) }
    }

    var unitTitle: String { unit == 16 ? AriaStrings.text("16ths") : AriaStrings.text("8ths") }

    var title: String {
        let base = unit == 16 ? AriaStrings.text("Sixteenths {0}%", "\(ratio)")
                              : AriaStrings.text("Eighths {0}%", "\(ratio)")
        if ratio == 66 { return AriaStrings.text("{0} (triplet)", base) }
        if self == .standard { return AriaStrings.text("{0} (default)", base) }
        return base
    }
}

/// Swing for playback, chosen in Playback & Practice and remembered per score. Playback only:
/// the score and its saved file keep their own markings.
nonisolated enum ScorePlaybackSwing: Hashable, Sendable {
    /// Nothing chosen: the score as written.
    case asWritten
    case straight
    /// The score's own swing, or the default feel when the score has none.
    case swing
    /// A feel chosen by holding Swing, everywhere in the score.
    case custom(ScoreSwingFeel)

    /// Render-core mode, unit and ratio (msr::render::kPlaybackSwing*).
    var engineSettings: (mode: Int, unit: Int, ratio: Int) {
        switch self {
        case .asWritten: return (0, 8, 60)
        case .straight: return (1, 8, 60)
        case .swing: return (3, 8, 60)
        case .custom(let feel): return (2, feel.unit, feel.ratio)
        }
    }

    func isSwinging(scoreHasSwing: Bool) -> Bool {
        switch self {
        case .asWritten: return scoreHasSwing
        case .straight: return false
        case .swing, .custom: return true
        }
    }

    /// The feel that plays everywhere, or nil when the score's own swing (or straight) plays.
    func uniformFeel(scoreHasSwing: Bool) -> ScoreSwingFeel? {
        switch self {
        case .custom(let feel): return feel
        case .swing: return scoreHasSwing ? nil : .standard
        case .asWritten, .straight: return nil
        }
    }

    /// Whether playback sounds different from the score as written.
    func changesScore(scoreHasSwing: Bool) -> Bool {
        switch self {
        case .asWritten: return false
        case .straight: return scoreHasSwing
        case .swing: return !scoreHasSwing
        case .custom: return true
        }
    }

    /// One string per score in UserDefaults (Android's has no dictionaries).
    var storedValue: String {
        switch self {
        case .asWritten: return ""
        case .straight: return "straight"
        case .swing: return "swing"
        case .custom(let feel): return "swing:\(feel.unit):\(feel.ratio)"
        }
    }

    init(storedValue: String) {
        let fields = storedValue.split(separator: ":").map(String.init)
        switch fields.first {
        case "straight": self = .straight
        case "swing":
            if fields.count == 3, let unit = Int(fields[1]), let ratio = Int(fields[2]), unit == 8 || unit == 16 {
                self = .custom(ScoreSwingFeel(unit: unit, ratio: min(max(ratio, 50), 75)))
            } else {
                self = .swing
            }
        default: self = .asWritten
        }
    }
}

/// One request per visible reader; ending an export must not release another reader's playback.
struct ScoreScreenAwakeRequests {
    private var owners: Set<UUID> = []
    var isRequested: Bool { !owners.isEmpty }

    mutating func setRequested(_ requested: Bool, owner: UUID) {
        if requested { owners.insert(owner) } else { owners.remove(owner) }
    }

    static func needsScreen(playbackIsPlaying: Bool, isCountingIn: Bool, isExportingVideo: Bool,
                            isVisible: Bool, isForeground: Bool) -> Bool {
        isVisible && isForeground && (playbackIsPlaying || isCountingIn || isExportingVideo)
    }
}

private var playbackPreparationStartingMessage: String { AriaStrings.text("Preparing playback…") }
private let playbackVisualSyncTrimSeconds: TimeInterval = 0.05

@MainActor
extension ScoreReaderState {
    func prepareAnnotationMeasureRegionsIfNeeded() async {
        guard playbackMeasureRegions.isEmpty, let liveRenderSession = session.liveRenderSession else {
            return
        }
        do {
            playbackMeasureRegions = try await liveRenderSession.playbackMeasureRegions()
        } catch {
            // Page-relative annotations still work when measure geometry is unavailable.
        }
    }

    /// Highlighter strokes hang from these measure rects. Fetched during Edit they
    /// describe the edit-mode layout, and View mode kept them (only an empty list is
    /// refetched), so strokes changed shape until the score was reopened. Fetch them
    /// again for View mode.
    func refreshMeasureRegionsAfterEditing() {
        guard let liveRenderSession = session.liveRenderSession else {
            return
        }
        Task { @MainActor [weak self] in
            guard let regions = try? await liveRenderSession.playbackMeasureRegions(),
                  let self, self.interactionMode == .view else {
                return
            }
            self.playbackMeasureRegions = regions
        }
    }

    func startPlaybackMonitoring() {
        guard session.capabilities.supportsPlayback, let playbackController else {
            playbackState = .unavailable
            return
        }

        startPlaybackWarmup()
        playbackMonitorTask?.cancel()
        playbackMonitorTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self else {
                    return
                }

                let latestPlaybackState = playbackController.state()
                self.playbackState = latestPlaybackState
                let countingIn = playbackController.isCountingIn
                if self.isCountingIn != countingIn { self.isCountingIn = countingIn }
                let beat = countingIn ? playbackController.currentCountInClick()?.beatNumber : nil
                if self.countInBeatNumber != beat { self.countInBeatNumber = beat }
                self.updatePlaybackPreparationMessage(for: playbackController)
                self.followTempoRampPass(of: playbackController)
                self.updateWrittenTempo()
                self.updatePlaybackFollowState(with: latestPlaybackState)
                try? await Task.sleep(for: self.playbackMonitorInterval)
            }
        }
    }

    func shutdown() {
        loadTasks.values.forEach { $0.cancel() }
        loadTasks.removeAll()
        deferredPagePrefetchTask?.cancel()
        deferredPagePrefetchTask = nil
        playbackMonitorTask?.cancel()
        playbackMonitorTask = nil
        playbackContextTask?.cancel()
        playbackContextTask = nil
        playbackWarmupTask?.cancel()
        playbackWarmupTask = nil
        partSelectionTask?.cancel()
        partSelectionTask = nil
        editingStateTask?.cancel()
        editingStateTask = nil
        editingStateRevision += 1
        flushAutosaveOnShutdown()
        playbackMeasureHighlight = nil
        playbackController?.invalidate()
        notePreviewController.stopAll()
    }

    func togglePlayback() {
        guard
            let liveRenderSession = session.liveRenderSession,
            let playbackController,
            session.capabilities.supportsPlayback,
            !isPlaybackActionInFlight
        else {
            return
        }

        notePreviewController.stopAll()

        if playbackController.isWaitingToStartPlayback {
            playbackPreparationMessage = playbackPreparationStartingMessage
            return
        }

        isPlaybackActionInFlight = true
        playbackErrorMessage = nil
        playbackPreparationMessage = playbackController.isLoaded ? nil : playbackPreparationStartingMessage

        Task { @MainActor [weak self] in
            defer {
                self?.isPlaybackActionInFlight = false
                self?.updatePlaybackPreparationMessage(for: playbackController)
            }

            do {
                guard let self else {
                    return
                }

                try await self.waitForPendingPartSelection()
                if self.playbackMeasureRegions.isEmpty {
                    self.playbackMeasureRegions = try await liveRenderSession.playbackMeasureRegions()
                } else {
                    self.loadPlaybackContextIfNeeded()
                }
                try await self.preparePlaybackIfNeeded(
                    liveRenderSession: liveRenderSession,
                    playbackController: playbackController
                )

                let currentState = playbackController.state()
                if currentState.status == .playing {
                    if playbackController.isWaitingToStartPlayback {
                        self.playbackPreparationMessage = playbackPreparationStartingMessage
                    } else {
                        try playbackController.pause()
                    }
                } else if currentState.status == .paused {
                    try await self.playWithOptionalCountIn(
                        at: currentState.positionSeconds,
                        liveRenderSession: liveRenderSession,
                        playbackController: playbackController
                    )
                } else {
                    let shouldUseSelection = self.isEditingMode && self.editingState.selection != nil
                    let startTimeSeconds: TimeInterval
                    if self.playbackLoopIsActive, let range = self.playbackLoopRange {
                        try await playbackController.setLoopRange(startTimeSeconds: range.startTimeSeconds,
                                                                  endTimeSeconds: range.endTimeSeconds)
                        startTimeSeconds = range.startTimeSeconds
                    } else {
                        startTimeSeconds = shouldUseSelection ? (self.playbackRegionForCurrentSelection()?.startTimeSeconds ?? 0) : 0
                        try playbackController.seek(to: startTimeSeconds)
                        self.tempoRampLastPosition = startTimeSeconds
                    }
                    try await self.playWithOptionalCountIn(
                        at: startTimeSeconds,
                        liveRenderSession: liveRenderSession,
                        playbackController: playbackController
                    )
                    self.playbackWasExplicitlyStopped = false
                }

                let latestPlaybackState = playbackController.state()
                self.playbackState = latestPlaybackState
                self.updatePlaybackFollowState(with: latestPlaybackState)
                self.playbackErrorMessage = nil
            } catch {
                self?.playbackErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func stopPlayback() {
        guard
            let playbackController,
            session.capabilities.supportsPlayback,
            !isPlaybackActionInFlight
        else {
            return
        }

        isPlaybackActionInFlight = true
        playbackWasExplicitlyStopped = true
        playbackErrorMessage = nil
        playbackPreparationMessage = nil
        endTempoRamp()

        Task { @MainActor [weak self] in
            defer {
                self?.isPlaybackActionInFlight = false
            }

            do {
                self?.loadPlaybackContextIfNeeded()
                if playbackController.isLoaded {
                    try playbackController.stop()
                }
                let latestPlaybackState = playbackController.state()
                self?.playbackState = latestPlaybackState
                self?.updatePlaybackFollowState(with: latestPlaybackState)
                self?.playbackErrorMessage = nil
            } catch {
                self?.playbackErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func toggleMetronome() {
        guard session.capabilities.supportsPlayback else {
            return
        }

        metronomeEnabled.toggle()
        playbackController?.setMetronomeEnabled(metronomeEnabled)
    }

    func toggleCountIn() {
        guard session.capabilities.supportsPlayback else { return }
        countInEnabled.toggle()
        UserDefaults.standard.set(countInEnabled, forKey: "ScoreReader.countInEnabled")
    }

    func setMetronomeEnabled(_ enabled: Bool) {
        if enabled != metronomeEnabled { toggleMetronome() }
    }

    /// Count-in: 0 bars turns it off.
    func setCountInBars(_ bars: Int) {
        guard session.capabilities.supportsPlayback else { return }
        let enabled = bars > 0
        if enabled != countInEnabled {
            countInEnabled = enabled
            UserDefaults.standard.set(enabled, forKey: "ScoreReader.countInEnabled")
        }
        if enabled {
            countInBars = min(max(bars, 1), 2)
            UserDefaults.standard.set(countInBars, forKey: "ScoreReader.countInBars")
        }
    }

    static let practiceSpeedRange: ClosedRange<Double> = 0.25...1.5
    private var practiceSpeedKey: String {
        "ScoreReader.practiceSpeed." + session.document.fileReference
    }

    /// Practice speed for this score, as desktop's playback speed: every tempo (and its changes)
    /// is scaled, pitch is unchanged, the count-in follows, and saved files are unaffected.
    func setPracticeSpeed(_ speed: Double) {
        guard session.capabilities.supportsPlayback else { return }
        let newSpeed = (min(max(speed, Self.practiceSpeedRange.lowerBound), Self.practiceSpeedRange.upperBound) * 100).rounded() / 100
        guard abs(newSpeed - practiceSpeed) > 0.001 else { return }
        // Choosing a speed during a ramp ends the ramp and keeps the chosen speed.
        if tempoRamp != nil {
            tempoRamp = nil
            tempoRampSuppressesCountIn = false
        }
        practiceSpeed = newSpeed
        // One key per score (Android's UserDefaults has no dictionaries); 0 = written tempo.
        UserDefaults.standard.set(abs(newSpeed - 1) < 0.001 ? 0 : newSpeed, forKey: practiceSpeedKey)
        schedulePracticeSpeed(newSpeed)
    }

    private func schedulePracticeSpeed(_ speed: Double, delay: Duration = .milliseconds(250)) {
        let previous = practiceSpeedTask
        previous?.cancel()
        practiceSpeedTask = Task { @MainActor [weak self] in
            if delay > .zero { try? await Task.sleep(for: delay) }
            await previous?.value
            guard let self, !Task.isCancelled else { return }
            await self.applyPracticeSpeed(speed, warmUp: true)
            if !Task.isCancelled { self.practiceSpeedTask = nil }
        }
    }

    /// The speed remembered for this score, applied when it opens.
    func applyStoredPracticeSpeed() async {
        let stored = UserDefaults.standard.double(forKey: practiceSpeedKey)
        guard stored > 0, abs(stored - 1) > 0.001 else { return }
        practiceSpeed = min(max(stored, Self.practiceSpeedRange.lowerBound), Self.practiceSpeedRange.upperBound)
        await applyPracticeSpeed(practiceSpeed, warmUp: true)
    }

    @discardableResult
    private func applyPracticeSpeed(_ speed: Double, warmUp: Bool = false) async -> Bool {
        guard let liveRenderSession = session.liveRenderSession else { return false }
        do {
            try await liveRenderSession.setPlaybackSpeed(speed)
        } catch {
            playbackErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            return false
        }
        let oldSpeed = appliedPracticeSpeed
        appliedPracticeSpeed = speed
        // A loop keeps its bars: its times scale with the speed.
        let loop = playbackLoopRange.map { $0.scalingTimes(by: oldSpeed / speed) }
        let loopWasActive = playbackLoopIsActive
        invalidatePlaybackAfterScoreMutation(startWarmup: warmUp)
        playbackLoopRange = loop
        playbackLoopIsActive = loopWasActive && loop != nil
        return true
    }

    /// Exports play at the written tempo; returns the practice speed to restore afterwards.
    func suspendPracticeSpeedForExport() async -> Double? {
        await practiceSpeedTask?.value
        guard abs(practiceSpeed - 1) > 0.001, let liveRenderSession = session.liveRenderSession else { return nil }
        try? await liveRenderSession.setPlaybackSpeed(1)
        return practiceSpeed
    }

    func restorePracticeSpeedAfterExport(_ speed: Double?) async {
        guard let speed, let liveRenderSession = session.liveRenderSession else { return }
        try? await liveRenderSession.setPlaybackSpeed(speed)
    }

    var tempoRampWrittenLoopDuration: TimeInterval {
        guard let range = playbackLoopRange else { return 0 }
        return (range.endTimeSeconds - range.startTimeSeconds) * appliedPracticeSpeed
    }

    func startTempoRamp(startSpeed: Double, targetSpeed: Double, step: Double, repeatsPerStep: Int) {
        guard playbackLoopRange != nil, session.capabilities.supportsPlayback,
              targetSpeed > startSpeed, repeatsPerStep > 0 else { return }
        let base = tempoRamp?.baseSpeed ?? practiceSpeed
        tempoRamp = ScoreTempoRamp(baseSpeed: base, startSpeed: startSpeed, targetSpeed: targetSpeed,
                                   step: max(step, 0.01), repeatsPerStep: repeatsPerStep)
        Task { @MainActor [weak self] in
            await self?.restartTempoRampLoop(at: startSpeed, playsCountIn: true)
        }
    }

    /// Ends the ramp and returns to the practice speed it started from.
    func endTempoRamp() {
        guard let ramp = tempoRamp else { return }
        tempoRamp = nil
        tempoRampSuppressesCountIn = false
        practiceSpeed = ramp.baseSpeed
        schedulePracticeSpeed(ramp.baseSpeed, delay: .zero)
    }

    /// The playback stream changes speed at the loop wrap itself (see `setLoopPassSpeeds`).
    /// This follows the pass being heard: the loop number, the speed shown, and the loop and
    /// measure times, which scale with the speed.
    private func followTempoRampPass(of playbackController: NativePlaybackController) {
        guard var ramp = tempoRamp, let pass = playbackController.audibleLoopPass() else { return }
        if abs(pass.speed - appliedPracticeSpeed) > 0.000_001 {
            let scale = appliedPracticeSpeed / pass.speed
            appliedPracticeSpeed = pass.speed
            practiceSpeed = pass.speed
            playbackLoopRange = playbackLoopRange.map { $0.scalingTimes(by: scale) }
            playbackMeasureRegions = playbackMeasureRegions.map { region in
                ScorePlaybackMeasureRegion(measureEID: region.measureEID, measureIndex: region.measureIndex,
                    pageIndex: region.pageIndex, startTimeSeconds: region.startTimeSeconds * scale,
                    endTimeSeconds: region.endTimeSeconds * scale, normalizedRect: region.normalizedRect)
            }
        }
        if ramp.loopNumber != pass.number {
            ramp.loopNumber = pass.number
            tempoRamp = ramp
        }
    }

    /// Keeps `writtenTempoBpm` for the bar it describes, fetching only when that bar changes.
    func updateWrittenTempo() {
        let index: Int
        if let loop = playbackLoopRange {
            index = loop.startMeasureIndex
        } else {
            let position = playbackState.positionSeconds
            index = playbackMeasureRegions.first {
                position >= $0.startTimeSeconds && position < $0.endTimeSeconds
            }?.measureIndex ?? writtenTempoMeasureIndex ?? 0
        }
        guard index != writtenTempoMeasureIndex, let liveRenderSession = session.liveRenderSession else { return }
        writtenTempoMeasureIndex = index
        Task { @MainActor [weak self] in
            let bpm = await liveRenderSession.writtenTempoBpm(measureIndex: index)
            guard let self, self.writtenTempoMeasureIndex == index else { return }
            if self.writtenTempoBpm != bpm { self.writtenTempoBpm = bpm }
        }
    }

    /// Hands the ramp's speed for each pass to the playback stream, after its loop is set.
    private func startTempoRampPasses(on playbackController: NativePlaybackController) {
        guard let ramp = tempoRamp else { return }
        playbackController.setLoopPassSpeeds(currentSpeed: appliedPracticeSpeed, firstPass: ramp.loopNumber) { pass in
            ramp.speed(onLoop: pass)
        }
    }

    /// Re-renders playback at `speed` and starts the loop again from its first bar.
    private func restartTempoRampLoop(at speed: Double, playsCountIn: Bool) async {
        await practiceSpeedTask?.value
        // Another playback action (preparation, a Play tap) may still be running; the loop
        // restart below is refused while it is, which would leave the ramp stopped.
        var waited: Duration = .zero
        while isPlaybackActionInFlight, waited < .seconds(10) {
            try? await Task.sleep(for: .milliseconds(50))
            waited += .milliseconds(50)
        }
        guard let ramp = tempoRamp, playbackLoopRange != nil else { return }
        guard !isPlaybackActionInFlight else {
            // Still busy after the wait: end the ramp rather than leave it stopped.
            endTempoRamp()
            return
        }
        if let playbackController, playbackController.isLoaded {
            try? playbackController.stop()
        }
        isRestartingTempoRamp = true
        let applied = await applyPracticeSpeed(speed)
        isRestartingTempoRamp = false
        guard applied, tempoRamp == ramp else { return }
        practiceSpeed = speed
        tempoRampLastPosition = 0
        // Something may have started while the speed was applied; the restart would be refused.
        guard !isPlaybackActionInFlight else {
            endTempoRamp()
            return
        }
        tempoRampSuppressesCountIn = !playsCountIn
        startSelectedPlaybackLoop()
        // startSelectedPlaybackLoop marks itself in flight when it starts; if it didn't,
        // end the ramp rather than leave it stopped with the count-in turned off.
        if !isPlaybackActionInFlight {
            tempoRampSuppressesCountIn = false
            endTempoRamp()
        }
    }

    /// The panel's Reset: metronome off, written tempo, no count-in, swing as written.
    func resetPracticeSettings() {
        setMetronomeEnabled(false)
        setCountInBars(0)
        countInBars = 1
        UserDefaults.standard.set(1, forKey: "ScoreReader.countInBars")
        setPracticeSpeed(1)
        setPlaybackSwing(.asWritten)
    }

    private var playbackSwingKey: String {
        "ScoreReader.playbackSwing." + session.document.fileReference
    }

    /// Playback swing for this score; remembered per score, never written to the file.
    func setPlaybackSwing(_ swing: ScorePlaybackSwing) {
        guard session.capabilities.supportsPlayback, swing != playbackSwing else { return }
        playbackSwing = swing
        UserDefaults.standard.set(swing.storedValue, forKey: playbackSwingKey)
        Task { @MainActor [weak self] in
            await self?.applyPlaybackSwing(swing)
        }
    }

    /// The swing remembered for this score, applied when it opens.
    func applyStoredPlaybackSwing() async {
        await refreshScoreHasSwing()
        let stored = ScorePlaybackSwing(storedValue: UserDefaults.standard.string(forKey: playbackSwingKey) ?? "")
        guard stored != .asWritten else { return }
        playbackSwing = stored
        await applyPlaybackSwing(stored)
    }

    /// Whether the score has its own swing; Swing then plays it, and starts selected.
    func refreshScoreHasSwing() async {
        guard let liveRenderSession = session.liveRenderSession else { return }
        let hasSwing = await liveRenderSession.scoreHasSwing()
        if hasSwing != scoreHasSwing { scoreHasSwing = hasSwing }
    }

    private func applyPlaybackSwing(_ swing: ScorePlaybackSwing) async {
        guard let liveRenderSession = session.liveRenderSession else { return }
        do {
            try await liveRenderSession.setPlaybackSwing(swing)
        } catch {
            playbackErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            return
        }
        invalidatePlaybackAfterScoreMutation(startWarmup: true)
    }

    /// Exports play the score as written; returns the swing to restore afterwards.
    func suspendPlaybackSwingForExport() async -> ScorePlaybackSwing? {
        guard playbackSwing != .asWritten, let liveRenderSession = session.liveRenderSession else { return nil }
        try? await liveRenderSession.setPlaybackSwing(.asWritten)
        return playbackSwing
    }

    func restorePlaybackSwingAfterExport(_ swing: ScorePlaybackSwing?) async {
        guard let swing, let liveRenderSession = session.liveRenderSession else { return }
        try? await liveRenderSession.setPlaybackSwing(swing)
    }

    private func playWithOptionalCountIn(
        at startTimeSeconds: TimeInterval,
        liveRenderSession: LiveScoreRenderSession,
        playbackController: NativePlaybackController
    ) async throws {
        let countIn = countInEnabled && !tempoRampSuppressesCountIn
            ? try await liveRenderSession.playbackCountIn(startTimeSeconds: startTimeSeconds, bars: countInBars)
            : nil
        tempoRampSuppressesCountIn = false
        try playbackController.play(countIn: countIn)
    }

    func seekPlayback(to progress: Double) {
        guard
            let liveRenderSession = session.liveRenderSession,
            let playbackController,
            session.capabilities.supportsPlayback,
            !isPlaybackActionInFlight
        else {
            return
        }

        if playbackController.isWaitingToStartPlayback {
            playbackPreparationMessage = playbackPreparationStartingMessage
            return
        }

        isPlaybackActionInFlight = true
        playbackErrorMessage = nil
        playbackPreparationMessage = playbackController.isLoaded ? nil : playbackPreparationStartingMessage

        Task { @MainActor [weak self] in
            defer {
                self?.isPlaybackActionInFlight = false
                self?.updatePlaybackPreparationMessage(for: playbackController)
            }

            do {
                guard let self else {
                    return
                }

                try await self.waitForPendingPartSelection()
                if self.playbackMeasureRegions.isEmpty {
                    self.playbackMeasureRegions = try await liveRenderSession.playbackMeasureRegions()
                } else {
                    self.loadPlaybackContextIfNeeded()
                }
                try await self.preparePlaybackIfNeeded(
                    liveRenderSession: liveRenderSession,
                    playbackController: playbackController
                )

                let latestDuration = max(
                    playbackController.state().durationSeconds,
                    self.playbackMeasureRegions.map(\.endTimeSeconds).max() ?? 0
                )
                let targetPosition = min(max(progress, 0), 1) * latestDuration
                try playbackController.seek(to: targetPosition)
                // A seek is not a loop repeat: the ramp compares against where the seek landed.
                self.tempoRampLastPosition = targetPosition

                let latestPlaybackState = playbackController.state()
                self.playbackState = latestPlaybackState
                self.updatePlaybackFollowState(with: latestPlaybackState)
                self.playbackErrorMessage = nil
            } catch {
                self?.playbackErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func playFromSelection() {
        guard
            let liveRenderSession = session.liveRenderSession,
            let playbackController,
            session.capabilities.supportsPlayback,
            !isPlaybackActionInFlight
        else {
            return
        }

        notePreviewController.stopAll()

        isPlaybackActionInFlight = true
        playbackErrorMessage = nil
        playbackPreparationMessage = playbackController.isLoaded ? nil : playbackPreparationStartingMessage

        Task { @MainActor [weak self] in
            defer {
                self?.isPlaybackActionInFlight = false
                self?.updatePlaybackPreparationMessage(for: playbackController)
            }

            do {
                guard let self else {
                    return
                }

                try await self.waitForPendingPartSelection()
                if self.playbackMeasureRegions.isEmpty {
                    self.playbackMeasureRegions = try await liveRenderSession.playbackMeasureRegions()
                } else {
                    self.loadPlaybackContextIfNeeded()
                }
                try await self.preparePlaybackIfNeeded(
                    liveRenderSession: liveRenderSession,
                    playbackController: playbackController
                )

                let region = self.playbackRegionForCurrentSelection()
                let startTimeSeconds = region?.startTimeSeconds ?? 0
                try playbackController.seek(to: startTimeSeconds)
                self.tempoRampLastPosition = startTimeSeconds
                try await self.playWithOptionalCountIn(
                    at: startTimeSeconds,
                    liveRenderSession: liveRenderSession,
                    playbackController: playbackController
                )

                let latestPlaybackState = playbackController.state()
                self.playbackState = latestPlaybackState
                self.updatePlaybackFollowState(with: latestPlaybackState)
                self.playbackErrorMessage = nil
            } catch {
                self?.playbackErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func loadPlaybackContextIfNeeded() {
        guard
            playbackContextTask == nil,
            partSelectionTask == nil,
            session.capabilities.supportsPlayback,
            let liveRenderSession = session.liveRenderSession
        else {
            return
        }

        playbackContextTask = Task { @MainActor [weak self] in
            defer {
                self?.playbackContextTask = nil
            }

            do {
                let playbackMeasureRegions = try await liveRenderSession.playbackMeasureRegions()
                self?.playbackMeasureRegions = playbackMeasureRegions
                if let playbackState = self?.playbackState {
                    self?.updatePlaybackFollowState(with: playbackState)
                }
            } catch {
                // Playback can still work without score-follow data.
            }
        }
    }

    func startPlaybackWarmup(delay: Duration = .milliseconds(450)) {
        guard
            playbackWarmupTask == nil,
            partSelectionTask == nil,
            session.capabilities.supportsPlayback,
            let liveRenderSession = session.liveRenderSession,
            let playbackController,
            !playbackController.isLoaded
        else {
            return
        }

        let warmupRevision = playbackWarmupRevision
        playbackWarmupTask = Task { @MainActor [weak self] in
            if delay > .zero {
                try await Task.sleep(for: delay)
            }

            let startedAt = Date()
            try Task.checkCancellation()
            let regions = try await liveRenderSession.playbackMeasureRegions()
            let durationSeconds = regions.map(\.endTimeSeconds).max() ?? 0
            try Task.checkCancellation()

            guard
                let self,
                self.playbackWarmupRevision == warmupRevision,
                !playbackController.isLoaded
            else {
                return
            }

            if self.playbackMeasureRegions.isEmpty {
                self.playbackMeasureRegions = regions
                self.updatePlaybackFollowState(with: self.playbackState)
            }

            try await playbackController.prepare(liveRenderSession: liveRenderSession, durationSeconds: durationSeconds, metronomeEnabled: metronomeEnabled)
            let elapsed = Date().timeIntervalSince(startedAt)
            print(String(format: "Aria playback warmup: duration=%.2fs elapsed=%.3fs revision=%d", durationSeconds, elapsed, warmupRevision))
        }
    }

    func preparePlaybackIfNeeded(
        liveRenderSession: LiveScoreRenderSession,
        playbackController: NativePlaybackController
    ) async throws {
        await practiceSpeedTask?.value
        try await waitForPendingPartSelection()

        guard !playbackController.isLoaded else {
            return
        }

        if playbackWarmupTask == nil {
            startPlaybackWarmup(delay: .zero)
        }

        do {
            if let playbackWarmupTask {
                try await playbackWarmupTask.value
                self.playbackWarmupTask = nil
            }
        } catch is CancellationError {
            self.playbackWarmupTask = nil
        } catch {
            self.playbackWarmupTask = nil
            throw error
        }

        guard !playbackController.isLoaded else {
            return
        }

        let regions = try await liveRenderSession.playbackMeasureRegions()
        let durationSeconds = regions.map(\.endTimeSeconds).max() ?? 0
        try await playbackController.prepare(liveRenderSession: liveRenderSession, durationSeconds: durationSeconds, metronomeEnabled: metronomeEnabled)
    }

    func waitForPendingPartSelection() async throws {
        if let partSelectionTask {
            playbackPreparationMessage = AriaStrings.text("Preparing part…")
            await partSelectionTask.value
        }

        if let partSelectionErrorMessage {
            throw NSError(
                domain: "ScoreReaderPartSelection",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: partSelectionErrorMessage]
            )
        }
    }

    func invalidatePlaybackAfterScoreMutation(startWarmup: Bool = false) {
        let startedAt = Date()
        playbackContextTask?.cancel()
        playbackContextTask = nil
        playbackWarmupTask?.cancel()
        playbackWarmupTask = nil
        playbackWarmupRevision += 1
        playbackMeasureRegions = []
        playbackMeasureHighlight = nil
        // An edit may have changed a tempo marking; fetch it again.
        writtenTempoMeasureIndex = nil
        playbackController?.invalidate()
        clearPlaybackLoop()
        playbackState = session.capabilities.supportsPlayback
            ? ScorePlaybackState(isAvailable: true, status: .stopped, positionSeconds: 0, durationSeconds: 0)
            : .unavailable
        // Set only when they change: views showing them (the top bar) rebuild on every set.
        if playbackErrorMessage != nil { playbackErrorMessage = nil }
        if playbackPreparationMessage != nil { playbackPreparationMessage = nil }
        if startWarmup {
            startPlaybackWarmup(delay: .milliseconds(900))
        }
        let elapsed = Date().timeIntervalSince(startedAt)
        print(String(format: "Aria playback invalidated after edit: elapsed=%.3fs warmup=%@", elapsed, startWarmup.description))
    }

    private func updatePlaybackPreparationMessage(for playbackController: NativePlaybackController) {
        if let error = playbackController.streamingErrorMessage {
            playbackErrorMessage = error
        }
        if playbackController.isWaitingToStartPlayback {
            playbackPreparationMessage = playbackPreparationStartingMessage
        } else if !isPlaybackActionInFlight, playbackPreparationMessage == playbackPreparationStartingMessage {
            playbackPreparationMessage = nil
        }
    }

    func updatePlaybackFollowState(with playbackState: ScorePlaybackState) {
        if playbackState.status != .playing {
            playbackFollowIsSuspended = false
        }

        guard let activeRegion = activePlaybackMeasureRegion(for: playbackState) else {
            playbackMeasureHighlight = nil
            return
        }

        let followPositionSeconds = adjustedPlaybackPositionSeconds(for: playbackState)
        let regionDuration = max(activeRegion.endTimeSeconds - activeRegion.startTimeSeconds, 0.001)
        let playbackProgress = min(
            max((followPositionSeconds - activeRegion.startTimeSeconds) / regionDuration, 0),
            1
        )

        playbackMeasureHighlight = ScorePlaybackMeasureHighlight(
            pageIndex: activeRegion.pageIndex,
            normalizedRect: activeRegion.normalizedRect,
            progress: playbackProgress
        )
        followPlaybackLoopWrap(at: followPositionSeconds, activeRegion: activeRegion)

        if playbackState.status == .playing,
           shouldFollowPlayback,
           activeRegion.pageIndex != selectedPageIndex
        {
            updateSelection(to: activeRegion.pageIndex)
        }
    }

    /// A loop over several pages (IOS-079): pages turn forward with the music as usual, and
    /// at each jump back to the first bar the reader follows again, even after scrolling
    /// away, so it returns to the start page. The start page stays loaded for that jump.
    private func followPlaybackLoopWrap(at positionSeconds: TimeInterval, activeRegion: ScorePlaybackMeasureRegion) {
        guard playbackLoopIsActive, playbackState.status == .playing, let range = playbackLoopRange else {
            playbackLoopLastFollowPosition = nil
            return
        }

        if let lastPosition = playbackLoopLastFollowPosition, positionSeconds + 0.25 < lastPosition {
            playbackFollowIsSuspended = false
        }
        playbackLoopLastFollowPosition = positionSeconds

        if range.startPageIndex != range.endPageIndex, activeRegion.pageIndex != range.startPageIndex {
            prefetchPage(range.startPageIndex)
        }
    }

    func activePlaybackMeasureRegion(for playbackState: ScorePlaybackState) -> ScorePlaybackMeasureRegion? {
        guard
            !playbackMeasureRegions.isEmpty,
            playbackState.isAvailable,
            playbackState.status != .stopped,
            playbackState.status != .unavailable
        else {
            return nil
        }

        let positionSeconds = adjustedPlaybackPositionSeconds(for: playbackState)
        var lowerBound = 0
        var upperBound = playbackMeasureRegions.count

        while lowerBound < upperBound {
            let midpoint = (lowerBound + upperBound) / 2
            if playbackMeasureRegions[midpoint].startTimeSeconds <= positionSeconds {
                lowerBound = midpoint + 1
            } else {
                upperBound = midpoint
            }
        }

        let candidateIndex = max(lowerBound - 1, 0)
        let candidate = playbackMeasureRegions[candidateIndex]
        let playbackEpsilon = 0.02

        guard positionSeconds + playbackEpsilon >= candidate.startTimeSeconds else {
            return nil
        }

        if candidateIndex < playbackMeasureRegions.count - 1 {
            let nextRegion = playbackMeasureRegions[candidateIndex + 1]
            if positionSeconds >= nextRegion.startTimeSeconds {
                return nextRegion
            }
        }

        guard positionSeconds <= candidate.endTimeSeconds + playbackEpsilon || candidateIndex == playbackMeasureRegions.count - 1 else {
            return nil
        }

        return candidate
    }

    func playbackRegionForCurrentSelection() -> ScorePlaybackMeasureRegion? {
        guard let selection = editingState.selection else {
            return nil
        }

        if playbackMeasureRegions.isEmpty {
            loadPlaybackContextIfNeeded()
        }

        let selectionRects = selection.highlightRects.isEmpty ? [selection.normalizedRect] : selection.highlightRects
        let overlappedRegions = playbackMeasureRegions
            .filter { region in
                region.pageIndex == selection.pageIndex
                    && selectionRects.contains { overlapArea(region.normalizedRect, $0) > 0 }
            }
        return overlappedRegions.min { lhs, rhs in
            lhs.startTimeSeconds < rhs.startTimeSeconds
        } ?? playbackMeasureRegions
            .filter { $0.pageIndex == selection.pageIndex }
            .max { lhs, rhs in
                maxOverlapArea(lhs.normalizedRect, selectionRects) < maxOverlapArea(rhs.normalizedRect, selectionRects)
            }
    }

    private func overlapArea(_ lhs: ScoreNormalizedRect, _ rhs: ScoreNormalizedRect) -> Double {
        let minX = max(lhs.x, rhs.x)
        let minY = max(lhs.y, rhs.y)
        let maxX = min(lhs.x + lhs.width, rhs.x + rhs.width)
        let maxY = min(lhs.y + lhs.height, rhs.y + rhs.height)
        return max(maxX - minX, 0) * max(maxY - minY, 0)
    }

    private func maxOverlapArea(_ rect: ScoreNormalizedRect, _ candidates: [ScoreNormalizedRect]) -> Double {
        candidates.map { overlapArea(rect, $0) }.max() ?? 0
    }

    func adjustedPlaybackPositionSeconds(for playbackState: ScorePlaybackState) -> TimeInterval {
        let rawPositionSeconds = max(playbackState.positionSeconds, 0)
        guard playbackState.status == .playing else {
            return rawPositionSeconds
        }

        let compensationSeconds = (playbackController?.visualLatencyCompensationSeconds() ?? 0) + playbackVisualSyncTrimSeconds
        return min(max(rawPositionSeconds - compensationSeconds, 0), playbackState.durationSeconds)
    }

    // MARK: - View-mode playback selection

    /// View-mode long press: resolve the measure under the finger and offer to
    /// start playback from its first beat. Measure regions load lazily with
    /// playback prep, so a press before anything has played kicks the load and
    /// retries once it lands.
    func presentPlayFromHere(atNormalizedPoint point: CGPoint, pageIndex: Int) {
        guard session.capabilities.supportsPlayback else {
            return
        }

        clearPlaybackLoop()
        pendingPlaybackSelectionStartPoint = point
        pendingPlaybackSelectionEndPoint = point
        pendingPlaybackSelectionPageIndex = pageIndex

        if let region = playbackRegion(atNormalizedPoint: point, pageIndex: pageIndex) {
            playFromHereTarget = ScorePlayFromHereTarget(region: region)
            return
        }

        guard playbackMeasureRegions.isEmpty, let liveRenderSession = session.liveRenderSession else {
            return
        }

        Task { @MainActor [weak self] in
            guard
                let self,
                let regions = try? await liveRenderSession.playbackMeasureRegions()
            else {
                return
            }

            if self.playbackMeasureRegions.isEmpty {
                self.playbackMeasureRegions = regions
            }

            self.resolvePendingPlaybackSelection()
        }
    }

    /// Extends the view-mode long press into a measure range. Keeping this in
    /// playback state means the highlighted bars and loop times are resolved
    /// from the same MuseScore timeline.
    func updatePlaybackLoopSelection(
        fromNormalizedPoint startPoint: CGPoint,
        toNormalizedPoint endPoint: CGPoint,
        pageIndex: Int
    ) {
        guard session.capabilities.supportsPlayback else {
            return
        }

        pendingPlaybackSelectionStartPoint = startPoint
        pendingPlaybackSelectionEndPoint = endPoint
        pendingPlaybackSelectionPageIndex = pageIndex
        resolvePendingPlaybackSelection()
    }

    private func resolvePendingPlaybackSelection() {
        guard
            let startPoint = pendingPlaybackSelectionStartPoint,
            let endPoint = pendingPlaybackSelectionEndPoint,
            let pageIndex = pendingPlaybackSelectionPageIndex,
            let startRegion = playbackRegion(atNormalizedPoint: startPoint, pageIndex: pageIndex),
            let endRegion = playbackRegion(atNormalizedPoint: endPoint, pageIndex: pageIndex)
        else {
            return
        }

        guard startRegion.measureIndex != endRegion.measureIndex else {
            playbackLoopRange = nil
            playbackLoopIsActive = false
            playFromHereTarget = ScorePlayFromHereTarget(region: startRegion)
            return
        }

        guard let range = playbackLoopRange(from: startRegion, through: endRegion) else {
            return
        }

        playFromHereTarget = nil
        playbackLoopRange = range
        playbackLoopIsActive = false
    }

    /// The loop from one bar to another, on the same page or on different pages (IOS-079).
    /// It plays from the first bar's first time through to the last bar's next time through,
    /// so a loop over a repeat follows the timeline as playback does.
    func playbackLoopRange(
        from firstRegion: ScorePlaybackMeasureRegion,
        through secondRegion: ScorePlaybackMeasureRegion
    ) -> ScorePlaybackLoopRange? {
        let lowerMeasureIndex = min(firstRegion.measureIndex, secondRegion.measureIndex)
        let upperMeasureIndex = max(firstRegion.measureIndex, secondRegion.measureIndex)
        let rangeRegions = playbackMeasureRegions.filter {
            (lowerMeasureIndex...upperMeasureIndex).contains($0.measureIndex)
        }

        // One outline per bar: a bar's first region on the page it is drawn on.
        var visualRegionByMeasureIndex: [Int: ScorePlaybackMeasureRegion] = [:]
        for region in rangeRegions where visualRegionByMeasureIndex[region.measureIndex] == nil {
            visualRegionByMeasureIndex[region.measureIndex] = region
        }
        let visualRegions = visualRegionByMeasureIndex.values.sorted {
            $0.measureIndex < $1.measureIndex
        }

        guard
            let timelineStart = rangeRegions
                .filter({ $0.measureIndex == lowerMeasureIndex })
                .min(by: { $0.startTimeSeconds < $1.startTimeSeconds }),
            let timelineEnd = rangeRegions
                .filter({
                    $0.measureIndex == upperMeasureIndex
                        && $0.startTimeSeconds >= timelineStart.startTimeSeconds
                })
                .min(by: { $0.startTimeSeconds < $1.startTimeSeconds }),
            timelineEnd.endTimeSeconds > timelineStart.startTimeSeconds,
            !visualRegions.isEmpty
        else {
            return nil
        }

        return ScorePlaybackLoopRange(
            startMeasureIndex: lowerMeasureIndex,
            endMeasureIndex: upperMeasureIndex,
            pageRects: visualRegions.map {
                ScorePlaybackLoopRange.PageRect(
                    pageIndex: $0.pageIndex,
                    measureIndex: $0.measureIndex,
                    normalizedRect: $0.normalizedRect
                )
            },
            startTimeSeconds: timelineStart.startTimeSeconds,
            endTimeSeconds: timelineEnd.endTimeSeconds
        )
    }

    // MARK: - Extending a View-mode loop (IOS-079)

    /// Whether the Extend tag shows: on a held bar or a loop that isn't playing.
    var canExtendPlaybackLoop: Bool {
        !isExtendingPlaybackLoop
            && !playbackLoopIsActive
            && playbackState.status != .playing
            && (playbackLoopRange != nil || playFromHereTarget != nil)
    }

    /// Extend: the next tap on a bar, on any page, becomes the loop's last bar, as Extend
    /// Selection does in Edit. A held bar becomes a one-bar loop to extend from.
    func beginExtendingPlaybackLoop() {
        guard canExtendPlaybackLoop else {
            return
        }

        if playbackLoopRange == nil, let target = playFromHereTarget {
            let heldRegion = playbackMeasureRegions.first {
                $0.measureIndex == target.measureIndex
                    && $0.pageIndex == target.pageIndex
                    && $0.startTimeSeconds == target.startTimeSeconds
            }
            playbackLoopRange = heldRegion.flatMap { playbackLoopRange(from: $0, through: $0) }
        }
        guard playbackLoopRange != nil else {
            return
        }

        playFromHereTarget = nil
        pendingPlaybackSelectionStartPoint = nil
        pendingPlaybackSelectionEndPoint = nil
        pendingPlaybackSelectionPageIndex = nil
        isExtendingPlaybackLoop = true
    }

    func cancelExtendingPlaybackLoop() {
        isExtendingPlaybackLoop = false
    }

    /// Sets the loop's last bar to the bar at `point`. A bar before the loop's first bar
    /// becomes its first bar instead. Returns false, still waiting, if no bar is there.
    @discardableResult
    func extendPlaybackLoop(toNormalizedPoint point: CGPoint, pageIndex: Int) -> Bool {
        guard
            isExtendingPlaybackLoop,
            let range = playbackLoopRange,
            let tappedRegion = playbackRegion(atNormalizedPoint: point, pageIndex: pageIndex)
        else {
            return false
        }

        let keptMeasureIndex = tappedRegion.measureIndex < range.startMeasureIndex
            ? range.endMeasureIndex
            : range.startMeasureIndex
        guard
            let keptRegion = playbackMeasureRegions.first(where: { $0.measureIndex == keptMeasureIndex }),
            let extendedRange = playbackLoopRange(from: keptRegion, through: tappedRegion)
        else {
            return false
        }

        playbackLoopRange = extendedRange
        playbackLoopIsActive = false
        isExtendingPlaybackLoop = false
        return true
    }

    func dismissPlayFromHere() {
        isExtendingPlaybackLoop = false
        playFromHereTarget = nil
        pendingPlaybackSelectionStartPoint = nil
        pendingPlaybackSelectionEndPoint = nil
        pendingPlaybackSelectionPageIndex = nil
        if !playbackLoopIsActive {
            playbackLoopRange = nil
        }
    }

    func clearPlaybackLoop() {
        // Entering Edit, play-from-here or a score edit clears the loop: the ramp ends with it
        // and the speed returns to the practice speed it started from.
        if tempoRamp != nil, !isRestartingTempoRamp {
            endTempoRamp()
        }
        playbackController?.clearLoopRange()
        playbackLoopIsActive = false
        playbackLoopRange = nil
        isExtendingPlaybackLoop = false
        playFromHereTarget = nil
        pendingPlaybackSelectionStartPoint = nil
        pendingPlaybackSelectionEndPoint = nil
        pendingPlaybackSelectionPageIndex = nil
    }

    /// The bar drawn under `point` on this page, with no fallback to the nearest bar.
    func playbackRegion(containing point: CGPoint, pageIndex: Int) -> ScorePlaybackMeasureRegion? {
        let x = Double(point.x)
        let y = Double(point.y)
        return playbackMeasureRegions.first {
            $0.pageIndex == pageIndex
                && x >= $0.normalizedRect.x && x <= $0.normalizedRect.x + $0.normalizedRect.width
                && y >= $0.normalizedRect.y && y <= $0.normalizedRect.y + $0.normalizedRect.height
        }
    }

    /// The measure containing `point`. A press landing in the gap between
    /// staves falls back to the nearest measure, preferring one whose
    /// horizontal span already covers the press so the choice tracks the
    /// column the finger is in.
    func playbackRegion(atNormalizedPoint point: CGPoint, pageIndex: Int) -> ScorePlaybackMeasureRegion? {
        let pageRegions = playbackMeasureRegions.filter { $0.pageIndex == pageIndex }
        guard !pageRegions.isEmpty else {
            return nil
        }

        let x = Double(point.x)
        let y = Double(point.y)

        if let hit = pageRegions.first(where: { $0.normalizedRect.contains(x: x, y: y) }) {
            return hit
        }

        let horizontallyAligned = pageRegions.filter { $0.normalizedRect.spansHorizontally(x) }
        if !horizontallyAligned.isEmpty {
            return horizontallyAligned.min {
                $0.normalizedRect.verticalDistance(to: y) < $1.normalizedRect.verticalDistance(to: y)
            }
        }

        return pageRegions.min {
            $0.normalizedRect.distanceSquared(toX: x, y: y) < $1.normalizedRect.distanceSquared(toX: x, y: y)
        }
    }

    /// Starts playback at the pending target. Mirrors `playFromSelection()`,
    /// which sources its region from the edit-mode selection instead.
    func playFromHere() {
        guard
            let target = playFromHereTarget,
            let liveRenderSession = session.liveRenderSession,
            let playbackController,
            session.capabilities.supportsPlayback,
            !isPlaybackActionInFlight
        else {
            return
        }

        notePreviewController.stopAll()

        playFromHereTarget = nil
        isPlaybackActionInFlight = true
        playbackErrorMessage = nil
        playbackPreparationMessage = playbackController.isLoaded ? nil : playbackPreparationStartingMessage

        Task { @MainActor [weak self] in
            defer {
                self?.isPlaybackActionInFlight = false
                self?.updatePlaybackPreparationMessage(for: playbackController)
            }

            do {
                guard let self else {
                    return
                }

                try await self.waitForPendingPartSelection()
                if self.playbackMeasureRegions.isEmpty {
                    self.playbackMeasureRegions = try await liveRenderSession.playbackMeasureRegions()
                } else {
                    self.loadPlaybackContextIfNeeded()
                }
                try await self.preparePlaybackIfNeeded(
                    liveRenderSession: liveRenderSession,
                    playbackController: playbackController
                )

                try playbackController.seek(to: target.startTimeSeconds)
                self.tempoRampLastPosition = target.startTimeSeconds
                try await self.playWithOptionalCountIn(
                    at: target.startTimeSeconds,
                    liveRenderSession: liveRenderSession,
                    playbackController: playbackController
                )

                let latestPlaybackState = playbackController.state()
                self.playbackState = latestPlaybackState
                self.updatePlaybackFollowState(with: latestPlaybackState)
                self.playbackErrorMessage = nil
            } catch {
                self?.playbackErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func loopFromHere() {
        guard let target = playFromHereTarget else {
            return
        }

        playbackLoopRange = ScorePlaybackLoopRange(
            startMeasureIndex: target.measureIndex,
            endMeasureIndex: target.measureIndex,
            pageRects: [ScorePlaybackLoopRange.PageRect(
                pageIndex: target.pageIndex,
                measureIndex: target.measureIndex,
                normalizedRect: target.normalizedRect
            )],
            startTimeSeconds: target.startTimeSeconds,
            endTimeSeconds: playbackMeasureRegions
                .first(where: {
                    $0.measureIndex == target.measureIndex
                        && $0.pageIndex == target.pageIndex
                        && $0.startTimeSeconds == target.startTimeSeconds
                })?.endTimeSeconds ?? target.startTimeSeconds
        )
        playFromHereTarget = nil
        startSelectedPlaybackLoop()
    }

    func toggleSelectedPlaybackLoop() {
        if playbackLoopIsActive {
            endTempoRamp()
            #if os(Android)
            endSelectedPlaybackLoop()
            #else
            clearPlaybackLoop()
            #endif
        } else {
            startSelectedPlaybackLoop()
        }
    }

    #if os(Android)
    private func endSelectedPlaybackLoop() {
        // Stop first: clearing a running loop rebuilds and resumes the forward queue.
        // Do not use stopPlayback's in-flight guard: End loop also cancels preparation.
        do {
            if let playbackController, playbackController.isLoaded {
                try playbackController.stop()
            }
            playbackWasExplicitlyStopped = true
            clearPlaybackLoop()
            playbackPreparationMessage = nil
            playbackErrorMessage = nil
            isCountingIn = false
            countInBeatNumber = nil
            if let playbackController {
                let latestPlaybackState = playbackController.state()
                playbackState = latestPlaybackState
                updatePlaybackFollowState(with: latestPlaybackState)
            }
        } catch {
            playbackErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
    #endif

    private func startSelectedPlaybackLoop() {
        guard
            let range = playbackLoopRange,
            range.endTimeSeconds > range.startTimeSeconds,
            let liveRenderSession = session.liveRenderSession,
            let playbackController,
            session.capabilities.supportsPlayback,
            !isPlaybackActionInFlight
        else {
            return
        }

        notePreviewController.stopAll()
        playbackLoopIsActive = true
        playbackWasExplicitlyStopped = false
        isPlaybackActionInFlight = true
        playbackErrorMessage = nil
        playbackPreparationMessage = playbackController.isLoaded ? nil : playbackPreparationStartingMessage

        Task { @MainActor [weak self] in
            defer {
                self?.isPlaybackActionInFlight = false
                self?.updatePlaybackPreparationMessage(for: playbackController)
            }

            do {
                guard let self else {
                    return
                }

                try await self.waitForPendingPartSelection()
                if self.playbackMeasureRegions.isEmpty {
                    self.playbackMeasureRegions = try await liveRenderSession.playbackMeasureRegions()
                } else {
                    self.loadPlaybackContextIfNeeded()
                }
                try await self.preparePlaybackIfNeeded(
                    liveRenderSession: liveRenderSession,
                    playbackController: playbackController
                )

                guard self.playbackLoopIsActive, self.playbackLoopRange == range else {
                    return
                }

                try await playbackController.setLoopRange(
                    startTimeSeconds: range.startTimeSeconds,
                    endTimeSeconds: range.endTimeSeconds
                )
                self.startTempoRampPasses(on: playbackController)
                #if os(Android)
                guard self.playbackLoopIsActive, self.playbackLoopRange == range else {
                    playbackController.clearLoopRange()
                    return
                }
                let countIn = self.countInEnabled && !self.tempoRampSuppressesCountIn
                    ? try await liveRenderSession.playbackCountIn(startTimeSeconds: range.startTimeSeconds, bars: self.countInBars)
                    : nil
                self.tempoRampSuppressesCountIn = false
                // End loop can run while count-in preparation is suspended.
                guard self.playbackLoopIsActive, self.playbackLoopRange == range else {
                    return
                }
                try playbackController.play(countIn: countIn)
                #else
                try await self.playWithOptionalCountIn(
                    at: range.startTimeSeconds,
                    liveRenderSession: liveRenderSession,
                    playbackController: playbackController
                )
                #endif

                let latestPlaybackState = playbackController.state()
                self.playbackState = latestPlaybackState
                self.updatePlaybackFollowState(with: latestPlaybackState)
                self.playbackErrorMessage = nil
            } catch {
                self?.playbackController?.clearLoopRange()
                self?.playbackLoopIsActive = false
                self?.playbackErrorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

}

extension ScoreReaderState {
    /// The open part's ID, whose mix the mixer shows; nil on the full score.
    var activeMixerPartID: String? {
        activeScorePartIndex.flatMap { index in scoreParts.first { $0.index == index }?.id }
    }

    private var mixerSettingsScopeID: String {
        ScoreMixerSettingsStore.scopeID(scoreID: session.document.id, partID: activeMixerPartID)
    }

    /// Changes only the sound, while a mixer fader is moving. `changeMixer` then publishes
    /// and saves the result.
    func previewMixer(_ change: (inout ScoreMixerSettings) -> Void) {
        var sounding = previewedMixerSettings ?? mixerSettings
        change(&sounding)
        previewedMixerSettings = sounding
        playbackController?.setMixerSettings(sounding)
    }

    /// Publishes and saves one channel's change. Another fader still under a finger keeps
    /// its previewed sound.
    func changeMixer(_ change: (inout ScoreMixerSettings) -> Void) {
        var settings = mixerSettings
        change(&settings)
        var sounding = previewedMixerSettings ?? mixerSettings
        change(&sounding)
        updateMixer(settings)
        if sounding != settings {
            previewedMixerSettings = sounding
            playbackController?.setMixerSettings(sounding)
        }
    }

    func updateMixer(_ settings: ScoreMixerSettings) {
        previewedMixerSettings = nil
        mixerSettings = settings
        playbackController?.setMixerSettings(settings)
        ScoreMixerSettingsStore().save(settings, scoreID: mixerSettingsScopeID)
    }

    /// The mixer's Reset: the full score back to its defaults; an open part back to playing
    /// alone (the other parts muted).
    func resetMixer() {
        if let partID = activeMixerPartID {
            updateMixer(ScoreMixerSettingsStore.partDefault(partID: partID, allPartIDs: scoreParts.map(\.id)))
        } else {
            updateMixer(ScoreMixerSettings())
        }
    }

    /// Opening a part plays the whole score with the part's own mix (the other parts muted
    /// until changed); going back to the full score restores its mix.
    func reloadMixerForActiveView() {
        let store = ScoreMixerSettingsStore()
        let settings: ScoreMixerSettings
        if let partID = activeMixerPartID {
            settings = store.loadIfSaved(scoreID: mixerSettingsScopeID)
                ?? ScoreMixerSettingsStore.partDefault(partID: partID, allPartIDs: scoreParts.map(\.id))
        } else {
            settings = store.load(scoreID: session.document.id)
        }
        previewedMixerSettings = nil
        mixerSettings = settings
        playbackController?.setMixerSettings(settings)
    }

    func setMixerMeteringEnabled(_ enabled: Bool) {
        playbackController?.setMeteringEnabled(enabled)
        if !enabled {
            mixerLevelMonitor.update([:])
        }
    }
}
