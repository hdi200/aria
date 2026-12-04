import SwiftUI
import UIKit

struct ScoreReaderMixerPanel: View {
    var readerState: ScoreReaderState
    private let mixerLevelMonitor: ScoreMixerLevelMonitor
    let selectedPartID: String
    /// A Duo held like a book shows the mixer as a card filling one page, too narrow for a
    /// row of every channel; there the channels wrap into rows instead.
    let fillsDuoPage: Bool
    let close: () -> Void
    @State var pageMixerWidth: CGFloat = 0
    @State var pageMixerContentHeight: CGFloat = 0

    init(readerState: ScoreReaderState, selectedPartID: String, fillsDuoPage: Bool = false,
         close: @escaping () -> Void) {
        self.readerState = readerState
        self.mixerLevelMonitor = readerState.mixerLevelMonitor
        self.selectedPartID = selectedPartID
        self.fillsDuoPage = fillsDuoPage
        self.close = close
    }

    /// Every part, also with a part open: it plays the whole score, and its own mix mutes
    /// the other parts until they're brought in. The open part comes first.
    private var parts: [ScorePart] {
        let visible = readerState.scoreParts.filter(\.isVisible)
        guard selectedPartID != "full-score" else { return visible }
        return visible.filter { $0.id == selectedPartID } + visible.filter { $0.id != selectedPartID }
    }

    /// The part channels, then one for chord symbol playback when the score plays any.
    private var channelParts: [ScorePart] {
        guard readerState.hasChordSymbolPlayback, !parts.isEmpty else {
            return parts
        }
        return parts + [ScorePart(
            id: NativePlaybackController.chordSymbolsStemID,
            index: parts.count,
            name: AriaStrings.text("Chords"),
            clef: .treble
        )]
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            if fillsDuoPage {
                pageMixer
            } else if AriaWindowLayout.shared.usesPhoneLayout {
                phoneMixer
            } else {
                tabletMixer
            }
        }
        .background(.regularMaterial)
        .onAppear {
            readerState.setMixerMeteringEnabled(true)
        }
        .onDisappear {
            readerState.setMixerMeteringEnabled(false)
        }
    }

    @ViewBuilder
    private var header: some View {
        if fillsDuoPage || AriaWindowLayout.shared.usesPhoneLayout {
            phoneHeader
        } else {
            tabletHeader
        }
    }

    private var phoneHeader: some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.blue)
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 1) {
                Text(AriaStrings.text("Mixer"))
                    .font(.system(size: 17, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(AriaStrings.count("mixer.instrumentCount", parts.count))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 4)

            phoneHeaderActions
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .padding(.vertical, 6)
        .overlay(alignment: .bottom) { Divider().opacity(0.7) }
    }

    private var phoneHeaderActions: some View {
        HStack(spacing: 8) {
            Button {
                readerState.resetMixer()
            } label: {
                Label(AriaStrings.text("Reset"), systemImage: "arrow.counterclockwise")
                    .lineLimit(1)
                    .fixedSize()
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Color.blue)

            Button(action: close) {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.blue)
                    .frame(width: 32, height: 32)
                    .background(Color.blue.opacity(0.10), in: Circle())
                    .overlay(Circle().strokeBorder(Color.blue.opacity(0.12), lineWidth: 1))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(AriaStrings.text("Close mixer"))
        }
    }

    private var tabletHeader: some View {
        VStack(spacing: 8) {
            Capsule()
                .fill(.secondary.opacity(0.35))
                .frame(width: 42, height: 5)

            HStack(spacing: 14) {
                Image(systemName: "waveform")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color.blue)
                    .frame(width: 40, height: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(AriaStrings.text("Mixer"))
                        .font(.title2.bold())
                        .lineLimit(1)
                    Text("\(AriaStrings.count("mixer.instrumentCount", parts.count)) · \(readerState.scoreTitle)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 16)

                Button {
                    readerState.resetMixer()
                } label: {
                    Label(AriaStrings.text("Reset mix"), systemImage: "arrow.counterclockwise")
                        .lineLimit(1)
                        .fixedSize()
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.blue)

                Button(action: close) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.blue)
                        .frame(width: 34, height: 34)
                        .background(Color.blue.opacity(0.10), in: Circle())
                        .overlay(Circle().strokeBorder(Color.blue.opacity(0.12), lineWidth: 1))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(AriaStrings.text("Close mixer"))
            }
            .padding(.horizontal, 24)
        }
        .padding(.top, 8)
        .padding(.bottom, 10)
        .overlay(alignment: .bottom) { Divider() }
    }

    private var tabletMixer: some View {
        GeometryReader { proxy in
            if parts.isEmpty {
                emptyMixer
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                let visibleChannelCount = min(channelParts.count + 1, 6)
                let availableWidth = max(proxy.size.width - 32, 1)
                let channelWidth = min(176, max(138, availableWidth / CGFloat(visibleChannelCount)))

                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 10) {
                        mixerMasterChannel(width: channelWidth)

                        // A single rule separates Master from the part channels;
                        // the cards themselves separate the parts from each other.
                        Divider()
                            .frame(height: 300)
                            .padding(.horizontal, 4)

                        ForEach(Array(channelParts.enumerated()), id: \.element.id) { index, part in
                            mixerPartChannel(part, color: channelColor(index), width: channelWidth)
                        }
                    }
                    .frame(minWidth: proxy.size.width, maxHeight: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
    }

    private func mixerMasterChannel(width: CGFloat, compact: Bool = false) -> some View {
        mixerChannelStrip(
            name: AriaStrings.text("Master"),
            color: .blue,
            volume: Binding(
                get: { readerState.mixerSettings.masterVolume },
                set: { value in
                    var mix = readerState.mixerSettings
                    mix.masterVolume = value
                    readerState.updateMixer(mix)
                }
            ),
            pan: Binding(
                get: { readerState.mixerSettings.masterPan },
                set: { value in
                    var mix = readerState.mixerSettings
                    mix.masterPan = value
                    readerState.updateMixer(mix)
                }
            ),
            muted: Binding(
                get: { readerState.mixerSettings.masterMuted },
                set: { value in
                    var mix = readerState.mixerSettings
                    mix.masterMuted = value
                    readerState.updateMixer(mix)
                }
            ),
            solo: nil,
            level: mixerLevelMonitor.levels[NativePlaybackController.masterMeterID] ?? 0,
            width: width,
            compact: compact
        )
    }

    private func mixerPartChannel(
        _ part: ScorePart,
        color: Color,
        width: CGFloat,
        compact: Bool = false
    ) -> some View {
        mixerChannelStrip(
            name: part.name,
            color: color,
            volume: Binding(
                get: { readerState.mixerSettings.settings(for: part.id).volume },
                set: { value in updatePart(part.id) { $0.volume = value } }
            ),
            pan: Binding(
                get: { readerState.mixerSettings.settings(for: part.id).pan },
                set: { value in updatePart(part.id) { $0.pan = value } }
            ),
            muted: Binding(
                get: { readerState.mixerSettings.settings(for: part.id).muted },
                set: { value in updatePart(part.id) { $0.muted = value } }
            ),
            solo: Binding(
                get: { readerState.mixerSettings.settings(for: part.id).solo },
                set: { value in updatePart(part.id) { $0.solo = value } }
            ),
            level: mixerLevelMonitor.levels[part.id] ?? 0,
            width: width,
            compact: compact
        )
    }

    private func mixerChannelStrip(
        name: String,
        color: Color,
        volume: Binding<Float>,
        pan: Binding<Float>,
        muted: Binding<Bool>?,
        solo: Binding<Bool>?,
        level: Float,
        width: CGFloat,
        compact: Bool = false
    ) -> some View {
        let cardCornerRadius: CGFloat = compact ? 13 : 16

        return VStack(spacing: compact ? 4 : 8) {
            HStack(spacing: compact ? 6 : 9) {
                Circle()
                    .fill(color)
                    .frame(width: compact ? 10 : 13, height: compact ? 10 : 13)
                Text(name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
            }

            HStack(spacing: compact ? 5 : 8) {
                if let muted {
                    mixerButton(
                        "M",
                        accessibilityName: AriaStrings.text("Mute {0}", name),
                        color: .red,
                        selected: muted,
                        compact: compact
                    )
                }
                if let solo {
                    mixerButton(
                        "S",
                        accessibilityName: AriaStrings.text("Solo {0}", name),
                        color: .blue,
                        selected: solo,
                        compact: compact
                    )
                } else {
                    // Keeps Master's fader aligned with the part channels beside it.
                    Color.clear
                        .frame(
                            width: compact ? 34 : 46,
                            height: compact ? 32 : 36
                        )
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)

            HStack(alignment: .center, spacing: compact ? 8 : 12) {
                VerticalMixerFader(
                    value: volume,
                    color: color,
                    accessibilityName: AriaStrings.text("{0} volume", name),
                    compact: compact
                )
                StereoLevelMeter(level: level)
            }
            .frame(height: compact ? 92 : 138)

            Text(decibelLabel(volume.wrappedValue))
                .font(compact ? .caption.monospacedDigit() : .subheadline.monospacedDigit())
                .contentTransition(.numericText())

            VStack(spacing: 1) {
                Slider(value: pan, in: -1...1)
                    .tint(.secondary)
                    .accessibilityLabel(AriaStrings.text("{0} pan", String(describing: name)))
                    .accessibilityValue(panLabel(pan.wrappedValue))

                HStack {
                    Text(AriaStrings.text("L"))
                    Spacer()
                    Button { pan.wrappedValue = 0 } label: {
                        Capsule()
                            .fill(.secondary.opacity(0.45))
                            .frame(width: 7, height: 2)
                            .frame(width: 30, height: 14)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(AriaStrings.text("Center {0} pan", String(describing: name)))
                    Spacer()
                    Text(AriaStrings.text("R"))
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, compact ? 8 : 14)
        .padding(.vertical, compact ? 7 : 12)
        .frame(width: width)
        .background(
            RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                .fill(BackgroundStyle.background)
        )
        .overlay(
            RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
        )
    }

    private func mixerButton(
        _ title: String,
        accessibilityName: String,
        color: Color,
        selected: Binding<Bool>,
        compact: Bool
    ) -> some View {
        Button { selected.wrappedValue.toggle() } label: {
            Text(title)
                .font(compact ? .caption.weight(.semibold) : .subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .frame(height: compact ? 28 : 32)
                .foregroundStyle(selected.wrappedValue ? Color.white : Color.primary)
                .background(
                    selected.wrappedValue ? color : Color.secondary.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )
        }
        .frame(
            width: compact ? 34 : 46,
            height: compact ? 32 : 36
        )
        .contentShape(Rectangle())
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityName)
        .accessibilityValue(selected.wrappedValue ? AriaStrings.text("On") : AriaStrings.text("Off"))
        .accessibilitySelected(selected.wrappedValue)
    }

    private func channelColor(_ index: Int) -> Color {
        let colors: [Color] = [.teal, .orange, .pink, .purple, .yellow, .indigo, .green, .cyan]
        return colors[index % colors.count]
    }

    private func decibelLabel(_ value: Float) -> String {
        guard value > 0.0001 else { return "−∞ dB" }
        return String(format: "%.1f dB", 20 * log10(value))
    }

    private var phoneMixer: some View {
        GeometryReader { proxy in
            let channelWidth = min(108, max(98, proxy.size.width * 0.27))

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 7) {
                    mixerMasterChannel(width: channelWidth, compact: true)
                        .id(NativePlaybackController.masterMeterID)

                    if !parts.isEmpty {
                        Divider()
                            .frame(height: 220)
                    }

                    ForEach(Array(channelParts.enumerated()), id: \.element.id) { index, part in
                        mixerPartChannel(
                            part,
                            color: channelColor(index),
                            width: channelWidth,
                            compact: true
                        )
                            .id(part.id)
                    }

                    if parts.isEmpty {
                        emptyMixer
                            .frame(width: proxy.size.width - channelWidth)
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    /// One cell of the page mixer's grid: Master first, then each channel.
    private struct PageMixerChannel: Identifiable {
        let id: String
        let colorIndex: Int?
        let part: ScorePart?
    }

    private var pageMixerChannels: [PageMixerChannel] {
        [PageMixerChannel(id: NativePlaybackController.masterMeterID, colorIndex: nil, part: nil)]
            + channelParts.enumerated().map { index, part in
                PageMixerChannel(id: part.id, colorIndex: index, part: part)
            }
    }

    /// The phone's channel strips, wrapped into as many columns as fit the page, so a
    /// quartet shows every channel at once. The card is as tall as its channels and
    /// scrolls only when they don't fit the page.
    private var pageMixer: some View {
        let spacing: CGFloat = 8
        let availableWidth = max(pageMixerWidth - 20, 1)
        let columnCount = max(1, Int((availableWidth + spacing) / (96 + spacing)))
        let channelWidth = max(min(140, (availableWidth - spacing * CGFloat(columnCount - 1)) / CGFloat(columnCount)), 1)

        return Group {
            if parts.isEmpty {
                emptyMixer
                    .frame(maxWidth: .infinity)
            } else if pageMixerWidth > 0 {
                ScrollView(.vertical, showsIndicators: true) {
                    AriaGrid(
                        columns: Array(repeating: GridItem(.fixed(channelWidth), spacing: spacing), count: columnCount),
                        alignment: .leading,
                        spacing: spacing,
                        items: pageMixerChannels
                    ) { channel in
                        if let part = channel.part, let colorIndex = channel.colorIndex {
                            mixerPartChannel(part, color: channelColor(colorIndex), width: channelWidth, compact: true)
                        } else {
                            mixerMasterChannel(width: channelWidth, compact: true)
                        }
                    }
                    .padding(10)
                    .background(
                        GeometryReader { proxy in
                            Color.clear
                                .onAppear { pageMixerContentHeight = proxy.size.height }
                                .onChangeCompatible(of: proxy.size.height) { pageMixerContentHeight = $0 }
                        }
                    )
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxHeight: pageMixerContentHeight > 0 ? pageMixerContentHeight : .infinity)
            } else {
                // Measures the page's width before the channels are laid out.
                Color.clear
                    .frame(height: 1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            GeometryReader { proxy in
                Color.clear
                    .onAppear { pageMixerWidth = proxy.size.width }
                    .onChangeCompatible(of: proxy.size.width) { pageMixerWidth = $0 }
            }
        )
    }

    private var emptyMixer: some View {
        Text(AriaStrings.text("No playable instruments in this part."))
            .foregroundStyle(.secondary)
            .padding()
    }

    private func updatePart(_ id: String, change: (inout ScoreMixerPartSettings) -> Void) {
        var mix = readerState.mixerSettings
        var part = mix.settings(for: id)
        change(&part)
        mix.parts[id] = part
        readerState.updateMixer(mix)
    }

    private func panLabel(_ value: Float) -> String {
        let percent = String(Int(abs(value) * 100))
        if abs(value) < 0.01 { return AriaStrings.text("Center") }
        return value < 0 ? AriaStrings.text("{0}% left", percent) : AriaStrings.text("{0}% right", percent)
    }

}

struct VerticalMixerFader: View {
    @Binding var value: Float
    let color: Color
    let accessibilityName: String
    let compact: Bool

    var body: some View {
        GeometryReader { proxy in
            let thumbDiameter: CGFloat = compact ? 22 : 28
            let travel = max(proxy.size.height - thumbDiameter, 1)
            let boundedValue = min(max(CGFloat(value), 0), 1)
            let thumbY = thumbDiameter / 2 + (1 - boundedValue) * travel

            ZStack {
                Capsule()
                    .fill(Color.secondary.opacity(0.2))
                    .frame(width: 4)

                Capsule()
                    .fill(color)
                    .frame(width: 4, height: max(proxy.size.height - thumbY, 0))
                    .position(
                        x: proxy.size.width / 2,
                        y: thumbY + max(proxy.size.height - thumbY, 0) / 2
                    )

                Circle()
                    .fill(.background)
                    .frame(width: thumbDiameter, height: thumbDiameter)
                    .shadow(color: .black.opacity(0.16), radius: 4, y: 2)
                    .overlay(Circle().stroke(.quaternary, lineWidth: 0.5))
                    .position(x: proxy.size.width / 2, y: thumbY)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        let adjustedY = gesture.location.y - thumbDiameter / 2
                        value = Float(min(max(1 - adjustedY / travel, 0), 1))
                    }
            )
        }
        .frame(width: compact ? 34 : 44)
        .accessibilityElement()
        .accessibilityLabel(accessibilityName)
        .accessibilityValue(AriaStrings.text("{0} percent", String(Int(value * 100))))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                value = min(value + 0.05, 1)
            case .decrement:
                value = max(value - 0.05, 0)
            @unknown default:
                break
            }
        }
    }
}

struct StereoLevelMeter: View {
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let level: Float

    var body: some View {
        GeometryReader { proxy in
            let boundedLevel = min(max(CGFloat(level), 0), 1)
            let activeHeight = proxy.size.height * boundedLevel

            HStack(spacing: 3) {
                meterBar(activeHeight: activeHeight)
                meterBar(activeHeight: activeHeight * 0.94)
            }
            .animation(reduceMotion ? nil : .linear(duration: 0.05), value: level)
        }
        .frame(width: 11)
        .accessibilityHidden(true)
    }

    private func meterBar(activeHeight: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            Capsule()
                .fill(Color.secondary.opacity(0.16))
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [.green, .mint, .yellow],
                        startPoint: .bottom,
                        endPoint: .top
                    )
                )
                .frame(height: activeHeight)
        }
        .frame(width: 4)
    }
}
