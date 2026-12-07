//
//  ScoreSession.swift
//  MuseReaderiOS
//
//

import Foundation
import UIKit

struct ScorePackagePreviewAsset: Identifiable, Sendable, Equatable {
    let path: String
    let imageData: Data

    var id: String {
        path
    }
}

enum ScorePageAssetSource: String, Sendable, Equatable {
    case embeddedPackagePreview
    case liveMuseScoreRenderer

    var displayName: String {
        switch self {
        case .embeddedPackagePreview:
            return "Embedded Package Preview"
        case .liveMuseScoreRenderer:
            return "MuseScore Render Core"
        }
    }
}

enum ScoreRenderPipeline: Sendable, Equatable {
    case liveMuseScoreRenderer
    case embeddedPackagePreview(reason: String?)
    case waitingForLiveRenderer(reason: String)

    var summaryLabel: String {
        switch self {
        case .liveMuseScoreRenderer:
            return "Live MuseScore Renderer"
        case .embeddedPackagePreview:
            return "Embedded Package Preview"
        case .waitingForLiveRenderer:
            return "Live MuseScore Renderer Pending"
        }
    }

    var detailText: String {
        switch self {
        case .liveMuseScoreRenderer:
            return "This session is backed by the MuseScore engraving engine. The reader now requests pages on demand from a live score session so playback and editing can attach to the same open document later."
        case .embeddedPackagePreview(let reason):
            return reason ?? "This session is showing preview assets stored inside the MuseScore package. The reader shell is already session-oriented, so a live engraving renderer can replace these previews later without changing the app structure."
        case .waitingForLiveRenderer(let reason):
            return reason
        }
    }
}

struct ScoreSessionCapabilities: Sendable, Equatable {
    let supportsPackageInspection: Bool
    let supportsEmbeddedPreviews: Bool
    let supportsLivePageRendering: Bool
    let supportsPlayback: Bool
    let supportsEditing: Bool
}

struct ScorePage: Identifiable, Sendable, Equatable {
    let index: Int
    let title: String
    let sourcePath: String
    let source: ScorePageAssetSource
    let imageData: Data?
    var pdfData: Data? = nil
    var renderedSize: CGSize? = nil
    let layoutMarkers: [ScoreLayoutMarker]

    var id: String {
        "\(index)-\(sourcePath)"
    }

    var image: UIImage? {
        imageData.flatMap(UIImage.init(data:))
    }

    var displaySize: CGSize? {
        if let renderedSize, renderedSize.width > 0, renderedSize.height > 0 {
            return renderedSize
        }

        return image?.size
    }

    var hasRenderableContent: Bool {
        pdfData?.isEmpty == false || imageData?.isEmpty == false
    }

    func rasterizedImage() -> UIImage? {
        if let image {
            return image
        }

        #if os(Android)
        guard let pdfData, !pdfData.isEmpty else {
            return nil
        }
        return AndroidPDFPageRenderer.image(pdfData: pdfData, size: displaySize)
        #else
        guard
            let pdfData,
            !pdfData.isEmpty,
            let provider = CGDataProvider(data: pdfData as CFData),
            let document = CGPDFDocument(provider),
            let page = document.page(at: 1)
        else {
            return nil
        }

        let pageBox = page.getBoxRect(.mediaBox)
        let fallbackSize = CGSize(width: 612, height: 792)
        let targetSize = displaySize ?? (pageBox.width > 0 && pageBox.height > 0 ? pageBox.size : fallbackSize)
        guard targetSize.width > 0, targetSize.height > 0, pageBox.width > 0, pageBox.height > 0 else {
            return nil
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        return renderer.image { rendererContext in
            let context = rendererContext.cgContext
            context.setFillColor(UIColor.white.cgColor)
            context.fill(CGRect(origin: .zero, size: targetSize))

            let scale = min(targetSize.width / pageBox.width, targetSize.height / pageBox.height)
            let drawSize = CGSize(width: pageBox.width * scale, height: pageBox.height * scale)
            let drawRect = CGRect(
                x: (targetSize.width - drawSize.width) * 0.5,
                y: (targetSize.height - drawSize.height) * 0.5,
                width: drawSize.width,
                height: drawSize.height
            )

            context.translateBy(x: drawRect.minX, y: drawRect.maxY)
            context.scaleBy(x: drawRect.width / pageBox.width, y: -(drawRect.height / pageBox.height))
            context.translateBy(x: -pageBox.minX, y: -pageBox.minY)
            context.drawPDFPage(page)
        }
        #endif
    }

    func rasterizedPNGData() -> Data? {
        rasterizedImage()?.pngData()
    }

    var sourceName: String {
        sourcePath.split(separator: "/").last.map(String.init) ?? sourcePath
    }
}

enum ScoreLayoutMarkerKind: String, Sendable, Equatable {
    case system
    case systemLock
    case page
    case section
    case noBreak = "nobreak"
}

struct ScoreLayoutMarker: Identifiable, Sendable, Equatable {
    let kind: ScoreLayoutMarkerKind
    let normalizedRect: ScoreNormalizedRect

    var id: String {
        "\(kind.rawValue)-\(normalizedRect.x)-\(normalizedRect.y)-\(normalizedRect.width)-\(normalizedRect.height)"
    }
}

enum ScorePlaybackStatus: String, Sendable, Equatable {
    case unavailable
    case stopped
    case paused
    case playing
}

struct ScorePlaybackState: Sendable, Equatable {
    let isAvailable: Bool
    let status: ScorePlaybackStatus
    let positionSeconds: TimeInterval
    let durationSeconds: TimeInterval

    static let unavailable = ScorePlaybackState(
        isAvailable: false,
        status: .unavailable,
        positionSeconds: 0,
        durationSeconds: 0
    )

    var isPlaying: Bool {
        status == .playing
    }

    var currentTimeLabel: String {
        Self.formatTime(positionSeconds)
    }

    var durationLabel: String {
        Self.formatTime(durationSeconds)
    }

    var progress: Double {
        guard durationSeconds > 0 else {
            return 0
        }

        return min(max(positionSeconds / durationSeconds, 0), 1)
    }

    private static func formatTime(_ seconds: TimeInterval) -> String {
        let totalSeconds = max(Int(seconds.rounded(.down)), 0)
        let minutes = totalSeconds / 60
        let remainingSeconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, remainingSeconds)
    }
}

struct ScoreNormalizedRect: Sendable, Equatable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    var center: CGPoint {
        CGPoint(x: x + width / 2, y: y + height / 2)
    }

    func contains(x pointX: Double, y pointY: Double) -> Bool {
        spansHorizontally(pointX) && pointY >= y && pointY <= y + height
    }

    func spansHorizontally(_ pointX: Double) -> Bool {
        pointX >= x && pointX <= x + width
    }

    func verticalDistance(to pointY: Double) -> Double {
        if pointY < y {
            return y - pointY
        }
        if pointY > y + height {
            return pointY - (y + height)
        }
        return 0
    }

    func distanceSquared(toX pointX: Double, y pointY: Double) -> Double {
        let horizontal: Double
        if pointX < x {
            horizontal = x - pointX
        } else if pointX > x + width {
            horizontal = pointX - (x + width)
        } else {
            horizontal = 0
        }

        let vertical = verticalDistance(to: pointY)
        return horizontal * horizontal + vertical * vertical
    }
}

struct ScorePlaybackMeasureRegion: Identifiable, Sendable, Equatable {
    let measureEID: String
    let measureIndex: Int
    let pageIndex: Int
    let startTimeSeconds: TimeInterval
    let endTimeSeconds: TimeInterval
    let normalizedRect: ScoreNormalizedRect

    init(
        measureEID: String = "",
        measureIndex: Int,
        pageIndex: Int,
        startTimeSeconds: TimeInterval,
        endTimeSeconds: TimeInterval,
        normalizedRect: ScoreNormalizedRect
    ) {
        self.measureEID = measureEID
        self.measureIndex = measureIndex
        self.pageIndex = pageIndex
        self.startTimeSeconds = startTimeSeconds
        self.endTimeSeconds = endTimeSeconds
        self.normalizedRect = normalizedRect
    }

    var id: String {
        "\(measureEID)-\(measureIndex)-\(pageIndex)-\(Int((startTimeSeconds * 1000).rounded()))"
    }
}

/// A chord or rest sounding (or the end of a stretch of the line), in playback order.
struct ScorePlaybackBeatPoint: Sendable, Equatable {
    let pageIndex: Int
    let timeSeconds: TimeInterval
    let normalizedX: Double
    /// The first point after a repeat or jump.
    let startsSegment: Bool
}

struct ScorePlaybackMeasureHighlight: Sendable, Equatable {
    let pageIndex: Int
    let normalizedRect: ScoreNormalizedRect
    let progress: Double
}

/// A measure the reader has long-pressed in view mode, offering to start
/// playback from its first beat. Kept separate from
/// `ScorePlaybackMeasureHighlight` because the playback monitor rewrites that
/// highlight on every poll and would clear a pending target.
struct ScorePlayFromHereTarget: Sendable, Equatable {
    let pageIndex: Int
    let measureIndex: Int
    let normalizedRect: ScoreNormalizedRect
    let startTimeSeconds: TimeInterval

    init(region: ScorePlaybackMeasureRegion) {
        self.pageIndex = region.pageIndex
        self.measureIndex = region.measureIndex
        self.normalizedRect = region.normalizedRect
        self.startTimeSeconds = region.startTimeSeconds
    }
}

/// Speeds are practice-speed multipliers (1 = written tempo).
struct ScoreTempoRamp: Sendable, Equatable {
    /// The practice speed to return to when the ramp ends.
    let baseSpeed: Double
    let startSpeed: Double
    let targetSpeed: Double
    let step: Double
    let repeatsPerStep: Int
    /// The repeat being played, from 1.
    var loopNumber = 1

    var totalLoops: Int {
        guard step > 0.001, targetSpeed > startSpeed + 0.001 else { return 1 }
        let increases = Int(((targetSpeed - startSpeed) / step - 0.001).rounded(.up))
        return increases * repeatsPerStep + 1
    }

    var reachedTarget: Bool { loopNumber >= totalLoops }

    var currentSpeed: Double { speed(onLoop: loopNumber) }

    func speed(onLoop loop: Int) -> Double {
        if loop >= totalLoops { return targetSpeed }
        return startSpeed + Double((loop - 1) / repeatsPerStep) * step
    }

    /// Time spent playing the loops before the first pass at the target speed.
    func timeToTarget(writtenLoopDuration: TimeInterval) -> TimeInterval {
        stride(from: 1, to: totalLoops, by: repeatsPerStep).reduce(0) { elapsed, loop in
            elapsed + Double(repeatsPerStep) * writtenLoopDuration / speed(onLoop: loop)
        }
    }

    var statusText: String {
        let percent = "\(Int((currentSpeed * 100).rounded()))%"
        return reachedTarget
            ? AriaStrings.text("{0} · target reached", percent)
            : AriaStrings.text("{0} · loop {1} of {2}", percent, String(loopNumber), String(totalLoops))
    }
}

/// A view-mode measure range selected for repeated playback. The timing comes
/// from MuseScore's expanded playback timeline, while the rectangles keep the
/// selection attached to the rendered score page.
struct ScorePlaybackLoopRange: Sendable, Equatable {
    let pageIndex: Int
    let startMeasureIndex: Int
    let endMeasureIndex: Int
    let normalizedRects: [ScoreNormalizedRect]
    let startTimeSeconds: TimeInterval
    let endTimeSeconds: TimeInterval

    var measureCount: Int {
        normalizedRects.count
    }
}

struct ScoreNoteEntryPreview: Sendable, Equatable {
    let pageIndex: Int
    let overlayNormalizedRect: ScoreNormalizedRect
    let overlayImageData: Data
}

enum ScoreNoteDuration: Int, CaseIterable, Identifiable, Sendable {
    case whole = 1
    case half = 2
    case quarter = 4
    case eighth = 8
    case sixteenth = 16
    case thirtySecond = 32
    case sixtyFourth = 64

    /// The main row; 32nd and 64th live in the More Notes row.
    static let toolbarDurations: [ScoreNoteDuration] = [.whole, .half, .quarter, .eighth, .sixteenth]

    var id: Int {
        rawValue
    }

    var shortLabel: String {
        switch self {
        case .whole:
            return "1"
        case .half:
            return "1/2"
        case .quarter:
            return "1/4"
        case .eighth:
            return "1/8"
        case .sixteenth:
            return "1/16"
        case .thirtySecond:
            return "1/32"
        case .sixtyFourth:
            return "1/64"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .whole:
            return AriaStrings.text("Whole note")
        case .half:
            return AriaStrings.text("Half note")
        case .quarter:
            return AriaStrings.text("Quarter note")
        case .eighth:
            return AriaStrings.text("Eighth note")
        case .sixteenth:
            return AriaStrings.text("Sixteenth note")
        case .thirtySecond:
            return AriaStrings.text("32nd note")
        case .sixtyFourth:
            return AriaStrings.text("64th note")
        }
    }
}

enum ScoreSelectedElementKind: Sendable, Equatable {
    case note
    case rest
    case bar
    case measure
    case timeSignature
    case keySignature
    case tempo
    case layoutBreak
    case expressionSpanner
    case tie
    case dynamic
    case marker
    case instrumentName
    case instrumentChange
    case text
    case chordText
    case other
}

enum ScoreGraceNoteKind: Int, Sendable, Equatable {
    case acciaccatura = 0
    case appoggiatura = 1
}

enum ScoreAccidentalKind: Int, Sendable, Equatable {
    case natural = 0
    case sharp = 1
    case flat = 2
}

struct ScorePickupMeasureState: Sendable, Equatable {
    let isPickup: Bool
    let actualNumerator: Int
    let actualDenominator: Int
    let nominalNumerator: Int
    let nominalDenominator: Int
}

struct ScorePickupEditorContext: Identifiable, Sendable, Equatable {
    let id = UUID()
    let isExistingPickup: Bool
    let createsNewMeasure: Bool
    let nominalNumerator: Int
    let nominalDenominator: Int
    let currentNumerator: Int
    let currentDenominator: Int
}

struct ScoreSelectedElement: Sendable, Equatable {
    var pageIndex: Int
    let kind: ScoreSelectedElementKind
    let canDragMovableElement: Bool
    let isSingleMeasure: Bool
    let isFirstMeasure: Bool
    let isPickupMeasure: Bool
    let pickupNominalNumerator: Int
    let pickupNominalDenominator: Int
    let supportsBowingArticulations: Bool
    let canChangePitch: Bool
    let canFillWithSlashes: Bool
    let isDotted: Bool
    var isDoubleDotted = false
    let isTiedForward: Bool
    let textContent: String?
    let textKind: String?
    let partID: String?
    let instrumentID: String?
    let instrumentName: String?
    let measureIndex: Int?
    let tick: Int64?
    let midiPitch: Int?
    let chordMidiPitches: [Int]
    let playbackBank: Int
    let playbackProgram: Int
    let playbackSetupData: String
    let duration: ScoreNoteDuration
    let accidentalKind: ScoreAccidentalKind?
    let diatonicStep: Int?
    let currentKey: Int
    let currentTimeSignatureNumerator: Int
    let currentTimeSignatureDenominator: Int
    let layoutBreakKind: ScoreLayoutMarkerKind?
    var normalizedRect: ScoreNormalizedRect
    var actionRect: ScoreNormalizedRect
    let startHandlePoint: CGPoint?
    let endHandlePoint: CGPoint?
    let attachmentPoint: CGPoint?
    let attachmentTargets: [CGPoint]
    var highlightRects: [ScoreNormalizedRect]
    var overlayNormalizedRect: ScoreNormalizedRect?
    var overlayImageData: Data?
    var overlayPDFData: Data?
    /// Range highlights on later pages, for ranges that cross a page break, and the
    /// other pages' elements of a list selection (Select Similar).
    var otherPageHighlightRects: [Int: [ScoreNormalizedRect]] = [:]
    /// A copy of the selection shown on one of those later pages: it draws the
    /// highlight there, while the selection's actions stay on its own page.
    var isHighlightOnly = false

    /// Navigation can repaint the same element on every read. Rendered PDF/image
    /// bytes are presentation state, so full Equatable equality is not identity.
    func hasSameNavigationPosition(as other: Self) -> Bool {
        pageIndex == other.pageIndex && kind == other.kind && partID == other.partID
            && measureIndex == other.measureIndex && tick == other.tick
            && normalizedRect == other.normalizedRect
    }

    func highlightOnly(onPage otherPageIndex: Int) -> ScoreSelectedElement? {
        guard let rects = otherPageHighlightRects[otherPageIndex], let firstRect = rects.first else {
            return nil
        }

        var copy = self
        copy.pageIndex = otherPageIndex
        copy.normalizedRect = firstRect
        copy.actionRect = firstRect
        copy.highlightRects = rects
        copy.otherPageHighlightRects = [:]
        // The blue overlay is drawn from the selection's own page.
        copy.overlayNormalizedRect = nil
        copy.overlayImageData = nil
        copy.overlayPDFData = nil
        copy.isHighlightOnly = true
        return copy
    }

    var tempoValue: TempoValue? {
        guard kind == .tempo, let textContent else {
            return nil
        }

        return TempoValue(editing: textContent)
    }

    var currentTimeSignatureValue: ScoreTimeSignatureValue {
        ScoreTimeSignatureValue(
            numerator: currentTimeSignatureNumerator,
            denominator: currentTimeSignatureDenominator
        )
    }

    var canEditFingering: Bool {
        kind == .note || textKind == "Fingering"
    }

    var allowsPlainTextEditing: Bool {
        textKind != "Marker"
    }

    var pitchClass: Int? {
        guard let midiPitch else {
            return nil
        }

        let value = midiPitch % 12
        return value >= 0 ? value : value + 12
    }

    var octave: Int? {
        guard let midiPitch else {
            return nil
        }

        return (midiPitch / 12) - 1
    }

    func pitchClass(for accidentalKind: ScoreAccidentalKind) -> Int? {
        let naturalPitchClasses = [0, 2, 4, 5, 7, 9, 11]
        let targetStep: Int
        if let diatonicStep, (0...6).contains(diatonicStep) {
            targetStep = diatonicStep
        } else if let pitchClass {
            targetStep = nearestNaturalStep(for: pitchClass, in: naturalPitchClasses)
        } else {
            return nil
        }

        let accidentalOffset: Int
        switch accidentalKind {
        case .natural:
            accidentalOffset = 0
        case .sharp:
            accidentalOffset = 1
        case .flat:
            accidentalOffset = -1
        }

        let rawPitchClass = naturalPitchClasses[targetStep] + accidentalOffset
        return (rawPitchClass + 12) % 12
    }

    func visibleSharpPitchClass(stepDirection: Int = 1) -> Int? {
        guard let pitchClass else {
            return nil
        }

        let naturalPitchClasses = [0, 2, 4, 5, 7, 9, 11]
        let currentStep = diatonicStep.flatMap { (0...6).contains($0) ? $0 : nil }
            ?? nearestNaturalStep(for: pitchClass, in: naturalPitchClasses)
        let candidateSteps = [currentStep, (currentStep + 1) % 7, (currentStep + 6) % 7]
        for step in candidateSteps {
            let sharpPitchClass = (naturalPitchClasses[step] + 1) % 12
            if sharpPitchClass != pitchClass {
                return sharpPitchClass
            }
        }

        return (pitchClass + stepDirection + 12) % 12
    }

    func visibleFlatPitchClass(stepDirection: Int = -1) -> Int? {
        guard let pitchClass else {
            return nil
        }

        let naturalPitchClasses = [0, 2, 4, 5, 7, 9, 11]
        let currentStep = diatonicStep.flatMap { (0...6).contains($0) ? $0 : nil }
            ?? nearestNaturalStep(for: pitchClass, in: naturalPitchClasses)
        let candidateSteps = [currentStep, (currentStep + 6) % 7, (currentStep + 1) % 7]
        for step in candidateSteps {
            let flatPitchClass = (naturalPitchClasses[step] + 11) % 12
            if flatPitchClass != pitchClass {
                return flatPitchClass
            }
        }

        return (pitchClass + stepDirection + 12) % 12
    }

    private func nearestNaturalStep(for pitchClass: Int, in naturalPitchClasses: [Int]) -> Int {
        var bestStep = 0
        var bestDistance = Int.max
        for (step, naturalPitchClass) in naturalPitchClasses.enumerated() {
            let upwardDistance = (pitchClass - naturalPitchClass + 12) % 12
            let distance = min(upwardDistance, 12 - upwardDistance)
            if distance < bestDistance {
                bestDistance = distance
                bestStep = step
            }
        }

        return bestStep
    }
}

enum InstrumentReplacementScope: String, CaseIterable, Identifiable, Sendable {
    case entireScore
    case fromMeasure

    var id: String { rawValue }
}

struct InstrumentReplacementContext: Identifiable, Sendable, Equatable {
    let id = UUID()
    let partID: String
    let currentInstrumentID: String
    let currentInstrumentName: String
    let measureIndex: Int?
    let tick: Int64?
    let defaultsToMeasureScope: Bool
}

enum ScoreEditRefreshScope: String, Sendable, Equatable {
    case local
    case nearby
    case all
}

/// One drum of the active percussion staff's drum set, as the drum pad shows it.
struct ScoreDrumPad: Sendable, Equatable, Identifiable, Hashable {
    enum Notehead: String, Sendable {
        case normal, cross, circleCross, diamond, triangle, slash, other
    }

    var pitch: Int
    var name: String
    var shortcut: String
    var notehead: Notehead
    var line: Int
    var voice: Int
    var stemUp: Bool
    var panelRow: Int
    var panelColumn: Int

    var id: Int { pitch }
}

struct ScoreEditingState: Sendable, Equatable {
    var selection: ScoreSelectedElement?
    var noteInputEnabled: Bool
    var noteInputInsertsRests: Bool
    var noteInputIsDotted: Bool
    var noteInputIsDoubleDotted = false
    var duration: ScoreNoteDuration
    var currentVoice: Int
    var canUndo: Bool
    var canRedo: Bool
    var activeStaffIsPercussion: Bool
    var createMultiMeasureRests: Bool
    var hideEmptyStaves: Bool
    var staffSpacingSpatium: Double
    var pageSettings: ScorePageSettingsValue
    var refreshScope: ScoreEditRefreshScope
    var pageCount: Int?
    var scoreParts: [ScorePart]
    /// The active percussion staff's drums in pad order; empty on pitched staves.
    var drumPads: [ScoreDrumPad] = []
    /// The drum a staff tap enters, or the selected drum note's pitch.
    var activeDrumPitch: Int?
    /// The lyrics verse being entered (0 = verse 1): the selected lyric's, or the one typing
    /// goes on when a note is selected.
    var lyricsVerse = 0
    /// Verses with lyrics on the selection's staff (at least 1).
    var lyricsVerseCount = 1

    static let inactive = ScoreEditingState(
        selection: nil,
        noteInputEnabled: false,
        noteInputInsertsRests: false,
        noteInputIsDotted: false,
        duration: .quarter,
        currentVoice: 0,
        canUndo: false,
        canRedo: false,
        activeStaffIsPercussion: false,
        createMultiMeasureRests: false,
        hideEmptyStaves: false,
        staffSpacingSpatium: ScorePageSettingsValue.a4.staffSpacingSpatium,
        pageSettings: .a4,
        refreshScope: .local,
        pageCount: nil,
        scoreParts: []
    )

    var canDeleteSelection: Bool {
        selection != nil
    }

    var canChangePitch: Bool {
        selection?.canChangePitch ?? false
    }
}

struct ScoreEditableMetadata: Sendable, Equatable {
    var title: String
    var subtitle: String
    var composer: String
    var lyricist: String
    var arranger: String

    init(title: String = "", subtitle: String = "", composer: String = "", lyricist: String = "", arranger: String = "") {
        self.title = title
        self.subtitle = subtitle
        self.composer = composer
        self.lyricist = lyricist
        self.arranger = arranger
    }

    init(document: ScoreDocument) {
        self.init(
            title: document.title ?? "",
            subtitle: document.subtitle ?? "",
            composer: document.composer ?? "",
            lyricist: document.lyricist ?? "",
            arranger: document.arranger ?? ""
        )
    }
}

struct ScoreCorruptionIssue: Identifiable, Sendable, Equatable {
    let index: Int
    let measureNumber: Int
    let staffIndex: Int
    let voice: Int
    let repairable: Bool
    let kind: String
    let message: String

    var id: Int {
        index
    }

    var title: String {
        var parts = [AriaStrings.text("Measure {0}", String(measureNumber)), AriaStrings.text("Staff {0}", String(staffIndex + 1))]
        if voice > 1 {
            parts.append(AriaStrings.text("Voice {0}", String(voice)))
        }
        return parts.joined(separator: " · ")
    }

    /// "Bar too long", "Bar too short", "Voice too long" or "Broken measure repeat".
    var problemName: String {
        switch kind {
        case "Corrupted measure": return AriaStrings.text("Broken measure repeat")
        case "Bar too long": return AriaStrings.text("Bar too long")
        case "Bar too short": return AriaStrings.text("Bar too short")
        case "Voice too long": return AriaStrings.text("Voice too long")
        default: return kind
        }
    }

    /// Repairs that keep the music come first; Clear Bar is always last.
    var repairs: [ScoreCorruptionRepair] {
        guard repairable else { return [] }
        switch kind {
        case "Bar too short": return [.fillWithRests, .fitTimeSignature, .clear]
        case "Bar too long": return [.fitTimeSignature, .trimToFit, .clear]
        case "Voice too long": return [.trimToFit, .clear]
        default: return [.clear]
        }
    }
}

/// Values match msr::render::CorruptionRepairAction.
enum ScoreCorruptionRepair: Int, Sendable {
    case clear = 0
    case fillWithRests = 1
    case trimToFit = 2
    case fitTimeSignature = 3

    var title: String {
        switch self {
        case .clear: return AriaStrings.text("Clear Bar")
        case .fillWithRests: return AriaStrings.text("Fill with Rests")
        case .trimToFit: return AriaStrings.text("Trim to Fit")
        case .fitTimeSignature: return AriaStrings.text("Change Time Signature")
        }
    }

    var systemImage: String {
        switch self {
        case .clear: return "eraser"
        case .fillWithRests: return "plus.circle"
        case .trimToFit: return "scissors"
        case .fitTimeSignature: return "music.note.list"
        }
    }
}

struct ScoreCorruptionReport: Sendable, Equatable {
    let isCorrupted: Bool
    let details: String
    let issues: [ScoreCorruptionIssue]

    nonisolated static let clean = ScoreCorruptionReport(isCorrupted: false, details: "", issues: [])
}

struct ScoreLegacyRepairIssue: Identifiable, Sendable, Equatable {
    let index: Int
    let measureNumber: Int
    let staffIndex: Int
    let kind: String
    let location: String
    let message: String

    var id: Int { index }
    var title: String {
        switch kind {
        case "partName":
            return "\(AriaStrings.text("Part Name")) · \(location)"
        case "missingRepeat":
            return "\(AriaStrings.text("Repeat Sign")) · \(location) · \(AriaStrings.text("Measure {0}", String(measureNumber)))"
        case "missingTempo":
            return "\(AriaStrings.text("Tempo")) · \(location) · \(AriaStrings.text("Measure {0}", String(measureNumber)))"
        case "tempo":
            return "\(AriaStrings.text("Tempo")) · \(location) · \(AriaStrings.text("Measure {0}", String(measureNumber))) · \(AriaStrings.text("Staff {0}", String(staffIndex + 1)))"
        case "strayClef":
            return "\(AriaStrings.text("Extra Clef")) · \(location) · \(AriaStrings.text("Measure {0}", String(measureNumber))) · \(AriaStrings.text("Staff {0}", String(staffIndex + 1)))"
        case "emptyLyrics":
            return "\(AriaStrings.text("Empty Lyrics")) · \(location) · \(AriaStrings.text("From measure {0}", String(measureNumber)))"
        case "drumStaff":
            return "\(AriaStrings.text("Drum Staff")) · \(location) · \(AriaStrings.text("Staff {0}", String(staffIndex + 1)))"
        default:
            return "\(AriaStrings.text("Dynamic")) · \(location) · \(AriaStrings.text("Measure {0}", String(measureNumber))) · \(AriaStrings.text("Staff {0}", String(staffIndex + 1)))"
        }
    }
}

struct ScoreSession: Identifiable, Sendable {
    let document: ScoreDocument
    let previewPages: [ScorePage]
    let renderPipeline: ScoreRenderPipeline
    let capabilities: ScoreSessionCapabilities
    let liveRenderSession: LiveScoreRenderSession?
    let corruptionReport: ScoreCorruptionReport
    let totalPageCount: Int

    var id: String {
        document.id
    }

    var previewPageCount: Int {
        previewPages.count
    }

    var pageCount: Int {
        totalPageCount
    }

    var coverPage: ScorePage? {
        previewPages.first
    }

    func replacingCorruptionReport(_ report: ScoreCorruptionReport) -> ScoreSession {
        ScoreSession(
            document: document,
            previewPages: previewPages,
            renderPipeline: renderPipeline,
            capabilities: capabilities,
            liveRenderSession: liveRenderSession,
            corruptionReport: report,
            totalPageCount: totalPageCount
        )
    }
}
