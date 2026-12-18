import SwiftUI

struct ScoreReaderDynamicTool: Identifiable {
    let token: String
    let title: String

    var id: String { token }
}

enum ScoreReaderDynamicTools {
    static var primary: [ScoreReaderDynamicTool] { [
        ScoreReaderDynamicTool(token: "f", title: AriaStrings.text("Forte")),
        ScoreReaderDynamicTool(token: "mf", title: AriaStrings.text("Mezzo Forte")),
        ScoreReaderDynamicTool(token: "p", title: AriaStrings.text("Piano")),
        ScoreReaderDynamicTool(token: "mp", title: AriaStrings.text("Mezzo Piano"))
    ] }

    static var additional: [ScoreReaderDynamicTool] { [
        ScoreReaderDynamicTool(token: "ppp", title: AriaStrings.text("Pianississimo")),
        ScoreReaderDynamicTool(token: "pp", title: AriaStrings.text("Pianissimo")),
        ScoreReaderDynamicTool(token: "ff", title: AriaStrings.text("Fortissimo")),
        ScoreReaderDynamicTool(token: "fff", title: AriaStrings.text("Fortississimo")),
        ScoreReaderDynamicTool(token: "fp", title: AriaStrings.text("Forte Piano")),
        ScoreReaderDynamicTool(token: "pf", title: AriaStrings.text("Piano Forte")),
        ScoreReaderDynamicTool(token: "sf", title: AriaStrings.text("Sforzando")),
        ScoreReaderDynamicTool(token: "sfz", title: AriaStrings.text("Sforzato")),
        ScoreReaderDynamicTool(token: "sff", title: AriaStrings.text("Sforzando Fortissimo")),
        ScoreReaderDynamicTool(token: "sffz", title: AriaStrings.text("Sforzando Fortissimo Z")),
        ScoreReaderDynamicTool(token: "sfp", title: AriaStrings.text("Sforzando Piano")),
        ScoreReaderDynamicTool(token: "rfz", title: AriaStrings.text("Rinforzando")),
        ScoreReaderDynamicTool(token: "rf", title: AriaStrings.text("Rinforzando Forte")),
        ScoreReaderDynamicTool(token: "fz", title: AriaStrings.text("Forzando"))
    ] }

    static var all: [ScoreReaderDynamicTool] { primary + additional }
}

struct ScoreReaderArticulationTool: Identifiable {
    let token: String
    let title: String
    let symbol: String
    /// A Bravura glyph drawn instead of `symbol` where a plain character can't show the mark.
    var musicGlyph: String? = nil

    var id: String { token }
}

enum ScoreReaderArticulationTools {
    private static var common: [ScoreReaderArticulationTool] { [
        ScoreReaderArticulationTool(token: "Accent", title: AriaStrings.text("Accent"), symbol: ">"),
        ScoreReaderArticulationTool(token: "Marcato", title: AriaStrings.text("Marcato"), symbol: "^"),
        ScoreReaderArticulationTool(token: "Tenuto", title: AriaStrings.text("Tenuto"), symbol: "-"),
        ScoreReaderArticulationTool(token: "Staccato", title: AriaStrings.text("Staccato"), symbol: ".")
    ] }

    /// Its own button, ahead of Articulations, as in MuseScore's separate Fermatas palette:
    /// it also goes on rests, which the note-only articulations don't.
    static var fermata: ScoreReaderArticulationTool { ScoreReaderArticulationTool(
        token: "Fermata", title: AriaStrings.text("Fermata"), symbol: "\u{E4C0}", musicGlyph: "\u{E4C0}"
    ) }

    private static var bowing: [ScoreReaderArticulationTool] { [
        ScoreReaderArticulationTool(token: "String Up", title: AriaStrings.text("String Up"), symbol: "∨"),
        ScoreReaderArticulationTool(token: "String Down", title: AriaStrings.text("String Down"), symbol: "П")
    ] }

    static func tools(supportsBowingArticulations: Bool) -> [ScoreReaderArticulationTool] {
        supportsBowingArticulations ? common + bowing : common
    }
}

struct ScoreReaderArticulationMenuButton: View {
    let isEnabled: Bool
    var supportsBowingArticulations = false
    let addExpressionAction: (String) -> Void

    var body: some View {
        Menu {
            ForEach(ScoreReaderArticulationTools.tools(supportsBowingArticulations: supportsBowingArticulations)) { articulation in
                Button {
                    addExpressionAction(articulation.token)
                } label: {
                    Text("\(articulation.symbol)  \(articulation.title)")
                }
            }
        } label: {
            VStack(spacing: 2) {
                Text(">")
                    .font(.system(size: 21, weight: .medium))
                    .frame(height: 22)
                Text(AriaStrings.text("Articulations"))
                    .font(.system(size: 9, weight: .medium))
                    .lineLimit(AriaStrings.text("Articulations").toolLabelLineLimit)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.66)
                    .frame(maxWidth: .infinity)
            }
            .foregroundStyle(AriaColor.ink.opacity(0.82))
            .frame(width: 68, height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
    }
}

struct ScoreReaderLineTool: Identifiable {
    let token: String
    let title: String
    let symbol: String

    var id: String { token }
}

enum ScoreReaderLineTools {
    static var primary: [ScoreReaderLineTool] { [
        ScoreReaderLineTool(token: "Slur", title: AriaStrings.text("Slur"), symbol: "⌒"),
        ScoreReaderLineTool(token: "Crescendo", title: AriaStrings.text("Crescendo"), symbol: "<"),
        ScoreReaderLineTool(token: "Decrescendo", title: AriaStrings.text("Decrescendo"), symbol: ">")
    ] }

    static var all: [ScoreReaderLineTool] { [
        ScoreReaderLineTool(token: "Pedal", title: AriaStrings.text("Pedal"), symbol: "Ped."),
        ScoreReaderLineTool(token: "8va", title: "8va", symbol: "8va"),
        ScoreReaderLineTool(token: "8vb", title: "8vb", symbol: "8vb")
    ] }
}

struct ScoreReaderLinesMenuButton: View {
    let isEnabled: Bool
    let addExpressionAction: (String) -> Void

    var body: some View {
        Menu {
            ForEach(ScoreReaderLineTools.all) { line in
                Button {
                    addExpressionAction(line.token)
                } label: {
                    Text("\(line.symbol)  \(line.title)")
                }
            }
        } label: {
            VStack(spacing: 2) {
                Text("8va")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(height: 22)
                Text(AriaStrings.text("Lines"))
                    .font(.system(size: 9, weight: .medium))
                    .lineLimit(AriaStrings.text("Lines").toolLabelLineLimit)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.72)
                    .frame(maxWidth: .infinity)
            }
            .foregroundStyle(AriaColor.ink.opacity(0.82))
            .frame(width: 68, height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
    }
}

enum ScoreReaderCompactKeyboardSections: Equatable {
    case all
    case durationOnly
    case optionsOnly
}

struct ScoreReaderKeyboardContextToolbar: View {
    let editingState: ScoreEditingState
    let pendingPitchClass: Int?
    let pendingAccidentalKind: ScoreAccidentalKind?
    let isBusy: Bool
    var isCompact = false
    var usesPortraitGrid = false
    var compactSections: ScoreReaderCompactKeyboardSections = .all
    let applyDurationAction: (ScoreNoteDuration) -> Void
    let toggleDotAction: () -> Void
    let toggleRestAction: () -> Void
    let deleteSelectionAction: () -> Void
    let toggleTieAction: () -> Void
    let addTupletAction: (Int) -> Void
    let stackedChordInputEnabled: Bool
    let toggleStackedChordInputAction: () -> Void
    let setPitchClassAction: (Int, Bool) -> Void
    let prepareAccidentalAction: (ScoreAccidentalKind) -> Void
    let changeAccidentalAction: (ScoreAccidentalKind) -> Void
    @Binding var preferFlats: Bool
    /// Shows the up arrow that opens the More Notes row.
    var moreNoteToolAction: ((ScoreReaderMoreNoteTool) -> Void)? = nil
    var setCurrentVoiceAction: ((Int) -> Void)? = nil
    /// Set on drum staves: the Add key takes the accidentals' place (they mean nothing there),
    /// and the Chord toggle is hidden because the Add key stacks drums instead.
    var drumAddMode: ScoreDrumAddMode? = nil
    var tapDrumAddAction: () -> Void = {}
    /// Stays open until the player closes it, across scores and launches.
    @AppStorage("Aria.NoteEntry.MoreNotesExpanded") var moreNotesExpanded = false

    /// Everything the toolbar shows, and everything its buttons decide with when tapped.
    private struct ReuseKey: Equatable {
        let isBusy: Bool
        let isCompact: Bool
        let usesPortraitGrid: Bool
        let compactSections: ScoreReaderCompactKeyboardSections
        let stackedChordInputEnabled: Bool
        let drumAddMode: ScoreDrumAddMode?
        let moreNotesExpanded: Bool
        let hasMoreNotes: Bool
        let hasVoiceMenu: Bool
        let noteInputEnabled: Bool
        let noteInputInsertsRests: Bool
        let currentVoice: Int
        let canDeleteSelection: Bool
        let selectionKind: ScoreSelectedElementKind?
        let canChangePitch: Bool
        let isTiedForward: Bool
        let selectedDuration: ScoreNoteDuration
        let selectedIsDotted: Bool
        let selectedIsDoubleDotted: Bool
        let selectedAccidental: ScoreAccidentalKind?
        let pendingPitchClass: Int?
    }

    private var reuseKey: ReuseKey {
        let selection = editingState.selection
        return ReuseKey(
            isBusy: isBusy,
            isCompact: isCompact,
            usesPortraitGrid: usesPortraitGrid,
            compactSections: compactSections,
            stackedChordInputEnabled: stackedChordInputEnabled,
            drumAddMode: drumAddMode,
            moreNotesExpanded: moreNotesExpanded,
            hasMoreNotes: moreNoteToolAction != nil,
            hasVoiceMenu: setCurrentVoiceAction != nil,
            noteInputEnabled: editingState.noteInputEnabled,
            noteInputInsertsRests: editingState.noteInputInsertsRests,
            currentVoice: editingState.currentVoice,
            canDeleteSelection: editingState.canDeleteSelection,
            selectionKind: selection?.kind,
            canChangePitch: selection?.canChangePitch == true,
            isTiedForward: selection?.isTiedForward == true,
            selectedDuration: selectedDuration,
            selectedIsDotted: selectedIsDotted,
            selectedIsDoubleDotted: selectedIsDoubleDotted,
            selectedAccidental: selectedAccidental,
            pendingPitchClass: pendingPitchClass
        )
    }

    var body: some View {
        // Android: a pitch edit hands the toolbar a new editing state that changes nothing it
        // shows; reuse it rather than rebuild every button on each edit (BUG-051).
        content.ariaAndroidReuse(reuseKey)
    }

    @ViewBuilder
    private var content: some View {
        if isCompact {
            if usesPortraitGrid {
                compactPortraitGridBody
            } else {
                compactBody
            }
        } else {
            regularBody
        }
    }

    private var regularBody: some View {
        VStack(spacing: 6) {
            if moreNotesExpanded, moreNoteToolAction != nil {
                regularScaledRow(moreNotesRow, minimumWidth: Self.moreNotesRowMinimumWidth)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            regularScaledRow(regularRow, minimumWidth: Self.regularRowMinimumWidth)
        }
    }

    @ViewBuilder
    private func regularScaledRow<Row: View>(_ row: Row, minimumWidth: CGFloat) -> some View {
        #if os(Android)
        // Skip's maxWidth frame doesn't shrink to the panel, so a row wider than the panel
        // (tablet portrait) ran off both edges. There the row is laid out at its narrowest
        // and scaled down to the panel's width, so every button shows without scrolling.
        GeometryReader { proxy in
            if proxy.size.width >= minimumWidth {
                regularRowCard(row, maxWidth: min(900, proxy.size.width - 20))
                    .frame(maxWidth: .infinity)
            } else {
                let scale = max(proxy.size.width, 1) / minimumWidth
                regularRowCard(row, maxWidth: nil)
                    .frame(width: minimumWidth, height: 72)
                    .scaleEffect(scale, anchor: .center)
                    .frame(width: proxy.size.width, height: 72)
            }
        }
        .frame(height: 72)
        #else
        regularRowCard(row, maxWidth: 900)
        #endif
    }

    /// Less common note tools, shown above the main row: shorter durations, double dot,
    /// beams, grace notes, ornaments, tremolo and double accidentals.
    var moreNotesItems: [ScoreReaderMoreNotesItem] {
        let rhythm = canUseRhythmTools
        let note = canAddToSelectedNote
        // Column by column over the main row below: 32nd and 64th over the eighth and 16th,
        // double dot over the dot.
        return [
            ScoreReaderMoreNotesItem(id: "beam", glyph: "\u{266B}", title: AriaStrings.text("Beam"), isEnabled: canChangeBeams,
                                     menu: ScoreReaderMoreNotesOption.beamModes),
            ScoreReaderMoreNotesItem(id: "trem", glyph: "\u{E222}", title: AriaStrings.text("Tremolo"), isEnabled: note,
                                     menu: ScoreReaderMoreNotesOption.tremolos, glyphOffset: -6),
            ScoreReaderMoreNotesItem(id: "acc", glyph: "\u{E560}", title: AriaStrings.text("Acciaccatura"), isEnabled: note,
                                     tool: .grace(.acciaccatura)),
            ScoreReaderMoreNotesItem(id: "app", glyph: "\u{E562}", title: AriaStrings.text("Appoggiatura"), isEnabled: note,
                                     tool: .grace(.appoggiatura)),
            ScoreReaderMoreNotesItem(id: "32", glyph: ScoreNoteDuration.thirtySecond.bravuraTextGlyph, title: AriaStrings.text("32nd"),
                                     isSelected: selectedDuration == .thirtySecond, isEnabled: rhythm,
                                     tool: .duration(.thirtySecond)),
            ScoreReaderMoreNotesItem(id: "64", glyph: ScoreNoteDuration.sixtyFourth.bravuraTextGlyph, title: AriaStrings.text("64th"),
                                     isSelected: selectedDuration == .sixtyFourth, isEnabled: rhythm,
                                     tool: .duration(.sixtyFourth)),
            ScoreReaderMoreNotesItem(id: "dd", glyph: "\u{1D15F}..", title: AriaStrings.text("Double Dot"),
                                     isSelected: selectedIsDoubleDotted, isEnabled: rhythm, tool: .doubleDot),
            ScoreReaderMoreNotesItem(id: "tr", glyph: "\u{E566}", title: AriaStrings.text("Trill"), isEnabled: note, tool: .ornament("trill")),
            ScoreReaderMoreNotesItem(id: "mor", glyph: "\u{E56C}", title: AriaStrings.text("Mordent"), isEnabled: note,
                                     tool: .ornament("mordent")),
            ScoreReaderMoreNotesItem(id: "turn", glyph: "\u{E567}", title: AriaStrings.text("Turn"), isEnabled: note, tool: .ornament("turn")),
            ScoreReaderMoreNotesItem(id: "arp", glyph: "\u{E63C}", title: AriaStrings.text("Arpeggio"), isEnabled: note,
                                     tool: .ornament("arpeggio"), glyphScale: 0.8),
            ScoreReaderMoreNotesItem(id: "bb", glyph: "\u{E264}", title: AriaStrings.text("Double Flat"), isEnabled: canChangeDoubleAccidental,
                                     tool: .doubleAccidental(sharp: false), glyphScale: 1.1, glyphOffset: 6),
            ScoreReaderMoreNotesItem(id: "x", glyph: "\u{E263}", title: AriaStrings.text("Double Sharp"), isEnabled: canChangeDoubleAccidental,
                                     tool: .doubleAccidental(sharp: true), glyphScale: 1.6, glyphOffset: 3)
        ]
    }

    private var moreNotesRow: some View {
        let items = moreNotesItems
        return HStack(spacing: 0) {
            ForEach(items) { item in
                ScoreReaderMoreNotesButton(item: item, action: performMoreNotesTool)
                    .frame(minWidth: 0, maxWidth: .infinity)

                if item.id != items.last?.id {
                    ScoreReaderContextDivider()
                }
            }

            // An empty column over the main row's arrow keeps the two rows' columns in line.
            ScoreReaderContextDivider()
                .hidden()
            Color.clear
                .frame(minWidth: 0, maxWidth: .infinity, maxHeight: 1)
                .accessibilityHidden(true)
        }
    }

    /// Phones: the same tools as a strip that scrolls sideways.
    private var compactMoreNotesStrip: some View {
        MobileHintingHorizontalScrollView(hintHeight: 52) {
            HStack(spacing: 2) {
                if let setCurrentVoiceAction {
                    compactVoiceMenu(action: setCurrentVoiceAction)
                }
                ForEach(moreNotesItems) { item in
                    ScoreReaderMoreNotesButton(item: item, isCompact: true, action: performMoreNotesTool)
                }
            }
            .padding(.horizontal, 2)
            .background(AriaColor.panel.opacity(0.66), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(AriaColor.ink.opacity(0.08), lineWidth: 0.6)
                    .allowsHitTesting(false)
            }
        }
    }

    private func compactVoiceMenu(action: @escaping (Int) -> Void) -> some View {
        Menu {
            ForEach(0..<4, id: \.self) { voice in
                Button {
                    action(voice)
                } label: {
                    if voice == editingState.currentVoice {
                        Label(AriaStrings.text("Voice {0}", String(describing: voice + 1)), systemImage: "checkmark")
                    } else {
                        Text(AriaStrings.text("Voice {0}", String(describing: voice + 1)))
                    }
                }
                .accessibilityIdentifier("note-entry-voice-\(voice + 1)")
            }
        } label: {
            VStack(spacing: 2) {
                Text(AriaStrings.text("V{0}", String(describing: editingState.currentVoice + 1)))
                    .font(.system(size: 17, weight: .semibold))
                    .monospacedDigit()
                    .frame(width: 28, height: 24)
                    .overlay(alignment: .trailing) {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 7, weight: .medium))
                            .foregroundStyle(AriaColor.ink.opacity(0.45))
                            .frame(width: 7, height: 10)
                            .offset(x: 10)
                            .allowsHitTesting(false)
                    }
                Text(AriaStrings.text("Voice"))
                    .font(.system(size: 8, weight: .medium))
            }
            .foregroundStyle(AriaColor.ink.opacity(0.82))
            .frame(width: 60, height: 50)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .disabled(!canUseRhythmTools)
        .opacity(canUseRhythmTools ? 1 : 0.42)
        .accessibilityIdentifier("note-entry-voice-picker")
        .accessibilityLabel(AriaStrings.text("Voice {0}", String(describing: editingState.currentVoice + 1)))
        .accessibilityHint(AriaStrings.text("Choose the voice for note entry"))
    }

    private func performMoreNotesTool(_ tool: ScoreReaderMoreNoteTool) {
        moreNoteToolAction?(tool)
    }

    private var moreNotesToggle: some View {
        ScoreReaderPaletteButton(
            systemImage: moreNotesExpanded ? "chevron.down" : "chevron.up",
            isSelected: false,
            isEnabled: true,
            action: toggleMoreNotes
        )
        .accessibilityLabel(moreNotesExpanded ? AriaStrings.text("Hide more note options") : AriaStrings.text("More note options"))
    }

    private func toggleMoreNotes() {
        withAnimation(.easeInOut(duration: 0.2)) {
            moreNotesExpanded.toggle()
        }
    }

    /// Both iPad/tablet rows are 14 equal columns, so each More Notes tool sits over its main-row
    /// partner. Titled buttons are this wide; icon buttons stay 38.
    static let columnButtonWidth: CGFloat = 52
    /// 14 columns, 13 dividers (5) and the card's padding.
    private static let regularRowMinimumWidth: CGFloat = 14 * columnButtonWidth + 13 * 5 + 20
    private static let moreNotesRowMinimumWidth: CGFloat = regularRowMinimumWidth

    private func regularRowCard<Row: View>(_ row: Row, maxWidth: CGFloat?) -> some View {
        row
            .frame(maxWidth: maxWidth, minHeight: 58)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(AriaColor.panel.opacity(0.86), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(AriaColor.ink.opacity(0.09), lineWidth: 0.7)
            }
    }

    private var regularRow: some View {
        HStack(spacing: 0) {
            if drumAddMode == nil {
                ScoreReaderPaletteButton(
                    stackedChordIcon: true,
                    isSelected: stackedChordInputEnabled,
                    isEnabled: canUseStackedChordInput,
                    action: toggleStackedChordInputAction,
                    androidReuseInputs: ScoreReaderPaletteButton.fixedAction
                )
                .frame(minWidth: 0, maxWidth: .infinity)

                ScoreReaderContextDivider()
            }

            ForEach(ScoreNoteDuration.toolbarDurations) { duration in
                ScoreReaderPaletteButton(
                    duration: duration,
                    isSelected: selectedDuration == duration,
                    isEnabled: canUseRhythmTools,
                    action: { applyDurationAction(duration) },
                    androidReuseInputs: ScoreReaderPaletteButton.fixedAction
                )
                .frame(minWidth: 0, maxWidth: .infinity)

                if duration != ScoreNoteDuration.toolbarDurations.last {
                    ScoreReaderContextDivider()
                }
            }

            ScoreReaderContextDivider()

            ScoreReaderPaletteButton(
                textSymbol: "\u{1D15F}.",
                title: AriaStrings.text("Dot"),
                usesMusicFont: true,
                titledWidth: Self.columnButtonWidth,
                isSelected: selectedIsDotted,
                isEnabled: canUseRhythmTools,
                action: toggleDotAction,
                androidReuseInputs: ScoreReaderPaletteButton.fixedAction
            )
            .frame(minWidth: 0, maxWidth: .infinity)

            ScoreReaderContextDivider()

            ScoreReaderPaletteButton(
                textSymbol: "\u{1D13D}",
                title: AriaStrings.text("Rest"),
                usesMusicFont: true,
                glyphBaselineOffset: 7,
                titledWidth: Self.columnButtonWidth,
                isSelected: selectedIsRest,
                isEnabled: canUseRhythmTools,
                action: toggleRestAction,
                androidReuseInputs: ScoreReaderPaletteButton.fixedAction
            )
            .frame(minWidth: 0, maxWidth: .infinity)

            ScoreReaderContextDivider()

            ScoreReaderPaletteButton(
                textSymbol: "⌒",
                title: AriaStrings.text("Tie"),
                titledWidth: Self.columnButtonWidth,
                isSelected: editingState.selection?.isTiedForward == true,
                isEnabled: editingState.selection?.kind == .note && !isBusy,
                action: toggleTieAction,
                androidReuseInputs: ScoreReaderPaletteButton.fixedAction
            )
            .frame(minWidth: 0, maxWidth: .infinity)

            ScoreReaderContextDivider()

            ScoreReaderTupletMenuButton(
                width: Self.columnButtonWidth,
                isEnabled: canUseRhythmTools,
                action: addTupletAction
            )
            .frame(minWidth: 0, maxWidth: .infinity)

            ScoreReaderContextDivider()

            if let drumAddMode {
                // Wider than one column so "Add to beat" fits; it has the three accidentals' room.
                ScoreReaderDrumAddKey(mode: drumAddMode, style: .column, height: 44, action: tapDrumAddAction)
                    .frame(minWidth: 76, maxWidth: .infinity)
            } else {
                accidentalButton(.flat)
                ScoreReaderContextDivider()
                accidentalButton(.natural)
                ScoreReaderContextDivider()
                accidentalButton(.sharp)
            }

            if moreNoteToolAction != nil {
                ScoreReaderContextDivider()
                moreNotesToggle
                    .frame(minWidth: 0, maxWidth: .infinity)
            }
        }
    }

    private var compactBody: some View {
        VStack(alignment: .leading, spacing: 8) {
            if moreNotesExpanded, moreNoteToolAction != nil, compactSections != .optionsOnly {
                compactSectionTitle(AriaStrings.text("More Notes"))
                    .padding(.leading, 4)
                compactMoreNotesStrip
            }

            if compactSections != .optionsOnly {
                compactSectionTitle(AriaStrings.text("Duration"))
                    .padding(.leading, 4)

                MobileHintingHorizontalScrollView(hintHeight: 46) {
                    HStack(spacing: 0) {
                        ForEach(ScoreNoteDuration.toolbarDurations) { duration in
                            ScoreReaderCompactPaletteButton(
                                duration: duration,
                                width: 60,
                                isSelected: selectedDuration == duration,
                                isEnabled: canUseRhythmTools,
                                action: { applyDurationAction(duration) }
                            )
                            .accessibilityLabel(duration.noteEntryTitle)

                            ScoreReaderCompactGroupedDivider()
                        }

                        ScoreReaderCompactPaletteButton(
                            textSymbol: "·",
                            width: 60,
                            isSelected: selectedIsDotted,
                            isEnabled: canUseRhythmTools,
                            action: toggleDotAction
                        )
                        .accessibilityLabel(selectedIsDotted ? AriaStrings.text("Remove dot") : AriaStrings.text("Add dot"))

                        ScoreReaderCompactGroupedDivider()

                        ScoreReaderCompactTupletMenuButton(
                            width: 60,
                            isEnabled: canUseRhythmTools,
                            action: addTupletAction
                        )
                    }
                    .padding(.horizontal, 1)
                    .background(AriaColor.panel.opacity(0.66), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(AriaColor.ink.opacity(0.08), lineWidth: 0.6)
                            .allowsHitTesting(false)
                    }
                }
            }

            if compactSections != .durationOnly {
                compactSectionTitle(drumAddMode == nil ? AriaStrings.text("Accidentals & Options") : AriaStrings.text("Options"))
                    .padding(.top, compactSections == .all ? 2 : 0)
                    .padding(.leading, 4)

                HStack(spacing: 10) {
                    if let drumAddMode {
                        ScoreReaderDrumAddKey(mode: drumAddMode, action: tapDrumAddAction)
                            .frame(width: 150)
                    } else {
                        ScoreReaderCompactControlGroup {
                            compactGroupedAccidentalButton(.sharp)
                            ScoreReaderCompactGroupedDivider()
                            compactGroupedAccidentalButton(.flat)
                            ScoreReaderCompactGroupedDivider()
                            compactGroupedAccidentalButton(.natural)
                        }
                    }

                    ScoreReaderCompactControlGroup {
                        ScoreReaderCompactGroupedPaletteButton(
                            textSymbol: "\u{1D13D}",
                            usesMusicFont: true,
                            glyphBaselineOffset: 10,
                            isSelected: selectedIsRest,
                            isEnabled: canUseRhythmTools,
                            accessibilityLabel: selectedIsRest ? AriaStrings.text("Note entry") : AriaStrings.text("Rest entry"),
                            action: toggleRestAction
                        )
                        ScoreReaderCompactGroupedDivider()
                        ScoreReaderCompactGroupedPaletteButton(
                            systemImage: "trash",
                            isSelected: false,
                            isEnabled: editingState.canDeleteSelection && !isBusy,
                            accessibilityLabel: AriaStrings.text("Delete selection"),
                            action: deleteSelectionAction
                        )
                        ScoreReaderCompactGroupedDivider()
                        ScoreReaderCompactGroupedPaletteButton(
                            textSymbol: "⌒",
                            isSelected: editingState.selection?.isTiedForward == true,
                            isEnabled: editingState.selection?.kind == .note && !isBusy,
                            accessibilityLabel: AriaStrings.text("Tie"),
                            action: toggleTieAction
                        )
                        if drumAddMode == nil {
                            ScoreReaderCompactGroupedDivider()
                            ScoreReaderCompactGroupedPaletteButton(
                                stackedChordIcon: true,
                                isSelected: stackedChordInputEnabled,
                                isEnabled: canUseStackedChordInput,
                                accessibilityLabel: stackedChordInputEnabled ? AriaStrings.text("Single note entry") : AriaStrings.text("Build chord"),
                                action: toggleStackedChordInputAction
                            )
                        }
                    }

                    if moreNoteToolAction != nil {
                        ScoreReaderCompactControlGroup {
                            ScoreReaderCompactGroupedPaletteButton(
                                systemImage: moreNotesExpanded ? "chevron.down" : "chevron.up",
                                isSelected: moreNotesExpanded,
                                isEnabled: true,
                                accessibilityLabel: moreNotesExpanded ? AriaStrings.text("Hide more note options") : AriaStrings.text("More note options"),
                                action: toggleMoreNotes
                            )
                        }
                    }
                }
                .padding(.horizontal, 2)
            }
        }
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var compactPortraitGridBody: some View {
        VStack(spacing: 4) {
            if moreNotesExpanded, moreNoteToolAction != nil {
                compactMoreNotesStrip
            }

            HStack(spacing: 4) {
                ForEach(ScoreNoteDuration.toolbarDurations) { duration in
                    ScoreReaderCompactGridPaletteButton(
                        duration: duration,
                        isSelected: selectedDuration == duration,
                        isEnabled: canUseRhythmTools,
                        accessibilityLabel: duration.noteEntryTitle,
                        action: { applyDurationAction(duration) }
                    )
                }

                ScoreReaderCompactGridPaletteButton(
                    textSymbol: "·",
                    isSelected: selectedIsDotted,
                    isEnabled: canUseRhythmTools,
                    accessibilityLabel: selectedIsDotted ? AriaStrings.text("Remove dot") : AriaStrings.text("Add dot"),
                    action: toggleDotAction
                )

                if moreNoteToolAction != nil {
                    // Top row: the More Notes strip opens right above it.
                    ScoreReaderCompactGridPaletteButton(
                        systemImage: moreNotesExpanded ? "chevron.down" : "chevron.up",
                        isSelected: moreNotesExpanded,
                        isEnabled: true,
                        accessibilityLabel: moreNotesExpanded ? AriaStrings.text("Hide more note options") : AriaStrings.text("More note options"),
                        action: toggleMoreNotes
                    )
                } else {
                    ScoreReaderCompactGridTupletMenuButton(
                        isEnabled: canUseRhythmTools,
                        action: addTupletAction
                    )
                }
            }

            if let drumAddMode {
                // Drum staves: the Add key spans four slots at the right end, next to the drum
                // pad's thumb side; tie, rest, tuplet and delete keep their slots on the left.
                GeometryReader { geometry in
                    let spacing: CGFloat = 4
                    let trailingCount: CGFloat = moreNoteToolAction != nil ? 4 : 3
                    let slot = (geometry.size.width - spacing * (3 + trailingCount)) / (4 + trailingCount)
                    HStack(spacing: spacing) {
                        HStack(spacing: spacing) {
                            compactGridTrailingButtons
                        }
                        .frame(width: slot * trailingCount + spacing * (trailingCount - 1))
                        ScoreReaderDrumAddKey(mode: drumAddMode, action: tapDrumAddAction)
                            .frame(width: slot * 4 + spacing * 3)
                    }
                }
                .frame(height: 46)
            } else {
                HStack(spacing: 4) {
                    compactGridAccidentalButton(.sharp)
                    compactGridAccidentalButton(.flat)
                    compactGridAccidentalButton(.natural)

                    ScoreReaderCompactGridPaletteButton(
                        stackedChordIcon: true,
                        isSelected: stackedChordInputEnabled,
                        isEnabled: canUseStackedChordInput,
                        accessibilityLabel: stackedChordInputEnabled ? AriaStrings.text("Single note entry") : AriaStrings.text("Build chord"),
                        action: toggleStackedChordInputAction
                    )

                    compactGridTrailingButtons
                }
            }
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity)
    }

    /// Tie, rest, tuplet and delete: the end of the portrait grid's second row.
    @ViewBuilder
    private var compactGridTrailingButtons: some View {
        ScoreReaderCompactGridPaletteButton(
            textSymbol: "⌒",
            isSelected: editingState.selection?.isTiedForward == true,
            isEnabled: editingState.selection?.kind == .note && !isBusy,
            accessibilityLabel: AriaStrings.text("Tie"),
            action: toggleTieAction
        )

        ScoreReaderCompactGridPaletteButton(
            textSymbol: "\u{1D13D}",
            usesMusicFont: true,
            glyphBaselineOffset: 10,
            musicFontSize: 26,
            glyphVerticalOffset: -3,
            isSelected: selectedIsRest,
            isEnabled: canUseRhythmTools,
            accessibilityLabel: selectedIsRest ? AriaStrings.text("Note entry") : AriaStrings.text("Rest entry"),
            action: toggleRestAction
        )

        if moreNoteToolAction != nil {
            ScoreReaderCompactGridTupletMenuButton(
                isEnabled: canUseRhythmTools,
                action: addTupletAction
            )
        }

        ScoreReaderCompactGridPaletteButton(
            systemImage: "trash",
            isSelected: false,
            isEnabled: editingState.canDeleteSelection && !isBusy,
            accessibilityLabel: AriaStrings.text("Delete selection"),
            action: deleteSelectionAction
        )
    }

    private func compactSectionTitle(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .tracking(0.7)
            .foregroundStyle(AriaColor.ink.opacity(0.42))
    }

    private func compactGroupedAccidentalButton(_ accidentalKind: ScoreAccidentalKind) -> some View {
        ScoreReaderCompactGroupedPaletteButton(
            textSymbol: symbol(for: accidentalKind),
            isSelected: selectedAccidental == accidentalKind,
            isEnabled: canEditPitch,
            accessibilityLabel: title(for: accidentalKind),
            action: { applyAccidental(accidentalKind) }
        )
    }

    private func compactGridAccidentalButton(_ accidentalKind: ScoreAccidentalKind) -> some View {
        ScoreReaderCompactGridPaletteButton(
            textSymbol: symbol(for: accidentalKind),
            isSelected: selectedAccidental == accidentalKind,
            isEnabled: canEditPitch,
            accessibilityLabel: title(for: accidentalKind),
            action: { applyAccidental(accidentalKind) }
        )
    }

    private func accidentalButton(_ accidentalKind: ScoreAccidentalKind) -> some View {
        ScoreReaderPaletteButton(
            textSymbol: symbol(for: accidentalKind),
            title: title(for: accidentalKind),
            titledWidth: Self.columnButtonWidth,
            isSelected: selectedAccidental == accidentalKind,
            isEnabled: canEditPitch,
            action: { applyAccidental(accidentalKind) },
            androidReuseInputs: AnyHashable(ScoreReaderAccidentalActionInputs(
                noteInputEnabled: editingState.noteInputEnabled,
                canChangePitch: editingState.selection?.canChangePitch == true,
                pendingPitchClass: pendingPitchClass))
        )
        .frame(minWidth: 0, maxWidth: .infinity)
    }

    private func compactAccidentalButton(_ accidentalKind: ScoreAccidentalKind) -> some View {
        ScoreReaderCompactPaletteButton(
            textSymbol: symbol(for: accidentalKind),
            isSelected: selectedAccidental == accidentalKind,
            isEnabled: canEditPitch,
            action: { applyAccidental(accidentalKind) }
        )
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

    private var canUseStackedChordInput: Bool {
        (
            editingState.noteInputEnabled
            || editingState.selection?.kind == .note
            || editingState.selection?.kind == .rest
            || editingState.selection?.kind == .measure
        ) && !editingState.noteInputInsertsRests && !isBusy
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

    private var selectedIsDoubleDotted: Bool {
        editingState.noteInputEnabled
            ? editingState.noteInputIsDoubleDotted
            : editingState.selection?.isDoubleDotted == true
    }

    /// Grace notes and ornaments attach to a selected note.
    private var canAddToSelectedNote: Bool {
        editingState.selection?.kind == .note && !isBusy
    }

    /// Beam modes apply to notes and rests, not to a selected slur or text.
    private var canChangeBeams: Bool {
        let kind = editingState.selection?.kind
        return (editingState.noteInputEnabled || kind == .note || kind == .rest || kind == .measure) && !isBusy
    }

    /// Double accidentals change the selected note, or in note input the note just entered.
    private var canChangeDoubleAccidental: Bool {
        (editingState.selection?.canChangePitch == true || editingState.noteInputEnabled) && !isBusy
    }

    private var selectedAccidental: ScoreAccidentalKind? {
        editingState.noteInputEnabled
            ? pendingAccidentalKind
            : editingState.selection?.accidentalKind
    }

    #if os(Android)
    /// What this toolbar shows, in the order AriaNotePanel.kt and AriaTabletPanel.kt read it.
    var kotlinFlags: [Bool] {
        [canUseRhythmTools, selectedIsDotted, canEditPitch, stackedChordInputEnabled, canUseStackedChordInput,
         editingState.selection?.isTiedForward == true, canAddToSelectedNote, selectedIsRest,
         editingState.canDeleteSelection && !isBusy, canChangeBeams, canChangeDoubleAccidental, selectedIsDoubleDotted]
    }

    var kotlinChoices: [String] {
        let accidental: String
        switch selectedAccidental {
        case .sharp: accidental = "sharp"
        case .flat: accidental = "flat"
        case .natural: accidental = "natural"
        case nil: accidental = ""
        }
        return ["\(selectedDuration.rawValue)", accidental, "\(editingState.currentVoice)"]
    }

    /// The names and signs AriaTabletPanel.kt shows, in its note tools and the strip beside the page.
    static func kotlinTabletLabels(more: [ScoreReaderMoreNotesItem] = []) -> String {
        var lines = [["S"] + ["Dot", "Rest", "Tie", "Tuplet", "Flat", "Natural", "Sharp", "More note options",
                              "Hide more note options", "Build chord"].map { AriaStrings.text($0) }]
        lines += ScoreNoteDuration.toolbarDurations.map { ["D", "\($0.rawValue)", $0.bravuraTextGlyph, $0.noteEntryTitle] }
        lines += ScoreReaderTupletPreset.allCases.map { ["T", "\($0.count)", $0.title] }
        lines += more.map { item in
            ["M", item.id, item.glyph, item.title, "\(CGFloat(item.glyph.count > 1 ? 21 : 25) * item.glyphScale)", "\(item.glyphOffset)"]
                + item.menu.flatMap { [$0.key, $0.title] }
        }
        return lines.map { $0.joined(separator: "\t") }.joined(separator: "\n")
    }
    #endif

    func applyAccidental(_ accidentalKind: ScoreAccidentalKind) {
        switch accidentalKind {
        case .flat:
            preferFlats = true
        case .sharp, .natural:
            preferFlats = false
        }

        if editingState.noteInputEnabled {
            prepareAccidentalAction(accidentalKind)
        } else if editingState.selection?.canChangePitch == true {
            changeAccidentalAction(accidentalKind)
        } else if let pitchClass = preparedPitchClass(for: accidentalKind) {
            setPitchClassAction(pitchClass, preferFlats)
        }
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

    private func symbol(for accidentalKind: ScoreAccidentalKind) -> String {
        switch accidentalKind {
        case .flat:
            return "♭"
        case .natural:
            return "♮"
        case .sharp:
            return "♯"
        }
    }

    private func title(for accidentalKind: ScoreAccidentalKind) -> String {
        switch accidentalKind {
        case .flat:
            return AriaStrings.text("Flat")
        case .natural:
            return AriaStrings.text("Natural")
        case .sharp:
            return AriaStrings.text("Sharp")
        }
    }
}

enum ScoreReaderMoreNoteTool: Equatable {
    case duration(ScoreNoteDuration)
    case doubleDot
    case grace(ScoreGraceNoteKind)
    /// An engine expression key: an ornament, "arpeggio", a "beam…" mode or a "tremolo…".
    case ornament(String)
    case doubleAccidental(sharp: Bool)
}

struct ScoreReaderMoreNotesOption: Identifiable {
    let title: String
    /// An engine expression key.
    let key: String

    var id: String { key }

    /// Desktop's beam modes for the selected notes.
    static var beamModes: [ScoreReaderMoreNotesOption] { [
        ScoreReaderMoreNotesOption(title: AriaStrings.text("Auto"), key: "beamauto"),
        ScoreReaderMoreNotesOption(title: AriaStrings.text("Break Beam"), key: "beambreak"),
        ScoreReaderMoreNotesOption(title: AriaStrings.text("Join Beams"), key: "beamjoin"),
        ScoreReaderMoreNotesOption(title: AriaStrings.text("No Beam"), key: "beamnone")
    ] }

    /// Single-note tremolos; choosing the one already on the note removes it.
    static var tremolos: [ScoreReaderMoreNotesOption] { [
        ScoreReaderMoreNotesOption(title: AriaStrings.text("1 Slash"), key: "tremolo1"),
        ScoreReaderMoreNotesOption(title: AriaStrings.text("2 Slashes"), key: "tremolo2"),
        ScoreReaderMoreNotesOption(title: AriaStrings.text("3 Slashes"), key: "tremolo3")
    ] }
}

/// One tool in the More Notes row: a button, or a menu of engine keys when `menu` isn't empty.
struct ScoreReaderMoreNotesItem: Identifiable {
    let id: String
    let glyph: String
    let title: String
    var isSelected = false
    let isEnabled: Bool
    var tool: ScoreReaderMoreNoteTool? = nil
    var menu: [ScoreReaderMoreNotesOption] = []
    /// Bravura glyphs sit at different heights and sizes; these even them out in the button.
    var glyphScale: CGFloat = 1
    var glyphOffset: CGFloat = 0
}

struct ScoreReaderMoreNotesButton: View {
    let item: ScoreReaderMoreNotesItem
    var isCompact = false
    let action: (ScoreReaderMoreNoteTool) -> Void

    var body: some View {
        if item.menu.isEmpty {
            Button {
                if let tool = item.tool {
                    action(tool)
                }
            } label: {
                label
            }
            .buttonStyle(.plain)
            .disabled(!item.isEnabled)
            .opacity(item.isEnabled ? 1 : 0.42)
            .accessibilityLabel(item.title)
        } else {
            Menu {
                ForEach(item.menu) { option in
                    Button(option.title) {
                        action(.ornament(option.key))
                    }
                }
            } label: {
                label
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .disabled(!item.isEnabled)
            .opacity(item.isEnabled ? 1 : 0.42)
            .accessibilityLabel(item.title)
        }
    }

    private var label: some View {
        VStack(spacing: 2) {
            Text(item.glyph)
                .font(MusicNotationFont.font(size: (isCompact ? 21 : (item.glyph.count > 1 ? 21 : 25)) * item.glyphScale))
                .naturalSizeOnAndroid()
                .offset(y: item.glyphOffset)
                .frame(height: isCompact ? 24 : 22)

            Text(item.title)
                .font(.system(size: isCompact ? 8 : 9, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
        }
        .foregroundStyle(item.isSelected ? Color.white : AriaColor.ink.opacity(0.82))
        .frame(width: isCompact ? 60 : ScoreReaderKeyboardContextToolbar.columnButtonWidth, height: isCompact ? 50 : 48)
        .background(
            item.isSelected ? Color(red: 0.12, green: 0.45, blue: 0.95) : Color.clear,
            in: RoundedRectangle(cornerRadius: 6, style: .continuous)
        )
        .contentShape(Rectangle())
    }
}

struct ScoreReaderContextDivider: View {
    var body: some View {
        Rectangle()
            .fill(AriaColor.ink.opacity(0.08))
            .frame(width: 1, height: 38)
            .padding(.horizontal, 2)
    }
}

struct ScoreReaderTupletMenuButton: View {
    var width: CGFloat = 68
    let isEnabled: Bool
    let action: (Int) -> Void

    var body: some View {
        Menu {
            ForEach(ScoreReaderTupletPreset.allCases) { preset in
                Button(preset.title) {
                    action(preset.count)
                }
            }
        } label: {
            VStack(spacing: 2) {
                Text("3")
                    .font(.system(size: 20, weight: .semibold))
                    .frame(height: 22)

                Text(AriaStrings.text("Tuplet"))
                    .font(.system(size: 9, weight: .medium))
                    .lineLimit(AriaStrings.text("Tuplet").toolLabelLineLimit)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.72)
                    .frame(maxWidth: .infinity)
            }
            .foregroundStyle(AriaColor.ink.opacity(0.82))
            .frame(width: width, height: 48)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
        .accessibilityLabel(AriaStrings.text("Tuplet"))
    }
}

struct ScoreReaderCompactPaletteButton: View {
    var duration: ScoreNoteDuration? = nil
    var textSymbol: String? = nil
    var stackedChordIcon = false
    var usesMusicFont = false
    var width: CGFloat = 46
    let isSelected: Bool
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if let duration {
                    Text(duration.bravuraTextGlyph)
                        .font(MusicNotationFont.font(size: 23))
                } else if stackedChordIcon {
                    Image("ScoreReaderStackedChord")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 25, height: 25)
                } else if let textSymbol {
                    #if os(Android)
                    if AndroidAccidentalGlyph.isAccidental(textSymbol) {
                        AndroidAccidentalGlyph(symbol: textSymbol, size: 26)
                    } else {
                        Text(textSymbol)
                            .font(usesMusicFont ? MusicNotationFont.font(size: 23) : .system(size: 22, weight: .semibold))
                    }
                    #else
                    Text(textSymbol)
                        .font(usesMusicFont ? MusicNotationFont.font(size: 23) : .system(size: 22, weight: .semibold))
                    #endif
                }
            }
            .foregroundStyle(isSelected ? Color(red: 0.0, green: 0.48, blue: 1.0) : AriaColor.ink.opacity(0.82))
            .frame(width: width, height: 46)
            .background(
                isSelected ? AriaColor.dynamic(light: Color(red: 0.86, green: 0.93, blue: 1.0), dark: Color(red: 0.13, green: 0.24, blue: 0.40)) : Color.clear,
                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
    }
}

struct ScoreReaderCompactControlGroup<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 0) {
            content
        }
        .frame(maxWidth: .infinity)
        .background(AriaColor.panel.opacity(0.66), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(AriaColor.ink.opacity(0.08), lineWidth: 0.6)
                .allowsHitTesting(false)
        }
    }
}

struct ScoreReaderCompactGroupedDivider: View {
    var body: some View {
        Rectangle()
            .fill(AriaColor.ink.opacity(0.07))
            .frame(width: 0.5, height: 34)
    }
}

struct ScoreReaderCompactGroupedPaletteButton: View {
    var duration: ScoreNoteDuration? = nil
    var textSymbol: String? = nil
    var systemImage: String? = nil
    var stackedChordIcon = false
    var usesMusicFont = false
    var glyphBaselineOffset: CGFloat = 0
    let isSelected: Bool
    let isEnabled: Bool
    let accessibilityLabel: String
    let action: () -> Void

    /// Everything the button's look depends on (its action is a fixed method of the reader).
    private struct LookKey: Equatable {
        let duration: ScoreNoteDuration?
        let textSymbol: String?
        let systemImage: String?
        let stackedChordIcon: Bool
        let usesMusicFont: Bool
        let glyphBaselineOffset: CGFloat
        let isSelected: Bool
        let isEnabled: Bool
        let accessibilityLabel: String
    }

    var body: some View {
        // Android: skip rebuilding the buttons that didn't change on each note.
        content.ariaAndroidReuse(LookKey(
            duration: duration, textSymbol: textSymbol, systemImage: systemImage,
            stackedChordIcon: stackedChordIcon, usesMusicFont: usesMusicFont,
            glyphBaselineOffset: glyphBaselineOffset, isSelected: isSelected,
            isEnabled: isEnabled, accessibilityLabel: accessibilityLabel))
    }

    private var content: some View {
        Button(action: action) {
            Group {
                if let duration {
                    Text(duration.bravuraTextGlyph)
                        .font(MusicNotationFont.font(size: 24))
                } else if stackedChordIcon {
                    Image("ScoreReaderStackedChord")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 25, height: 25)
                } else if let textSymbol {
                    Text(textSymbol)
                        .font(usesMusicFont ? MusicNotationFont.font(size: 23) : .system(size: 22, weight: .semibold))
                        .baselineOffset(glyphBaselineOffset)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 19, weight: .semibold))
                }
            }
            .foregroundStyle(isSelected ? Color(red: 0.0, green: 0.48, blue: 1.0) : AriaColor.ink.opacity(0.82))
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(
                isSelected ? AriaColor.dynamic(light: Color(red: 0.86, green: 0.93, blue: 1.0), dark: Color(red: 0.13, green: 0.24, blue: 0.40)) : Color.clear,
                in: RoundedRectangle(cornerRadius: 9, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
        .accessibilityLabel(accessibilityLabel)
    }
}

struct ScoreReaderCompactGridPaletteButton: View {
    var duration: ScoreNoteDuration? = nil
    var textSymbol: String? = nil
    var systemImage: String? = nil
    var stackedChordIcon = false
    var usesMusicFont = false
    var glyphBaselineOffset: CGFloat = 0
    var musicFontSize: CGFloat = 24
    var glyphVerticalOffset: CGFloat = 0
    let isSelected: Bool
    let isEnabled: Bool
    let accessibilityLabel: String
    let action: () -> Void

    /// Everything the button's look depends on (its action is a fixed method of the reader).
    private struct LookKey: Equatable {
        let duration: ScoreNoteDuration?
        let textSymbol: String?
        let systemImage: String?
        let stackedChordIcon: Bool
        let usesMusicFont: Bool
        let glyphBaselineOffset: CGFloat
        let musicFontSize: CGFloat
        let glyphVerticalOffset: CGFloat
        let isSelected: Bool
        let isEnabled: Bool
        let accessibilityLabel: String
    }

    var body: some View {
        // Android: the note-entry grid re-runs on every note; skip rebuilding the buttons
        // that didn't change (the palette was about 16% of the main thread on a Galaxy A35).
        content.ariaAndroidReuse(LookKey(
            duration: duration, textSymbol: textSymbol, systemImage: systemImage,
            stackedChordIcon: stackedChordIcon, usesMusicFont: usesMusicFont,
            glyphBaselineOffset: glyphBaselineOffset, musicFontSize: musicFontSize,
            glyphVerticalOffset: glyphVerticalOffset, isSelected: isSelected,
            isEnabled: isEnabled, accessibilityLabel: accessibilityLabel))
    }

    private var content: some View {
        Button(action: action) {
            Group {
                if let duration {
                    Text(duration.bravuraTextGlyph)
                        .font(MusicNotationFont.font(size: 25))
                } else if stackedChordIcon {
                    Image("ScoreReaderStackedChord")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 25, height: 25)
                } else if let textSymbol {
                    #if os(Android)
                    if AndroidAccidentalGlyph.isAccidental(textSymbol) {
                        AndroidAccidentalGlyph(symbol: textSymbol, size: 26)
                    } else {
                        Text(textSymbol)
                            .font(usesMusicFont ? MusicNotationFont.font(size: musicFontSize) : .system(size: 23, weight: .semibold))
                            .baselineOffset(glyphBaselineOffset)
                            .offset(y: glyphVerticalOffset)
                    }
                    #else
                    Text(textSymbol)
                        .font(usesMusicFont ? MusicNotationFont.font(size: musicFontSize) : .system(size: 23, weight: .semibold))
                        .baselineOffset(glyphBaselineOffset)
                        .offset(y: glyphVerticalOffset)
                    #endif
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 19, weight: .semibold))
                }
            }
            .foregroundStyle(isSelected ? Color(red: 0.0, green: 0.48, blue: 1.0) : AriaColor.ink.opacity(0.84))
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(
                isSelected ? AriaColor.dynamic(light: Color(red: 0.86, green: 0.93, blue: 1.0), dark: Color(red: 0.13, green: 0.24, blue: 0.40)) : AriaColor.panel.opacity(0.58),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isSelected ? Color.blue.opacity(0.24) : AriaColor.ink.opacity(0.08), lineWidth: 0.7)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
        .accessibilityLabel(accessibilityLabel)
    }
}

struct ScoreReaderCompactGridTupletMenuButton: View {
    let isEnabled: Bool
    let action: (Int) -> Void

    var body: some View {
        Menu {
            ForEach(ScoreReaderTupletPreset.allCases) { preset in
                Button(preset.title) {
                    action(preset.count)
                }
            }
        } label: {
            VStack(spacing: 0) {
                Text("3")
                    .font(.system(size: 16, weight: .semibold))
                    .italic()
                    .frame(height: 16)
                HStack(spacing: 0) {
                    Rectangle().frame(width: 1, height: 4)
                    Rectangle().frame(height: 1)
                    Rectangle().frame(width: 1, height: 4)
                }
                .frame(width: 21, height: 6)
            }
            .foregroundStyle(AriaColor.ink.opacity(0.84))
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(AriaColor.panel.opacity(0.58), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(AriaColor.ink.opacity(0.08), lineWidth: 0.7)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
        .accessibilityLabel(AriaStrings.text("Tuplet"))
    }
}

struct ScoreReaderCompactTupletMenuButton: View {
    var width: CGFloat = 46
    let isEnabled: Bool
    let action: (Int) -> Void

    var body: some View {
        Menu {
            ForEach(ScoreReaderTupletPreset.allCases) { preset in
                Button(preset.title) {
                    action(preset.count)
                }
            }
        } label: {
            VStack(spacing: 0) {
                Text("3")
                    .font(.system(size: 18, weight: .semibold))
                    .italic()
                    .frame(height: 18)
                HStack(spacing: 0) {
                    Rectangle().frame(width: 1, height: 5)
                    Rectangle().frame(height: 1)
                    Rectangle().frame(width: 1, height: 5)
                }
                .frame(width: 24, height: 7)
            }
            .foregroundStyle(AriaColor.ink.opacity(0.82))
            .frame(width: width, height: 46)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
        .accessibilityLabel(AriaStrings.text("Tuplet"))
    }
}

enum ScoreReaderTupletPreset: Int, CaseIterable, Identifiable {
    case duplet = 2
    case triplet = 3
    case quadruplet = 4
    case quintuplet = 5
    case sextuplet = 6
    case septuplet = 7
    case octuplet = 8
    case nonuplet = 9

    var id: Int { rawValue }
    var count: Int { rawValue }

    var title: String {
        switch self {
        case .duplet: return AriaStrings.text("Duplet")
        case .triplet: return AriaStrings.text("Triplet")
        case .quadruplet: return AriaStrings.text("Quadruplet")
        case .quintuplet: return AriaStrings.text("Quintuplet")
        case .sextuplet: return AriaStrings.text("Sextuplet")
        case .septuplet: return AriaStrings.text("Septuplet")
        case .octuplet: return AriaStrings.text("Octuplet")
        case .nonuplet: return AriaStrings.text("Nonuplet")
        }
    }
}

struct ScoreReaderRepeatContextToolbar: View {
    let isEnabled: Bool
    let addRepeatJumpAction: (String) -> Void

    var body: some View {
        ScoreReaderHorizontalContextToolbar {
            ScoreReaderPaletteButton(textSymbol: "1.", title: AriaStrings.text("First ending"), isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("First ending") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "2.", title: AriaStrings.text("Second ending"), isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("Second ending") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "||:", title: AriaStrings.text("Start repeat"), isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("Start repeat") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: ":||", title: AriaStrings.text("End repeat"), isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("End repeat") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "D.S.", title: "D.S. al Coda", isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("D.S. al Coda") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "D.S.", title: "D.S. al Fine", isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("D.S. al Fine") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "D.C.", title: "D.C. al Coda", isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("D.C. al Coda") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "D.C.", title: "D.C. al Fine", isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("D.C. al Fine") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "\u{E047}", title: "Segno", usesMusicFont: true, isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("Segno") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "To Coda", title: AriaStrings.text("To Coda"), isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("To Coda") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "\u{E048}", title: "Coda", usesMusicFont: true, isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("Coda") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "Fine", title: "Fine", isSelected: false, isEnabled: isEnabled, action: { addRepeatJumpAction("Fine") })
        }
    }
}

struct ScoreReaderTextContextToolbar: View {
    let isEnabled: Bool
    let addTextAction: (String) -> Void
    let openChordEntryAction: () -> Void
    let openLyricsEntryAction: () -> Void
    let openTempoEditorAction: () -> Void
    let fingeringEnabled: Bool
    let openFingeringAction: () -> Void

    var body: some View {
        ScoreReaderHorizontalContextToolbar {
            ScoreReaderPaletteButton(systemImage: "text.alignleft", title: AriaStrings.text("Staff Text"), isSelected: false, isEnabled: isEnabled, action: { addTextAction("Staff Text") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "text.badge.plus", title: AriaStrings.text("System Text"), isSelected: false, isEnabled: isEnabled, action: { addTextAction("System Text") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "A", title: AriaStrings.text("Rehearsal Mark"), isSelected: false, isEnabled: isEnabled, action: { addTextAction("Rehearsal Mark") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "C7", title: AriaStrings.text("Chord Text"), isSelected: false, isEnabled: isEnabled, action: openChordEntryAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "Ly", title: AriaStrings.text("Lyrics"), isSelected: false, isEnabled: isEnabled, action: openLyricsEntryAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton.fingering(isEnabled: fingeringEnabled, action: openFingeringAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "metronome", title: AriaStrings.text("Tempo"), isSelected: false, isEnabled: isEnabled, action: openTempoEditorAction)
        }
    }
}

/// Text > Fingering: a persistent deck so the next note can be tapped on the score.
struct ScoreReaderFingeringPanel: View {
    @Environment(\.verticalSizeClass) var verticalSizeClass
    let isEnabled: Bool
    let setFingeringAction: (Int) -> Void
    let backAction: () -> Void

    private var isCompact: Bool { AriaWindowLayout.shared.usesPhoneLayout }

    var body: some View {
        VStack(spacing: isCompact ? 14 : 24) {
            HStack {
                Button(action: backAction) {
                    Label(AriaStrings.text("Text"), systemImage: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.blue)
                .frame(minWidth: 56, minHeight: 44)

                Spacer()
            }

            HStack(spacing: isCompact ? 8 : 12) {
                // Skip Fuse requires an Int-indexed collection here; ClosedRange
                // has its own Index type and traps in the Android ForEach bridge.
                ForEach([1, 2, 3, 4, 5], id: \.self) { finger in
                    fingeringButton(finger)
                }
                fingeringButton(0)
            }
            .frame(maxWidth: 720)

            if !isEnabled {
                Text(AriaStrings.text("Select a note to add or remove fingering."))
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
            }
        }
        .padding(.horizontal, isCompact ? 4 : 24)
        .padding(.bottom, isCompact ? 4 : 12)
    }

    private func fingeringButton(_ finger: Int) -> some View {
        Button { setFingeringAction(finger) } label: {
            Group {
                if finger == 0 {
                    Image(systemName: "delete.left")
                        .font(.system(size: isCompact ? 24 : 30, weight: .medium))
                } else {
                    Text(String(finger))
                        .font(.system(size: isCompact ? 28 : 36, weight: .semibold))
                }
            }
            .foregroundStyle(AriaColor.ink.opacity(0.88))
            .frame(minWidth: 0, maxWidth: .infinity)
            .frame(height: isCompact ? (verticalSizeClass == .compact ? 48 : 64) : 86)
            .background(finger == 0 ? AriaColor.ink.opacity(0.05) : AriaColor.panel,
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AriaColor.ink.opacity(0.06), lineWidth: 1)
            }
            .shadow(color: Color.black.opacity(0.07), radius: 5, y: 3)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.4)
        .accessibilityLabel(finger == 0 ? AriaStrings.text("Remove fingering") : AriaStrings.text("Fingering {0}", String(finger)))
    }
}

struct ScoreReaderExpressionContextToolbar: View {
    let hasSelection: Bool
    let hasNoteSelection: Bool
    let supportsBowingArticulations: Bool
    let addExpressionAction: (String) -> Void

    var body: some View {
        ScoreReaderHorizontalContextToolbar {
            ForEach(Array(ScoreReaderDynamicTools.primary.enumerated()), id: \.element.id) { index, dynamic in
                if index > 0 {
                    ScoreReaderContextDivider()
                }
                ScoreReaderPaletteButton(textSymbol: dynamic.token, title: dynamic.title, isSelected: false, isEnabled: hasSelection, action: { addExpressionAction(dynamic.token) })
            }
            ScoreReaderContextDivider()
            Menu {
                Button(AriaStrings.text("Laissez vibrer")) {
                    addExpressionAction("LaissezVib")
                }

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
            ScoreReaderContextDivider()
            ForEach(ScoreReaderLineTools.primary) { line in
                ScoreReaderPaletteButton(textSymbol: line.symbol, title: line.title, isSelected: false, isEnabled: hasSelection, action: { addExpressionAction(line.token) })
                ScoreReaderContextDivider()
            }
            ScoreReaderLinesMenuButton(isEnabled: hasSelection, addExpressionAction: addExpressionAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(
                textSymbol: ScoreReaderArticulationTools.fermata.symbol,
                title: ScoreReaderArticulationTools.fermata.title,
                usesMusicFont: true,
                isSelected: false,
                isEnabled: hasSelection,
                action: { addExpressionAction(ScoreReaderArticulationTools.fermata.token) }
            )
            ScoreReaderContextDivider()
            ScoreReaderArticulationMenuButton(
                isEnabled: hasNoteSelection,
                supportsBowingArticulations: supportsBowingArticulations,
                addExpressionAction: addExpressionAction
            )
        }
    }
}

struct ScoreReaderLayoutContextToolbar: View {
    let isEnabled: Bool
    let canOpenAutoBreaks: Bool
    let canOpenGlobalLayoutSettings: Bool
    let createMultiMeasureRests: Bool
    let hideEmptyStaves: Bool
    let addLayoutBreakAction: (String) -> Void
    let removeLayoutBreakAction: () -> Void
    let updateLayoutOptionsAction: (ScoreLayoutOptionsValue) -> Void
    let openAutoBreaksAction: () -> Void
    let openInstrumentLayoutAction: () -> Void
    let openPageSettingsAction: () -> Void

    var body: some View {
        ScoreReaderHorizontalContextToolbar {
            ScoreReaderPaletteButton(textSymbol: "----", title: AriaStrings.text("System Break"), isSelected: false, isEnabled: isEnabled, action: { addLayoutBreakAction("System Break") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "line.3.horizontal", title: AriaStrings.text("Page Break"), isSelected: false, isEnabled: isEnabled, action: { addLayoutBreakAction("Page Break") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "link", title: AriaStrings.text("Keep Bars Together"), isSelected: false, isEnabled: isEnabled, action: { addLayoutBreakAction("Keep Bars Together") })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "lock.rectangle.stack", title: AriaStrings.text("Auto Breaks"), isSelected: false, isEnabled: canOpenAutoBreaks, action: openAutoBreaksAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "M", title: AriaStrings.text("Multi Rest"), isSelected: createMultiMeasureRests, isEnabled: canOpenAutoBreaks, action: {
                updateLayoutOptionsAction(ScoreLayoutOptionsValue(
                    createMultiMeasureRests: !createMultiMeasureRests,
                    hideEmptyStaves: hideEmptyStaves
                ))
            })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "eye.slash", title: AriaStrings.text("Hide Empty"), isSelected: hideEmptyStaves, isEnabled: canOpenAutoBreaks, action: {
                updateLayoutOptionsAction(ScoreLayoutOptionsValue(
                    createMultiMeasureRests: createMultiMeasureRests,
                    hideEmptyStaves: !hideEmptyStaves
                ))
            })
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "list.bullet", title: AriaStrings.text("Instrument Layout"), isSelected: false, isEnabled: canOpenGlobalLayoutSettings, action: openInstrumentLayoutAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "doc", title: AriaStrings.text("Page Settings"), isSelected: false, isEnabled: canOpenGlobalLayoutSettings, action: openPageSettingsAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "--x--", title: AriaStrings.text("Remove Break"), isSelected: false, isEnabled: isEnabled, action: removeLayoutBreakAction)
                .foregroundStyle(Color.red)
        }
    }
}

struct ScoreReaderMoreContextToolbar: View {
    let isEnabled: Bool
    let canFillWithSlashes: Bool
    let canReplaceWithRhythmicSlashes: Bool
    let openAddInstrumentAction: () -> Void
    let openTransposeScoreAction: () -> Void
    let removeSelectedInstrumentAction: () -> Void
    let openClefEditorAction: () -> Void
    let openScoreSetupAction: () -> Void
    let openTempoEditorAction: () -> Void
    let openTimeSignatureAction: () -> Void
    let openKeySignatureAction: () -> Void
    let openPickupMeasureAction: () -> Void
    let fillSelectionWithSlashesAction: () -> Void
    let replaceSelectionWithRhythmicSlashesAction: () -> Void
    let concertPitchEnabled: Bool
    let showsConcertPitchControl: Bool
    let toggleConcertPitchAction: () -> Void

    var body: some View {
        ScoreReaderHorizontalContextToolbar {
            ScoreReaderPaletteButton(systemImage: "slider.horizontal.3", title: AriaStrings.text("Score Setup"), isSelected: false, isEnabled: isEnabled, action: openScoreSetupAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "music.note.list", title: AriaStrings.text("Add/Remove Instrument"), isSelected: false, isEnabled: isEnabled, action: openAddInstrumentAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "arrow.up.arrow.down", title: AriaStrings.text("Transpose Score"), isSelected: false, isEnabled: isEnabled, action: openTransposeScoreAction)
            if showsConcertPitchControl {
                ScoreReaderContextDivider()
                ScoreReaderPaletteButton(systemImage: "music.quarternote.3", title: AriaStrings.text("Concert Pitch"), isSelected: concertPitchEnabled, isEnabled: isEnabled, action: toggleConcertPitchAction)
            }
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "𝄞", title: AriaStrings.text("Change Clef"), isSelected: false, isEnabled: isEnabled, action: openClefEditorAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "♯♭", title: AriaStrings.text("Key Signature"), isSelected: false, isEnabled: isEnabled, action: openKeySignatureAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "4⁄4", title: AriaStrings.text("Time Signature"), isSelected: false, isEnabled: isEnabled, action: openTimeSignatureAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "metronome", title: AriaStrings.text("Tempo"), isSelected: false, isEnabled: isEnabled, action: openTempoEditorAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(systemImage: "forward.end", title: AriaStrings.text("Create Pickup"), isSelected: false, isEnabled: isEnabled, action: openPickupMeasureAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "////", title: AriaStrings.text("Fill with Slashes"), isSelected: false, isEnabled: canFillWithSlashes, action: fillSelectionWithSlashesAction)
            ScoreReaderContextDivider()
            ScoreReaderPaletteButton(textSymbol: "/ /", title: AriaStrings.text("Rhythmic Notation"), isSelected: false, isEnabled: canReplaceWithRhythmicSlashes, action: replaceSelectionWithRhythmicSlashesAction)
        }
    }
}

struct ScoreReaderHorizontalContextToolbar<Content: View>: View {
    @Environment(\.scoreReaderCompactPanelEmbedded) var isEmbeddedInCompactPanel
    @ViewBuilder let content: () -> Content

    var body: some View {
        MobileHintingHorizontalScrollView(hintHeight: isEmbeddedInCompactPanel ? 52 : 58) {
            HStack(spacing: 0) {
                content()
            }
            .padding(.horizontal, isEmbeddedInCompactPanel ? 4 : 10)
            .padding(.vertical, isEmbeddedInCompactPanel ? 4 : 7)
            .frame(minHeight: isEmbeddedInCompactPanel ? 44 : 44)
        }
        .frame(maxWidth: .infinity, minHeight: isEmbeddedInCompactPanel ? 52 : 58)
        .modifier(ScoreReaderHorizontalToolbarChromeModifier(isEmbedded: isEmbeddedInCompactPanel))
    }
}

struct ScoreReaderHorizontalToolbarChromeModifier: ViewModifier {
    let isEmbedded: Bool

    func body(content: Content) -> some View {
        if isEmbedded {
            content
        } else {
            let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)

            content
                .background(AriaColor.panel.opacity(0.66), in: shape)
                .overlay {
                    shape
                        .stroke(AriaColor.ink.opacity(0.06), lineWidth: 0.7)
                        .allowsHitTesting(false)
                }
                .ariaShapeShadow(opacity: 0.06, radius: 9, y: 2, cornerRadius: 12)
        }
    }
}
