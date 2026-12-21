import AVFoundation
import StoreKit
import SwiftUI

/// Remembers whether the update notice has been shown. Like the reader feature tour,
/// it tells people who already had the app what changed, so it is only for installs
/// that predate the release; a first-time user has nothing to be told is new.
///
/// Versioned so a later release can show a new notice by bumping `currentVersion`
/// and `releaseDate`.
struct UpdateNoticeStore {
    static let currentVersion = 9

    // Anyone who got the app before December 22, 2026 (12:00 AM Eastern) sees the
    // notice once, as soon as they have this update.
    // AppTransaction supplies Apple's signed date for when this customer first
    // acquired the app, which survives the update itself (on Android, the first install
    // time on the device).
    static let releaseDate = Date(timeIntervalSince1970: 1_797_915_600)

    /// The languages release (version 8, December 8, 2026 12:00 AM Eastern). Customers
    /// who had the app before then but never saw that notice still get its languages page.
    static let languageVersion = 8
    static let languageReleaseDate = Date(timeIntervalSince1970: 1_796_706_000)

    /// The percussion release (version 7, November 27, 2026 12:00 AM Eastern). Customers
    /// who had the app before then but never saw that notice still get its percussion page.
    static let percussionVersion = 7
    static let percussionReleaseDate = Date(timeIntervalSince1970: 1_795_755_600)

    /// The scanning release (version 6, November 18, 2026 12:00 AM Eastern). Customers
    /// who had the app before then but never saw that notice still get its scanning page.
    static let scannerVersion = 6
    static let scannerReleaseDate = Date(timeIntervalSince1970: 1_794_978_000)

    private let defaultsKey = "UpdateNotice.seenVersion"
    private var audienceKey: String {
        "UpdateNotice.v\(Self.currentVersion).isExistingInstall"
    }
    private var percussionKey: String {
        "UpdateNotice.v\(Self.currentVersion).showsPercussion"
    }
    private var scannerKey: String {
        "UpdateNotice.v\(Self.currentVersion).showsScanner"
    }
    private var languageKey: String {
        "UpdateNotice.v\(Self.currentVersion).showsLanguages"
    }
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    static func isExistingInstall(originalPurchaseDate: Date) -> Bool {
        originalPurchaseDate < releaseDate
    }

    static func missedPercussionNotice(originalPurchaseDate: Date, seenVersion: Int) -> Bool {
        seenVersion < percussionVersion && originalPurchaseDate < percussionReleaseDate
    }

    static func missedScannerNotice(originalPurchaseDate: Date, seenVersion: Int) -> Bool {
        seenVersion < scannerVersion && originalPurchaseDate < scannerReleaseDate
    }

    static func missedLanguageNotice(originalPurchaseDate: Date, seenVersion: Int) -> Bool {
        seenVersion < languageVersion && originalPurchaseDate < languageReleaseDate
    }

    /// Whether this notice also shows the percussion page, decided with the audience.
    var showsPercussionFeature: Bool {
        userDefaults.bool(forKey: percussionKey)
    }

    /// Whether this notice also shows the scanning page, decided with the audience.
    var showsScannerFeature: Bool {
        userDefaults.bool(forKey: scannerKey)
    }

    /// Whether this notice also shows the languages page, decided with the audience.
    var showsLanguageFeature: Bool {
        userDefaults.bool(forKey: languageKey)
    }

    /// A missing or unverified App Store transaction is left unresolved so a later
    /// launch can retry, instead of deciding the customer is new while offline.
    func shouldPresentNotice() async -> Bool {
        guard userDefaults.integer(forKey: defaultsKey) < Self.currentVersion else {
            return false
        }
        if userDefaults.object(forKey: audienceKey) != nil {
            return userDefaults.bool(forKey: audienceKey)
        }

        guard let originalPurchaseDate = await verifiedOriginalPurchaseDate() else {
            return false
        }

        let seenVersion = userDefaults.integer(forKey: defaultsKey)
        guard seenVersion < Self.currentVersion else {
            return false
        }
        if userDefaults.object(forKey: audienceKey) != nil {
            return userDefaults.bool(forKey: audienceKey)
        }

        let isExistingInstall = Self.isExistingInstall(originalPurchaseDate: originalPurchaseDate)
        userDefaults.set(
            Self.missedPercussionNotice(originalPurchaseDate: originalPurchaseDate, seenVersion: seenVersion),
            forKey: percussionKey
        )
        userDefaults.set(
            Self.missedScannerNotice(originalPurchaseDate: originalPurchaseDate, seenVersion: seenVersion),
            forKey: scannerKey
        )
        userDefaults.set(
            Self.missedLanguageNotice(originalPurchaseDate: originalPurchaseDate, seenVersion: seenVersion),
            forKey: languageKey
        )
        userDefaults.set(isExistingInstall, forKey: audienceKey)
        return isExistingInstall
    }

    func markNoticeSeen() {
        userDefaults.set(Self.currentVersion, forKey: defaultsKey)
    }

    private func verifiedOriginalPurchaseDate() async -> Date? {
        do {
            guard case .verified(let transaction) = try await AppTransaction.shared else {
                return nil
            }
            return transaction.originalPurchaseDate
        } catch {
            return nil
        }
    }
}

struct UpdateNoticeSheet: View {
    @Environment(\.dismiss) var dismiss
    @State var page = 0
    /// Adds the percussion page for customers who never saw the percussion release's notice.
    var showsPercussionFeature = false
    /// Adds the scanning page for customers who never saw the scanning release's notice.
    var showsScannerFeature = false
    /// Adds the languages page for customers who never saw the languages release's notice.
    var showsLanguageFeature = false
    var openLibraryAction: (() -> Void)? = nil

    /// iOS's system blue. Android's accent colour is the Material theme's slate.
    #if os(Android)
    static let accent = Color(red: 0.0, green: 0.478, blue: 1.0)
    #else
    static let accent = Color.accentColor
    #endif

    struct Page: Identifiable {
        /// Position among the pages shown on this device.
        var id = 0
        /// A looping clip in Resources/WhatsNew, or a symbol when there is none.
        let clip: String?
        let systemImage: String
        let title: String
        let message: String
        /// Annotations are iPad-only, so iPhone skips their page.
        var isPadOnly = false
        /// A list page of smaller changes, shown instead of the picture and message.
        var items: [Item] = []
        /// Shown under `items`, headed "Fixes".
        var fixes: [Item] = []
        var isScannerFeature = false
        var isDrumFeature = false
        var isLanguageFeature = false
        var isAppearanceFeature = false
    }

    struct Item: Identifiable {
        var id: String { title }
        let systemImage: String
        var textSymbol: String? = nil
        let title: String
        let detail: String
        /// Split View and Stage Manager are iPad-only, so iPhone skips the item.
        var isPadOnly = false
    }

    // Android shows only the SF Symbols Skip maps to Material icons (anything else is a "missing icon" warning):
    // generate-symbols.py lists them; every symbol below and on the language, percussion and
    // scanning pages is on it.
    private static var fixes: [Item] {
        let shared = [
            Item(
                systemImage: "checkmark.circle",
                title: AriaStrings.text("Silent notes"),
                detail: AriaStrings.text("The note that fills the last bar, and the first note tapped after entering notes, now sound.")
            ),
            Item(
                systemImage: "checkmark.circle",
                title: AriaStrings.text("Scores with & in the name"),
                detail: AriaStrings.text("Scores named like \"Salt & Pepper\" now open and show in your library.")
            ),
            Item(
                systemImage: "checkmark.circle",
                title: AriaStrings.text("Scanning drum charts"),
                detail: AriaStrings.text("Drum-only pages now scan, with x noteheads and the right drum sounds.")
            ),
        ]
        #if os(Android)
        return shared + [
            Item(
                systemImage: "checkmark.circle",
                title: AriaStrings.text("Edit menu placement"),
                detail: AriaStrings.text("The … button now stays next to your selection when the score is scrolled.")
            ),
            Item(
                systemImage: "checkmark.circle",
                title: AriaStrings.text("Top bar"),
                detail: AriaStrings.text("Parts and Share stay in place after their menus open.")
            ),
            Item(
                systemImage: "checkmark.circle",
                title: AriaStrings.text("Scan progress"),
                detail: AriaStrings.text("The scan progress sheet no longer jumps.")
            ),
        ]
        #else
        return shared
        #endif
    }

    private static var items: [Item] {
        [
            Item(
                systemImage: "repeat",
                title: AriaStrings.text("Loops across pages"),
                detail: AriaStrings.text("In View mode, hold a bar and tap Extend… to loop a passage onto a later page. The pages turn as it loops.")
            ),
            Item(
                systemImage: "music.note.list",
                title: AriaStrings.text("Setlist keys"),
                detail: AriaStrings.text("Each setlist can open a tune in its own key, while your library keeps its own. Setlist PDFs and MusicXML come out in the setlist's keys.")
            ),
            Item(
                systemImage: "music.quarternote.3",
                title: AriaStrings.text("Voice button on tablets"),
                detail: AriaStrings.text("Move a selected note to another voice without starting note entry."),
                isPadOnly: true
            ),
        ]
    }

    private var pages: [Page] {
        var pages = [
            Page(
                clip: nil,
                systemImage: "sparkles",
                title: AriaStrings.text("Dark mode"),
                message: "",
                isAppearanceFeature: true
            ),
        ]
        if showsLanguageFeature {
            pages.append(Page(
                clip: nil,
                systemImage: "globe",
                title: AriaStrings.text("12 languages"),
                message: "",
                isLanguageFeature: true
            ))
        }
        if showsPercussionFeature {
            pages.append(Page(
                clip: nil,
                systemImage: "sparkles",
                title: AriaStrings.text("Percussion editing"),
                message: "",
                isDrumFeature: true
            ))
        }
        if showsScannerFeature {
            pages.append(Page(
                clip: nil,
                systemImage: "sparkles",
                title: AriaStrings.text("Scan sheet music"),
                message: "",
                isScannerFeature: true
            ))
        }
        pages.append(Page(
            clip: nil,
            systemImage: "checkmark.circle",
            title: AriaStrings.text("Also in this update"),
            message: "",
            items: Self.items,
            fixes: Self.fixes
        ))
        return pages
            .filter { !$0.isPadOnly || UIDevice.current.userInterfaceIdiom != .phone }
            .enumerated()
            .map { index, page in
                var page = page
                page.id = index
                return page
            }
    }

    private func shown(_ items: [Item]) -> [Item] {
        let isPhone = UIDevice.current.userInterfaceIdiom == .phone
        return items.filter { !$0.isPadOnly || !isPhone }
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $page) {
                ForEach(pages) { page in
                    pageView(page)
                        .tag(page.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 14) {
                    if pages.count > 1 {
                    HStack(spacing: 8) {
                        ForEach(pages) { item in
                            Circle()
                                .fill(item.id == page ? Self.accent : Color.secondary.opacity(0.3))
                                .frame(width: 7, height: 7)
                        }
                    }
                    .accessibilityHidden(true)
                    }
                    Button {
                        if page < pages.count - 1 {
                            withAnimation { page += 1 }
                        } else {
                            dismiss()
                        }
                    } label: {
                        Text(page < pages.count - 1 ? AriaStrings.text("Next") : AriaStrings.text("Continue"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Self.accent)
                    .controlSize(.large)
                    .accessibilityIdentifier("updateNoticeContinue")
                }
                .padding()
            }
            .navigationTitle(AriaStrings.text("What's New in Aria"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if page < pages.count - 1 {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(AriaStrings.text("Skip")) { dismiss() }
                    }
                }
            }
        }
        #if !os(Android)
        // Skip lays this out as a fixed 560-point width, wider than an Android phone.
        .frame(maxWidth: 560)
        #endif
        .tint(Self.accent)
        .presentationDetents([.large])
    }

    /// Android phones at their default display size (most Galaxies: 780 dp tall) leave the
    /// percussion page too short, and its icon labels and last line fell below Next. iOS keeps
    /// its layout.
    static func usesCompactDrumFeature(pageHeight: CGFloat) -> Bool {
        #if os(Android)
        // About 493 dp on a 780-dp-tall Galaxy, 594 dp on a 891-dp-tall Pixel-size phone,
        // where the full layout fits.
        return pageHeight < 545
        #else
        return false
        #endif
    }

    @ViewBuilder
    private func pageView(_ page: Page) -> some View {
        if page.isAppearanceFeature {
            GeometryReader { geometry in
                let isCompact = Self.usesCompactDrumFeature(pageHeight: geometry.size.height)
                ScrollView {
                    AppearanceUpdateFeature(contentWidth: max(1, geometry.size.width - 48), isCompact: isCompact)
                        .padding(.horizontal, 24)
                        .padding(.vertical, isCompact ? 10 : 20)
                }
            }
        } else if page.isLanguageFeature {
            GeometryReader { geometry in
                let isCompact = Self.usesCompactDrumFeature(pageHeight: geometry.size.height)
                ScrollView {
                    LanguageUpdateFeature(contentWidth: max(1, geometry.size.width - 48), isCompact: isCompact)
                        .padding(.horizontal, 24)
                        .padding(.vertical, isCompact ? 10 : 20)
                }
            }
        } else if page.isDrumFeature {
            GeometryReader { geometry in
                let isCompact = Self.usesCompactDrumFeature(pageHeight: geometry.size.height)
                ScrollView {
                    DrumPadUpdateFeature(contentWidth: max(1, geometry.size.width - 48), isCompact: isCompact)
                        .padding(.horizontal, 24)
                        .padding(.vertical, isCompact ? 10 : 20)
                }
            }
        } else if page.isScannerFeature {
            GeometryReader { geometry in
                ScrollView {
                    ScannerUpdateFeature(contentWidth: max(1, geometry.size.width - 48),
                                         openLibraryAction: openLibraryAction)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 20)
                }
            }
        } else if page.items.isEmpty {
            mediaPageView(page)
        } else {
            listPageView(page)
        }
    }

    private func listPageView(_ page: Page) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text(page.title)
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                ForEach(shown(page.items)) { item in
                    HStack(alignment: .top, spacing: 14) {
                        Group {
                            if let textSymbol = item.textSymbol {
                                Text(textSymbol)
                                    .font(.system(size: 17, weight: .semibold))
                                    .monospacedDigit()
                            } else {
                                Image(systemName: item.systemImage)
                            }
                        }
                            .font(.system(size: 20, weight: .medium))
                            .foregroundStyle(Self.accent)
                            .frame(width: 44, height: 44)
                            .background(Self.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.title).font(.body.weight(.semibold))
                            Text(item.detail)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if !page.fixes.isEmpty {
                    Text(AriaStrings.text("Fixes"))
                        .font(.title3.weight(.semibold))
                        .padding(.top, 6)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(shown(page.fixes)) { item in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: item.systemImage)
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(Self.accent)
                                .frame(width: 44, height: 24)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title).font(.body.weight(.semibold))
                                Text(item.detail)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .padding()
        }
    }

    private func mediaPageView(_ page: Page) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Group {
                    if let clip = page.clip,
                       let url = Bundle.main.url(forResource: clip, withExtension: "mp4")
                        ?? Bundle.main.url(forResource: clip, withExtension: "mp4", subdirectory: "WhatsNew") {
                        UpdateNoticeLoopingVideo(url: url)
                    } else {
                        Image(systemName: page.systemImage)
                            .font(.system(size: 56))
                            .foregroundStyle(Self.accent)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Self.accent.opacity(0.08))
                    }
                }
                #if os(Android)
                // Skip doesn't size this by aspect ratio; about 16:9 on a phone-width sheet.
                .frame(height: 200)
                #else
                .aspectRatio(16.0 / 9.0, contentMode: .fit)
                #endif
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 6) {
                    Text(page.title).font(.title3.weight(.semibold))
                    Text(page.message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
            .padding()
        }
    }
}

/// The featured opening page of the existing versioned What's New notice.
/// Artwork is the owner's selected Ain't Misbehavin' sheet and its actual Aria scan.
struct ScannerUpdateFeature: View {
    var original: Image = Image("ScanUpdateOriginal")
    var result: Image = Image("ScanUpdateResult")
    var contentWidth: CGFloat = 342
    var openLibraryAction: (() -> Void)? = nil
    private let blue = Color(red: 0.0, green: 0.478, blue: 1.0)

    var body: some View {
        VStack(spacing: 8) {
            Text(AriaStrings.text("SCANNING · BETA"))
                .font(.system(size: 11, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(blue)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(blue.opacity(0.08), in: Capsule())

            VStack(spacing: 12) {
                Text(AriaStrings.text("Scan your\nsheet music."))
                    .font(.system(size: 36, weight: .bold))
                    .tracking(-1.1)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(AriaStrings.text("Turn a PDF or photo into a score you can play, transpose and edit."))
                    .font(.system(size: 16))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            illustration
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(AriaStrings.text("A printed Ain’t Misbehavin’ page becomes an editable score in Aria"))

            Divider()

            HStack(alignment: .top, spacing: 8) {
                benefit(AriaStrings.text("Multi-page PDFs"), symbol: "doc.text")
                benefit(AriaStrings.text("Chords & lyrics"), textSymbol: "♫")
                benefit(AriaStrings.text("On-device\nscanning"), symbol: "cpu")
            }
            .padding(.vertical, 3)

            Divider()

            Group {
                if let openLibraryAction {
                    Button(action: openLibraryAction) { libraryRow }
                        .buttonStyle(.plain)
                        .accessibilityHint(AriaStrings.text("Returns to your library, where you can choose Scan"))
                        .accessibilityIdentifier("updateNoticeOpenLibrary")
                } else {
                    libraryRow
                }
            }
            .padding(.horizontal, 16)

            Text(AriaStrings.text("Scanning is in beta."))
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    private var illustration: some View {
        let width = min(contentWidth, 480)
        let paperWidth = width * 0.39
        let tabletWidth = width * 0.47
        let tabletHeight = (tabletWidth - 10) * 4 / 3 + 10
        let height = tabletHeight + 24
        return VStack(spacing: 10) {
            ZStack {
                original.resizable()
                    .scaledToFit()
                    .frame(width: paperWidth, height: paperWidth * 1724 / 1324)
                    .background(Color.white)
                    .overlay {
                        ScanUpdateCorners().stroke(blue, lineWidth: 2).padding(-4)
                    }
                    .shadow(color: .black.opacity(0.14), radius: 14, x: 0, y: 10)
                    .rotationEffect(.degrees(-5))
                    .position(x: width * 0.205, y: height / 2)

                Text("→")
                    .font(.system(size: width * 0.08, weight: .medium))
                    .foregroundStyle(blue)
                    .position(x: width * 0.46, y: height / 2)

                result.resizable()
                    .scaledToFit()
                    .frame(width: tabletWidth - 10, height: tabletHeight - 10)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .padding(5)
                    .background(Color(white: 0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .overlay {
                        RoundedRectangle(cornerRadius: 15)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.20), radius: 12, x: 0, y: 10)
                    .frame(width: tabletWidth, height: tabletHeight)
                    .position(x: width * 0.755, y: height / 2)
            }
            .frame(width: width, height: height)

        }
        .frame(maxWidth: .infinity)
    }

    private var libraryRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "folder")
                .font(.system(size: 19))
                .accessibilityHidden(true)
            Text(AriaStrings.text("Find Scan in your library."))
                .font(.system(size: 14, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .accessibilityHidden(true)
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(Color.gray.opacity(0.07), in: RoundedRectangle(cornerRadius: 15))
        .contentShape(RoundedRectangle(cornerRadius: 15))
    }

    private func benefit(_ title: String, symbol: String? = nil, textSymbol: String? = nil) -> some View {
        VStack(spacing: 8) {
            Group {
                if let textSymbol {
                    Text(textSymbol)
                } else if let symbol {
                    Image(systemName: symbol)
                }
            }
            .font(.system(size: 22, weight: .medium))
            .foregroundStyle(blue)
            .frame(height: 26)
            .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 28, alignment: .top)
        }
        .frame(maxWidth: .infinity)
    }
}

/// The percussion editing page, led by a drum kit: the same pads the editor shows, drawn by the editor's own views.
struct DrumPadUpdateFeature: View {
    var contentWidth: CGFloat = 342
    /// Tighter spacing, headline and pads for short screens (see usesCompactDrumFeature).
    var isCompact = false
    private let blue = Color(red: 0.0, green: 0.478, blue: 1.0)

    private static func pad(_ pitch: Int, _ name: String, _ notehead: ScoreDrumPad.Notehead,
                            line: Int, voice: Int = 0, stemUp: Bool = true) -> ScoreDrumPad {
        ScoreDrumPad(pitch: pitch, name: name, shortcut: "", notehead: notehead, line: line,
                     voice: voice, stemUp: stemUp, panelRow: 0, panelColumn: 0)
    }

    /// A standard kit's essential drums, cymbals over drums as on the staff.
    private static let rows: [[ScoreDrumPad]] = [
        [
            pad(42, "Closed Hi-Hat", .cross, line: -1),
            pad(46, "Open Hi-Hat", .circleCross, line: -1),
            pad(49, "Crash", .cross, line: -2),
            pad(51, "Ride", .cross, line: 0),
        ],
        [
            pad(36, "Bass Drum", .normal, line: 7, voice: 1, stemUp: false),
            pad(38, "Snare", .normal, line: 3),
            pad(50, "High Tom", .normal, line: 1),
            pad(43, "Floor Tom", .normal, line: 5),
        ],
    ]

    var body: some View {
        VStack(spacing: isCompact ? 6 : 8) {
            Text(AriaStrings.text("NEW · PERCUSSION EDITING"))
                .font(.system(size: 11, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(blue)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(blue.opacity(0.08), in: Capsule())

            VStack(spacing: isCompact ? 8 : 12) {
                Text(AriaStrings.text("Tap in your\npercussion."))
                    .font(.system(size: isCompact ? 30 : 36, weight: .bold))
                    .tracking(-1.1)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(AriaStrings.text("On a percussion staff, the keyboard becomes pads for that instrument, from snare and marching drums to concert percussion. Each one lands on its own line, in its own voice."))
                    .font(.system(size: 16))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 8) {
                illustration
                Text(AriaStrings.text("Drum kits open with the essentials first."))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, isCompact ? 4 : 10)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(AriaStrings.text("Drum kit pads: hi-hats, crash and ride over bass drum, snare and toms"))

            Divider()

            HStack(alignment: .top, spacing: 8) {
                benefit(AriaStrings.text("Drum kits\nand more"), symbol: "drum")
                benefit(AriaStrings.text("Add to beat"), symbol: "shift")
                benefit(AriaStrings.text("Sounds as\nyou tap"), symbol: "waveform")
            }
            .padding(.vertical, 3)

            Divider()

            Text(AriaStrings.text("Edit a percussion part and tap a beat to start."))
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    private var illustration: some View {
        let width = min(contentWidth, 480)
        let spacing: CGFloat = 6
        let padWidth = (width - 20 - spacing * 3) / 4
        let padHeight: CGFloat = isCompact ? 44 : 50
        return VStack(spacing: spacing) {
            ForEach(Self.rows.indices, id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(Self.rows[row]) { pad in
                        ScoreReaderDrumPadKey(
                            pad: pad,
                            isActive: pad.pitch == 38,
                            isTall: false,
                            showsShortcut: false,
                            glyphHeight: padHeight - 10,
                            addsToBeat: false,
                            action: { _ in },
                            addAction: { _ in }
                        )
                        .frame(width: padWidth, height: padHeight)
                    }
                }
            }
        }
        .padding(isCompact ? 8 : 10)
        .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .allowsHitTesting(false)
        .frame(maxWidth: .infinity)
    }

    private func benefit(_ title: String, symbol: String) -> some View {
        VStack(spacing: isCompact ? 4 : 8) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(blue)
                .frame(height: isCompact ? 22 : 26)
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 28, alignment: .top)
        }
        .frame(maxWidth: .infinity)
    }
}

/// The dark mode page: the same bars on white, cream and black paper, in a dark frame.
struct AppearanceUpdateFeature: View {
    var contentWidth: CGFloat = 342
    /// Tighter spacing and headline for short screens (see usesCompactDrumFeature).
    var isCompact = false
    private let blue = Color(red: 0.0, green: 0.478, blue: 1.0)

    var body: some View {
        VStack(spacing: isCompact ? 6 : 8) {
            Text(AriaStrings.text("NEW · DARK MODE"))
                .font(.system(size: 11, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(blue)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(blue.opacity(0.08), in: Capsule())

            VStack(spacing: isCompact ? 8 : 12) {
                Text(AriaStrings.text("Easier on\nthe eyes."))
                    .font(.system(size: isCompact ? 30 : 36, weight: .bold))
                    .tracking(-1.1)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(AriaStrings.text("Aria now follows your device's dark mode. Choose a paper color for your scores too, from white to cream or sepia, or black pages with white notes."))
                    .font(.system(size: 16))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            illustration
                .padding(.vertical, isCompact ? 4 : 10)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(AriaStrings.text("The same score on white, cream and black paper"))

            Divider()

            HStack(alignment: .top, spacing: 8) {
                benefit(AriaStrings.text("Follows your\ndevice"), symbol: "circle.lefthalf.filled")
                benefit(AriaStrings.text("Choose your\npaper"), symbol: "paintpalette")
                benefit(AriaStrings.text("Exports stay\nblack on white"), symbol: "doc.richtext")
            }
            .padding(.vertical, 3)

            Divider()

            Text(AriaStrings.text("Change them in Settings, under Appearance and Score Paper."))
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    private var illustration: some View {
        let width = min(contentWidth, 480)
        let spacing: CGFloat = 8
        let paperWidth = (width - 24 - spacing * 2) / 3
        let paperHeight = paperWidth * 1.12
        let papers: [(name: String, paper: Color, ink: Color)] = [
            (AriaStrings.text("White"), .white, .black),
            (AriaStrings.text("Cream"), Color(red: 1.0, green: 0.973, blue: 0.906), .black),
            (AriaStrings.text("Black"), .black, .white),
        ]
        return HStack(spacing: spacing) {
            ForEach(papers.indices, id: \.self) { index in
                let paper = papers[index]
                VStack(spacing: 6) {
                    AppearanceUpdateStaff()
                        .fill(paper.ink)
                        .padding(.horizontal, paperWidth * 0.1)
                        .padding(.vertical, paperHeight * 0.3)
                        .frame(width: paperWidth, height: paperHeight)
                        .background(paper.paper, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(Color.white.opacity(0.16), lineWidth: 1)
                        }
                    Text(paper.name)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.72))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.11, green: 0.11, blue: 0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .frame(maxWidth: .infinity)
    }

    private func benefit(_ title: String, symbol: String) -> some View {
        VStack(spacing: isCompact ? 4 : 8) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(blue)
                .frame(height: isCompact ? 22 : 26)
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 28, alignment: .top)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Five staff lines with a few quarter notes, drawn as filled paths so it works on both platforms.
struct AppearanceUpdateStaff: Shape {
    func path(in rect: CGRect) -> Path {
        let gap = rect.height / 4
        let line = max(0.8, gap * 0.1)
        let headWidth = gap * 1.3
        let stemWidth = max(0.8, gap * 0.12)
        // Staff positions in half-gaps from the top line (0) down, a short rising and falling phrase.
        let steps: [CGFloat] = [6, 5, 3, 4]
        return Path { path in
            for index in 0..<5 {
                path.addRect(CGRect(x: rect.minX, y: rect.minY + gap * CGFloat(index) - line / 2,
                                    width: rect.width, height: line))
            }
            let start = rect.minX + rect.width * 0.16
            let step = (rect.width * 0.78) / CGFloat(steps.count)
            for (index, position) in steps.enumerated() {
                let centerX = start + step * CGFloat(index) + step * 0.3
                let centerY = rect.minY + gap * position / 2
                path.addEllipse(in: CGRect(x: centerX - headWidth / 2, y: centerY - gap / 2,
                                           width: headWidth, height: gap))
                path.addRect(CGRect(x: centerX + headWidth / 2 - stemWidth, y: centerY - gap * 3.2,
                                    width: stemWidth, height: gap * 3.2))
            }
        }
    }
}

/// The languages page: every interface language by its own name, the one in use highlighted.
struct LanguageUpdateFeature: View {
    var contentWidth: CGFloat = 342
    /// Tighter spacing and headline for short screens (see usesCompactDrumFeature).
    var isCompact = false
    /// The language the interface is in; highlighted among the others.
    var currentLanguage = AriaStrings.resolvedLanguage
    private let blue = Color(red: 0.0, green: 0.478, blue: 1.0)

    /// Language codes, three to a row.
    private static var rows: [[String]] {
        let codes = AriaStrings.languages
        return stride(from: 0, to: codes.count, by: 3).map { Array(codes[$0..<min($0 + 3, codes.count)]) }
    }

    /// The language's own name, without the region ("Español (España)" fits as "Español").
    private static func name(_ code: String) -> String {
        let name = AriaStrings.languageOptions.first { $0.code == code }?.name ?? code
        return name.components(separatedBy: " (").first ?? name
    }

    var body: some View {
        VStack(spacing: isCompact ? 6 : 8) {
            Text(AriaStrings.text("NEW · 12 LANGUAGES"))
                .font(.system(size: 11, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(blue)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(blue.opacity(0.08), in: Capsule())

            VStack(spacing: isCompact ? 8 : 12) {
                Text(AriaStrings.text("Aria speaks\nyour language."))
                    .font(.system(size: isCompact ? 30 : 36, weight: .bold))
                    .tracking(-1.1)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(AriaStrings.text("Every screen, from your library to the editor, now comes in 12 languages, with MuseScore's own names for instruments and music terms."))
                    .font(.system(size: 16))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            illustration
                .padding(.vertical, isCompact ? 4 : 10)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(AriaStrings.text("Aria's 12 languages, with the one you're using highlighted"))

            Divider()

            HStack(alignment: .top, spacing: 8) {
                benefit(AriaStrings.text("12 languages"), symbol: "globe")
                benefit(AriaStrings.text("MuseScore's\nmusic terms"), symbol: "music.note")
                benefit(AriaStrings.text("Change it\nin Settings"), symbol: "slider.horizontal.3")
            }
            .padding(.vertical, 3)

            Divider()

            Text(AriaStrings.text("Aria follows your device's language. To pick another, open Settings in your library and choose Language."))
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    private var illustration: some View {
        let width = min(contentWidth, 480)
        let spacing: CGFloat = 6
        let chipWidth = (width - 20 - spacing * 2) / 3
        let chipHeight: CGFloat = isCompact ? 32 : 36
        return VStack(spacing: spacing) {
            ForEach(Self.rows.indices, id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(Self.rows[row], id: \.self) { code in
                        let isCurrent = code == currentLanguage
                        Text(Self.name(code))
                            .font(.system(size: 14, weight: isCurrent ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .foregroundStyle(isCurrent ? Color.white : Color.primary)
                            .padding(.horizontal, 6)
                            .frame(width: chipWidth, height: chipHeight)
                            .background(isCurrent ? blue : Color.white,
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(isCurrent ? blue : Color.black.opacity(0.08), lineWidth: 1)
                            }
                    }
                }
            }
        }
        .padding(isCompact ? 8 : 10)
        .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .frame(maxWidth: .infinity)
    }

    private func benefit(_ title: String, symbol: String) -> some View {
        VStack(spacing: isCompact ? 4 : 8) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(blue)
                .frame(height: isCompact ? 22 : 26)
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 28, alignment: .top)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Scan brackets around the printed sheet, drawn natively on both platforms.
struct ScanUpdateCorners: Shape {
    func path(in rect: CGRect) -> Path {
        let length: CGFloat = 10
        return Path { path in
            path.move(to: CGPoint(x: 0, y: length))
            path.addLine(to: .zero)
            path.addLine(to: CGPoint(x: length, y: 0))
            path.move(to: CGPoint(x: rect.width - length, y: 0))
            path.addLine(to: CGPoint(x: rect.width, y: 0))
            path.addLine(to: CGPoint(x: rect.width, y: length))
            path.move(to: CGPoint(x: rect.width, y: rect.height - length))
            path.addLine(to: CGPoint(x: rect.width, y: rect.height))
            path.addLine(to: CGPoint(x: rect.width - length, y: rect.height))
            path.move(to: CGPoint(x: length, y: rect.height))
            path.addLine(to: CGPoint(x: 0, y: rect.height))
            path.addLine(to: CGPoint(x: 0, y: rect.height - length))
        }
    }
}

/// A silent clip that loops without controls.
