import SwiftUI

struct ScoreReaderFloatingToolPalette: View {
    @State var preferFlats = false

    let selectedToolCategory: ScoreReaderToolCategory
    let isDockedLeft: Bool
    let editingState: ScoreEditingState
    let pendingPitchClass: Int?
    let pendingAccidentalKind: ScoreAccidentalKind?
    let isBusy: Bool
    let showsDockSideToggle: Bool
    let applyDurationAction: (ScoreNoteDuration) -> Void
    let toggleDotAction: () -> Void
    let toggleRestAction: () -> Void
    let toggleTieAction: () -> Void
    let addTupletAction: (Int) -> Void
    let deleteSelectionAction: () -> Void
    let addTextAction: (String) -> Void
    let openChordEntryAction: () -> Void
    let openLyricsEntryAction: () -> Void
    let openFingeringAction: () -> Void
    let addRepeatJumpAction: (String) -> Void
    let addExpressionAction: (String) -> Void
    let setPitchClassAction: (Int, Bool) -> Void
    let prepareAccidentalAction: (ScoreAccidentalKind) -> Void
    let changeAccidentalAction: (ScoreAccidentalKind) -> Void
    let openTempoEditorAction: () -> Void
    let toggleDockSideAction: () -> Void
    /// On drum staves the Add key takes the accidentals' place.
    var drumAddMode: ScoreDrumAddMode = .off
    var tapDrumAddAction: () -> Void = {}
    #if os(Android)
    /// The note tools (AriaNoteStrip in AriaTabletPanel.kt).
    var kotlinStrip: AndroidKotlinView?

    func noteTools(in kotlinStrip: AndroidKotlinView) -> Self {
        var palette = self
        palette.kotlinStrip = kotlinStrip
        return palette
    }
    #endif

    /// Everything the palette shows, and everything its buttons decide with when tapped.
    private struct ReuseKey: Equatable {
        let category: ScoreReaderToolCategory
        let isDockedLeft: Bool
        let showsDockSideToggle: Bool
        let isBusy: Bool
        let drumAddMode: ScoreDrumAddMode
        let showsDrumAddKey: Bool
        let noteInputEnabled: Bool
        let selectionKind: ScoreSelectedElementKind?
        let canChangePitch: Bool
        let canEditFingering: Bool
        let supportsBowingArticulations: Bool
        let isTiedForward: Bool
        let selectedDuration: ScoreNoteDuration
        let selectedIsRest: Bool
        let selectedIsDotted: Bool
        let selectedAccidental: ScoreAccidentalKind?
        let pendingPitchClass: Int?
    }

    private var reuseKey: ReuseKey {
        let selection = editingState.selection
        return ReuseKey(
            category: selectedToolCategory,
            isDockedLeft: isDockedLeft,
            showsDockSideToggle: showsDockSideToggle,
            isBusy: isBusy,
            drumAddMode: drumAddMode,
            showsDrumAddKey: showsDrumAddKey,
            noteInputEnabled: editingState.noteInputEnabled,
            selectionKind: selection?.kind,
            canChangePitch: selection?.canChangePitch == true,
            canEditFingering: selection?.canEditFingering == true,
            supportsBowingArticulations: selection?.supportsBowingArticulations == true,
            isTiedForward: selection?.isTiedForward == true,
            selectedDuration: selectedDuration,
            selectedIsRest: selectedIsRest,
            selectedIsDotted: selectedIsDotted,
            selectedAccidental: selectedAccidental,
            pendingPitchClass: pendingPitchClass
        )
    }

    var body: some View {
        // Android: a pitch edit hands the palette a new editing state that changes nothing it
        // shows, and rebuilding it cost a large part of each edit's frame on tablets (BUG-051).
        // The actions are the reader state's, so a reused palette still acts on the current score.
        content.ariaAndroidReuse(reuseKey)
    }

    private var content: some View {
        VStack(spacing: 5) {
            switch selectedToolCategory {
            case .select:
                EmptyView()
            case .notes:
                #if os(Android)
                if let kotlinStrip, !showsDrumAddKey {
                    kotlinNoteTools(kotlinStrip)
                } else {
                    noteTools
                }
                #else
                noteTools
                #endif
            case .chord:
                EmptyView()
            case .lyrics, .fingering:
                EmptyView()
            case .repeats:
                repeatJumpTools
            case .text:
                textTools
            case .expression:
                expressionTools
            case .layout, .more:
                EmptyView()
            }

            if showsDockSideToggle {
                dockSideToggle
            }
        }
        .frame(width: selectedToolCategory == .notes ? 52 : 92)
        .fixedSize(horizontal: true, vertical: true)
        .padding(.horizontal, 7)
        .padding(.vertical, 9)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(AriaColor.ink.opacity(0.08), lineWidth: 0.5)
        }
        .ariaShapeShadow(opacity: 0.12, radius: 14, y: 6, cornerRadius: 12)
    }

    private var dockSideToggle: some View {
        VStack(spacing: 5) {
            ScoreReaderPaletteSeparator()

            Button(action: toggleDockSideAction) {
                Image(systemName: isDockedLeft ? "arrow.right" : "arrow.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AriaColor.ink.opacity(0.58))
                    .frame(width: 38, height: 30)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isDockedLeft ? AriaStrings.text("Move palette right") : AriaStrings.text("Move palette left"))
        }
    }

    @ViewBuilder
    private var noteTools: some View {
        ForEach(ScoreNoteDuration.toolbarDurations) { duration in
            ScoreReaderPaletteButton(
                duration: duration,
                isSelected: selectedDuration == duration,
                isEnabled: canUseRhythmTools,
                action: { applyDurationAction(duration) },
                androidReuseInputs: ScoreReaderPaletteButton.fixedAction
            )
        }

        ScoreReaderPaletteSeparator()

        ScoreReaderPaletteButton(
            textSymbol: "\u{1D15F}.",
            title: AriaStrings.text("Dot"),
            usesMusicFont: true,
            isSelected: selectedIsDotted,
            isEnabled: canUseRhythmTools,
            action: toggleDotAction,
            androidReuseInputs: ScoreReaderPaletteButton.fixedAction
        )

        ScoreReaderPaletteSeparator()

        ScoreReaderPaletteButton(
            textSymbol: "\u{1D13D}",
            title: AriaStrings.text("Rest"),
            usesMusicFont: true,
            glyphBaselineOffset: 7,
            isSelected: selectedIsRest,
            isEnabled: canUseRhythmTools,
            action: toggleRestAction,
            androidReuseInputs: ScoreReaderPaletteButton.fixedAction
        )

        ScoreReaderPaletteSeparator()

        ScoreReaderPaletteButton(
            textSymbol: "⌒",
            title: AriaStrings.text("Tie"),
            isSelected: editingState.selection?.isTiedForward == true,
            isEnabled: editingState.selection?.kind == .note && !isBusy,
            action: toggleTieAction,
            androidReuseInputs: ScoreReaderPaletteButton.fixedAction
        )

        ScoreReaderPaletteSeparator()

        ScoreReaderTupletMenuButton(
            isEnabled: canUseRhythmTools,
            action: addTupletAction
        )

        ScoreReaderPaletteSeparator()

        if showsDrumAddKey {
            ScoreReaderDrumAddKey(mode: drumAddMode, style: .column, height: 52, action: tapDrumAddAction)
                .frame(width: 68)
        } else {
            ScoreReaderPaletteButton(textSymbol: "♭", title: AriaStrings.text("Flat"), isSelected: selectedAccidental == .flat, isEnabled: canEditPitch, action: {
                applyAccidental(.flat)
            }, androidReuseInputs: accidentalReuseInputs)

            ScoreReaderPaletteButton(textSymbol: "♮", title: AriaStrings.text("Natural"), isSelected: selectedAccidental == .natural, isEnabled: canEditPitch, action: {
                applyAccidental(.natural)
            }, androidReuseInputs: accidentalReuseInputs)

            ScoreReaderPaletteButton(textSymbol: "♯", title: AriaStrings.text("Sharp"), isSelected: selectedAccidental == .sharp, isEnabled: canEditPitch, action: {
                applyAccidental(.sharp)
            }, androidReuseInputs: accidentalReuseInputs)
        }
    }

    private func applyAccidental(_ accidentalKind: ScoreAccidentalKind) {
        if accidentalKind != .natural { preferFlats = accidentalKind == .flat }
        if editingState.noteInputEnabled {
            prepareAccidentalAction(accidentalKind)
        } else if editingState.selection?.canChangePitch == true {
            changeAccidentalAction(accidentalKind)
        } else if let pitchClass = preparedPitchClass(for: accidentalKind) {
            setPitchClassAction(pitchClass, accidentalKind == .flat)
        }
    }

    #if os(Android)
    // A change to `noteTools` has to be made in AriaTabletPanel.kt too.
    private func kotlinNoteTools(_ view: AndroidKotlinView) -> some View {
        let isNote = editingState.selection?.kind == .note && !isBusy
        let accidental = selectedAccidental.map { $0 == .sharp ? "sharp" : $0 == .flat ? "flat" : "natural" } ?? ""
        let state = [
            AndroidKotlinView.bits([canUseRhythmTools, selectedIsDotted, canEditPitch, false, false,
                                    editingState.selection?.isTiedForward == true, isNote, selectedIsRest]),
            "\(selectedDuration.rawValue)", accidental]
        let composer = view.composer(state: state.joined(separator: "\t"), labels: {
            ScoreReaderKeyboardContextToolbar.kotlinTabletLabels()
        }, event: { event in
            let value = event.count > 1 ? event[1] : ""
            switch event[0] {
            case "duration": Int(value).flatMap(ScoreNoteDuration.init(rawValue:)).map(applyDurationAction)
            case "dot": toggleDotAction()
            case "rest": toggleRestAction()
            case "tie": toggleTieAction()
            case "tuplet": Int(value).map(addTupletAction)
            case "accidental": applyAccidental(value == "sharp" ? .sharp : value == "flat" ? .flat : .natural)
            default: break
            }
        })
        return ComposeView { composer }
    }
    #endif

    @ViewBuilder
    private var repeatJumpTools: some View {
        ScoreReaderPaletteButton(textSymbol: "1.", title: AriaStrings.text("First ending"), isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("First ending") })
        ScoreReaderPaletteButton(textSymbol: "2.", title: AriaStrings.text("Second ending"), isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("Second ending") })
        ScoreReaderPaletteSeparator()
        ScoreReaderPaletteButton(textSymbol: "||:", title: AriaStrings.text("Start repeat"), isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("Start repeat") })
        ScoreReaderPaletteButton(textSymbol: ":||", title: AriaStrings.text("End repeat"), isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("End repeat") })
        ScoreReaderPaletteSeparator()
        ScoreReaderPaletteButton(textSymbol: "D.S.", title: "D.S. al Coda", isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("D.S. al Coda") })
        ScoreReaderPaletteButton(textSymbol: "D.S.", title: "D.S. al Fine", isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("D.S. al Fine") })
        ScoreReaderPaletteButton(textSymbol: "D.C.", title: "D.C. al Coda", isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("D.C. al Coda") })
        ScoreReaderPaletteButton(textSymbol: "D.C.", title: "D.C. al Fine", isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("D.C. al Fine") })
        ScoreReaderPaletteSeparator()
        ScoreReaderPaletteButton(textSymbol: "\u{E047}", title: "Segno", usesMusicFont: true, isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("Segno") })
        ScoreReaderPaletteButton(textSymbol: "To Coda", title: AriaStrings.text("To Coda"), isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("To Coda") })
        ScoreReaderPaletteButton(textSymbol: "\u{E048}", title: "Coda", usesMusicFont: true, isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("Coda") })
        ScoreReaderPaletteButton(textSymbol: "Fine", title: "Fine", isSelected: false, isEnabled: hasSelection, action: { addRepeatJumpAction("Fine") })
    }

    @ViewBuilder
    private var textTools: some View {
        ScoreReaderPaletteButton(systemImage: "text.alignleft", title: AriaStrings.text("Staff Text"), isSelected: false, isEnabled: hasSelection, action: { addTextAction("Staff Text") })
        ScoreReaderPaletteButton(systemImage: "text.badge.plus", title: AriaStrings.text("System Text"), isSelected: false, isEnabled: hasSelection, action: { addTextAction("System Text") })
        ScoreReaderPaletteButton(textSymbol: "A", title: AriaStrings.text("Rehearsal Mark"), isSelected: false, isEnabled: hasSelection, action: { addTextAction("Rehearsal Mark") })
        ScoreReaderPaletteButton(textSymbol: "C7", title: AriaStrings.text("Chord Text"), isSelected: false, isEnabled: hasSelection, action: openChordEntryAction)
        ScoreReaderPaletteButton(textSymbol: "Ly", title: AriaStrings.text("Lyrics"), isSelected: false, isEnabled: hasSelection, action: openLyricsEntryAction)
        ScoreReaderPaletteButton.fingering(isEnabled: editingState.selection?.canEditFingering == true && !isBusy, action: openFingeringAction)
        ScoreReaderPaletteButton(systemImage: "metronome", title: AriaStrings.text("Tempo"), isSelected: false, isEnabled: !isBusy, action: openTempoEditorAction)
    }

    @ViewBuilder
    private var expressionTools: some View {
        ForEach(ScoreReaderDynamicTools.primary) { dynamic in
            ScoreReaderPaletteButton(textSymbol: dynamic.token, title: dynamic.title, isSelected: false, isEnabled: hasSelection, action: { addExpressionAction(dynamic.token) })
        }
        Menu {
            ForEach(ScoreReaderDynamicTools.additional) { dynamic in
                Button(dynamic.title) {
                    addExpressionAction(dynamic.token)
                }
            }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: "ellipsis")
                    .font(.system(size: 19, weight: .semibold))
                    .frame(height: 22)
                Text(AriaStrings.text("More"))
                    .font(.system(size: 9, weight: .medium))
                    .lineLimit(AriaStrings.text("More").toolLabelLineLimit)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.72)
                    .frame(maxWidth: .infinity)
            }
            .foregroundStyle(AriaColor.ink.opacity(0.82))
            .frame(width: 68, height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!hasSelection)
        .opacity(hasSelection ? 1 : 0.42)
        ForEach(ScoreReaderLineTools.primary) { line in
            ScoreReaderPaletteButton(textSymbol: line.symbol, title: line.title, isSelected: false, isEnabled: hasSelection, action: { addExpressionAction(line.token) })
        }
        ScoreReaderLinesMenuButton(isEnabled: hasSelection, addExpressionAction: addExpressionAction)
        ScoreReaderPaletteButton(
            textSymbol: ScoreReaderArticulationTools.fermata.symbol,
            title: ScoreReaderArticulationTools.fermata.title,
            usesMusicFont: true,
            isSelected: false,
            isEnabled: hasSelection,
            action: { addExpressionAction(ScoreReaderArticulationTools.fermata.token) }
        )
        ScoreReaderArticulationMenuButton(
            isEnabled: hasNoteSelection,
            supportsBowingArticulations: editingState.selection?.supportsBowingArticulations == true,
            addExpressionAction: addExpressionAction
        )
    }

    /// On drum staves the Add key takes the accidentals' place.
    private var showsDrumAddKey: Bool {
        editingState.activeStaffIsPercussion && !editingState.drumPads.isEmpty
    }

    private var hasSelection: Bool {
        editingState.selection != nil && !isBusy
    }

    /// Everything the accidental buttons' actions read.
    private var accidentalReuseInputs: AnyHashable {
        AnyHashable(ScoreReaderAccidentalActionInputs(
            noteInputEnabled: editingState.noteInputEnabled,
            canChangePitch: editingState.selection?.canChangePitch == true,
            pendingPitchClass: pendingPitchClass))
    }

    private var hasNoteSelection: Bool {
        guard let selection = editingState.selection else {
            return false
        }

        return (selection.kind == .note || selection.kind == .measure) && !isBusy
    }

    private var canEditPitch: Bool {
        (
            editingState.selection?.canChangePitch == true
            || editingState.noteInputEnabled
            || editingState.selection?.kind == .rest
            || editingState.selection?.kind == .measure
        ) && !isBusy
    }

    private var canUseRhythmTools: Bool {
        (editingState.noteInputEnabled || editingState.selection != nil) && !isBusy
    }

    private var selectedDuration: ScoreNoteDuration {
        editingState.noteInputEnabled ? editingState.duration : (editingState.selection?.duration ?? editingState.duration)
    }

    private var selectedIsRest: Bool {
        editingState.noteInputEnabled ? editingState.noteInputInsertsRests : editingState.selection?.kind == .rest
    }

    private var selectedIsDotted: Bool {
        editingState.noteInputEnabled ? editingState.noteInputIsDotted : editingState.selection?.isDotted == true
    }

    private var selectedAccidental: ScoreAccidentalKind? {
        editingState.noteInputEnabled
            ? pendingAccidentalKind
            : editingState.selection?.accidentalKind
    }

    private func preparedPitchClass(for accidentalKind: ScoreAccidentalKind) -> Int? {
        guard let pendingPitchClass else {
            return nil
        }

        let naturalPitchClasses = [0, 2, 4, 5, 7, 9, 11]
        var bestStep = 0
        var bestDistance = Int.max
        for (step, naturalPitchClass) in naturalPitchClasses.enumerated() {
            let upwardDistance = (pendingPitchClass - naturalPitchClass + 12) % 12
            let distance = min(upwardDistance, 12 - upwardDistance)
            if distance < bestDistance {
                bestDistance = distance
                bestStep = step
            }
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

        return (naturalPitchClasses[bestStep] + accidentalOffset + 12) % 12
    }
}

struct ScoreReaderPaletteButton: View {
    var duration: ScoreNoteDuration? = nil
    var textSymbol: String? = nil
    var systemImage: String? = nil
    var stackedChordIcon = false
    var title: String? = nil
    var usesMusicFont = false
    var glyphBaselineOffset: CGFloat? = nil
    /// Width of a button with a title; the note-entry toolbar narrows it to fit its columns.
    var titledWidth: CGFloat = 68
    let isSelected: Bool
    let isEnabled: Bool
    let action: () -> Void
    /// Android: when set, the button is rebuilt only when its look or this value changes, and a
    /// reused button keeps the action it was built with. Pass `fixedAction` when the action reads
    /// nothing that changes; otherwise pass every value the action reads.
    var androidReuseInputs: AnyHashable? = nil

    static let fixedAction = AnyHashable(0)
    static let fingeringSystemImage = "hand.raised"

    static func fingering(isEnabled: Bool, action: @escaping () -> Void) -> Self {
        Self(systemImage: fingeringSystemImage, title: AriaStrings.text("Fingering"), isSelected: false, isEnabled: isEnabled, action: action)
    }

    private struct ReuseKey: Equatable {
        let duration: ScoreNoteDuration?
        let textSymbol: String?
        let systemImage: String?
        let stackedChordIcon: Bool
        let title: String?
        let usesMusicFont: Bool
        let glyphBaselineOffset: CGFloat?
        let titledWidth: CGFloat
        let isSelected: Bool
        let isEnabled: Bool
        let inputs: AnyHashable
    }

    @ViewBuilder
    var body: some View {
        if let androidReuseInputs {
            // On a half step the toolbars around it rebuild for the accidental; the other
            // buttons look the same and are reused (BUG-051).
            content.ariaAndroidReuse(ReuseKey(
                duration: duration, textSymbol: textSymbol, systemImage: systemImage,
                stackedChordIcon: stackedChordIcon, title: title, usesMusicFont: usesMusicFont,
                glyphBaselineOffset: glyphBaselineOffset, titledWidth: titledWidth,
                isSelected: isSelected, isEnabled: isEnabled, inputs: androidReuseInputs))
        } else {
            content
        }
    }

    private var content: some View {
        Button(action: action) {
            VStack(spacing: title == nil ? 0 : 2) {
                Group {
                    if let duration {
                        Text(duration.bravuraTextGlyph)
                            .font(MusicNotationFont.font(size: 25))
                            .naturalSizeOnAndroid()
                            .frame(width: 24, height: 26)
                    } else if stackedChordIcon {
                        Image("ScoreReaderStackedChord")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 27, height: 27)
                    } else if let systemImage {
                        Image(systemName: systemImage)
                            .font(.system(size: 19, weight: .semibold))
                    } else if let textSymbol {
                        #if os(Android)
                        if AndroidAccidentalGlyph.isAccidental(textSymbol) {
                            AndroidAccidentalGlyph(symbol: textSymbol, size: 24)
                        } else {
                            Text(textSymbol)
                                .font(usesMusicFont ? MusicNotationFont.font(size: musicFontSize) : .system(size: textFontSize, weight: .medium))
                                .baselineOffset(glyphBaselineOffset ?? (usesMusicFont ? 2 : 0))
                                .naturalSizeOnAndroid()
                        }
                        #else
                        Text(textSymbol)
                            .font(usesMusicFont ? MusicNotationFont.font(size: musicFontSize) : .system(size: textFontSize, weight: .medium))
                            .baselineOffset(glyphBaselineOffset ?? (usesMusicFont ? 2 : 0))
                        #endif
                    }
                }
                .frame(height: title == nil ? 28 : 22)

                if let title {
                    Text(title)
                        .font(.system(size: 9, weight: .medium))
                        .lineLimit(title.toolLabelLineLimit)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.72)
                        .frame(maxWidth: .infinity)
                }
            }
            .foregroundStyle(isSelected ? .white : AriaColor.ink.opacity(0.82))
            .frame(width: title == nil ? 38 : titledWidth, height: title == nil ? 32 : 48)
            .background(
                isSelected ? Color(red: 0.12, green: 0.45, blue: 0.95) : Color.clear,
                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
    }

    private var musicFontSize: CGFloat {
        guard usesMusicFont, let textSymbol, textSymbol.count > 1 else {
            return 25
        }

        return 21
    }

    private var textFontSize: CGFloat {
        guard let textSymbol, textSymbol.count > 1 else {
            return 21
        }

        return 16
    }
}

/// What the accidental buttons' actions read, for `ScoreReaderPaletteButton.androidReuseInputs`.
struct ScoreReaderAccidentalActionInputs: Hashable {
    let noteInputEnabled: Bool
    let canChangePitch: Bool
    let pendingPitchClass: Int?
}

struct ScoreReaderPaletteSeparator: View {
    var body: some View {
        Rectangle()
            .fill(AriaColor.ink.opacity(0.14))
            .frame(width: 36, height: 0.5)
            .padding(.vertical, 3)
    }
}

struct ScoreReaderPaletteLabel: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(AriaColor.ink.opacity(0.54))
            .frame(width: 78, height: 20)
    }
}
