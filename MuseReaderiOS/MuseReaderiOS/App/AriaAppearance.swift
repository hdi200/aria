import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Experimental dark mode: Light (the default), Dark, or Auto (follows the system).
///
/// Dark mode is display-only. Score files, PDF, image and video exports are never
/// darkened. The paper scores are shown on is a setting of its own (`AriaScorePaper`),
/// which by default matches this one: black paper in dark mode.
enum AriaAppearancePreference: String, CaseIterable, Identifiable {
    case light
    case dark
    case auto

    var id: String { rawValue }

    var title: String {
        switch self {
        case .light: AriaStrings.text("Light")
        case .dark: AriaStrings.text("Dark")
        case .auto: AriaStrings.text("Auto")
        }
    }

    var systemImage: String {
        switch self {
        case .light: "sun.max"
        case .dark: "moon"
        case .auto: "circle.lefthalf.filled"
        }
    }

    /// The scheme the app asks for; nil lets the system decide (Auto).
    var colorScheme: ColorScheme? {
        switch self {
        case .light: .light
        case .dark: .dark
        case .auto: nil
        }
    }

    #if canImport(UIKit) && !os(Android)
    var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .light: .light
        case .dark: .dark
        case .auto: .unspecified
        }
    }
    #endif
}

enum AriaAppearance {
    /// UserDefaults key, also read by `@AppStorage` in the root views and Settings.
    static let preferenceKey = "Aria.Appearance"

    static var preference: AriaAppearancePreference {
        AriaAppearancePreference(rawValue: UserDefaults.standard.string(forKey: preferenceKey) ?? "") ?? .light
    }

    #if os(Android)
    /// The system's own scheme, for Auto. Set by the root view.
    static var systemIsDark = false

    /// Android has no trait-resolved colors, so palette colors read this when a view's
    /// body runs. The root view is rebuilt when the setting changes.
    static var isDark: Bool {
        switch preference {
        case .light: false
        case .dark: true
        case .auto: systemIsDark
        }
    }
    #endif
}

/// Applies the appearance setting to a root view, on iOS and Android.
struct AriaAppearanceRoot<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        AriaAppearanceApplier(content: AnyView(content))
    }
}

/// The setting lives in this non-generic view: Skip's Android bridge mistypes an
/// @AppStorage inside a generic view (it generates State support code for it).
struct AriaAppearanceApplier: View {
    @AppStorage(AriaAppearance.preferenceKey) var storedPreference = AriaAppearancePreference.light.rawValue
    @Environment(\.colorScheme) var systemColorScheme
    let content: AnyView

    private var preference: AriaAppearancePreference {
        AriaAppearancePreference(rawValue: storedPreference) ?? .light
    }

    var body: some View {
        #if os(Android)
        let _ = { AriaAppearance.systemIsDark = systemColorScheme == .dark }()
        content
            // Palette colors are read when bodies run: rebuild everything when the setting
            // changes (only possible from Settings, in the Library). A system switch while
            // on Auto updates views as they next redraw.
            .id(storedPreference)
            .preferredColorScheme(preference.colorScheme)
        #else
        content
            .preferredColorScheme(preference.colorScheme)
            .onAppear { Self.applyToUIKit(preference) }
            .onChange(of: storedPreference) { _, _ in Self.applyToUIKit(preference) }
        #endif
    }

    #if !os(Android)
    /// The window's style, which UIKit views and sheets presented in it (share sheets,
    /// document pickers) inherit.
    static func applyToUIKit(_ preference: AriaAppearancePreference) {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = preference.userInterfaceStyle
            }
        }
    }
    #endif
}

/// Shared colors that follow the appearance setting. Prefer these (or `.primary`,
/// `.secondary`) over `Color.black` / `Color.white` in new UI.
enum AriaColor {
    /// A color with a light and a dark value. On iOS it resolves from the view's traits;
    /// on Android it is picked when the view's body runs.
    static func dynamic(light: Color, dark: Color) -> Color {
        #if os(Android)
        return AriaAppearance.isDark ? dark : light
        #else
        let lightColor = UIColor(light)
        let darkColor = UIColor(dark)
        return Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? darkColor : lightColor
        })
        #endif
    }

    /// Text, icons and hairlines: black in light, white in dark. Use with `.opacity(...)`
    /// exactly where `Color.black.opacity(...)` was used.
    static var ink: Color { dynamic(light: .black, dark: .white) }
    /// Panels, cards and buttons drawn on the background: white in light.
    static var panel: Color { dynamic(light: .white, dark: Color(red: 0.13, green: 0.13, blue: 0.145)) }
    /// A panel raised above another panel (popovers, selected segments).
    static var raisedPanel: Color { dynamic(light: .white, dark: Color(red: 0.21, green: 0.21, blue: 0.23)) }
    /// The window background behind panels.
    static var background: Color { dynamic(light: .white, dark: Color(red: 0.055, green: 0.055, blue: 0.06)) }
    /// The reader's background around the pages.
    static var readerBackground: Color {
        dynamic(light: Color(red: 0.965, green: 0.965, blue: 0.955), dark: Color(red: 0.12, green: 0.12, blue: 0.13))
    }
    /// The page paper, from Settings > Score Paper.
    static var paper: Color {
        dynamic(light: AriaScorePaper.style(darkInterface: false).color,
                dark: AriaScorePaper.style(darkInterface: true).color)
    }
}

/// Hue-preserving page inversion for black paper: paper turns black, notes and staff lines
/// turn white, and colored marks keep their hue (blue stays blue) with their lightness
/// flipped. Display only; never used for exports.
enum ScorePageDarkening {
    #if !os(Android)
    /// Inverts what is already drawn in `rect`, then puts the original hue back by drawing
    /// the content again with the `.hue` blend mode.
    nonisolated static func invertDrawnContent(
        in context: CGContext,
        rect: CGRect,
        redrawContent: (CGContext) -> Void
    ) {
        context.saveGState()
        context.setBlendMode(.difference)
        context.setFillColor(UIColor.white.cgColor)
        context.fill(rect)
        context.restoreGState()

        context.saveGState()
        context.setBlendMode(.hue)
        redrawContent(context)
        context.restoreGState()
    }

    /// A page tile drawn on white by `draw`, darkened. `rect` is in the caller's coordinates.
    nonisolated static func darkenedTile(rect: CGRect, scale: CGFloat, draw: (CGContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = max(scale, 1)
        format.opaque = true
        let tile = UIGraphicsImageRenderer(bounds: rect, format: format).image { rendererContext in
            UIColor.white.setFill()
            rendererContext.fill(rect)
            draw(rendererContext.cgContext)
        }
        return darkened(tile)
    }

    /// Overlay content on a transparent background (the selection, the note-entry preview),
    /// with its lightness flipped and hue kept: MuseScore's dark selection blue reads as a
    /// light blue on the black page. The background stays transparent.
    nonisolated static func lightenedOverlay(_ image: UIImage) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = false
        let rect = CGRect(origin: .zero, size: image.size)
        return UIGraphicsImageRenderer(size: image.size, format: format).image { rendererContext in
            let context = rendererContext.cgContext
            image.draw(in: rect)
            context.saveGState()
            context.setBlendMode(.difference)
            context.setFillColor(UIColor.white.cgColor)
            context.fill(rect)
            context.restoreGState()
            // The fill also turned the transparent background white: keep only the overlay's shape.
            image.draw(in: rect, blendMode: .destinationIn, alpha: 1)
            image.draw(in: rect, blendMode: .hue, alpha: 1)
        }
    }

    /// An overlay tile drawn by `draw` on a transparent background, lightened.
    nonisolated static func lightenedOverlayTile(rect: CGRect, scale: CGFloat, draw: (CGContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = max(scale, 1)
        format.opaque = false
        let tile = UIGraphicsImageRenderer(bounds: rect, format: format).image { rendererContext in
            draw(rendererContext.cgContext)
        }
        return lightenedOverlay(tile)
    }

    /// The page image, darkened. Returns the image unchanged if it cannot be drawn.
    nonisolated static func darkened(_ image: UIImage) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = true
        let rect = CGRect(origin: .zero, size: image.size)
        return UIGraphicsImageRenderer(size: image.size, format: format).image { rendererContext in
            let context = rendererContext.cgContext
            UIColor.white.setFill()
            context.fill(rect)
            image.draw(in: rect)
            invertDrawnContent(in: context, rect: rect) { _ in
                image.draw(in: rect, blendMode: .hue, alpha: 1)
            }
        }
    }
    #endif
}

/// Settings row: Appearance (Experimental), Light / Dark / Auto. Styled like
/// `LibraryLanguageSetting`.
struct LibraryAppearanceSetting: View {
    @AppStorage(AriaAppearance.preferenceKey) var storedPreference = AriaAppearancePreference.light.rawValue

    private var selection: AriaAppearancePreference {
        AriaAppearancePreference(rawValue: storedPreference) ?? .light
    }

    var body: some View {
        Menu {
            ForEach(AriaAppearancePreference.allCases) { option in
                Button {
                    storedPreference = option.rawValue
                } label: {
                    if selection == option {
                        Label(option.title, systemImage: "checkmark")
                    } else {
                        Label(option.title, systemImage: option.systemImage)
                    }
                }
            }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "circle.lefthalf.filled")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(LibraryPalette.accent)
                    .frame(width: 30)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(AriaStrings.text("Appearance"))
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(LibraryPalette.ink)
                        Text(AriaStrings.text("Experimental"))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(LibraryPalette.accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(LibraryPalette.accentSoft, in: Capsule())
                    }
                    Text(selection.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(LibraryPalette.mutedInk)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.down")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(LibraryPalette.subtle)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 56)
            .background(LibraryPalette.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(LibraryPalette.cardBorder, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AriaStrings.text("Appearance") + ", " + AriaStrings.text("Experimental"))
        .accessibilityValue(selection.title)
        .accessibilityHint(AriaStrings.text("Dark mode is display only: saved scores and exports stay black on white."))
    }
}
