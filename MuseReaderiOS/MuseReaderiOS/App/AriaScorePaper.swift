import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// The color of the paper scores are shown on, chosen apart from the app's Light or Dark
/// appearance (desktop MuseScore likewise keeps its paper color apart from its theme).
///
/// Display only: the engine draws every page black on white, and the page views tint or
/// invert it on screen. Saved scores, PDF, image and video exports never see it.
enum AriaScorePaperChoice: String, CaseIterable, Identifiable {
    // Settings lists them in this order. White is the default (IOS-076).
    case white
    case offWhite
    case cream
    case sepia
    case gray
    case black
    /// White in light, black in dark.
    case matchAppearance
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .matchAppearance: AriaStrings.text("Match Appearance")
        case .white: AriaStrings.text("White")
        case .offWhite: AriaStrings.text("Off-White")
        case .cream: AriaStrings.text("Cream")
        case .sepia: AriaStrings.text("Sepia")
        case .gray: AriaStrings.text("Gray")
        case .black: AriaStrings.text("Black")
        case .custom: AriaStrings.text("Custom")
        }
    }
}

/// How a page is shown: on black with its notes inverted, or tinted with a light color.
nonisolated struct ScorePaperStyle: Equatable, Sendable {
    let red: Double
    let green: Double
    let blue: Double
    /// Black paper: the page is inverted (hue kept) and what is drawn over it is lightened.
    let isDark: Bool

    init(red: Double, green: Double, blue: Double, isDark: Bool = false) {
        self.red = red
        self.green = green
        self.blue = blue
        self.isDark = isDark
    }

    static let white = ScorePaperStyle(red: 1, green: 1, blue: 1)
    static let black = ScorePaperStyle(red: 0, green: 0, blue: 0, isDark: true)

    /// White is how the engine draws pages, so nothing needs doing.
    var isPlainWhite: Bool { self == .white }

    /// A custom paper: any hue, from white (strength 0) to a pastel (1). Never dark enough
    /// to make black notes hard to read.
    static func custom(hue: Double, strength: Double) -> ScorePaperStyle {
        let saturation = min(max(strength, 0), 1) * 0.4
        let position = min(max(hue, 0), 1) * 6
        func channel(_ offset: Double) -> Double {
            let k = (offset + position).truncatingRemainder(dividingBy: 6)
            return 1 - saturation * max(0, min(k, 4 - k, 1))
        }
        return ScorePaperStyle(red: channel(5), green: channel(3), blue: channel(1))
    }

    @MainActor var color: Color { Color(red: red, green: green, blue: blue) }

    #if canImport(UIKit) && !os(Android)
    var uiColor: UIColor { UIColor(red: red, green: green, blue: blue, alpha: 1) }
    #endif
}

enum AriaScorePaper {
    /// UserDefaults keys, also read by `@AppStorage` in Settings.
    static let choiceKey = "Aria.ScorePaper"
    static let customHueKey = "Aria.ScorePaper.CustomHue"
    static let customStrengthKey = "Aria.ScorePaper.CustomStrength"
    static let defaultCustomHue = 0.12
    static let defaultCustomStrength = 0.5

    static var choice: AriaScorePaperChoice {
        AriaScorePaperChoice(rawValue: UserDefaults.standard.string(forKey: choiceKey) ?? "") ?? .white
    }

    /// The paper to show now, when the app itself is light or dark.
    static func style(darkInterface: Bool) -> ScorePaperStyle {
        let defaults = UserDefaults.standard
        return style(
            for: choice,
            darkInterface: darkInterface,
            customHue: defaults.object(forKey: customHueKey) == nil
                ? defaultCustomHue : defaults.double(forKey: customHueKey),
            customStrength: defaults.object(forKey: customStrengthKey) == nil
                ? defaultCustomStrength : defaults.double(forKey: customStrengthKey)
        )
    }

    static func style(
        for choice: AriaScorePaperChoice,
        darkInterface: Bool,
        customHue: Double,
        customStrength: Double
    ) -> ScorePaperStyle {
        switch choice {
        case .matchAppearance: darkInterface ? .black : .white
        case .white: .white
        // Desktop MuseScore's default paper, #f9f9f9.
        case .offWhite: ScorePaperStyle(red: 0.976, green: 0.976, blue: 0.976)
        case .cream: ScorePaperStyle(red: 1.0, green: 0.973, blue: 0.906)
        case .sepia: ScorePaperStyle(red: 0.945, green: 0.886, blue: 0.769)
        case .gray: ScorePaperStyle(red: 0.86, green: 0.86, blue: 0.86)
        case .black: .black
        case .custom: .custom(hue: customHue, strength: customStrength)
        }
    }

    #if os(Android)
    /// Read when a view's body runs, like `AriaAppearance.isDark`. The setting only changes
    /// in Settings, so a score opened afterwards has it.
    static var currentStyle: ScorePaperStyle { style(darkInterface: AriaAppearance.isDark) }
    #elseif canImport(UIKit)
    /// Posted when the paper changes, for page views already on screen (another iPad window).
    static let didChangeNotification = Notification.Name("AriaScorePaperDidChange")

    static func style(for traits: UITraitCollection) -> ScorePaperStyle {
        style(darkInterface: traits.userInterfaceStyle == .dark)
    }
    #endif
}

extension ScoreAnnotationRGBA {
    /// The ink as drawn on `paper`: near-black ink turns near-white on black paper, where it
    /// could not be seen. The stored color is unchanged.
    func drawn(on paper: ScorePaperStyle) -> ScoreAnnotationRGBA {
        guard paper.isDark, max(red, green, blue) < 0.25 else { return self }
        return ScoreAnnotationRGBA(red: 1 - red, green: 1 - green, blue: 1 - blue, alpha: alpha)
    }
}

#if canImport(UIKit) && !os(Android)
/// Tints finished page drawings. The black paper's inversion is in `ScorePageDarkening`.
enum ScorePageTinting {
    /// Multiplies what is already drawn in `rect` by the paper color: white becomes the
    /// paper, black notes stay black.
    nonisolated static func tintDrawnContent(in context: CGContext, rect: CGRect, paper: ScorePaperStyle) {
        guard !paper.isPlainWhite, !paper.isDark else { return }
        context.saveGState()
        context.setBlendMode(.multiply)
        context.setFillColor(paper.uiColor.cgColor)
        context.fill(rect)
        context.restoreGState()
    }

    /// A page image as it looks on `paper`.
    nonisolated static func image(_ image: UIImage, on paper: ScorePaperStyle) -> UIImage {
        if paper.isPlainWhite { return image }
        if paper.isDark { return ScorePageDarkening.darkened(image) }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = true
        let rect = CGRect(origin: .zero, size: image.size)
        return UIGraphicsImageRenderer(size: image.size, format: format).image { rendererContext in
            UIColor.white.setFill()
            rendererContext.fill(rect)
            image.draw(in: rect)
            tintDrawnContent(in: rendererContext.cgContext, rect: rect, paper: paper)
        }
    }
}
#endif

/// Settings row: Score Paper, with two sliders under it for a custom color. Styled like
/// `LibraryAppearanceSetting`.
struct LibraryScorePaperSetting: View {
    @AppStorage(AriaScorePaper.choiceKey) var storedChoice = AriaScorePaperChoice.white.rawValue
    @AppStorage(AriaScorePaper.customHueKey) var customHue = AriaScorePaper.defaultCustomHue
    @AppStorage(AriaScorePaper.customStrengthKey) var customStrength = AriaScorePaper.defaultCustomStrength
    @Environment(\.colorScheme) var colorScheme

    private var choice: AriaScorePaperChoice {
        AriaScorePaperChoice(rawValue: storedChoice) ?? .white
    }

    private var style: ScorePaperStyle {
        #if os(Android)
        let darkInterface = AriaAppearance.isDark
        #else
        let darkInterface = colorScheme == .dark
        #endif
        return AriaScorePaper.style(for: choice, darkInterface: darkInterface,
                                    customHue: customHue, customStrength: customStrength)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Menu {
                ForEach(AriaScorePaperChoice.allCases) { option in
                    Button {
                        storedChoice = option.rawValue
                    } label: {
                        if choice == option {
                            Label(option.title, systemImage: "checkmark")
                        } else {
                            Text(option.title)
                        }
                    }
                }
            } label: {
                row
            }
            .buttonStyle(.plain)
            .accessibilityLabel(AriaStrings.text("Score Paper"))
            .accessibilityValue(choice.title)
            .accessibilityHint(AriaStrings.text("Changes only how scores look on screen. Saved scores and exports stay black on white."))

            if choice == .custom {
                customSliders
            }
        }
        .background(LibraryPalette.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(LibraryPalette.cardBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        #if !os(Android)
        .onChange(of: style) { _, _ in
            NotificationCenter.default.post(name: AriaScorePaper.didChangeNotification, object: nil)
        }
        #endif
    }

    private var row: some View {
        HStack(spacing: 14) {
            Image(systemName: "doc.text")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(LibraryPalette.accent)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 4) {
                Text(AriaStrings.text("Score Paper"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(LibraryPalette.ink)
                Text(choice.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(LibraryPalette.mutedInk)
            }
            Spacer(minLength: 8)
            Circle()
                .fill(style.color)
                .overlay { Circle().stroke(LibraryPalette.subtle.opacity(0.6), lineWidth: 1) }
                .frame(width: 24, height: 24)
            Image(systemName: "chevron.down")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(LibraryPalette.subtle)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }

    private var customSliders: some View {
        VStack(alignment: .leading, spacing: 10) {
            sliderRow(AriaStrings.text("Color"), value: $customHue, colors: Self.hueStops)
            sliderRow(AriaStrings.text("Strength"), value: $customStrength, colors: [
                ScorePaperStyle.white.color,
                ScorePaperStyle.custom(hue: customHue, strength: 1).color,
            ])
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    private static var hueStops: [Color] {
        (0...6).map { ScorePaperStyle.custom(hue: Double($0) / 6, strength: 1).color }
    }

    private func sliderRow(_ title: String, value: Binding<Double>, colors: [Color]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(LibraryPalette.mutedInk)
                .accessibilityHidden(true)
            LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
                .frame(height: 8)
                .clipShape(Capsule())
                .overlay { Capsule().stroke(LibraryPalette.cardBorder, lineWidth: 1) }
                .accessibilityHidden(true)
            Slider(value: value, in: 0...1)
                .tint(LibraryPalette.accent)
                .accessibilityLabel(title)
        }
    }
}
