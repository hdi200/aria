//
//  LibraryAccessViews.swift
//  MuseReaderiOS
//

import SwiftUI

struct AriaProLogoBadge: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [LibraryPalette.accentSoft, .white],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 96, height: 96)
                .overlay {
                    Circle()
                        .stroke(LibraryPalette.accent.opacity(0.13), lineWidth: 1)
                }

            AriaLogoMark(size: 64, cornerRadius: 18)
        }
        .accessibilityHidden(true)
    }
}

struct LibraryPaywallView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    var model: MuseReaderAppModel
    var accessController: LibraryAccessController

    let context: LibraryPaywallContext

    @State var resultMessage: String?
    @State var didUnlock = false

    var body: some View {
        #if os(Android)
        // Skip's finite-width frame can exceed a narrower sheet proposal.
        // Measure outside the ScrollView so its column stays within the sheet.
        GeometryReader { geometry in
            paywallContent(maximumWidth: min(520, geometry.size.width))
        }
        #else
        paywallContent(maximumWidth: 520)
        #endif
    }

    private func paywallContent(maximumWidth: CGFloat) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                HStack(spacing: 11) {
                    Text("Aria")
                        .font(.system(size: 21, weight: .bold))
                        .foregroundStyle(LibraryPalette.ink)

                    Text("PRO")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(0.5)
                        .foregroundStyle(LibraryPalette.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(LibraryPalette.accentSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                    Spacer(minLength: 0)

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(LibraryPalette.mutedInk)
                            .frame(width: 34, height: 34)
                            .background(LibraryPalette.background, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(AriaStrings.text("Close"))
                }
                .padding(.bottom, 30)

                VStack(spacing: 24) {
                    AriaProLogoBadge()

                    VStack(spacing: 10) {
                        if context != .settings {
                            Text(context.title.uppercased())
                                .font(.system(size: 12, weight: .bold))
                                .tracking(0.8)
                                .foregroundStyle(LibraryPalette.accent)
                        }

                        Text(AriaStrings.text("Unlock Aria Pro"))
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(LibraryPalette.ink)
                            .multilineTextAlignment(.center)

                        Text(AriaStrings.text("One purchase. No subscription."))
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(LibraryPalette.ink)
                            .multilineTextAlignment(.center)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        PaywallBenefitRow(systemImage: "music.note.list", title: AriaStrings.text("Unlimited score library"))
                        PaywallBenefitRow(systemImage: "sparkles", title: AriaStrings.text("Every feature Aria offers today"))
                        #if os(Android)
                        PaywallBenefitRow(systemImage: "laptopcomputer.and.iphone", title: AriaStrings.text("Works on your Android phones and tablets"))
                        PaywallBenefitRow(systemImage: "person.2", title: AriaStrings.text("Restores with your Google account"))
                        #else
                        PaywallBenefitRow(systemImage: "laptopcomputer.and.iphone", title: AriaStrings.text("Works across your iPhone, iPad, and Mac"))
                        PaywallBenefitRow(systemImage: "person.2", title: AriaStrings.text("Included with Family Sharing"))
                        #endif
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(LibraryPalette.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(LibraryPalette.cardBorder, lineWidth: 1)
                    }
                    .shadow(color: LibraryPalette.ink.opacity(0.04), radius: 14, y: 6)

                    if let resultMessage {
                        Text(resultMessage)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(LibraryPalette.mutedInk)
                            .multilineTextAlignment(.center)
                            .accessibilityLabel(resultMessage)
                    }

                    VStack(spacing: 13) {
                        Button {
                            Task { await purchase() }
                        } label: {
                            HStack(spacing: 9) {
                                if accessController.isPerformingPurchase {
                                    ProgressView()
                                        .tint(.white)
                                }
                                Text(primaryButtonTitle)
                                    .font(.system(size: 17, weight: .bold))
                                    .multilineTextAlignment(.center)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                            .frame(minHeight: 56)
                            .foregroundStyle(.white)
                            .background(LibraryPalette.accent, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                            .shadow(color: LibraryPalette.accent.opacity(0.20), radius: 10, y: 5)
                        }
                        .buttonStyle(.plain)
                        .disabled(accessController.isPerformingPurchase)

                        Button(AriaStrings.text("Restore Purchases")) {
                            Task { await restore() }
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(LibraryPalette.accent)
                        .disabled(accessController.isPerformingPurchase)
                    }
                }
            }
            .padding(.horizontal, horizontalSizeClass == .regular ? 34 : 22)
            .padding(.top, 18)
            .padding(.bottom, 32)
            .frame(maxWidth: maximumWidth)
            .frame(maxWidth: .infinity)
        }
        .background(LibraryPalette.mainBackground)
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
        .onChangeCompatible(of: accessController.status) { status in
            guard status.hasUnlimitedScores else {
                return
            }
            completeUnlock()
        }
        .onDisappear {
            if !didUnlock {
                model.cancelPendingLibraryAction()
            }
        }
    }

    private var primaryButtonTitle: String {
        if accessController.isPerformingPurchase {
            #if os(Android)
            return AriaStrings.text("Contacting Google Play…")
            #else
            return AriaStrings.text("Contacting App Store…")
            #endif
        }
        if let displayPrice = accessController.displayPrice {
            return AriaStrings.text("Unlock Forever — {0}", String(describing: displayPrice))
        }
        return accessController.isLoadingProduct ? AriaStrings.text("Loading Price…") : AriaStrings.text("Unlock Forever")
    }

    private func purchase() async {
        await handle(accessController.purchaseUnlimitedScores())
    }

    private func restore() async {
        await handle(accessController.restorePurchases())
    }

    private func handle(_ result: LibraryPurchaseResult) async {
        switch result {
        case .purchased, .restored:
            completeUnlock()
        case .pending:
            resultMessage = AriaStrings.text("The purchase is awaiting approval. Aria Pro will unlock automatically when it completes.")
        case .cancelled:
            resultMessage = nil
        case .failed(let message):
            resultMessage = message
        }
    }

    private func completeUnlock() {
        guard !didUnlock else {
            return
        }
        didUnlock = true
        dismiss()
        model.resumePendingLibraryActionAfterUnlock()
    }
}

struct PaywallBenefitRow: View {
    let systemImage: String
    let title: String

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(LibraryPalette.accent)
                .frame(width: 28)
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(LibraryPalette.ink)
        }
    }
}

struct ScoreImportReviewSheet: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    var model: MuseReaderAppModel

    let review: ScoreImportReview

    @State var selectedIDs: Set<UUID>
    @State var capacityMessage: String?

    init(model: MuseReaderAppModel, review: ScoreImportReview) {
        self.model = model
        self.review = review
        _selectedIDs = State(initialValue: Self.defaultSelection(for: review))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if !review.hasUnlimitedScores {
                    freePlanSummary
                }

                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(review.candidates) { candidate in
                            Button {
                                toggle(candidate)
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: selectedIDs.contains(candidate.id) ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 23, weight: .semibold))
                                        .foregroundStyle(selectedIDs.contains(candidate.id) ? LibraryPalette.accent : LibraryPalette.subtle)

                                    ZStack {
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(LibraryPalette.mainBackground)
                                        Image(systemName: "music.note")
                                            .font(.system(size: 18, weight: .semibold))
                                            .foregroundStyle(LibraryPalette.mutedInk)
                                    }
                                    .frame(width: 46, height: 50)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(candidateDisplayName(candidate))
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundStyle(LibraryPalette.ink)
                                            .lineLimit(1)
                                        Text(candidateDetail(candidate))
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(candidate.disposition.isReplacement ? LibraryPalette.accent : LibraryPalette.mutedInk)
                                    }

                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if candidate.id != review.candidates.last?.id {
                                Divider()
                                    .padding(.leading, 78)
                                    .padding(.trailing, 18)
                            }
                        }
                    }
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .padding(.vertical, 1)
                }
                .scrollIndicators(.visible)
                .frame(minHeight: 110, maxHeight: .infinity)

                if review.hasDuplicateDestinations || capacityMessage != nil {
                    VStack(alignment: .leading, spacing: 5) {
                        if review.hasDuplicateDestinations {
                            Text(AriaStrings.text("Files with the same destination name conflict. Choose one from each matching group."))
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(LibraryPalette.mutedInk)
                        }
                        if let capacityMessage {
                            Text(capacityMessage)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.red)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if review.exceedsFreeCapacity {
                    HStack(spacing: 8) {
                        Image(systemName: "info.circle")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.orange)
                        Text(AriaStrings.text("{0}-score free limit reached", String(describing: LibraryAccessPolicy.freeScoreLimit)))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(LibraryPalette.mutedInk)
                    }
                    .accessibilityElement(children: .combine)
                }

                VStack(spacing: 12) {
                    Button {
                        let candidates = selectedCandidates
                        dismiss()
                        model.confirmImportReview(candidates)
                    } label: {
                        Text(primaryActionTitle)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(LibraryPalette.accent)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(LibraryPalette.cardBorder, lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .disabled(selectedCandidates.isEmpty)
                    .opacity(selectedCandidates.isEmpty ? 0.45 : 1)

                    if let upgradeActionTitle {
                        Button {
                            let candidates = candidatesForUnlimitedImport
                            model.unlockAndImport(candidates)
                        } label: {
                            Text(upgradeActionTitle)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(
                                    LibraryPalette.accent,
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(hasUnresolvedDuplicateConflict)
                        .opacity(hasUnresolvedDuplicateConflict ? 0.45 : 1)
                    }
                }
            }
            .padding(.horizontal, sheetHorizontalPadding)
            .padding(.top, sheetVerticalPadding)
            .padding(.bottom, sheetVerticalPadding + 4)
            .frame(maxWidth: 680, maxHeight: .infinity)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(LibraryPalette.mainBackground.ignoresSafeArea())
            .navigationTitle(sheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(AriaStrings.text("Cancel")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
    }

    private var sheetHorizontalPadding: CGFloat {
        horizontalSizeClass == .compact ? 16 : 24
    }

    private var sheetVerticalPadding: CGFloat {
        horizontalSizeClass == .compact ? 16 : 24
    }

    private var sheetTitle: String {
        horizontalSizeClass == .compact ? AriaStrings.text("Choose Scores") : reviewTitle
    }

    @ViewBuilder
    private var freePlanSummary: some View {
        Group {
            if horizontalSizeClass == .compact {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        freePlanBadge
                        Spacer(minLength: 8)
                        freePlanSelectionStatus
                    }

                    Text(freePlanPrompt)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(LibraryPalette.mutedInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                HStack(spacing: 14) {
                    freePlanBadge

                    Text(freePlanPrompt)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(LibraryPalette.mutedInk)
                        .lineLimit(2)

                    Spacer(minLength: 8)
                    freePlanSelectionStatus
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(LibraryPalette.cardBorder, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }

    private var freePlanBadge: some View {
        Text(AriaStrings.text("Free plan"))
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(LibraryPalette.accent)
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(LibraryPalette.accentSoft, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private var freePlanSelectionStatus: some View {
        Text(freePlanSelectionLabel)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(LibraryPalette.accent)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }

    private var selectedCandidates: [ScoreImportCandidate] {
        review.candidates.filter { selectedIDs.contains($0.id) }
    }

    private var selectedNewCount: Int {
        selectedCandidates.filter(\.disposition.usesNewSlot).count
    }

    private var showsGetAriaProAction: Bool {
        !review.hasUnlimitedScores && !selectedCandidates.isEmpty && selectedNewCount == 0
    }

    private var upgradeActionTitle: String? {
        if showsGetAriaProAction {
            return AriaStrings.text("Get Aria Pro")
        }
        if review.exceedsFreeCapacity {
            return AriaStrings.text("Unlock & Import All")
        }
        return nil
    }

    private var freePlanPrompt: String {
        switch review.availableNewSlots {
        case ...0:
            return AriaStrings.text("Replace a score or unlock Aria Pro.")
        default:
            return AriaStrings.count("import.available", review.availableNewSlots)
        }
    }

    private var freePlanSelectionLabel: String {
        guard review.availableNewSlots > 0 else {
            return AriaStrings.text("No slots available")
        }
        return AriaStrings.text("{0} / {1} selected", String(describing: min(selectedNewCount, review.availableNewSlots)), String(describing: review.availableNewSlots))
    }

    private var reviewTitle: String {
        if review.replacementCount > 0, review.exceedsFreeCapacity {
            return AriaStrings.text("Review Replacements & New Scores")
        }
        if review.replacementCount > 0 {
            return review.replacementCount == 1 ? AriaStrings.text("Replace Existing Score?") : AriaStrings.text("Replace Existing Scores?")
        }
        return AriaStrings.text("Choose Scores")
    }

    private func candidateDisplayName(_ candidate: ScoreImportCandidate) -> String {
        candidate.url.deletingPathExtension().lastPathComponent
    }

    private func candidateDetail(_ candidate: ScoreImportCandidate) -> String {
        let action = candidate.disposition.isReplacement ? AriaStrings.text("Replace existing") : AriaStrings.text("New score")
        return "\(candidateFileType(candidate)) · \(action)"
    }

    private func candidateFileType(_ candidate: ScoreImportCandidate) -> String {
        switch candidate.url.pathExtension.lowercased() {
        case "mscz", "mscx":
            return "MuseScore"
        case "musicxml", "mxl", "xml":
            return "MusicXML"
        case "mid", "midi":
            return "MIDI"
        default:
            let fileExtension = candidate.url.pathExtension
            return fileExtension.isEmpty ? AriaStrings.text("Score") : fileExtension.uppercased()
        }
    }

    private var primaryActionTitle: String {
        guard !selectedCandidates.isEmpty else {
            return AriaStrings.text("Choose Scores")
        }
        if selectedNewCount == 0, !selectedCandidates.isEmpty {
            return selectedCandidates.count == 1 ? AriaStrings.text("Replace Score") : AriaStrings.text("Replace Selected")
        }
        return AriaStrings.text("Import Selected ({0})", String(describing: selectedCandidates.count))
    }

    private var candidatesForUnlimitedImport: [ScoreImportCandidate] {
        var chosen: [ScoreImportCandidate] = []
        for group in orderedGroups {
            if group.count == 1, let candidate = group.first {
                chosen.append(candidate)
            } else if let selected = group.first(where: { selectedIDs.contains($0.id) }) {
                chosen.append(selected)
            } else if let first = group.first {
                chosen.append(first)
            }
        }
        return chosen
    }

    private var hasUnresolvedDuplicateConflict: Bool {
        orderedGroups.contains { group in
            group.count > 1 && !group.contains(where: { selectedIDs.contains($0.id) })
        }
    }

    private var orderedGroups: [[ScoreImportCandidate]] {
        var keys: [String] = []
        var groups: [String: [ScoreImportCandidate]] = [:]
        for candidate in review.candidates {
            if groups[candidate.destinationKey] == nil {
                keys.append(candidate.destinationKey)
            }
            groups[candidate.destinationKey, default: []].append(candidate)
        }
        return keys.compactMap { groups[$0] }
    }

    private func toggle(_ candidate: ScoreImportCandidate) {
        capacityMessage = nil
        if selectedIDs.contains(candidate.id) {
            selectedIDs.remove(candidate.id)
            return
        }

        for conflict in review.candidates where conflict.destinationKey == candidate.destinationKey {
            selectedIDs.remove(conflict.id)
        }

        if candidate.disposition.usesNewSlot,
           !review.hasUnlimitedScores,
           selectedNewCount >= review.availableNewSlots
        {
            capacityMessage = review.availableNewSlots == 0
                ? AriaStrings.text("No free slots remain. Replace matching scores or unlock unlimited scores.")
                : AriaStrings.count("import.remaining", review.availableNewSlots)
            return
        }
        selectedIDs.insert(candidate.id)
    }

    private static func defaultSelection(for review: ScoreImportReview) -> Set<UUID> {
        var selected: Set<UUID> = []
        var usedDestinationKeys: Set<String> = []
        var selectedNewCount = 0
        let newLimit = review.hasUnlimitedScores ? Int.max : review.availableNewSlots

        for candidate in review.candidates {
            guard usedDestinationKeys.insert(candidate.destinationKey).inserted else {
                continue
            }
            if candidate.disposition.isReplacement || selectedNewCount < newLimit {
                selected.insert(candidate.id)
                if candidate.disposition.usesNewSlot {
                    selectedNewCount += 1
                }
            }
        }
        return selected
    }
}

struct EarlySupporterAccessView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 22) {
            AriaProLogoBadge()

            VStack(spacing: 9) {
                Text(AriaStrings.text("Aria Pro Is Yours"))
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(LibraryPalette.ink)
                    .multilineTextAlignment(.center)
                Text(AriaStrings.text("Thanks for being here early! Your account has been granted Aria Pro at no cost."))
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(LibraryPalette.mutedInk)
                    .multilineTextAlignment(.center)
            }

            Button {
                dismiss()
            } label: {
                Text(AriaStrings.text("Continue"))
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(
                        LibraryPalette.accent,
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(30)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LibraryPalette.mainBackground)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}

struct FreeScoreAllowancePill: View {
    let used: Int
    let limit: Int

    private var usageLabel: String {
        AriaStrings.text("Free plan · {0}/{1} slots used", String(min(used, limit)), String(limit))
    }

    var body: some View {
        HStack(spacing: 7) {
            Text(usageLabel)
                .font(.system(size: 13, weight: .semibold))
            HStack(spacing: 3) {
                ForEach(0..<limit, id: \.self) { index in
                    Circle()
                        .fill(index < used ? LibraryPalette.accent : LibraryPalette.cardBorder)
                        .frame(width: 6, height: 6)
                }
            }
        }
        .foregroundStyle(LibraryPalette.mutedInk)
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background(LibraryPalette.accentSoft, in: Capsule())
        .accessibilityLabel(AriaStrings.text("Free library, {0} of {1} scores used", String(describing: min(used, limit)), String(describing: limit)))
    }
}

struct FreeLibraryFullNotice: View {
    let unlockAction: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(LibraryPalette.accent)
            Text(AriaStrings.text("Your free library is full. Replace a score to make room, or upgrade to Pro for unlimited scores."))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(LibraryPalette.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Button(AriaStrings.text("Unlock"), action: unlockAction)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(LibraryPalette.accent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(LibraryPalette.accentSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct LibraryAccessSettingsCard: View {
    let status: LibraryAccessStatus
    let displayPrice: String?
    let unlockAction: () -> Void

    var body: some View {
        Button(action: buttonAction) {
            HStack(spacing: 14) {
                Image(systemName: status.hasUnlimitedScores ? "infinity.circle.fill" : "music.note.list")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(LibraryPalette.accent)
                    .frame(width: 30)

                VStack(alignment: .leading, spacing: 4) {
                    Text(AriaStrings.text("Aria Pro"))
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(LibraryPalette.ink)
                    Text(statusDescription)
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(LibraryPalette.mutedInk)
                }

                Spacer(minLength: 0)

                if !status.hasUnlimitedScores {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(LibraryPalette.subtle)
                }
            }
            .padding(.horizontal, 18)
            .frame(minHeight: 72, alignment: .leading)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(LibraryPalette.cardBorder, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .disabled(status.hasUnlimitedScores)
    }

    private var statusDescription: String {
        switch status {
        case .rolloutDisabled:
            return ""
        case .checking:
            #if os(Android)
            return AriaStrings.text("Checking Google Play access…")
            #else
            return AriaStrings.text("Checking App Store access…")
            #endif
        case .free:
            if let displayPrice {
                return AriaStrings.text("2 scores free · Aria Pro for {0}", String(describing: displayPrice))
            }
            return AriaStrings.text("2 scores free · One-time Aria Pro unlock available")
        case .unlimited(let reason):
            return AriaStrings.text("Aria Pro · {0}", String(describing: reason.settingsTitle))
        }
    }

    private func buttonAction() {
        guard !status.hasUnlimitedScores else {
            return
        }
        unlockAction()
    }
}
