//
//  ScoreReaderPitchKeyboard.swift
//  MuseReaderiOS
//

import SwiftUI

struct ScoreReaderWidePitchKeyboard: View {
    @State var lockedStartMIDIPitch: Int?
    @State var naturalKeyOffset = 0
    @State var dragTranslation: CGFloat = 0
    @State var dragStartNaturalKeyOffset: Int?
    #if !os(Android)
    @Environment(\.accessibilityVoiceOverEnabled) var isVoiceOverEnabled
    #endif

    let useFlats: Bool
    let activePitchClass: Int?
    let activeMIDIPitch: Int?
    var activeMIDIPitches: [Int] = []
    let followsActiveMIDIPitch: Bool
    let isEnabled: Bool
    var minimumVisibleNaturalKeyCount = 14
    var maximumVisibleNaturalKeyCount = 22
    var targetWhiteKeyWidth: CGFloat = 48
    var activeAccidentalLabelFontSize: CGFloat = 9
    let action: (PianoKeyboardKey) -> Void

    private let minMIDIPitch = 21
    private let maxMIDIPitch = 108
    private let defaultStartMIDIPitch = 48
    private let maximumBlackKeyWidth: CGFloat = 34
    private let blackKeyHeight: CGFloat = 62
    private let blackKeyTouchHeight: CGFloat = 72

    var body: some View {
        #if os(Android)
        keyboard
        #else
        VStack(spacing: 4) {
            if isVoiceOverEnabled {
                visibleOctaveControls
            }
            keyboard
        }
        #endif
    }

    @ViewBuilder
    private var keyboard: some View {
        #if os(Android) && ARIA_PHONE_AUDIT
        let _ = AndroidPhoneAuditGeometry.evaluate("keyboard")
        #endif
        #if os(Android)
        // On Android the keyboard's own state changes from its drag gesture didn't redraw
        // it (the keys moved only when something else redrew them); an observable counter
        // the drag bumps does.
        let _ = AndroidRedrawTrigger.pitchKeyboard.count
        #endif
        GeometryReader { geometry in
            #if os(Android) && ARIA_PHONE_AUDIT
            let _ = AndroidInteractionTrace.focusedPoint("keyboard_geometry_begin")
            #endif
            let visibleNaturalKeyCount = visibleNaturalKeyCountForWidth(geometry.size.width)
            let keyHeight = max(geometry.size.height, 1)
            // Render one extra natural key on each side (overscan) so keys can
            // slide into and out of the clipped window instead of popping in at
            // the edges. whiteWidth stays based on the *visible* count.
            let renderedKeys = renderedNaturalKeys(visibleNaturalKeyCount: visibleNaturalKeyCount)
            let blackKeys = visibleBlackKeys(for: renderedKeys)
            #if os(Android) && ARIA_PHONE_AUDIT
            let _ = AndroidInteractionTrace.focusedPoint("keyboard_active_midi", value: activeMIDIPitch ?? -1)
            let _ = AndroidInteractionTrace.focusedPoint("keyboard_follows", value: followsActiveMIDIPitch ? 1 : 0)
            let _ = AndroidInteractionTrace.focusedPoint("keyboard_enabled", value: isEnabled ? 1 : 0)
            let _ = AndroidInteractionTrace.focusedPoint("keyboard_first_midi", value: renderedKeys.first?.midiPitch ?? -1)
            let _ = AndroidInteractionTrace.focusedPoint("keyboard_key_count", value: renderedKeys.count + blackKeys.count)
            #endif
            let whiteWidth = geometry.size.width / CGFloat(max(visibleNaturalKeyCount, 1))
            let blackWidth = min(whiteWidth * 0.58, maximumBlackKeyWidth)
            let blackHeight = drawnBlackKeyHeight(keyboardHeight: keyHeight)
            let leadingBufferOffset = -whiteWidth
            #if os(Android)
            let blackKeyTranslation = leadingBufferOffset + dragTranslation
            #else
            let blackKeyTranslation: CGFloat = 0
            #endif

            ZStack(alignment: .topLeading) {
                #if os(Android)
                // Measure keys independently: a constrained Compose Row drops the
                // trailing overscan keys, leaving a blank strip after the left shift.
                ForEach(Array(renderedKeys.enumerated()), id: \.offset) { index, key in
                    #if os(Android) && ARIA_PHONE_AUDIT
                    let _ = AndroidInteractionTrace.focusedPoint("keyboard_white_begin")
                    #endif
                    naturalKeyView(key, width: whiteWidth, height: keyHeight)
                        .offset(x: whiteWidth * CGFloat(index) + leadingBufferOffset + dragTranslation)
                    #if os(Android) && ARIA_PHONE_AUDIT
                    let _ = AndroidInteractionTrace.focusedPoint("keyboard_white_end")
                    #endif
                }
                #else
                HStack(spacing: 0) {
                    ForEach(Array(renderedKeys.enumerated()), id: \.offset) { index, key in
                        // The first and last keys are overscan, outside the visible piano.
                        accessibleKey(
                            naturalKeyView(key, width: whiteWidth, height: keyHeight),
                            midiPitch: key.midiPitch,
                            isVisible: !key.isPlaceholder && index > 0 && index < renderedKeys.count - 1,
                            visibleNaturalKeyCount: visibleNaturalKeyCount
                        )
                    }
                }
                #endif

                ForEach(blackKeys, id: \.midiPitch) { key in
                    #if os(Android) && ARIA_PHONE_AUDIT
                    let _ = AndroidInteractionTrace.focusedPoint("keyboard_black_begin")
                    #endif
                    #if os(Android)
                    blackKeyView(key, width: blackWidth, height: blackHeight)
                        .offset(x: whiteWidth * CGFloat(key.leftNaturalIndex + 1) - (blackWidth / 2) + blackKeyTranslation)
                    #else
                    accessibleKey(
                        blackKeyView(key, width: blackWidth, height: blackHeight),
                        midiPitch: key.midiPitch,
                        isVisible: key.leftNaturalIndex > 0 && key.leftNaturalIndex < renderedKeys.count - 2,
                        visibleNaturalKeyCount: visibleNaturalKeyCount
                    )
                    .offset(x: whiteWidth * CGFloat(key.leftNaturalIndex + 1) - (blackWidth / 2) + blackKeyTranslation)
                    #endif
                    #if os(Android) && ARIA_PHONE_AUDIT
                    let _ = AndroidInteractionTrace.focusedPoint("keyboard_black_end")
                    #endif
                }
            }
            .opacity(isEnabled ? 1 : 0.55)
            #if !os(Android)
            .offset(x: leadingBufferOffset + dragTranslation)
            #endif
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
            .clipped()
            .contentShape(Rectangle())
            #if !os(Android)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(AriaStrings.text("Piano keyboard"))
            #endif
            .gesture(keyboardGesture(geometry: geometry, naturalKeys: renderedKeys, blackKeys: blackKeys, whiteWidth: whiteWidth, blackWidth: blackWidth, visibleNaturalKeyCount: visibleNaturalKeyCount))
            #if os(Android) && ARIA_PHONE_AUDIT
            .background(AndroidPhoneAuditKeyboardProbe(frame: geometry.frame(in: .global),
                pitches: renderedKeys.map(\.midiPitch), keyWidth: whiteWidth,
                translation: leadingBufferOffset + dragTranslation))
            #endif
            .onChangeCompatible(of: activeMIDIPitch) { newValue in
                guard followsActiveMIDIPitch, !staysInPlace else {
                    return
                }
                updateLockedRange(for: newValue, visibleNaturalKeyCount: visibleNaturalKeyCount)
            }
            .onChangeCompatible(of: followsActiveMIDIPitch) { newValue in
                guard newValue, !staysInPlace else {
                    return
                }
                updateLockedRange(for: activeMIDIPitch, visibleNaturalKeyCount: visibleNaturalKeyCount)
            }
            .onChangeCompatible(of: activePitchClass) { newValue in
                keepLockedRangeIfNeeded(activePitchClass: newValue)
            }
            .onAppear {
                if followsActiveMIDIPitch {
                    updateLockedRange(for: activeMIDIPitch, visibleNaturalKeyCount: visibleNaturalKeyCount)
                }
            }
            #if os(Android) && ARIA_PHONE_AUDIT
            let _ = AndroidInteractionTrace.focusedPoint("keyboard_geometry_end")
            #endif
        }
        #if os(Android) && ARIA_PHONE_AUDIT
        let _ = AndroidInteractionTrace.point("evaluate_keyboard_end")
        #endif
    }

    private func naturalKeyView(_ key: PianoNaturalKey, width: CGFloat, height: CGFloat) -> some View {
        VStack {
            Spacer()
            if key.shouldShowLabel {
                Text(key.label)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(Color.black.opacity(0.78))
                    .padding(.bottom, 8)
            }
        }
        .frame(width: width, height: height)
        // An explicit rectangle: inside the glass note-entry panel (iOS 26 and later) a plain color
        // background follows the panel's rounded corners, which rounded the top of every key.
        .background((!key.isPlaceholder && isActive(midiPitch: key.midiPitch)) ? Color(red: 0.88, green: 0.93, blue: 1.0) : Color.white,
                    in: Rectangle())
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color.black.opacity(0.18))
                .frame(width: 1)
        }
    }

    private func blackKeyView(_ key: PianoBlackKey, width: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(isActive(midiPitch: key.midiPitch) ? Color(red: 0.12, green: 0.34, blue: 0.78) : Color(red: 0.08, green: 0.09, blue: 0.10))
                .ariaShapeShadow(opacity: 0.30, radius: 2, y: 1, cornerRadius: 4)

            if isActive(midiPitch: key.midiPitch), hasExactActiveMIDIPitch {
                Text(label(forMIDIPitch: key.midiPitch))
                    .font(.system(size: activeAccidentalLabelFontSize, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.bottom, 5)
            }
        }
        .frame(width: width, height: height)
    }

    /// Full height, except under the octave buttons VoiceOver users get, where the keys are shorter.
    private func drawnBlackKeyHeight(keyboardHeight: CGFloat) -> CGFloat {
        #if os(Android)
        return blackKeyHeight
        #else
        return isVoiceOverEnabled ? min(blackKeyHeight, keyboardHeight * 0.62) : blackKeyHeight
        #endif
    }

    /// With VoiceOver on, the piano moves only when asked: following the selected note would put
    /// another key under VoiceOver's cursor. It still centers on the first note it is given.
    private var staysInPlace: Bool {
        #if os(Android)
        return false
        #else
        return isVoiceOverEnabled && (lockedStartMIDIPitch != nil || naturalKeyOffset != 0)
        #endif
    }

    #if !os(Android)
    // MARK: VoiceOver and Voice Control

    /// The keys are drawn, and one gesture over all of them reads touches, so each needs its own
    /// name and press action. They read from low to high, black keys included.
    private func accessibleKey(
        _ content: some View,
        midiPitch: Int,
        isVisible: Bool,
        visibleNaturalKeyCount: Int
    ) -> some View {
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spokenName(forMIDIPitch: midiPitch, useFlats: useFlats))
            .accessibilityInputLabels(voiceControlNames(forMIDIPitch: midiPitch))
            .accessibilityAddTraits(
                hasExactActiveMIDIPitch && isActive(midiPitch: midiPitch) ? [.isButton, .isSelected] : .isButton
            )
            .accessibilityAction {
                guard isEnabled else {
                    return
                }
                action(PianoKeyboardKey(midiPitch: midiPitch, pitchClass: normalizedPitchClass(midiPitch)))
            }
            .accessibilityAction(named: Text(AriaStrings.text("Piano octave up"))) {
                moveVisibleOctave(by: 1, visibleNaturalKeyCount: visibleNaturalKeyCount)
            }
            .accessibilityAction(named: Text(AriaStrings.text("Piano octave down"))) {
                moveVisibleOctave(by: -1, visibleNaturalKeyCount: visibleNaturalKeyCount)
            }
            .accessibilitySortPriority(Double(-midiPitch))
            .accessibilityHidden(!isVisible)
            .disabled(!isEnabled)
    }

    /// Dragging the piano sideways is a VoiceOver swipe, so these move it instead.
    private var visibleOctaveControls: some View {
        GeometryReader { geometry in
            let visibleNaturalKeyCount = visibleNaturalKeyCountForWidth(geometry.size.width)
            let startIndex = startNaturalIndex(visibleNaturalKeyCount: visibleNaturalKeyCount)
            HStack(spacing: 8) {
                visibleOctaveButton(
                    systemImage: "chevron.left",
                    title: AriaStrings.text("Piano octave down"),
                    canMove: startIndex > minNaturalIndex
                ) {
                    moveVisibleOctave(by: -1, visibleNaturalKeyCount: visibleNaturalKeyCount)
                }
                Text(visibleRangeName(visibleNaturalKeyCount: visibleNaturalKeyCount))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AriaColor.ink.opacity(0.72))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                visibleOctaveButton(
                    systemImage: "chevron.right",
                    title: AriaStrings.text("Piano octave up"),
                    canMove: startIndex < maxStartNaturalIndex(visibleNaturalKeyCount: visibleNaturalKeyCount)
                ) {
                    moveVisibleOctave(by: 1, visibleNaturalKeyCount: visibleNaturalKeyCount)
                }
            }
        }
        .frame(height: 24)
    }

    private func visibleOctaveButton(
        systemImage: String,
        title: String,
        canMove: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(AriaColor.ink.opacity(0.72))
                .frame(width: 56, height: 24)
                .background(AriaColor.ink.opacity(0.08), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .disabled(!canMove)
        .opacity(canMove ? 1 : 0.35)
    }

    private func moveVisibleOctave(by octaves: Int, visibleNaturalKeyCount: Int) {
        let baseNaturalIndex = naturalIndex(forMIDIPitch: lockedStartMIDIPitch ?? defaultStartMIDIPitch)
        let targetStartIndex = clampedStartNaturalIndex(
            startNaturalIndex(visibleNaturalKeyCount: visibleNaturalKeyCount) + octaves * 7,
            visibleNaturalKeyCount: visibleNaturalKeyCount
        )
        dragTranslation = 0
        dragStartNaturalKeyOffset = nil
        naturalKeyOffset = targetStartIndex - baseNaturalIndex
        AriaAccessibilityAnnouncer.announce(
            rangeName(startNaturalIndex: targetStartIndex, visibleNaturalKeyCount: visibleNaturalKeyCount)
        )
    }

    private func visibleRangeName(visibleNaturalKeyCount: Int) -> String {
        rangeName(
            startNaturalIndex: startNaturalIndex(visibleNaturalKeyCount: visibleNaturalKeyCount),
            visibleNaturalKeyCount: visibleNaturalKeyCount
        )
    }

    /// "C4 to C5". Takes the start, because state just set isn't readable back in the same action.
    private func rangeName(startNaturalIndex: Int, visibleNaturalKeyCount: Int) -> String {
        let start = naturalMIDIPitch(forNaturalIndex: startNaturalIndex)
        let end = naturalMIDIPitch(forNaturalIndex: startNaturalIndex + visibleNaturalKeyCount - 1)
        return AriaStrings.text("{0} to {1}", spokenName(forMIDIPitch: start, useFlats: useFlats), spokenName(forMIDIPitch: end, useFlats: useFlats))
    }

    /// "C4", "F sharp 4": the accidental as a word, since speech engines read ♯ and ♭ unevenly.
    private func spokenName(forMIDIPitch midiPitch: Int, useFlats: Bool, includesOctave: Bool = true) -> String {
        let label = Self.label(for: normalizedPitchClass(midiPitch), useFlats: useFlats)
        let letter = String(label.prefix(1))
        let octaveName = includesOctave ? String(octave(forMIDIPitch: midiPitch)) : ""
        guard label.count > 1 else {
            return letter + octaveName
        }
        let name = useFlats
            ? AriaStrings.text("{0} flat {1}", letter, octaveName)
            : AriaStrings.text("{0} sharp {1}", letter, octaveName)
        return name.trimmingCharacters(in: .whitespaces)
    }

    /// What Voice Control users can say after "Tap": the key's name first, then without its
    /// octave, then the other spelling of a black key.
    private func voiceControlNames(forMIDIPitch midiPitch: Int) -> [String] {
        var names: [String] = []
        for flats in [useFlats, !useFlats] {
            for includesOctave in [true, false] {
                let name = spokenName(forMIDIPitch: midiPitch, useFlats: flats, includesOctave: includesOctave)
                if !names.contains(name) {
                    names.append(name)
                }
            }
        }
        return names
    }
    #endif

    private func visibleNaturalKeyCountForWidth(_ width: CGFloat) -> Int {
        guard width > 0 else {
            return minimumVisibleNaturalKeyCount
        }

        let widthBasedCount = Int((width / targetWhiteKeyWidth).rounded(.down))
        return min(max(widthBasedCount, minimumVisibleNaturalKeyCount), maximumVisibleNaturalKeyCount)
    }

    /// Visible keys plus one overscan buffer key on each side. The first
    /// element is the leading buffer (drawn just off the left edge); the view
    /// offsets the whole strip by -whiteWidth so buffer keys live outside the
    /// clipped window until a drag reveals them. Keys whose pitch falls outside
    /// the playable range are returned as non-interactive placeholders so the
    /// geometry stays uniform at the extremes.
    private func renderedNaturalKeys(visibleNaturalKeyCount: Int) -> [PianoNaturalKey] {
        let startIndex = startNaturalIndex(visibleNaturalKeyCount: visibleNaturalKeyCount)
        return (-1...visibleNaturalKeyCount).map { offset in
            let index = startIndex + offset
            let midiPitch = naturalMIDIPitch(forNaturalIndex: index)
            let inRange = midiPitch >= minMIDIPitch && midiPitch <= maxMIDIPitch
            return PianoNaturalKey(
                midiPitch: midiPitch,
                pitchClass: normalizedPitchClass(midiPitch),
                label: inRange ? label(forMIDIPitch: midiPitch) : "",
                shouldShowLabel: inRange && shouldShowLabel(forMIDIPitch: midiPitch),
                isPlaceholder: !inRange
            )
        }
    }

    private func startNaturalIndex(visibleNaturalKeyCount: Int) -> Int {
        let basePitch = lockedStartMIDIPitch ?? defaultStartMIDIPitch
        return clampedStartNaturalIndex(naturalIndex(forMIDIPitch: basePitch) + naturalKeyOffset, visibleNaturalKeyCount: visibleNaturalKeyCount)
    }

    private func naturalStartPitch(visibleNaturalKeyCount: Int) -> Int {
        naturalMIDIPitch(forNaturalIndex: startNaturalIndex(visibleNaturalKeyCount: visibleNaturalKeyCount))
    }

    private func keyboardGesture(
        geometry: GeometryProxy,
        naturalKeys: [PianoNaturalKey],
        blackKeys: [PianoBlackKey],
        whiteWidth: CGFloat,
        blackWidth: CGFloat,
        visibleNaturalKeyCount: Int
    ) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard isEnabled else {
                    return
                }

                if dragStartNaturalKeyOffset == nil {
                    dragStartNaturalKeyOffset = naturalKeyOffset
                }

                guard abs(value.translation.width) > 3 else {
                    dragTranslation = 0
                    return
                }

                updateContinuousScroll(for: value.translation.width, whiteWidth: whiteWidth, visibleNaturalKeyCount: visibleNaturalKeyCount)
            }
            .onEnded { value in
                #if os(Android)
                defer { AndroidRedrawTrigger.pitchKeyboard.count &+= 1 }
                #endif
                guard isEnabled else {
                    dragTranslation = 0
                    dragStartNaturalKeyOffset = nil
                    return
                }

                let horizontalMovement = value.translation.width
                if abs(horizontalMovement) > 14 {
                    // Ease the residual sub-key offset into alignment instead of
                    // snapping it to zero, so the keyboard glides to rest.
                    withAnimation(.interactiveSpring(response: 0.28, dampingFraction: 0.86)) {
                        updateContinuousScroll(for: horizontalMovement, whiteWidth: whiteWidth, visibleNaturalKeyCount: visibleNaturalKeyCount)
                        dragTranslation = 0
                    }
                    dragStartNaturalKeyOffset = nil
                    return
                }

                dragTranslation = 0
                dragStartNaturalKeyOffset = nil
                if let key = key(at: value.location, naturalKeys: naturalKeys, blackKeys: blackKeys, whiteWidth: whiteWidth, blackWidth: blackWidth, height: geometry.size.height) {
                    #if os(Android) && ARIA_PHONE_AUDIT
                    AndroidPhoneAuditLog.mark("keyboard_action", value: key.midiPitch)
                    #endif
                    action(key)
                }
            }
    }

    private func updateContinuousScroll(for horizontalMovement: CGFloat, whiteWidth: CGFloat, visibleNaturalKeyCount: Int) {
        guard whiteWidth > 0 else {
            dragTranslation = 0
            return
        }

        #if os(Android)
        defer { AndroidRedrawTrigger.pitchKeyboard.count &+= 1 }
        #endif
        let startingOffset = dragStartNaturalKeyOffset ?? naturalKeyOffset
        let keyDelta = Int((horizontalMovement / whiteWidth).rounded(.towardZero))
        let baseNaturalIndex = naturalIndex(forMIDIPitch: lockedStartMIDIPitch ?? defaultStartMIDIPitch)
        let targetStartIndex = clampedStartNaturalIndex(baseNaturalIndex + startingOffset - keyDelta, visibleNaturalKeyCount: visibleNaturalKeyCount)
        naturalKeyOffset = targetStartIndex - baseNaturalIndex

        let unclampedTarget = baseNaturalIndex + startingOffset - keyDelta
        if unclampedTarget == targetStartIndex {
            dragTranslation = horizontalMovement - (CGFloat(keyDelta) * whiteWidth)
        } else {
            dragTranslation = 0
        }
    }

    private func updateLockedRange(for midiPitch: Int?, visibleNaturalKeyCount: Int) {
        guard let midiPitch else {
            return
        }

        if lockedStartMIDIPitch == nil || !isMIDIPitchVisible(midiPitch, visibleNaturalKeyCount: visibleNaturalKeyCount) {
            lockedStartMIDIPitch = centeredStartPitch(forMIDIPitch: midiPitch, visibleNaturalKeyCount: visibleNaturalKeyCount)
            naturalKeyOffset = 0
        }
    }

    private func keepLockedRangeIfNeeded(activePitchClass: Int?) {
        guard activePitchClass == nil, activeMIDIPitch == nil else {
            return
        }

        dragTranslation = 0
        dragStartNaturalKeyOffset = nil
    }

    private func isMIDIPitchVisible(_ midiPitch: Int, visibleNaturalKeyCount: Int) -> Bool {
        let startPitch = naturalStartPitch(visibleNaturalKeyCount: visibleNaturalKeyCount)
        let endPitch = naturalMIDIPitch(offset: visibleNaturalKeyCount - 1, from: startPitch)
        return midiPitch >= startPitch && midiPitch <= endPitch
    }

    private func centeredStartPitch(forMIDIPitch midiPitch: Int, visibleNaturalKeyCount: Int) -> Int {
        let activeNaturalIndex = naturalIndex(forMIDIPitch: midiPitch)
        let startNaturalIndex = clampedStartNaturalIndex(activeNaturalIndex - (visibleNaturalKeyCount / 2), visibleNaturalKeyCount: visibleNaturalKeyCount)
        return naturalMIDIPitch(forNaturalIndex: startNaturalIndex)
    }

    private var minNaturalIndex: Int {
        naturalIndex(forMIDIPitch: minMIDIPitch)
    }

    private var maxNaturalIndex: Int {
        naturalIndex(forMIDIPitch: maxMIDIPitch)
    }

    private func maxStartNaturalIndex(visibleNaturalKeyCount: Int) -> Int {
        max(minNaturalIndex, maxNaturalIndex - visibleNaturalKeyCount + 1)
    }

    private func clampedStartNaturalIndex(_ index: Int, visibleNaturalKeyCount: Int) -> Int {
        min(max(index, minNaturalIndex), maxStartNaturalIndex(visibleNaturalKeyCount: visibleNaturalKeyCount))
    }

    private func key(
        at point: CGPoint,
        naturalKeys: [PianoNaturalKey],
        blackKeys: [PianoBlackKey],
        whiteWidth: CGFloat,
        blackWidth: CGFloat,
        height: CGFloat
    ) -> PianoKeyboardKey? {
        // Content is drawn offset by (-whiteWidth + dragTranslation), so map the
        // touch back into the rendered strip's local coordinate space.
        let localX = point.x - dragTranslation + whiteWidth
        guard localX >= 0, localX <= whiteWidth * CGFloat(naturalKeys.count), point.y >= 0, point.y <= height else {
            return nil
        }

        // Below the black keys, by the same margin as at full height.
        if point.y <= drawnBlackKeyHeight(keyboardHeight: height) + (blackKeyTouchHeight - blackKeyHeight) {
            let blackTouchWidth = max(blackWidth, min(whiteWidth * 0.72, 44))
            for blackKey in blackKeys.reversed() {
                let centerX = whiteWidth * CGFloat(blackKey.leftNaturalIndex + 1)
                let minX = centerX - (blackTouchWidth / 2)
                let maxX = centerX + (blackTouchWidth / 2)
                if localX >= minX, localX <= maxX {
                    return PianoKeyboardKey(midiPitch: blackKey.midiPitch, pitchClass: blackKey.pitchClass)
                }
            }
        }

        let naturalIndex = min(max(Int(localX / whiteWidth), 0), naturalKeys.count - 1)
        let naturalKey = naturalKeys[naturalIndex]
        guard !naturalKey.isPlaceholder else {
            return nil
        }
        return PianoKeyboardKey(midiPitch: naturalKey.midiPitch, pitchClass: naturalKey.pitchClass)
    }

    private func visibleBlackKeys(for naturalKeys: [PianoNaturalKey]) -> [PianoBlackKey] {
        guard naturalKeys.count > 1 else {
            return []
        }

        var keys: [PianoBlackKey] = []
        for index in 0..<(naturalKeys.count - 1) {
            if naturalKeys[index].isPlaceholder || naturalKeys[index + 1].isPlaceholder {
                continue
            }
            let leftPitch = naturalKeys[index].midiPitch
            let rightPitch = naturalKeys[index + 1].midiPitch
            if rightPitch - leftPitch == 2 {
                let midiPitch = leftPitch + 1
                keys.append(PianoBlackKey(midiPitch: midiPitch, pitchClass: normalizedPitchClass(midiPitch), leftNaturalIndex: index))
            }
        }
        return keys
    }

    private func isActive(midiPitch: Int) -> Bool {
        if !activeMIDIPitches.isEmpty {
            return activeMIDIPitches.contains(midiPitch)
        }

        if let activeMIDIPitch {
            return activeMIDIPitch == midiPitch
        }

        return activePitchClass == normalizedPitchClass(midiPitch)
    }

    private func shouldShowLabel(forMIDIPitch midiPitch: Int) -> Bool {
        if !activeMIDIPitches.isEmpty {
            return activeMIDIPitches.contains(midiPitch) || normalizedPitchClass(midiPitch) == 0
        }

        if let activeMIDIPitch {
            return activeMIDIPitch == midiPitch || normalizedPitchClass(midiPitch) == 0
        }

        return normalizedPitchClass(midiPitch) == 0
    }

    private func label(forMIDIPitch midiPitch: Int) -> String {
        if activeMIDIPitches.contains(midiPitch) || activeMIDIPitch == midiPitch {
            return "\(Self.label(for: normalizedPitchClass(midiPitch), useFlats: useFlats))\(octave(forMIDIPitch: midiPitch))"
        }

        return normalizedPitchClass(midiPitch) == 0 ? "C\(octave(forMIDIPitch: midiPitch))" : ""
    }

    private var hasExactActiveMIDIPitch: Bool {
        activeMIDIPitch != nil || !activeMIDIPitches.isEmpty
    }

    private func octave(forMIDIPitch midiPitch: Int) -> Int {
        (midiPitch / 12) - 1
    }

    private func normalizedPitchClass(_ midiPitch: Int) -> Int {
        let value = midiPitch % 12
        return value >= 0 ? value : value + 12
    }

    private func naturalIndex(forMIDIPitch midiPitch: Int) -> Int {
        let octave = midiPitch / 12
        let naturalStep = naturalStep(forPitchClass: normalizedPitchClass(midiPitch))
        return octave * 7 + naturalStep
    }

    private func naturalStep(forPitchClass pitchClass: Int) -> Int {
        switch pitchClass {
        case 0, 1: return 0
        case 2, 3: return 1
        case 4: return 2
        case 5, 6: return 3
        case 7, 8: return 4
        case 9, 10: return 5
        default: return 6
        }
    }

    private func naturalMIDIPitch(offset: Int, from startMIDIPitch: Int) -> Int {
        naturalMIDIPitch(forNaturalIndex: naturalIndex(forMIDIPitch: startMIDIPitch) + offset)
    }

    private func naturalMIDIPitch(forNaturalIndex index: Int) -> Int {
        let pitchClasses = [0, 2, 4, 5, 7, 9, 11]
        let octave = index / 7
        let step = index % 7
        return octave * 12 + pitchClasses[step]
    }

    static func label(for pitchClass: Int, useFlats: Bool) -> String {
        switch pitchClass {
        case 0: return "C"
        case 1: return useFlats ? "D♭" : "C♯"
        case 2: return "D"
        case 3: return useFlats ? "E♭" : "D♯"
        case 4: return "E"
        case 5: return "F"
        case 6: return useFlats ? "G♭" : "F♯"
        case 7: return "G"
        case 8: return useFlats ? "A♭" : "G♯"
        case 9: return "A"
        case 10: return useFlats ? "B♭" : "A♯"
        case 11: return "B"
        default: return ""
        }
    }
}

struct PianoNaturalKey {
    let midiPitch: Int
    let pitchClass: Int
    let label: String
    let shouldShowLabel: Bool
    var isPlaceholder = false
}

struct PianoBlackKey {
    let midiPitch: Int
    let pitchClass: Int
    let leftNaturalIndex: Int
}

struct PianoKeyboardKey {
    let midiPitch: Int
    let pitchClass: Int
}

struct ScoreReaderPitchStrip: View {
    let isEnabled: Bool
    let semitoneShiftAction: (Int) -> Void
    let octaveShiftAction: (Int) -> Void

    var body: some View {
        VStack(spacing: 3) {
            HStack(spacing: 3) {
                ScoreReaderPitchStripButton(systemImage: "chevron.up", label: "+1", isEnabled: isEnabled, action: { semitoneShiftAction(1) })
                ScoreReaderPitchStripButton(systemImage: "chevron.up.2", label: "+12", isEnabled: isEnabled, action: { octaveShiftAction(1) })
            }
            HStack(spacing: 3) {
                ScoreReaderPitchStripButton(systemImage: "chevron.down", label: "-1", isEnabled: isEnabled, action: { semitoneShiftAction(-1) })
                ScoreReaderPitchStripButton(systemImage: "chevron.down.2", label: "-12", isEnabled: isEnabled, action: { octaveShiftAction(-1) })
            }
        }
    }
}

struct ScoreReaderPitchStripButton: View {
    let systemImage: String
    let label: String
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .bold))
                Text(label)
                    .font(.system(size: 9, weight: .semibold))
            }
            .foregroundStyle(Color.black.opacity(0.55))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(Color.black.opacity(0.10), lineWidth: 0.5)
            }
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.35)
    }
}

extension ScoreNoteDuration {
    var noteEntryTitle: String {
        switch self {
        case .whole: return AriaStrings.text("Whole")
        case .half: return AriaStrings.text("Half")
        case .quarter: return AriaStrings.text("Quarter")
        case .eighth: return AriaStrings.text("Eighth")
        case .sixteenth: return AriaStrings.text("Sixteenth")
        case .thirtySecond: return "32nd"
        case .sixtyFourth: return "64th"
        }
    }

    /// SF Symbol name if available for this duration
    var noteEntrySFSymbol: String? {
        switch self {
        case .whole: return "circle"
        case .half: return "music.note"
        case .quarter: return nil
        case .eighth: return nil
        case .sixteenth, .thirtySecond, .sixtyFourth: return nil
        }
    }

    /// Unicode music glyphs for note duration buttons
    var noteEntryGlyph: String {
        switch self {
        case .whole: return "○"
        case .half: return "𝅗"
        case .quarter: return "♩"
        case .eighth: return "♪"
        case .sixteenth, .thirtySecond, .sixtyFourth: return "♬"
        }
    }

    var bravuraTextGlyph: String {
        switch self {
        case .whole: return "\u{1D15D}"
        case .half: return "\u{1D15E}"
        case .quarter: return "\u{1D15F}"
        case .eighth: return "\u{1D160}"
        case .sixteenth: return "\u{1D161}"
        case .thirtySecond: return "\u{1D162}"
        case .sixtyFourth: return "\u{1D163}"
        }
    }

    var paletteTextSymbol: String? {
        switch self {
        case .whole: return "o"
        case .half: return nil
        case .quarter: return nil
        case .eighth: return "♪"
        case .sixteenth: return "♬"
        case .thirtySecond, .sixtyFourth: return nil
        }
    }

    var paletteSFSymbol: String? {
        switch self {
        case .whole: return nil
        case .half: return "music.note"
        case .quarter: return "music.quarternote.3"
        case .eighth: return nil
        case .sixteenth, .thirtySecond, .sixtyFourth: return nil
        }
    }
}
