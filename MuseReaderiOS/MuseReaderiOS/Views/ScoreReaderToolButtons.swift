import SwiftUI

struct ScoreReaderModeToolbar: View {
    let isBusy: Bool
    var isCompact = false
    @Binding var selectedToolCategory: ScoreReaderToolCategory
    let selectModeAction: () -> Void
    let noteInputModeAction: () -> Void
    let isMeasureSelection: Bool
    let isSingleMeasureSelection: Bool
    /// Narrower tabs, so the toolbar and its side controls fit one row on an Android tablet
    /// in portrait (iOS fits them by shrinking the labels, which Android doesn't).
    var isTight = false

    private struct ReuseKey: Equatable {
        let isBusy: Bool
        let isCompact: Bool
        let isTight: Bool
        let selectedToolCategory: ScoreReaderToolCategory
        let isMeasureSelection: Bool
        let isSingleMeasureSelection: Bool
    }

    var body: some View {
        // Android: the mode bar looks the same after a note edit; don't rebuild it (BUG-051).
        content.ariaAndroidReuse(ReuseKey(
            isBusy: isBusy, isCompact: isCompact, isTight: isTight,
            selectedToolCategory: selectedToolCategory,
            isMeasureSelection: isMeasureSelection,
            isSingleMeasureSelection: isSingleMeasureSelection))
    }

    private var content: some View {
        Group {
            if isCompact {
                HStack(spacing: 0) {
                    compactButtons
                }
                .frame(maxWidth: .infinity)
                .frame(height: ScoreReaderCompactModeMetrics.cellHeight)
            } else {
                HStack(spacing: 0) {
                    regularButtons
                }
            }
        }
        .padding(.horizontal, isCompact ? 0 : (isTight ? 4 : 10))
        .padding(.vertical, isCompact ? 0 : 8)
        .frame(maxWidth: isCompact ? .infinity : nil)
        .modifier(ScoreReaderModeToolbarChromeModifier(isCompact: isCompact))
    }

    @ViewBuilder
    private var regularButtons: some View {
        ScoreReaderModeToolbarButton(title: AriaStrings.text("Note\nEntry"), systemImage: "music.note.list", showsPlusBadge: true, isActive: selectedToolCategory == .notes, isEnabled: categoryEnabled(.notes), isTight: isTight, action: noteInputModeAction)
        ScoreReaderModeToolbarButton(title: AriaStrings.text("toolbar.short.select"), systemImage: "cursorarrow", isActive: selectedToolCategory == .select, isEnabled: !isBusy, isTight: isTight, action: selectModeAction)

        Divider()
            .frame(height: 34)
            .padding(.horizontal, isTight ? 3 : 6)

        categoryButton(.repeats, title: AriaStrings.text("Repeats"), systemImage: "repeat")
        categoryButton(.text, title: AriaStrings.text("Text"), systemImage: "textformat")
        categoryButton(.expression, title: AriaStrings.text("Expression"), textSymbol: "f")
        categoryButton(.layout, title: AriaStrings.text("Layout"), systemImage: "square.grid.2x2")
        categoryButton(.more, title: AriaStrings.text("More"), systemImage: "ellipsis")
    }

    @ViewBuilder
    private var compactButtons: some View {
        compactCategoryButton(.notes, title: AriaStrings.text("Note"), systemImage: "music.note", showsPlusBadge: true, action: noteInputModeAction)
        compactSelectButton
        compactCategoryButton(.text, title: AriaStrings.text("Text"), systemImage: "textformat")
        compactCategoryButton(.repeats, title: AriaStrings.text("toolbar.short.repeats"), systemImage: "repeat")
        compactCategoryButton(.expression, title: AriaStrings.text("Expr"), textSymbol: "f")
        compactCategoryButton(.layout, title: AriaStrings.text("toolbar.short.layout"), systemImage: "square.grid.2x2")
        compactCategoryButton(.more, title: AriaStrings.text("More"), systemImage: "ellipsis")
    }

    private func categoryButton(_ category: ScoreReaderToolCategory, title: String, systemImage: String? = nil, textSymbol: String? = nil) -> some View {
        ScoreReaderModeToolbarButton(title: title, systemImage: systemImage, textSymbol: textSymbol, isActive: compactCategoryIsActive(category), isEnabled: categoryEnabled(category), isTight: isTight, action: {
            selectModeAction()
            selectedToolCategory = category
        })
    }

    private func compactCategoryButton(_ category: ScoreReaderToolCategory, title: String, systemImage: String? = nil, textSymbol: String? = nil, showsPlusBadge: Bool = false, action: (() -> Void)? = nil) -> some View {
        ScoreReaderCompactModeToolbarButton(title: title, systemImage: systemImage, textSymbol: textSymbol, showsPlusBadge: showsPlusBadge, isActive: compactCategoryIsActive(category), isEnabled: categoryEnabled(category), action: {
            if let action {
                selectedToolCategory = category
                action()
            } else {
                selectModeAction()
                selectedToolCategory = category
            }
        })
    }

    private var compactSelectButton: some View {
        Button {
            selectModeAction()
            selectedToolCategory = .select
        } label: {
            ScoreReaderCompactModeToolbarLabel(
                title: AriaStrings.text("toolbar.short.select"),
                systemImage: "cursorarrow",
                isActive: selectedToolCategory == .select
            )
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .frame(height: ScoreReaderCompactModeMetrics.cellHeight)
        .disabled(isBusy)
        .opacity(isBusy ? 0.42 : 1)
    }

    private func compactCategoryIsActive(_ category: ScoreReaderToolCategory) -> Bool {
        if category == .text {
            return selectedToolCategory == .text || selectedToolCategory == .chord || selectedToolCategory == .lyrics || selectedToolCategory == .fingering
        }

        return selectedToolCategory == category
    }

    private func categoryEnabled(_ category: ScoreReaderToolCategory) -> Bool {
        guard !isBusy else {
            return false
        }

        guard isMeasureSelection else {
            return true
        }

        if isSingleMeasureSelection {
            return true
        }

        return category == .repeats || category == .expression || category == .layout || category == .more
    }
}

struct ScoreReaderModeToolbarChromeModifier: ViewModifier {
    let isCompact: Bool

    func body(content: Content) -> some View {
        if isCompact {
            content
        } else {
            content
                .scoreReaderModeChooserBackground(cornerRadius: 12)
                .ariaShapeShadow(opacity: 0.10, radius: 12, y: 4, cornerRadius: 12)
        }
    }
}

enum ScoreReaderCompactModeMetrics {
    static let cellHeight: CGFloat = 62
    static let iconSlotHeight: CGFloat = 24
    static let highlightCornerRadius: CGFloat = 10
}

private extension View {
    @ViewBuilder
    func scoreReaderModeChooserBackground(cornerRadius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        self
            .background(AriaColor.panel.opacity(0.72), in: shape)
            .overlay {
                shape
                    .stroke(AriaColor.ink.opacity(0.06), lineWidth: 0.7)
                    .allowsHitTesting(false)
            }
    }

    /// Selection chip for compact mode tabs. The parent distributes all tabs
    /// evenly so the complete mobile mode bar remains visible without scrolling.
    func scoreReaderCompactModeCellHighlight(isActive: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: ScoreReaderCompactModeMetrics.highlightCornerRadius, style: .continuous)

        return frame(maxWidth: .infinity)
        .frame(height: ScoreReaderCompactModeMetrics.cellHeight)
        .background {
            if isActive {
                shape
                    .fill(AriaColor.dynamic(light: Color(red: 0.88, green: 0.94, blue: 1.0), dark: Color(red: 0.13, green: 0.24, blue: 0.40)))
                shape
                    .stroke(Color.blue.opacity(0.28), lineWidth: 0.8)
            }
        }
    }

    @ViewBuilder
    func scoreReaderActiveModeSelection(isActive: Bool, cornerRadius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        if isActive {
            self.background {
                shape
                    .fill(AriaColor.dynamic(light: Color(red: 0.88, green: 0.94, blue: 1.0), dark: Color(red: 0.13, green: 0.24, blue: 0.40)))
                shape
                    .stroke(Color.blue.opacity(0.28), lineWidth: 0.8)
            }
        } else {
            self
        }
    }
}

struct ScoreReaderCompactModeToolbarButton: View {
    let title: String
    var systemImage: String? = nil
    var textSymbol: String? = nil
    var showsPlusBadge: Bool = false
    let isActive: Bool
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ScoreReaderCompactModeToolbarLabel(
                title: title,
                systemImage: systemImage,
                textSymbol: textSymbol,
                showsPlusBadge: showsPlusBadge,
                isActive: isActive
            )
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .frame(height: ScoreReaderCompactModeMetrics.cellHeight)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
    }
}

struct ScoreReaderCompactModeToolbarLabel: View {
    let title: String
    var systemImage: String? = nil
    var textSymbol: String? = nil
    var showsPlusBadge = false
    let isActive: Bool

    private struct LookKey: Equatable {
        let title: String
        let systemImage: String?
        let textSymbol: String?
        let showsPlusBadge: Bool
        let isActive: Bool
    }

    var body: some View {
        // Android: the bar re-runs on every note while it looks the same; reuse the labels.
        content.ariaAndroidReuse(LookKey(title: title, systemImage: systemImage, textSymbol: textSymbol,
                                         showsPlusBadge: showsPlusBadge, isActive: isActive))
    }

    private var content: some View {
        VStack(spacing: 3) {
            ZStack(alignment: .bottomTrailing) {
                Group {
                    if let systemImage {
                        Image(systemName: systemImage)
                            .font(.system(size: 18, weight: .semibold))
                    } else if let textSymbol {
                        Text(textSymbol)
                            .font(.system(size: 23, weight: .bold, design: .serif))
                            .italic()
                            .rotationEffect(.degrees(-3))
                            .naturalSizeOnAndroid()
                    }
                }
                .frame(width: ScoreReaderCompactModeMetrics.iconSlotHeight, height: ScoreReaderCompactModeMetrics.iconSlotHeight)

                if showsPlusBadge {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 9, weight: .bold))
                        .background(AriaColor.panel, in: Circle())
                        .offset(x: 4, y: 2)
                }
            }
            .frame(width: ScoreReaderCompactModeMetrics.iconSlotHeight, height: ScoreReaderCompactModeMetrics.iconSlotHeight)

            Text(title)
                .font(.system(size: 9, weight: isActive ? .semibold : .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.66)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
        .frame(height: ScoreReaderCompactModeMetrics.cellHeight)
        .foregroundStyle(isActive ? Color(red: 0.0, green: 0.48, blue: 1.0) : AriaColor.ink.opacity(0.82))
        .scoreReaderCompactModeCellHighlight(isActive: isActive)
        .contentShape(Rectangle())
    }
}

extension String {
    /// Lines a short tool label may take. A single word stays on one line and shrinks rather
    /// than break in the middle; a label with spaces, a long word with a soft hyphen at its
    /// joint (German "Auflösungs\u{00AD}zeichen"), or Japanese, which breaks between kana,
    /// may take a second line.
    var toolLabelLineLimit: Int {
        contains { character in
            character.isWhitespace || character == "\u{00AD}"
                || character.unicodeScalars.contains { (0x3040...0x30FF).contains($0.value) || (0x4E00...0x9FFF).contains($0.value) }
        } ? 2 : 1
    }
}

struct ScoreReaderModeToolbarButton: View {
    let title: String
    var systemImage: String? = nil
    var textSymbol: String? = nil
    var showsPlusBadge = false
    let isActive: Bool
    let isEnabled: Bool
    var isTight = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: isTight ? 4 : 7) {
                ZStack(alignment: .bottomTrailing) {
                    if let systemImage {
                        Image(systemName: systemImage)
                            .font(.system(size: 17, weight: .semibold))
                    } else if let textSymbol {
                        Text(textSymbol)
                            .font(.system(size: 19, weight: .bold, design: .serif))
                            .italic()
                            .rotationEffect(.degrees(-3))
                            .baselineOffset(-1)
                            .naturalSizeOnAndroid()
                    }
                    if showsPlusBadge {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 9, weight: .bold))
                            .background(AriaColor.panel, in: Circle())
                            .offset(x: 5, y: 4)
                    }
                }
                .frame(width: 22, height: 22)
                Text(title)
                    .font(.system(size: isTight ? 11 : 12, weight: .medium))
                    .lineLimit(title.toolLabelLineLimit)
                    .multilineTextAlignment(.leading)
                    .minimumScaleFactor(0.58)
            }
            .foregroundStyle(isActive ? Color(red: 0.08, green: 0.42, blue: 0.92) : AriaColor.ink.opacity(0.78))
            .frame(height: 34)
            .padding(.horizontal, isTight ? 6 : 11)
            .scoreReaderActiveModeSelection(isActive: isActive, cornerRadius: 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
    }
}

struct ScoreReaderUndoRedoControls: View {
    let canUndo: Bool
    let canRedo: Bool
    let isBusy: Bool
    let undoAction: () -> Void
    let redoAction: () -> Void

    private struct ReuseKey: Equatable {
        let canUndo: Bool
        let canRedo: Bool
        let isBusy: Bool
    }

    var body: some View {
        // Android: skip rebuilding while undo and redo stay the same (BUG-051).
        content.ariaAndroidReuse(ReuseKey(canUndo: canUndo, canRedo: canRedo, isBusy: isBusy))
    }

    private var content: some View {
        HStack(spacing: 4) {
            Button(action: undoAction) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .disabled(!canUndo || isBusy)
            .opacity(canUndo && !isBusy ? 1 : 0.38)
            .accessibilityLabel(AriaStrings.text("Undo"))

            Button(action: redoAction) {
                Image(systemName: "arrow.uturn.forward")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .disabled(!canRedo || isBusy)
            .opacity(canRedo && !isBusy ? 1 : 0.38)
            .accessibilityLabel(AriaStrings.text("Redo"))
        }
        .buttonStyle(.plain)
        .foregroundStyle(AriaColor.ink.opacity(0.78))
    }
}

struct ScoreReaderPreviousNextControls: View {
    let isEnabled: Bool
    let previousAction: () -> Void
    let nextAction: () -> Void

    var body: some View {
        // Android: skip rebuilding while it stays enabled or disabled (BUG-051).
        content.ariaAndroidReuse(isEnabled)
    }

    private var content: some View {
        HStack(spacing: 4) {
            Button(action: previousAction) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(AriaStrings.text("Select Previous"))

            Button(action: nextAction) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(AriaStrings.text("Select Next"))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.38)
        .foregroundStyle(AriaColor.ink.opacity(0.78))
    }
}

struct ScoreReaderVoiceSelector: View {
    @State var isExpanded = false

    let currentVoice: Int
    let isEnabled: Bool
    let action: (Int) -> Void

    private var currentVoiceChip: some View {
        Text("\(currentVoice + 1)")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(voiceForegroundColor(currentVoice, isSelected: true))
            .frame(width: 34, height: 34)
            .background {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(voiceBackgroundColor(currentVoice, isSelected: true))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(voiceStrokeColor(currentVoice, isSelected: true), lineWidth: 0.75)
            }
            .contentShape(Rectangle())
    }

    var body: some View {
        #if os(Android)
        // Android: a dropdown menu of the other voices (iOS: a popover row).
        Menu {
            ForEach(0..<4, id: \.self) { voice in
                if voice != currentVoice {
                    Button(AriaStrings.text("Voice {0}", String(describing: voice + 1))) {
                        action(voice)
                    }
                }
            }
        } label: {
            currentVoiceChip
        }
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
        .accessibilityLabel(AriaStrings.text("Voice {0}", String(describing: currentVoice + 1)))
        #else
        Button {
            isExpanded = true
        } label: {
            currentVoiceChip
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
        .accessibilityLabel(AriaStrings.text("Voice {0}", String(describing: currentVoice + 1)))
        .popover(isPresented: $isExpanded, attachmentAnchor: .point(.top), arrowEdge: .bottom) {
            HStack(spacing: 8) {
                ForEach(0..<4, id: \.self) { voice in
                    if voice != currentVoice {
                        Button {
                            isExpanded = false
                            action(voice)
                        } label: {
                            Text("\(voice + 1)")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(voiceForegroundColor(voice, isSelected: false))
                                .frame(width: 38, height: 38)
                                .background {
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(voiceBackgroundColor(voice, isSelected: false))
                                }
                                .overlay {
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .stroke(voiceStrokeColor(voice, isSelected: false), lineWidth: 1)
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(AriaStrings.text("Voice {0}", String(describing: voice + 1)))
                    }
                }
            }
            .padding(10)
            .presentationCompactPopoverWhenAvailable()
        }
        #endif
    }

    private func voiceForegroundColor(_ voice: Int, isSelected: Bool) -> Color {
        if voice == 0 {
            return Color.black.opacity(isSelected ? 0.82 : 0.72)
        }

        return isSelected ? AriaColor.panel : voiceColor(voice)
    }

    private func voiceBackgroundColor(_ voice: Int, isSelected: Bool) -> Color {
        if voice == 0 {
            return AriaColor.panel.opacity(isSelected ? 0.84 : 0.78)
        }

        return isSelected ? voiceColor(voice) : AriaColor.panel.opacity(0.82)
    }

    private func voiceStrokeColor(_ voice: Int, isSelected: Bool) -> Color {
        if voice == 0 {
            return Color.black.opacity(isSelected ? 0.18 : 0.14)
        }

        return isSelected ? AriaColor.panel.opacity(0.35) : voiceColor(voice).opacity(0.45)
    }

    private func voiceColor(_ voice: Int) -> Color {
        switch voice {
        case 1:
            return Color(red: 0.0, green: 0.50, blue: 0.0)
        case 2:
            return Color(red: 0.77, green: 0.25, blue: 0.0)
        case 3:
            return Color(red: 0.76, green: 0.10, blue: 0.54)
        default:
            return Color(red: 0.0, green: 0.40, blue: 0.75)
        }
    }
}

struct ScoreReaderSideAccidentalButton: View {
    let textSymbol: String
    let isSelected: Bool
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(textSymbol)
                .font(.system(size: 25, weight: .medium))
                .foregroundStyle(isSelected ? Color(red: 0.08, green: 0.35, blue: 0.88) : AriaColor.ink.opacity(0.82))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(isSelected ? AriaColor.dynamic(light: Color(red: 0.86, green: 0.92, blue: 1.0), dark: Color(red: 0.13, green: 0.24, blue: 0.40)) : Color.clear)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
    }
}

struct ScoreReaderPitchNudgePair: View {
    let title: String
    /// Screen reader names: the arrows look the same in both pairs.
    let upLabel: String
    let downLabel: String
    let isEnabled: Bool
    let upAction: () -> Void
    let downAction: () -> Void

    var body: some View {
        VStack(spacing: 5) {
            Text(title.uppercased())
                .font(.system(size: 8.5, weight: .semibold))
                .tracking(0.4)
                .foregroundStyle(AriaColor.ink.opacity(0.42))
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            VStack(spacing: 0) {
                nudgeButton(systemImage: "arrowtriangle.up.fill", label: upLabel, action: upAction)

                Rectangle()
                    .fill(AriaColor.ink.opacity(0.08))
                    .frame(height: 0.75)

                nudgeButton(systemImage: "arrowtriangle.down.fill", label: downLabel, action: downAction)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AriaColor.panel.opacity(0.7), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(AriaColor.ink.opacity(0.07), lineWidth: 0.7)
            }
        }
        .foregroundStyle(AriaColor.ink.opacity(0.74))
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.35)
    }

    private func nudgeButton(systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Rectangle()
                    .fill(Color.white.opacity(0.001))

                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 32, height: 32)
                    .background(AriaColor.ink.opacity(0.045), in: Circle())
            }
            .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(label)
    }
}

struct ScoreReaderNoteEntryGroup<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(AriaColor.ink.opacity(0.55))

            content
        }
    }
}

struct ScoreReaderNotationButton: View {
    let title: String
    var symbol: String? = nil
    var textSymbol: String? = nil
    var systemImage: String? = nil
    let isSelected: Bool
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Group {
                    if let systemImage {
                        Image(systemName: systemImage)
                            .font(.system(size: 18, weight: .semibold))
                    } else if let textSymbol {
                        Text(textSymbol)
                            .font(.system(size: 20, weight: .medium))
                            .naturalSizeOnAndroid()
                    } else if let symbol {
                        Image(systemName: symbol)
                            .font(.system(size: 18, weight: .semibold))
                    }
                }
                .frame(height: 24)

                if !title.isEmpty {
                    Text(title)
                        .font(.system(size: 9, weight: .medium))
                }
            }
            .foregroundStyle(isSelected ? .white : AriaColor.ink.opacity(0.80))
            .frame(width: 52, height: 52)
            .background(
                isSelected ? Color(red: 0.18, green: 0.47, blue: 0.95) : AriaColor.panel,
                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(AriaColor.ink.opacity(0.10), lineWidth: 0.5)
            }
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.42)
    }
}
