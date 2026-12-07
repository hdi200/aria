//
//  ScoreReaderNoteEntrySurface.swift
//  MuseReaderiOS
//

import SwiftUI
import UIKit

struct ScoreReaderNoteEntrySurface: View {
    @Environment(\.verticalSizeClass) var verticalSizeClass
    @State var preferFlats = false

    let editingState: ScoreEditingState
    let pendingPitchClass: Int?
    let pendingMIDIPitch: Int?
    let stackedChordInputEnabled: Bool
    let showsCompactModeToolbar: Bool
    let placesModeToolbarAbove: Bool
    let isBusy: Bool
    let errorText: String?
    let selectModeAction: () -> Void
    let noteInputModeAction: () -> Void
    let deleteSelectionAction: () -> Void
    let clearSelectedMeasureAction: () -> Void
    let removeSelectedMeasureAction: () -> Void
    let addMeasureAction: () -> Void
    let addMultipleMeasuresAction: () -> Void
    let copySelectedMeasureRangeAction: () -> Void
    let cutSelectedMeasureRangeAction: () -> Void
    let pasteMeasureRangeAction: () -> Void
    let selectPreviousElementAction: () -> Void
    let selectNextElementAction: () -> Void
    let undoAction: () -> Void
    let redoAction: () -> Void
    let setCurrentVoiceAction: (Int) -> Void
    @Binding var selectedToolCategory: ScoreReaderToolCategory
    let pendingAccidentalKind: ScoreAccidentalKind?
    let applyDurationAction: (ScoreNoteDuration) -> Void
    let toggleDotAction: () -> Void
    let toggleRestAction: () -> Void
    let toggleTieAction: () -> Void
    let addTupletAction: (Int) -> Void
    let moreNoteToolAction: (ScoreReaderMoreNoteTool) -> Void
    let toggleStackedChordInputAction: () -> Void
    let editSelectedTextAction: (ScoreSelectedElement) -> Void
    let addTextAction: (String) -> Void
    let addChordTextAction: (String) -> Void
    let addChordTextAndSelectNextAction: (String) -> Void
    let addChordTextAndSelectPreviousAction: (String) -> Void
    /// Chord Entry erased to nothing: delete the chord, then go to the next (true),
    /// previous (false) or no other position (nil).
    let removeChordTextAction: (Bool?) -> Void
    let openLyricsEntryAction: () -> Void
    let openFingeringAction: () -> Void
    let setFingeringAction: (Int) -> Void
    let addLyricsTextAction: (String, Bool) -> Void
    let addLyricsHyphenAction: (String) -> Void
    let addLyricsMelismaAction: (String) -> Void
    let selectLyricsVerseAction: (Int) -> Void
    let addRepeatJumpAction: (String) -> Void
    let addExpressionAction: (String) -> Void
    let addLayoutBreakAction: (String) -> Void
    let removeLayoutBreakAction: () -> Void
    let updateLayoutOptionsAction: (ScoreLayoutOptionsValue) -> Void
    let fillSelectionWithSlashesAction: () -> Void
    let replaceSelectionWithRhythmicSlashesAction: () -> Void
    let openAddInstrumentAction: () -> Void
    let openTransposeScoreAction: () -> Void
    let removeSelectedInstrumentAction: () -> Void
    let openClefEditorAction: () -> Void
    let openAutoBreaksAction: () -> Void
    let openInstrumentLayoutAction: () -> Void
    let openPageSettingsAction: () -> Void
    let openScoreSetupAction: () -> Void
    let openTempoEditorAction: () -> Void
    let openTimeSignatureAction: () -> Void
    let openKeySignatureAction: () -> Void
    let openPickupMeasureAction: () -> Void
    let openCreatePickupMeasureAction: () -> Void
    let concertPitchEnabled: Bool
    let showsConcertPitchControl: Bool
    let toggleConcertPitchAction: () -> Void
    let setKeyboardPitchAction: (Int, Int?, Bool) -> Void
    let setPitchClassAction: (Int, Bool) -> Void
    let prepareAccidentalAction: (ScoreAccidentalKind) -> Void
    let changeAccidentalAction: (ScoreAccidentalKind) -> Void
    let removeChordPitchAction: (Int) -> Void
    let semitoneShiftAction: (Int) -> Void
    let octaveShiftAction: (Int) -> Void
    var enterDrumAction: (Int) -> Void = { _ in }
    /// A long press on a pad: adds the drum to the current beat.
    var addDrumAction: (Int) -> Void = { _ in }
    var drumAddMode: ScoreDrumAddMode = .off
    var tapDrumAddAction: () -> Void = {}

    var body: some View {
        #if os(Android) && ARIA_PHONE_AUDIT
        let _ = AndroidPhoneAuditGeometry.evaluate("panel")
        #endif
        if isCompactPhoneLayout {
            if isCompactPhoneLandscapeLayout && selectedToolCategory != .chord && selectedToolCategory != .lyrics && selectedToolCategory != .fingering {
                compactLandscapeBody
            } else {
                compactBody
            }
        } else {
            regularBody
        }
        #if os(Android) && ARIA_PHONE_AUDIT
        let _ = AndroidInteractionTrace.point("evaluate_panel_end")
        #endif
    }

    private var regularBody: some View {
        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.focusedPoint("palette_regularBody_begin")
        defer { AndroidInteractionTrace.focusedPoint("palette_regularBody_end") }
        #endif
        return VStack(spacing: 0) {
            if let errorText = errorText?.trimmedToNil {
                Text(errorText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color.red.opacity(0.76), in: Capsule())
                    .padding(.bottom, 8)
            }

            VStack(spacing: 8) {
                #if os(Android)
                if usesTightTopMenu {
                    tightTopMenu
                } else {
                    sideBySideTopMenu
                }
                #else
                sideBySideTopMenu
                #endif

                detailToolbar

                if selectedToolCategory != .chord && selectedToolCategory != .lyrics && selectedToolCategory != .fingering {
                    pitchInputArea
                }
            }
            .padding(.top, 14)
            .frame(maxWidth: .infinity)
            .scoreReaderRegularNoteEntryPanelBackground()
        }
    }

    private var sideBySideTopMenu: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                voiceSelectorSlot
                undoRedoControls
            }
            .frame(width: topMenuSideSlotWidth, alignment: .trailing)

            modeToolbar

            HStack(spacing: 8) {
                previousNextControls
                globalDeleteButton
            }
            .frame(width: topMenuSideSlotWidth, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }

    #if os(Android)
    /// Android tablets in portrait: iOS fits the mode toolbar and its side controls on one
    /// row by shrinking the tab labels, which Android doesn't. Here the side controls take
    /// their natural width and the tabs are narrower.
    private var usesTightTopMenu: Bool {
        UIScreen.main.bounds.width < 1000
    }

    private var tightTopMenu: some View {
        HStack(spacing: 6) {
            HStack(spacing: 4) {
                voiceSelector
                undoRedoControls
            }
            .fixedSize()

            Spacer(minLength: 0)

            ScoreReaderModeToolbar(
                isBusy: isBusy,
                selectedToolCategory: $selectedToolCategory,
                selectModeAction: {
                    selectedToolCategory = .select
                    selectModeAction()
                },
                noteInputModeAction: {
                    selectedToolCategory = .notes
                    noteInputModeAction()
                },
                isMeasureSelection: isMeasureSelection,
                isSingleMeasureSelection: isSingleMeasureSelection,
                isTight: true
            )
            .fixedSize()

            Spacer(minLength: 0)

            HStack(spacing: 4) {
                previousNextControls
                globalDeleteButton
            }
            .fixedSize()
        }
        .padding(.horizontal, 12)
    }
    #endif

    private var globalDeleteButton: some View {
        Button(action: deleteSelectionAction) {
            Image(systemName: "trash")
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 34, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.black.opacity(0.78))
        .disabled(!hasSelection || isBusy)
        .opacity(hasSelection && !isBusy ? 1 : 0.38)
        .accessibilityLabel(AriaStrings.text("Delete Selection"))
    }

    private var compactBody: some View {
        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.focusedPoint("palette_compactBody_begin")
        AndroidInteractionTrace.focusedPoint("palette_busy", value: isBusy ? 1 : 0)
        defer { AndroidInteractionTrace.focusedPoint("palette_compactBody_end") }
        #endif
        return VStack(spacing: 0) {
            if let errorText = errorText?.trimmedToNil {
                Text(errorText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.red.opacity(0.76), in: Capsule())
                    .padding(.horizontal, 10)
                    .padding(.top, 8)
                    .padding(.bottom, 4)
            }

            if selectedToolCategory == .lyrics {
                compactTextEntryHeader
                    .padding(.horizontal, 8)
                    .padding(.top, 8)
                    .padding(.bottom, 4)
            }

            if placesModeToolbarAbove {
                compactModeToolbar
                    .padding(.vertical, 4)
                compactPanelDivider
            }

            compactDetailToolbar
                .padding(.horizontal, 6)
                .padding(.vertical, selectedToolCategory == .chord || selectedToolCategory == .lyrics ? 10 : 6)

            if showsCompactPitchInputArea {
                compactPanelDivider

                compactPitchInputArea
                    .padding(.horizontal, 6)
                    .padding(.top, 6)
                    .padding(.bottom, 8)
            }

            if showsCompactModeToolbar && !placesModeToolbarAbove {
                compactPanelDivider

                compactModeToolbar
                    .padding(.vertical, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .environment(\.scoreReaderCompactPanelEmbedded, true)
        .scoreReaderCompactNoteEntryPanelBackground()
    }

    private var compactTextEntryHeader: some View {
        HStack(spacing: 10) {
            Text(selectedToolCategory == .chord ? AriaStrings.text("Chord") : AriaStrings.text("Lyrics"))
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.88))

            Spacer(minLength: 8)

            Button {
                selectedToolCategory = .text
                selectModeAction()
            } label: {
                Text(AriaStrings.text("Done"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.48, blue: 1.0))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
        }
    }

    private var compactPanelDivider: some View {
        Rectangle()
            .fill(Color.black.opacity(0.06))
            .frame(height: 0.5)
            .padding(.horizontal, 10)
    }

    private var compactLandscapeBody: some View {
        #if os(Android) && ARIA_PHONE_AUDIT
        AndroidInteractionTrace.focusedPoint("palette_compactLandscapeBody_begin")
        defer { AndroidInteractionTrace.focusedPoint("palette_compactLandscapeBody_end") }
        #endif
        return VStack(spacing: 0) {
            if let errorText = errorText?.trimmedToNil {
                Text(errorText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Color.red.opacity(0.76), in: Capsule())
                    .padding(.horizontal, 10)
                    .padding(.top, 6)
                    .padding(.bottom, 4)
            }

            if showsCompactPitchInputArea {
                HStack(alignment: .top, spacing: 10) {
                    compactLandscapeControlColumn
                        .frame(minWidth: 300, idealWidth: 370, maxWidth: 430)

                    VStack(spacing: 0) {
                        compactLandscapeDurationToolbar
                            .padding(.horizontal, 6)
                            .padding(.top, 5)
                            .padding(.bottom, 3)

                        compactPanelDivider

                        compactLandscapePitchInputArea
                            .padding(.horizontal, 6)
                            .padding(.top, 4)
                            .padding(.bottom, 8)
                    }
                        .frame(maxWidth: .infinity)
                }
            } else {
                compactLandscapeControlColumn
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
        .environment(\.scoreReaderCompactPanelEmbedded, true)
        .scoreReaderCompactNoteEntryPanelBackground()
    }

    private var compactLandscapeControlColumn: some View {
        VStack(spacing: 0) {
            compactLandscapeDetailToolbar
                .padding(.horizontal, 6)
                .padding(.top, 6)
                .padding(.bottom, 4)

            compactPanelDivider

            if selectedToolCategory == .notes || selectedToolCategory == .select {
                Spacer(minLength: 0)
            }

            if showsCompactModeToolbar {
                compactModeToolbar
                    .padding(.horizontal, 0)
                    .padding(.vertical, 2)
            }
        }
        .frame(
            height: selectedToolCategory == .notes || selectedToolCategory == .select ? 190 : nil,
            alignment: .top
        )
    }

    @ViewBuilder
    private var pitchKeyboardRow: some View {
        if showsDrumPad {
            // Taller than the keyboard row so a standard kit's rows have room for headings.
            drumPad(targetPadWidth: 112, showsShortcuts: true)
                .frame(height: 160)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.bottom, 18)
        } else {
            pianoKeyboardRow
        }
    }

    private var pianoKeyboardRow: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ScoreReaderPitchNudgePair(
                title: AriaStrings.text("Half step"),
                isEnabled: pitchEditEnabled && !isBusy,
                upAction: { semitoneShiftAction(1) },
                downAction: { semitoneShiftAction(-1) }
            )
            .frame(width: 74, height: 122)
            .padding(.trailing, 18)

            ScoreReaderWidePitchKeyboard(
                useFlats: preferFlats,
                activePitchClass: activePitchClass,
                activeMIDIPitch: activeMIDIPitch,
                activeMIDIPitches: activeChordMIDIPitches,
                followsActiveMIDIPitch: !editingState.noteInputEnabled && !isBusy,
                isEnabled: keyboardEnabled,
                action: { key in
                    handlePitchKeyboardTap(key)
                }
            )
            .frame(height: 92)
            .frame(maxWidth: .infinity)

            ScoreReaderPitchNudgePair(
                title: AriaStrings.text("Octave"),
                isEnabled: pitchEditEnabled && !isBusy,
                upAction: { octaveShiftAction(1) },
                downAction: { octaveShiftAction(-1) }
            )
            .frame(width: 74, height: 122)
            .padding(.leading, 18)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 18)
    }

    private var pitchInputArea: some View {
        VStack(spacing: 8) {
            if showsPercussionUnsupportedNotice {
                percussionUnsupportedNotice
            }
            pitchKeyboardRow
        }
    }

    private var compactPitchKeyboardRow: some View {
        HStack(alignment: .bottom, spacing: 4) {
            compactUndoRedoColumn

            if showsDrumPad {
                // Taller than the keyboard so a standard kit gets the iPad's headings and one
                // row of tall pads, with Show more for the extras. The tall pads are narrower
                // than the compact ones so four show at once, with a fifth peeking in.
                drumPad(targetPadWidth: 84, tallPadWidth: 64, showsShortcuts: false)
                    .frame(height: 136)
                    .frame(maxWidth: .infinity)
            } else {
                ScoreReaderWidePitchKeyboard(
                    useFlats: preferFlats,
                    activePitchClass: activePitchClass,
                    activeMIDIPitch: activeMIDIPitch,
                    activeMIDIPitches: activeChordMIDIPitches,
                    followsActiveMIDIPitch: !editingState.noteInputEnabled && !isBusy,
                    isEnabled: keyboardEnabled,
                    minimumVisibleNaturalKeyCount: 7,
                    maximumVisibleNaturalKeyCount: 8,
                    targetWhiteKeyWidth: 42,
                    activeAccidentalLabelFontSize: 7,
                    action: { key in
                        handlePitchKeyboardTap(key)
                    }
                )
                .frame(height: 86)
                .frame(maxWidth: .infinity)
            }

            compactSelectionNavigationColumn
        }
    }

    private var compactPitchInputArea: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showsPercussionUnsupportedNotice {
                percussionUnsupportedNotice
            }
            compactPitchKeyboardRow
        }
    }

    private var compactLandscapePitchKeyboardRow: some View {
        HStack(alignment: .bottom, spacing: 8) {
            compactLandscapeUndoRedoColumn

            if showsDrumPad {
                drumPad(targetPadWidth: 92, showsShortcuts: false)
                    .frame(height: 92)
                    .frame(maxWidth: .infinity)
            } else {
                ScoreReaderWidePitchKeyboard(
                    useFlats: preferFlats,
                    activePitchClass: activePitchClass,
                    activeMIDIPitch: activeMIDIPitch,
                    activeMIDIPitches: activeChordMIDIPitches,
                    followsActiveMIDIPitch: !editingState.noteInputEnabled && !isBusy,
                    isEnabled: keyboardEnabled,
                    minimumVisibleNaturalKeyCount: 5,
                    maximumVisibleNaturalKeyCount: 7,
                    targetWhiteKeyWidth: 35,
                    action: { key in
                        handlePitchKeyboardTap(key)
                    }
                )
                .frame(height: 92)
                .frame(maxWidth: .infinity)
            }

            compactLandscapeSelectionNavigationColumn
        }
    }

    private var compactLandscapePitchInputArea: some View {
        VStack(spacing: 6) {
            if showsPercussionUnsupportedNotice {
                percussionUnsupportedNotice
            }
            compactLandscapePitchKeyboardRow
        }
    }

    private var percussionUnsupportedNotice: some View {
        Text(AriaStrings.text("This percussion staff has no drums to enter. Viewing and playback only."))
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.black.opacity(0.72))
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.06), in: Capsule())
            .padding(.horizontal, 14)
    }

    private var compactUndoRedoColumn: some View {
        VStack(spacing: 0) {
            compactEditingSideButton(
                systemImage: "arrow.uturn.backward",
                accessibilityLabel: AriaStrings.text("Undo"),
                isEnabled: editingState.canUndo && !isBusy,
                action: undoAction
            )

            compactSideButtonDivider

            compactEditingSideButton(
                systemImage: "arrow.uturn.forward",
                accessibilityLabel: AriaStrings.text("Redo"),
                isEnabled: editingState.canRedo && !isBusy,
                action: redoAction
            )
        }
        .frame(width: 36, height: 80)
        .background(Color.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 0.5)
        }
    }

    private var compactLandscapeUndoRedoColumn: some View {
        compactSideColumn {
            compactEditingSideButton(
                systemImage: "arrow.uturn.backward",
                accessibilityLabel: AriaStrings.text("Undo"),
                isEnabled: editingState.canUndo && !isBusy,
                width: 36,
                height: 36,
                fontSize: 16,
                action: undoAction
            )

            compactSideButtonDivider

            compactEditingSideButton(
                systemImage: "arrow.uturn.forward",
                accessibilityLabel: AriaStrings.text("Redo"),
                isEnabled: editingState.canRedo && !isBusy,
                width: 36,
                height: 36,
                fontSize: 16,
                action: redoAction
            )
        }
    }

    private var compactSelectionNavigationColumn: some View {
        VStack(spacing: 0) {
            compactEditingSideButton(
                systemImage: "chevron.right",
                accessibilityLabel: AriaStrings.text("Select Next"),
                isEnabled: canNavigateSelection && !isBusy,
                action: selectNextElementAction
            )

            compactSideButtonDivider

            compactEditingSideButton(
                systemImage: "chevron.left",
                accessibilityLabel: AriaStrings.text("Select Previous"),
                isEnabled: canNavigateSelection && !isBusy,
                action: selectPreviousElementAction
            )
        }
        .frame(width: 36, height: 80)
        .background(Color.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 0.5)
        }
    }

    private var compactLandscapeSelectionNavigationColumn: some View {
        compactSideColumn {
            compactEditingSideButton(
                systemImage: "chevron.right",
                accessibilityLabel: AriaStrings.text("Select Next"),
                isEnabled: canNavigateSelection && !isBusy,
                width: 36,
                height: 36,
                fontSize: 16,
                action: selectNextElementAction
            )

            compactSideButtonDivider

            compactEditingSideButton(
                systemImage: "chevron.left",
                accessibilityLabel: AriaStrings.text("Select Previous"),
                isEnabled: canNavigateSelection && !isBusy,
                width: 36,
                height: 36,
                fontSize: 16,
                action: selectPreviousElementAction
            )
        }
    }

    private func compactSideColumn<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .frame(width: 36, height: 76)
        .background(Color.white.opacity(0.70), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.black.opacity(0.07), lineWidth: 0.5)
        }
    }

    private var compactSideButtonDivider: some View {
        Rectangle()
            .fill(Color.black.opacity(0.08))
            .frame(width: 24, height: 1)
    }

    private func compactEditingSideButton(
        systemImage: String,
        accessibilityLabel: String,
        isEnabled: Bool,
        width: CGFloat = 38,
        height: CGFloat = 42,
        fontSize: CGFloat = 17,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: fontSize, weight: .semibold))
                .frame(width: width, height: height)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.black.opacity(0.78))
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.35)
        .accessibilityLabel(accessibilityLabel)
    }

    @ViewBuilder
    private var detailToolbar: some View {
        switch selectedToolCategory {
        case .chord:
            ScoreReaderChordEntryPanel(
                selectionID: editingState.selection?.textEditorID,
                initialText: editingState.selection?.kind == .chordText ? (editingState.selection?.textContent ?? "") : "",
                isInsertEnabled: hasSelection && !isBusy,
                positionText: editingState.selection?.measureIndex.map { AriaStrings.text("Measure {0}", String($0 + 1)) } ?? AriaStrings.text("Select a note"),
                insertAction: addChordTextAction,
                insertAndAdvanceAction: addChordTextAndSelectNextAction,
                insertAndGoBackAction: addChordTextAndSelectPreviousAction,
                removeAction: removeChordTextAction,
                previousAction: selectPreviousElementAction,
                nextAction: selectNextElementAction,
                doneAction: {
                    selectedToolCategory = .text
                    selectModeAction()
                },
                cancelAction: {
                    selectedToolCategory = .text
                    selectModeAction()
                }
            )
            .padding(.bottom, 12)
            .padding(.horizontal, 24)

        case .fingering:
            ScoreReaderFingeringPanel(
                isEnabled: editingState.selection?.canEditFingering == true && !isBusy,
                setFingeringAction: setFingeringAction,
                backAction: { selectedToolCategory = .text }
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 12)

        case .lyrics:
            ScoreReaderLyricsEntryPanel(
                selectionID: editingState.selection?.textEditorID,
                initialText: editingState.selection?.textKind == "Lyrics" ? (editingState.selection?.textContent ?? "") : "",
                // Lyric commands queue behind the edit in flight, so typing stays enabled.
                isInsertEnabled: lyricEntryEnabled,
                insertAction: addLyricsTextAction,
                hyphenAction: addLyricsHyphenAction,
                melismaAction: addLyricsMelismaAction,
                verse: editingState.lyricsVerse,
                verseCount: editingState.lyricsVerseCount,
                selectVerseAction: selectLyricsVerseAction,
                cancelAction: {
                    selectedToolCategory = .text
                    selectModeAction()
                }
            )
            .padding(.bottom, 12)
            .padding(.horizontal, 24)

        case .repeats:
            HStack(spacing: 10) {
                ScoreReaderRepeatContextToolbar(
                    isEnabled: hasSelection && !isBusy,
                    addRepeatJumpAction: addRepeatJumpAction
                )
                .frame(maxWidth: .infinity)

                if isMeasureSelection {
                    Menu {
                        if isFirstMeasureSelection {
                            Button(isPickupMeasureSelection ? AriaStrings.text("Edit Pickup Measure...") : AriaStrings.text("Convert to Pickup Measure"), action: openPickupMeasureAction)
                        }
                        Button(AriaStrings.text("Clear"), action: clearSelectedMeasureAction)
                        Button(AriaStrings.text("Add Measure"), action: addMeasureAction)
                        Button(AriaStrings.text("Add Multiple Measures"), action: addMultipleMeasuresAction)
                        Button(AriaStrings.text("Copy"), action: copySelectedMeasureRangeAction)
                        Button(AriaStrings.text("Cut"), action: cutSelectedMeasureRangeAction)
                        Button(AriaStrings.text("Paste"), action: pasteMeasureRangeAction)
                        Button(AriaStrings.text("Delete Measure"), role: .destructive, action: removeSelectedMeasureAction)
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color(red: 0.0, green: 0.38, blue: 0.95))
                            .frame(width: 46, height: 46)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(Color.blue.opacity(0.22), lineWidth: 0.5)
                            }
                    }
                    .buttonStyle(.plain)
                    .disabled(isBusy)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 52)

        case .text:
            ScoreReaderTextContextToolbar(
                isEnabled: hasSelection && !isBusy,
                addTextAction: addTextAction,
                openChordEntryAction: {
                    selectedToolCategory = .chord
                },
                openLyricsEntryAction: openLyricsEntryAction,
                openTempoEditorAction: openTempoEditorAction,
                fingeringEnabled: editingState.selection?.canEditFingering == true && !isBusy,
                openFingeringAction: openFingeringAction
            )
            .padding(.horizontal, 52)

        case .expression:
            ScoreReaderExpressionContextToolbar(
                hasSelection: hasSelection && !isBusy,
                hasNoteSelection: expressionArticulationEnabled,
                supportsBowingArticulations: supportsBowingArticulations,
                addExpressionAction: addExpressionAction
            )
            .padding(.horizontal, 52)

        case .layout:
            ScoreReaderLayoutContextToolbar(
                isEnabled: hasSelection && !isBusy,
                canOpenAutoBreaks: !isBusy,
                canOpenGlobalLayoutSettings: !isBusy,
                createMultiMeasureRests: editingState.createMultiMeasureRests,
                hideEmptyStaves: editingState.hideEmptyStaves,
                addLayoutBreakAction: addLayoutBreakAction,
                removeLayoutBreakAction: removeLayoutBreakAction,
                updateLayoutOptionsAction: updateLayoutOptionsAction,
                openAutoBreaksAction: openAutoBreaksAction,
                openInstrumentLayoutAction: openInstrumentLayoutAction,
                openPageSettingsAction: openPageSettingsAction
            )
            .padding(.horizontal, 52)

        case .more:
            ScoreReaderMoreContextToolbar(
                isEnabled: !isBusy,
                canFillWithSlashes: editingState.selection?.canFillWithSlashes == true && !isBusy,
                canReplaceWithRhythmicSlashes: hasSelection && !isBusy,
                openAddInstrumentAction: openAddInstrumentAction,
                openTransposeScoreAction: openTransposeScoreAction,
                removeSelectedInstrumentAction: removeSelectedInstrumentAction,
                openClefEditorAction: openClefEditorAction,
                openScoreSetupAction: openScoreSetupAction,
                openTempoEditorAction: openTempoEditorAction,
                openTimeSignatureAction: openTimeSignatureAction,
                openKeySignatureAction: openKeySignatureAction,
                openPickupMeasureAction: openCreatePickupMeasureAction,
                fillSelectionWithSlashesAction: fillSelectionWithSlashesAction,
                replaceSelectionWithRhythmicSlashesAction: replaceSelectionWithRhythmicSlashesAction,
                concertPitchEnabled: concertPitchEnabled,
                showsConcertPitchControl: showsConcertPitchControl,
                toggleConcertPitchAction: toggleConcertPitchAction
            )
            .padding(.horizontal, 52)

        case .notes, .select:
            ScoreReaderKeyboardContextToolbar(
                editingState: editingState,
                pendingPitchClass: pendingPitchClass,
                pendingAccidentalKind: pendingAccidentalKind,
                isBusy: isBusy,
                applyDurationAction: applyDurationAction,
                toggleDotAction: toggleDotAction,
                toggleRestAction: toggleRestAction,
                deleteSelectionAction: deleteSelectionAction,
                toggleTieAction: toggleTieAction,
                addTupletAction: addTupletAction,
                stackedChordInputEnabled: stackedChordInputEnabled,
                toggleStackedChordInputAction: toggleStackedChordInputAction,
                setPitchClassAction: setPitchClassAction,
                prepareAccidentalAction: prepareAccidentalAction,
                changeAccidentalAction: changeAccidentalAction,
                preferFlats: $preferFlats,
                moreNoteToolAction: moreNoteToolAction,
                setCurrentVoiceAction: setCurrentVoiceAction,
                drumAddMode: showsDrumPad ? drumAddMode : nil,
                tapDrumAddAction: tapDrumAddAction
            )
            .padding(.horizontal, 52)
        }
    }

    @ViewBuilder
    private var compactDetailToolbar: some View {
        switch selectedToolCategory {
        case .chord:
            ScoreReaderChordEntryPanel(
                selectionID: editingState.selection?.textEditorID,
                initialText: editingState.selection?.kind == .chordText ? (editingState.selection?.textContent ?? "") : "",
                isInsertEnabled: hasSelection && !isBusy,
                positionText: editingState.selection?.measureIndex.map { AriaStrings.text("Measure {0}", String($0 + 1)) } ?? AriaStrings.text("Select a note"),
                insertAction: addChordTextAction,
                insertAndAdvanceAction: addChordTextAndSelectNextAction,
                insertAndGoBackAction: addChordTextAndSelectPreviousAction,
                removeAction: removeChordTextAction,
                previousAction: selectPreviousElementAction,
                nextAction: selectNextElementAction,
                doneAction: {
                    selectedToolCategory = .text
                    selectModeAction()
                },
                cancelAction: {
                    selectedToolCategory = .text
                    selectModeAction()
                }
            )
            .padding(.horizontal, 8)

        case .fingering:
            ScoreReaderFingeringPanel(
                isEnabled: editingState.selection?.canEditFingering == true && !isBusy,
                setFingeringAction: setFingeringAction,
                backAction: { selectedToolCategory = .text }
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 12)

        case .lyrics:
            ScoreReaderLyricsEntryPanel(
                selectionID: editingState.selection?.textEditorID,
                initialText: editingState.selection?.textKind == "Lyrics" ? (editingState.selection?.textContent ?? "") : "",
                // Lyric commands queue behind the edit in flight, so typing stays enabled.
                isInsertEnabled: lyricEntryEnabled,
                insertAction: addLyricsTextAction,
                hyphenAction: addLyricsHyphenAction,
                melismaAction: addLyricsMelismaAction,
                verse: editingState.lyricsVerse,
                verseCount: editingState.lyricsVerseCount,
                selectVerseAction: selectLyricsVerseAction,
                cancelAction: {
                    selectedToolCategory = .text
                    selectModeAction()
                }
            )
            .padding(.horizontal, 8)
        case .notes, .select:
            ScoreReaderKeyboardContextToolbar(
                editingState: editingState,
                pendingPitchClass: pendingPitchClass,
                pendingAccidentalKind: pendingAccidentalKind,
                isBusy: isBusy,
                isCompact: true,
                usesPortraitGrid: true,
                applyDurationAction: applyDurationAction,
                toggleDotAction: toggleDotAction,
                toggleRestAction: toggleRestAction,
                deleteSelectionAction: deleteSelectionAction,
                toggleTieAction: toggleTieAction,
                addTupletAction: addTupletAction,
                stackedChordInputEnabled: stackedChordInputEnabled,
                toggleStackedChordInputAction: toggleStackedChordInputAction,
                setPitchClassAction: setPitchClassAction,
                prepareAccidentalAction: prepareAccidentalAction,
                changeAccidentalAction: changeAccidentalAction,
                preferFlats: $preferFlats,
                moreNoteToolAction: moreNoteToolAction,
                setCurrentVoiceAction: setCurrentVoiceAction,
                drumAddMode: showsDrumPad ? drumAddMode : nil,
                tapDrumAddAction: tapDrumAddAction
            )
        default:
            // detailToolbar bakes in .padding(.horizontal, 52) — cancel it so
            // the HorizontalContextToolbar can span the full panel width on iPhone.
            detailToolbar
                .padding(.horizontal, -52)
        }
    }

    @ViewBuilder
    private var compactLandscapeDetailToolbar: some View {
        switch selectedToolCategory {
        case .notes, .select:
            ScoreReaderKeyboardContextToolbar(
                editingState: editingState,
                pendingPitchClass: pendingPitchClass,
                pendingAccidentalKind: pendingAccidentalKind,
                isBusy: isBusy,
                isCompact: true,
                compactSections: .optionsOnly,
                applyDurationAction: applyDurationAction,
                toggleDotAction: toggleDotAction,
                toggleRestAction: toggleRestAction,
                deleteSelectionAction: deleteSelectionAction,
                toggleTieAction: toggleTieAction,
                addTupletAction: addTupletAction,
                stackedChordInputEnabled: stackedChordInputEnabled,
                toggleStackedChordInputAction: toggleStackedChordInputAction,
                setPitchClassAction: setPitchClassAction,
                prepareAccidentalAction: prepareAccidentalAction,
                changeAccidentalAction: changeAccidentalAction,
                preferFlats: $preferFlats,
                moreNoteToolAction: moreNoteToolAction,
                setCurrentVoiceAction: setCurrentVoiceAction,
                drumAddMode: showsDrumPad ? drumAddMode : nil,
                tapDrumAddAction: tapDrumAddAction
            )

        case .repeats:
            HStack(spacing: 8) {
                ScoreReaderRepeatContextToolbar(
                    isEnabled: hasSelection && !isBusy,
                    addRepeatJumpAction: addRepeatJumpAction
                )
                .frame(maxWidth: .infinity, alignment: .leading)

                if isMeasureSelection {
                    Menu {
                        if isFirstMeasureSelection {
                            Button(isPickupMeasureSelection ? AriaStrings.text("Edit Pickup Measure...") : AriaStrings.text("Convert to Pickup Measure"), action: openPickupMeasureAction)
                        }
                        Button(AriaStrings.text("Clear"), action: clearSelectedMeasureAction)
                        Button(AriaStrings.text("Add Measure"), action: addMeasureAction)
                        Button(AriaStrings.text("Add Multiple Measures"), action: addMultipleMeasuresAction)
                        Button(AriaStrings.text("Copy"), action: copySelectedMeasureRangeAction)
                        Button(AriaStrings.text("Cut"), action: cutSelectedMeasureRangeAction)
                        Button(AriaStrings.text("Paste"), action: pasteMeasureRangeAction)
                        Button(AriaStrings.text("Delete Measure"), role: .destructive, action: removeSelectedMeasureAction)
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color(red: 0.0, green: 0.38, blue: 0.95))
                            .frame(width: 42, height: 42)
                            .background(Color.white.opacity(0.80), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(Color.blue.opacity(0.18), lineWidth: 0.5)
                            }
                    }
                    .buttonStyle(.plain)
                    .disabled(isBusy)
                }
            }

        case .text:
            ScoreReaderTextContextToolbar(
                isEnabled: hasSelection && !isBusy,
                addTextAction: addTextAction,
                openChordEntryAction: {
                    selectedToolCategory = .chord
                },
                openLyricsEntryAction: openLyricsEntryAction,
                openTempoEditorAction: openTempoEditorAction,
                fingeringEnabled: editingState.selection?.canEditFingering == true && !isBusy,
                openFingeringAction: openFingeringAction
            )

        case .expression:
            ScoreReaderExpressionContextToolbar(
                hasSelection: hasSelection && !isBusy,
                hasNoteSelection: expressionArticulationEnabled,
                supportsBowingArticulations: supportsBowingArticulations,
                addExpressionAction: addExpressionAction
            )

        case .layout:
            ScoreReaderLayoutContextToolbar(
                isEnabled: hasSelection && !isBusy,
                canOpenAutoBreaks: !isBusy,
                canOpenGlobalLayoutSettings: !isBusy,
                createMultiMeasureRests: editingState.createMultiMeasureRests,
                hideEmptyStaves: editingState.hideEmptyStaves,
                addLayoutBreakAction: addLayoutBreakAction,
                removeLayoutBreakAction: removeLayoutBreakAction,
                updateLayoutOptionsAction: updateLayoutOptionsAction,
                openAutoBreaksAction: openAutoBreaksAction,
                openInstrumentLayoutAction: openInstrumentLayoutAction,
                openPageSettingsAction: openPageSettingsAction
            )

        case .more:
            ScoreReaderMoreContextToolbar(
                isEnabled: !isBusy,
                canFillWithSlashes: editingState.selection?.canFillWithSlashes == true && !isBusy,
                canReplaceWithRhythmicSlashes: hasSelection && !isBusy,
                openAddInstrumentAction: openAddInstrumentAction,
                openTransposeScoreAction: openTransposeScoreAction,
                removeSelectedInstrumentAction: removeSelectedInstrumentAction,
                openClefEditorAction: openClefEditorAction,
                openScoreSetupAction: openScoreSetupAction,
                openTempoEditorAction: openTempoEditorAction,
                openTimeSignatureAction: openTimeSignatureAction,
                openKeySignatureAction: openKeySignatureAction,
                openPickupMeasureAction: openCreatePickupMeasureAction,
                fillSelectionWithSlashesAction: fillSelectionWithSlashesAction,
                replaceSelectionWithRhythmicSlashesAction: replaceSelectionWithRhythmicSlashesAction,
                concertPitchEnabled: concertPitchEnabled,
                showsConcertPitchControl: showsConcertPitchControl,
                toggleConcertPitchAction: toggleConcertPitchAction
            )

        case .chord, .lyrics, .fingering:
            compactDetailToolbar
        }
    }

    private var compactLandscapeDurationToolbar: some View {
        ScoreReaderKeyboardContextToolbar(
            editingState: editingState,
            pendingPitchClass: pendingPitchClass,
            pendingAccidentalKind: pendingAccidentalKind,
            isBusy: isBusy,
            isCompact: true,
            compactSections: .durationOnly,
            applyDurationAction: applyDurationAction,
            toggleDotAction: toggleDotAction,
            toggleRestAction: toggleRestAction,
            deleteSelectionAction: deleteSelectionAction,
            toggleTieAction: toggleTieAction,
            addTupletAction: addTupletAction,
            stackedChordInputEnabled: stackedChordInputEnabled,
            toggleStackedChordInputAction: toggleStackedChordInputAction,
            setPitchClassAction: setPitchClassAction,
            prepareAccidentalAction: prepareAccidentalAction,
            changeAccidentalAction: changeAccidentalAction,
            preferFlats: $preferFlats,
            moreNoteToolAction: moreNoteToolAction,
            setCurrentVoiceAction: setCurrentVoiceAction,
            drumAddMode: showsDrumPad ? drumAddMode : nil,
            tapDrumAddAction: tapDrumAddAction
        )
    }

    private var modeToolbar: some View {
        ScoreReaderModeToolbar(
            isBusy: isBusy,
            selectedToolCategory: $selectedToolCategory,
            selectModeAction: {
                selectedToolCategory = .select
                selectModeAction()
            },
            noteInputModeAction: {
                selectedToolCategory = .notes
                noteInputModeAction()
            },
            isMeasureSelection: isMeasureSelection,
            isSingleMeasureSelection: isSingleMeasureSelection,
            // Narrower tabs in a window under 1000 pt (an iPad in portrait, an open iPhone
            // Duo), so longer translations fit instead of being cut off.
            isTight: AriaWindowLayout.shared.windowSize.width < 1000
        )
    }

    private var compactModeToolbar: some View {
        ScoreReaderModeToolbar(
            isBusy: isBusy,
            isCompact: true,
            selectedToolCategory: $selectedToolCategory,
            selectModeAction: {
                selectedToolCategory = .select
                selectModeAction()
            },
            noteInputModeAction: {
                selectedToolCategory = .notes
                noteInputModeAction()
            },
            isMeasureSelection: isMeasureSelection,
            isSingleMeasureSelection: isSingleMeasureSelection
        )
    }

    private var previousNextControls: some View {
        ScoreReaderPreviousNextControls(
            isEnabled: canNavigateSelection && !isBusy,
            previousAction: selectPreviousElementAction,
            nextAction: selectNextElementAction
        )
    }

    private var voiceSelectorSlot: some View {
        HStack(spacing: 0) {
            voiceSelector
        }
        .frame(width: 70, alignment: .trailing)
    }

    private var voiceSelector: some View {
        Group {
            if selectedToolCategory == .notes {
                ScoreReaderVoiceSelector(
                    currentVoice: editingState.currentVoice,
                    isEnabled: !isBusy,
                    action: setCurrentVoiceAction
                )
            }
        }
    }

    private var toolbarFallbackControlsWidth: CGFloat {
        selectedToolCategory == .notes ? 520 : 440
    }

    private var topMenuSideSlotWidth: CGFloat {
        selectedToolCategory == .notes ? 152 : 126
    }

    private var isCompactPhoneLayout: Bool {
        AriaWindowLayout.shared.usesPhoneLayout
    }

    private var isCompactPhoneLandscapeLayout: Bool {
        isCompactPhoneLayout && verticalSizeClass == .compact
    }

    private var undoRedoControls: some View {
        ScoreReaderUndoRedoControls(
            canUndo: editingState.canUndo,
            canRedo: editingState.canRedo,
            isBusy: isBusy,
            undoAction: undoAction,
            redoAction: redoAction
        )
    }

    private var keyboardEnabled: Bool {
        guard !editingState.activeStaffIsPercussion else {
            return false
        }
        return editingState.noteInputEnabled
        || editingState.selection?.canChangePitch == true
        || editingState.selection?.kind == .rest
        || editingState.selection?.kind == .measure
    }

    private var showsCompactPitchInputArea: Bool {
        selectedToolCategory == .notes || selectedToolCategory == .select
    }

    private var hasSelection: Bool {
        editingState.selection != nil
    }

    private var isMeasureSelection: Bool {
        editingState.selection?.kind == .measure
    }

    private var isSingleMeasureSelection: Bool {
        editingState.selection?.kind == .measure && editingState.selection?.isSingleMeasure == true
    }

    private var isFirstMeasureSelection: Bool {
        editingState.selection?.isFirstMeasure == true
    }

    private var isPickupMeasureSelection: Bool {
        editingState.selection?.isPickupMeasure == true
    }

    private var canNavigateSelection: Bool {
        editingState.selection?.kind == .note || editingState.selection?.kind == .rest
    }

    private var lyricEntryEnabled: Bool {
        editingState.selection?.kind == .note
        || (editingState.selection?.kind == .text && editingState.selection?.textKind == "Lyrics")
    }

    private var pitchEditEnabled: Bool {
        guard !editingState.activeStaffIsPercussion else {
            return false
        }
        return editingState.selection?.canChangePitch == true
        || editingState.noteInputEnabled
        || editingState.selection?.kind == .measure
    }

    private var showsPercussionUnsupportedNotice: Bool {
        editingState.activeStaffIsPercussion && editingState.drumPads.isEmpty
    }

    /// Percussion staves get the drum pad in the keyboard's place.
    private var showsDrumPad: Bool {
        editingState.activeStaffIsPercussion && !editingState.drumPads.isEmpty
    }

    // The pad only shows with a drum staff active, and it stays live while an edit runs, so
    // fast taps queue up in order instead of being dropped.
    private var drumPadEnabled: Bool {
        true
    }

    private func drumPad(targetPadWidth: CGFloat, tallPadWidth: CGFloat? = nil, showsShortcuts: Bool) -> some View {
        ScoreReaderDrumPad(
            pads: editingState.drumPads,
            activePitch: editingState.activeDrumPitch,
            isEnabled: drumPadEnabled,
            showsShortcuts: showsShortcuts,
            targetPadWidth: targetPadWidth,
            tallPadWidth: tallPadWidth,
            addsToBeat: drumAddMode != .off,
            action: enterDrumAction,
            addAction: addDrumAction
        )
    }

    private var activePitchClass: Int? {
        editingState.noteInputEnabled ? (pendingPitchClass ?? editingState.selection?.pitchClass) : editingState.selection?.pitchClass
    }

    private var activeMIDIPitch: Int? {
        editingState.noteInputEnabled ? (pendingMIDIPitch ?? editingState.selection?.midiPitch) : editingState.selection?.midiPitch
    }

    private var activeChordMIDIPitches: [Int] {
        guard stackedChordInputEnabled else {
            return []
        }

        if let chordMidiPitches = editingState.selection?.chordMidiPitches, !chordMidiPitches.isEmpty {
            return chordMidiPitches
        }

        return pendingMIDIPitch.map { [$0] } ?? []
    }

    private func handlePitchKeyboardTap(_ key: PianoKeyboardKey) {
        if stackedChordInputEnabled && activeChordMIDIPitches.contains(key.midiPitch) {
            removeChordPitchAction(key.midiPitch)
        } else {
            setKeyboardPitchAction(key.pitchClass, key.midiPitch, preferFlats)
        }
    }

    private var selectedDuration: ScoreNoteDuration {
        editingState.noteInputEnabled ? editingState.duration : (editingState.selection?.duration ?? editingState.duration)
    }

    private var selectedIsRest: Bool {
        editingState.noteInputEnabled ? editingState.noteInputInsertsRests : editingState.selection?.kind == .rest
    }

    private var selectedAccidental: ScoreAccidentalKind? {
        editingState.selection?.accidentalKind
    }

    private var expressionArticulationEnabled: Bool {
        guard let selection = editingState.selection else {
            return false
        }

        return (selection.kind == .note || selection.kind == .measure) && !isBusy
    }

    private var supportsBowingArticulations: Bool {
        editingState.selection?.supportsBowingArticulations == true
    }
}

struct ScoreReaderCompactPanelEmbeddedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var scoreReaderCompactPanelEmbedded: Bool {
        get { self[ScoreReaderCompactPanelEmbeddedKey.self] }
        set { self[ScoreReaderCompactPanelEmbeddedKey.self] = newValue }
    }
}

private extension View {
    @ViewBuilder
    func scoreReaderCompactNoteEntryPanelBackground() -> some View {
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: 28,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: 28,
            style: .continuous
        )

        if #available(iOS 26.0, *) {
            self
                .background(Color.white.opacity(0.22), in: shape)
                .glassEffect(.regular, in: shape)
                .overlay {
                    shape
                        .stroke(Color.white.opacity(0.38), lineWidth: 0.8)
                        .allowsHitTesting(false)
                }
                .ariaShapeShadow(opacity: 0.10, radius: 20, y: 8,
                                 topLeading: 28, topTrailing: 28, bottomTrailing: 0, bottomLeading: 0)
        } else {
            self
                .background(.regularMaterial, in: shape)
                .overlay {
                    shape
                        .stroke(Color.black.opacity(0.08), lineWidth: 0.6)
                        .allowsHitTesting(false)
                }
                .ariaShapeShadow(opacity: 0.08, radius: 14, y: 6,
                                 topLeading: 28, topTrailing: 28, bottomTrailing: 0, bottomLeading: 0)
        }
    }

    /// iPad note-entry dock: a single frosted glass slab with rounded top corners,
    /// matching the iPhone panel treatment instead of the old flat cream slab.
    @ViewBuilder
    func scoreReaderRegularNoteEntryPanelBackground() -> some View {
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: 28,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: 28,
            style: .continuous
        )

        if #available(iOS 26.0, *) {
            self
                .background(Color.white.opacity(0.18), in: shape)
                .glassEffect(.regular, in: shape)
                .overlay(alignment: .top) {
                    shape
                        .stroke(Color.white.opacity(0.32), lineWidth: 0.8)
                        .allowsHitTesting(false)
                }
                .ariaShapeShadow(opacity: 0.10, radius: 24, y: -6,
                                 topLeading: 28, topTrailing: 28, bottomTrailing: 0, bottomLeading: 0)
                .ignoresSafeArea(.container, edges: .bottom)
        } else {
            self
                .background(.regularMaterial, in: shape)
                .overlay(alignment: .top) {
                    shape
                        .stroke(Color.black.opacity(0.09), lineWidth: 0.7)
                        .allowsHitTesting(false)
                }
                .ariaShapeShadow(opacity: 0.08, radius: 18, y: -5,
                                 topLeading: 28, topTrailing: 28, bottomTrailing: 0, bottomLeading: 0)
                .ignoresSafeArea(.container, edges: .bottom)
        }
    }
}
