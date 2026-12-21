//
//  MuseReaderiOSTests.swift
//  MuseReaderiOSTests
//
//  Created by Jack Gruber on 4/13/26.
//

import Foundation
import Testing
import UIKit
@testable import MuseReaderiOS

struct MuseReaderiOSTests {

    private enum BatchImportTestError: LocalizedError {
        case unreadable

        var errorDescription: String? {
            "The score is unreadable."
        }
    }

    @Test
    func updateNoticeUsesOriginalInstallDate() {
        let beforeRelease = UpdateNoticeStore.releaseDate.addingTimeInterval(-1)
        let atRelease = UpdateNoticeStore.releaseDate
        let afterRelease = UpdateNoticeStore.releaseDate.addingTimeInterval(1)

        #expect(UpdateNoticeStore.isExistingInstall(originalPurchaseDate: beforeRelease))
        #expect(!UpdateNoticeStore.isExistingInstall(originalPurchaseDate: atRelease))
        #expect(!UpdateNoticeStore.isExistingInstall(originalPurchaseDate: afterRelease))
        // December 21, 2026, 12:00 AM Eastern (EST, UTC-5): installs on December 20 or earlier see it.
        #expect(UpdateNoticeStore.releaseDate == ISO8601DateFormatter().date(from: "2026-12-22T05:00:00Z"))
        #expect(UpdateNoticeStore.languageReleaseDate == ISO8601DateFormatter().date(from: "2026-12-08T05:00:00Z"))
        #expect(UpdateNoticeStore.percussionReleaseDate == ISO8601DateFormatter().date(from: "2026-11-27T05:00:00Z"))
        #expect(UpdateNoticeStore.scannerReleaseDate == ISO8601DateFormatter().date(from: "2026-11-18T05:00:00Z"))
    }

    @Test
    func updateNoticeAddsPercussionOnlyForMissedNotice() {
        let early = UpdateNoticeStore.percussionReleaseDate.addingTimeInterval(-1)
        let late = UpdateNoticeStore.percussionReleaseDate
        #expect(UpdateNoticeStore.missedPercussionNotice(originalPurchaseDate: early, seenVersion: 6))
        #expect(!UpdateNoticeStore.missedPercussionNotice(originalPurchaseDate: early, seenVersion: 7))
        #expect(!UpdateNoticeStore.missedPercussionNotice(originalPurchaseDate: late, seenVersion: 0))
    }

    @Test
    func updateNoticeAddsLanguagesOnlyForMissedNotice() {
        let early = UpdateNoticeStore.languageReleaseDate.addingTimeInterval(-1)
        let late = UpdateNoticeStore.languageReleaseDate
        #expect(UpdateNoticeStore.missedLanguageNotice(originalPurchaseDate: early, seenVersion: 7))
        #expect(!UpdateNoticeStore.missedLanguageNotice(originalPurchaseDate: early, seenVersion: 8))
        #expect(!UpdateNoticeStore.missedLanguageNotice(originalPurchaseDate: late, seenVersion: 0))
    }

    @Test
    func updateNoticeAddsScanningOnlyForMissedNotice() {
        let early = UpdateNoticeStore.scannerReleaseDate.addingTimeInterval(-1)
        let late = UpdateNoticeStore.scannerReleaseDate
        #expect(UpdateNoticeStore.missedScannerNotice(originalPurchaseDate: early, seenVersion: 5))
        #expect(!UpdateNoticeStore.missedScannerNotice(originalPurchaseDate: early, seenVersion: 6))
        #expect(!UpdateNoticeStore.missedScannerNotice(originalPurchaseDate: late, seenVersion: 0))
    }

    @Test
    func updateNoticeIsShownOnce() {
        let defaults = UserDefaults(suiteName: "UpdateNoticeTests.\(UUID().uuidString)")!
        let store = UpdateNoticeStore(userDefaults: defaults)
        store.markNoticeSeen()
        #expect(defaults.integer(forKey: "UpdateNotice.seenVersion") == UpdateNoticeStore.currentVersion)
    }

    @Test
    func updateNoticeReplacesPreviousNotice() async {
        let suiteName = "UpdateNoticeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(UpdateNoticeStore.currentVersion - 1, forKey: "UpdateNotice.seenVersion")
        // The previous release's audience decision must not hide the new notice.
        defaults.set(false, forKey: "UpdateNotice.v\(UpdateNoticeStore.currentVersion - 1).isExistingInstall")
        defaults.set(true, forKey: "UpdateNotice.v\(UpdateNoticeStore.currentVersion).isExistingInstall")
        let store = UpdateNoticeStore(userDefaults: defaults)

        #expect(await store.shouldPresentNotice())
        store.markNoticeSeen()
        #expect(!(await store.shouldPresentNotice()))
    }

    @Test
    func updateNoticeSkipsNewCustomers() async {
        let suiteName = "UpdateNoticeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(false, forKey: "UpdateNotice.v\(UpdateNoticeStore.currentVersion).isExistingInstall")
        let store = UpdateNoticeStore(userDefaults: defaults)
        #expect(!(await store.shouldPresentNotice()))
    }

    @Test
    func scoreDropAcceptsOnlySupportedFileURLs() {
        for fileName in ["Score.mscz", "Score.MSCX", "Score.mxl", "Score.musicxml", "Score.xml"] {
            #expect(MuseReaderAppModel.isSupportedScoreURL(URL(fileURLWithPath: "/tmp/\(fileName)")))
        }

        #expect(!MuseReaderAppModel.isSupportedScoreURL(URL(fileURLWithPath: "/tmp/Score.pdf")))
        #expect(!MuseReaderAppModel.isSupportedScoreURL(URL(string: "https://example.com/Score.mscz")!))
    }

    @Test
    func simulatorAccessOverrideParsesBothXcodeArgumentForms() {
        #expect(
            LibraryAccessSimulationOverride.fromLaunchArguments([
                "Aria", "-AriaAccessOverride", "earlySupporter"
            ]) == .earlySupporter
        )
        #expect(
            LibraryAccessSimulationOverride.fromLaunchArguments([
                "Aria", "-AriaAccessOverride=familyShared"
            ]) == .familyShared
        )
        #expect(
            LibraryAccessSimulationOverride.fromLaunchArguments([
                "Aria", "-AriaAccessOverride", "invalid"
            ]) == nil
        )

        #expect(
            LibraryOriginalAppVersionSimulation.fromLaunchArguments([
                "Aria", "-AriaOriginalAppVersionOverride=1"
            ]) == LibraryOriginalAppVersionSimulation(originalAppVersion: "1")
        )
        #expect(
            LibraryOriginalAppVersionSimulation.fromLaunchArguments([
                "Aria", "-AriaOriginalAppVersionOverride", "2"
            ]) == LibraryOriginalAppVersionSimulation(originalAppVersion: "2")
        )
    }

    @Test
    func libraryAccessPolicyGrandfathersBuildOne() {
        #expect(
            LibraryAccessPolicy.resolveStatus(
                originalAppVersion: "1",
                purchaseReason: nil
            ) == .unlimited(.earlySupporter)
        )
        #expect(
            LibraryAccessPolicy.resolveStatus(
                originalAppVersion: "1.0",
                purchaseReason: nil
            ) == .unlimited(.earlySupporter)
        )
        #expect(
            LibraryAccessPolicy.resolveStatus(
                originalAppVersion: "2",
                purchaseReason: nil
            ) == .free
        )
    }

    @Test
    func libraryAccessPolicyGrandfathersProductionUsersByOriginalPurchaseDate() {
        let existingUserPurchaseDate = LibraryAccessPolicy.grandfatheredBeforePurchaseDate
            .addingTimeInterval(-1)
        let newUserPurchaseDate = LibraryAccessPolicy.grandfatheredBeforePurchaseDate
            .addingTimeInterval(1)

        #expect(
            LibraryAccessPolicy.resolveStatus(
                originalAppVersion: "999",
                originalPurchaseDate: existingUserPurchaseDate,
                purchaseReason: nil
            ) == .unlimited(.earlySupporter)
        )
        #expect(
            LibraryAccessPolicy.resolveStatus(
                originalAppVersion: "2",
                originalPurchaseDate: newUserPurchaseDate,
                purchaseReason: nil
            ) == .free
        )
        #expect(
            LibraryAccessPolicy.resolveStatus(
                originalAppVersion: "2",
                originalPurchaseDate: LibraryAccessPolicy.grandfatheredBeforePurchaseDate,
                purchaseReason: nil
            ) == .free
        )
    }

    @Test
    func verifiedPurchaseAndFamilySharingUnlockNewUsers() {
        #expect(
            LibraryAccessPolicy.resolveStatus(
                originalAppVersion: "2",
                purchaseReason: .purchased
            ) == .unlimited(.purchased)
        )
        #expect(
            LibraryAccessPolicy.resolveStatus(
                originalAppVersion: "2",
                purchaseReason: .familyShared
            ) == .unlimited(.familyShared)
        )
    }

    @Test
    func sandboxAndXcodeDoNotGrandfatherSyntheticOriginalVersion() {
        #expect(LibraryAccessPolicy.allowsGrandfathering(in: .production))
        #expect(!LibraryAccessPolicy.allowsGrandfathering(in: .sandbox))
        #expect(!LibraryAccessPolicy.allowsGrandfathering(in: .xcode))

        #expect(
            LibraryAccessPolicy.resolveStatus(
                originalAppVersion: "1.0",
                originalPurchaseDate: LibraryAccessPolicy.grandfatheredBeforePurchaseDate
                    .addingTimeInterval(-1),
                purchaseReason: nil,
                allowsGrandfathering: false
            ) == .free
        )
        #expect(
            LibraryAccessPolicy.resolveStatus(
                originalAppVersion: "1.0",
                purchaseReason: .purchased,
                allowsGrandfathering: false
            ) == .unlimited(.purchased)
        )
    }

    @Test @MainActor
    func cachedVerifiedAccessIsAvailableBeforeOnlineRefresh() throws {
        let suiteName = "LibraryAccessControllerTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(
            UnlimitedScoresReason.purchased.rawValue,
            forKey: "Aria.LibraryAccess.VerifiedUnlimitedReason"
        )

        let controller = LibraryAccessController(userDefaults: defaults)
        #expect(controller.status == .unlimited(.purchased))
    }

    @Test @MainActor
    func cachedVerifiedFreeStatusSurvivesOfflineLaunch() throws {
        let suiteName = "LibraryAccessControllerFreeTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(
            true,
            forKey: "Aria.LibraryAccess.VerifiedFree"
        )

        let controller = LibraryAccessController(userDefaults: defaults)
        #expect(controller.status == .free)
    }

    @Test @MainActor
    func unclassifiedOfflineLaunchStillFailsOpen() throws {
        let suiteName = "LibraryAccessControllerUnknownTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let controller = LibraryAccessController(userDefaults: defaults)
        #expect(controller.status == .rolloutDisabled)
    }

    @Test
    func scoreAllowanceAccountsForReservationsAndOverLimitLibraries() {
        #expect(LibraryAccessStatus.rolloutDisabled.hasUnlimitedScores)
        #expect(!LibraryAccessStatus.rolloutDisabled.showsMonetizationUI)

        let rolloutDisabledAllowance = LibraryScoreAllowance(
            status: .rolloutDisabled,
            usedScoreCount: 2_500,
            reservedScoreCount: 0,
            freeLimit: 2
        )
        #expect(rolloutDisabledAllowance.canReserve(100))

        let freeAllowance = LibraryScoreAllowance(
            status: .free,
            usedScoreCount: 1,
            reservedScoreCount: 1,
            freeLimit: 2
        )
        #expect(freeAllowance.remainingSlots == 0)
        #expect(!freeAllowance.canReserve(1))

        let refundedAllowance = LibraryScoreAllowance(
            status: .free,
            usedScoreCount: 5,
            reservedScoreCount: 0,
            freeLimit: 2
        )
        #expect(refundedAllowance.remainingSlots == 0)

        let unlimitedAllowance = LibraryScoreAllowance(
            status: .unlimited(.purchased),
            usedScoreCount: 2_500,
            reservedScoreCount: 0,
            freeLimit: 2
        )
        #expect(unlimitedAllowance.canReserve(100))
    }

    @Test
    func setlistResolvesLegacyKeysAndPreservesSavedOrder() {
        let first = testRecentDocument(
            id: "first",
            title: "First",
            libraryRelativePath: "Scores/First.mscz"
        )
        let second = testRecentDocument(
            id: "second",
            title: "Second",
            libraryRelativePath: "Scores/Second.mscz"
        )
        let setlist = LibrarySetlistFolder(
            name: "Show",
            scoreKeys: [second.fileReference, first.setlistKey, first.fileReference]
        )

        #expect(setlist.orderedScores(from: [first, second]).map(\.id) == [second.id, first.id])
    }

    @Test
    func newSetlistScoresAppendWithoutDuplicateMembership() {
        var setlist = LibrarySetlistFolder(name: "Show", scoreKeys: ["first"])

        let didAppend = setlist.appendScoreKeyIfNeeded("second")
        #expect(didAppend)
        #expect(setlist.scoreKeys == ["first", "second"])
        let didAppendDuplicate = setlist.appendScoreKeyIfNeeded("second")
        #expect(!didAppendDuplicate)
        #expect(setlist.scoreKeys == ["first", "second"])
    }

    @Test
    func setlistScoreReorderingValidatesAndStoresCanonicalKeys() {
        let first = testRecentDocument(
            id: "first",
            title: "First",
            libraryRelativePath: "Scores/First.mscz"
        )
        let second = testRecentDocument(
            id: "second",
            title: "Second",
            libraryRelativePath: "Scores/Second.mscz"
        )
        var setlist = LibrarySetlistFolder(
            name: "Show",
            scoreKeys: [first.fileReference, second.fileReference]
        )

        let didReorder = setlist.reorderScores(using: [second.id, first.id], from: [first, second])
        #expect(didReorder)
        #expect(setlist.scoreKeys == [second.setlistKey, first.setlistKey])
        let didAcceptIncompleteOrder = setlist.reorderScores(using: [first.id], from: [first, second])
        #expect(!didAcceptIncompleteOrder)
    }

    @Test @MainActor
    func setlistStoreReloadsPersistedOrderWithoutMigration() throws {
        let directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AriaSetlistStoreTests-\(UUID().uuidString)", isDirectory: true)
        let storageURL = directoryURL.appendingPathComponent("setlists.json", isDirectory: false)
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let first = LibrarySetlistFolder(name: "First", scoreKeys: ["a", "b"])
        let second = LibrarySetlistFolder(name: "Second", scoreKeys: ["c"])
        let store = LibrarySetlistStore(storageURL: storageURL)
        store.save([second, first])

        #expect(store.load() == [second, first])
    }

    @Test @MainActor
    func setlistStorePersistsDeletionWithoutDeletingOtherSetlists() throws {
        let directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AriaSetlistDeletionTests-\(UUID().uuidString)", isDirectory: true)
        let storageURL = directoryURL.appendingPathComponent("setlists.json", isDirectory: false)
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let deleted = LibrarySetlistFolder(name: "Delete Me", scoreKeys: ["score-a"])
        let retained = LibrarySetlistFolder(name: "Keep Me", scoreKeys: ["score-b"])
        let store = LibrarySetlistStore(storageURL: storageURL)
        store.save([deleted, retained])
        store.save([retained])

        #expect(store.load() == [retained])
    }

    @Test
    func setlistViewKeysFollowEntriesAndDecodeOldSetlists() throws {
        let first = testRecentDocument(
            id: "first",
            title: "First",
            libraryRelativePath: "Scores/First.mscz"
        )
        let second = testRecentDocument(
            id: "second",
            title: "Second",
            libraryRelativePath: "Scores/Second.mscz"
        )
        // A legacy entry (absolute path) still takes a setlist key.
        var setlist = LibrarySetlistFolder(name: "Sunday gig", scoreKeys: [first.fileReference, second.setlistKey])
        #expect(setlist.setViewKey(1, for: first))
        #expect(!setlist.setViewKey(1, for: first))
        #expect(setlist.viewKey(for: first) == 1)
        #expect(setlist.viewKey(for: second) == nil)

        // Reordering moves the entry to its canonical key, and its key with it.
        #expect(setlist.reorderScores(using: [second.id, first.id], from: [first, second]))
        #expect(setlist.viewKeys == [first.setlistKey: 1])

        // Removing a score drops its key; resetting the last key clears the field.
        setlist.scoreKeys.removeAll { $0 == second.setlistKey }
        setlist.pruneViewKeys()
        #expect(setlist.viewKeys == [first.setlistKey: 1])
        #expect(setlist.setViewKey(nil, for: first))
        #expect(setlist.viewKeys == nil)

        // setlists.json written before IOS-078 has no viewKeys.
        let oldJSON = #"[{"id":"6A1C0E6E-3C8B-4C7B-9A57-2B1B2B7F1D10","name":"Old","scoreKeys":["a"]}]"#
        let decoded = try JSONDecoder().decode([LibrarySetlistFolder].self, from: Data(oldJSON.utf8))
        #expect(decoded.first?.scoreKeys == ["a"])
        #expect(decoded.first?.viewKeys == nil)
    }

    @Test
    func setlistReaderNavigationStopsAtBoundariesAndChoosesEntryPages() {
        #expect(SetlistReaderNavigationPlan.targetIndex(from: 0, direction: .previous, scoreCount: 3) == nil)
        #expect(SetlistReaderNavigationPlan.targetIndex(from: 0, direction: .next, scoreCount: 3) == 1)
        #expect(SetlistReaderNavigationPlan.targetIndex(from: 2, direction: .next, scoreCount: 3) == nil)
        #expect(SetlistReaderNavigationPlan.targetIndex(from: 2, direction: .previous, scoreCount: 3) == 1)
        #expect(SetlistReaderNavigationPlan.initialPageIndex(for: .next, targetPageCount: 8) == 0)
        #expect(SetlistReaderNavigationPlan.initialPageIndex(for: .previous, targetPageCount: 8) == 7)
        #expect(SetlistReaderNavigationPlan.initialPageIndex(for: .previous, targetPageCount: 0) == 0)
        #expect(SetlistReaderNavigationPlan.targetIndex(from: 0, direction: .previous, scoreCount: 1) == nil)
        #expect(SetlistReaderNavigationPlan.targetIndex(from: 0, direction: .next, scoreCount: 1) == nil)
        #expect(SetlistReaderNavigationPlan.nextPreloadIndex(from: 0, scoreCount: 3) == 1)
        #expect(SetlistReaderNavigationPlan.nextPreloadIndex(from: 2, scoreCount: 3) == nil)
        #expect(SetlistReaderNavigationPlan.nextPreloadIndex(from: 0, scoreCount: 1) == nil)
    }

    @Test
    func pageTurnSwipePolicySupportsHorizontalNavigationOnly() {
        #expect(ScoreReaderPageSwipePolicy.direction(for: CGSize(width: -80, height: 4), hasPlaybackSelection: false) == .next)
        #expect(ScoreReaderPageSwipePolicy.direction(for: CGSize(width: 80, height: -4), hasPlaybackSelection: false) == .previous)
        #expect(ScoreReaderPageSwipePolicy.direction(for: CGSize(width: 20, height: 0), hasPlaybackSelection: false) == nil)
        #expect(ScoreReaderPageSwipePolicy.direction(for: CGSize(width: 60, height: 90), hasPlaybackSelection: false) == nil)
    }

    @Test func releasingPlaybackHighlightDoesNotTurnPages() {
        for width in [CGFloat(-300), -48, 48, 300] {
            #expect(ScoreReaderPageSwipePolicy.direction(
                for: CGSize(width: width, height: 8), hasPlaybackSelection: true
            ) == nil)
        }
    }

    @Test
    func noteInputModePolicyReturnsToSelectWhenDisabled() {
        #expect(
            ScoreReaderToolModePolicy.category(
                afterSettingNoteInputEnabled: true,
                currentCategory: .select
            ) == .notes
        )
        #expect(
            ScoreReaderToolModePolicy.category(
                afterSettingNoteInputEnabled: false,
                currentCategory: .notes
            ) == .select
        )
        #expect(
            ScoreReaderToolModePolicy.category(
                afterSettingNoteInputEnabled: false,
                currentCategory: .expression
            ) == .expression
        )
        #expect(ScoreReaderToolModePolicy.selectionLeavesNoteInput(.note))
        #expect(ScoreReaderToolModePolicy.selectionLeavesNoteInput(.bar))
        #expect(ScoreReaderToolModePolicy.selectionLeavesNoteInput(.measure))
        #expect(!ScoreReaderToolModePolicy.selectionLeavesNoteInput(nil))
    }

    @Test
    func explicitNoteEntryAcceptsDirectStylusTapsAndPencilEntryKeepsFingerSelection() {
        #expect(ScoreReaderToolModePolicy.insertsNoteAtPoint(enabled: true, inputKind: .direct, acceptsDirectTaps: true))
        #expect(!ScoreReaderToolModePolicy.insertsNoteAtPoint(enabled: true, inputKind: .direct, acceptsDirectTaps: false))
        #expect(ScoreReaderToolModePolicy.insertsNoteAtPoint(enabled: true, inputKind: .pencil, acceptsDirectTaps: false))
        #expect(!ScoreReaderToolModePolicy.insertsNoteAtPoint(enabled: false, inputKind: .pencil, acceptsDirectTaps: true))
    }

    @Test
    func screenAwakeRequestsSurviveOverlappingReadersAndExport() {
        let first = UUID(), second = UUID()
        var requests = ScoreScreenAwakeRequests()
        requests.setRequested(true, owner: first)
        requests.setRequested(true, owner: second)
        requests.setRequested(false, owner: first)
        #expect(requests.isRequested)
        requests.setRequested(false, owner: second)
        #expect(!requests.isRequested)
        #expect(ScoreScreenAwakeRequests.needsScreen(playbackIsPlaying: true, isCountingIn: false,
            isExportingVideo: true, isVisible: true, isForeground: true))
        #expect(ScoreScreenAwakeRequests.needsScreen(playbackIsPlaying: true, isCountingIn: false,
            isExportingVideo: false, isVisible: true, isForeground: true)) // export finishes during playback
        #expect(ScoreScreenAwakeRequests.needsScreen(playbackIsPlaying: false, isCountingIn: true,
            isExportingVideo: false, isVisible: true, isForeground: true))
        #expect(!ScoreScreenAwakeRequests.needsScreen(playbackIsPlaying: true, isCountingIn: false,
            isExportingVideo: true, isVisible: true, isForeground: false))
        #expect(!ScoreScreenAwakeRequests.needsScreen(playbackIsPlaying: true, isCountingIn: true,
            isExportingVideo: true, isVisible: false, isForeground: true))
        #expect(!ScoreScreenAwakeRequests.needsScreen(playbackIsPlaying: false, isCountingIn: false,
            isExportingVideo: false, isVisible: true, isForeground: true))
    }

    @Test
    func queuedInstrumentMovesFollowIdentitiesAndRejectMissingParts() throws {
        let move = try #require(ScoreInstrumentMove(partIDs: ["a", "b", "c", "d"], sourceIndex: 1, destinationIndex: 4))
        let indices = try #require(move.indices(in: ["c", "a", "b", "d"]))
        #expect(indices.source == 2 && indices.destination == 4)
        #expect(move.indices(in: ["a", "c", "d"]) == nil)
        let up = try #require(ScoreInstrumentMove(partIDs: ["a", "b", "c"], sourceIndex: 2, destinationIndex: 0))
        let movedIndices = try #require(up.indices(in: ["b", "a", "c"]))
        #expect(movedIndices.source == 2 && movedIndices.destination == 1)
        #expect(up.indices(in: ["b", "c"]) == nil)
        #expect(ScoreInstrumentMove(partIDs: ["a", "b"], sourceIndex: 0, destinationIndex: 1) == nil)
    }

    @Test
    func pencilApproachCanActivateNoteEntryImmediatelyAfterEnteringEditMode() {
        #expect(
            ScoreReaderToolModePolicy.allowsAutomaticPencilNoteEntry(after: .enterEditMode)
        )
        #expect(
            !ScoreReaderToolModePolicy.allowsAutomaticPencilNoteEntry(after: .chooseSelect)
        )
        #expect(
            ScoreReaderToolModePolicy.allowsAutomaticPencilNoteEntry(after: .chooseNoteInput)
        )
    }

    @Test
    func setlistDisplaySortingAndSearchProduceStableVisibleSequence() {
        let older = testRecentDocument(
            id: "older",
            title: "Autumn Leaves",
            libraryRelativePath: "Scores/Autumn Leaves.mscz",
            lastOpened: Date(timeIntervalSince1970: 100)
        )
        let newer = testRecentDocument(
            id: "newer",
            title: "Blue Bossa",
            libraryRelativePath: "Scores/Blue Bossa.mscz",
            lastOpened: Date(timeIntervalSince1970: 200)
        )
        let savedOrder = [older, newer]

        #expect(LibraryScoreSortOrder.setlistOrder.sorted(savedOrder).map(\.id) == [older.id, newer.id])
        #expect(LibraryScoreSortOrder.recentlyOpened.sorted(savedOrder).map(\.id) == [newer.id, older.id])
        #expect(LibraryScoreSortOrder.titleDescending.sorted(savedOrder).map(\.id) == [newer.id, older.id])
        #expect(LibraryScoreDisplayPolicy.filtered(savedOrder, query: "autumn").map(\.id) == [older.id])
    }

    @Test
    func addToSetlistSearchMatchesScoresAndSetlistNamesIgnoringCase() {
        let autumn = testRecentDocument(
            id: "autumn",
            title: "Autumn Leaves",
            libraryRelativePath: "Scores/Autumn Leaves.mscz"
        )
        let blue = testRecentDocument(
            id: "blue",
            title: "Blue Bossa",
            libraryRelativePath: "Scores/Blue Bossa.mscz"
        )
        let setlists = [
            LibrarySetlistFolder(name: "Friday Jazz"),
            LibrarySetlistFolder(name: "Sunday Service")
        ]

        #expect(LibraryScoreDisplayPolicy.filtered([autumn, blue], query: "BLUE").map(\.id) == [blue.id])
        #expect(LibrarySetlistDisplayPolicy.filtered(setlists, query: "jAzZ").map(\.name) == ["Friday Jazz"])
        #expect(LibrarySetlistDisplayPolicy.filtered(setlists, query: "  ") == setlists)
    }

    @Test
    func importReviewSeparatesReplacementsCapacityAndDuplicateNames() {
        let replacement = ScoreImportCandidate(
            url: URL(fileURLWithPath: "/tmp/Autumn Leaves.mscz"),
            destinationFileName: "Autumn Leaves.mscz",
            disposition: .replace(
                relativePath: "Scores/Autumn Leaves.mscz",
                existingFileReference: "old-reference"
            )
        )
        let firstNew = ScoreImportCandidate(
            url: URL(fileURLWithPath: "/tmp/Blue Bossa.mscz"),
            destinationFileName: "Blue Bossa.mscz",
            disposition: .new
        )
        let duplicateNew = ScoreImportCandidate(
            url: URL(fileURLWithPath: "/another/BLUE BOSSA.MSCZ"),
            destinationFileName: "BLUE BOSSA.MSCZ",
            disposition: .new
        )
        let overflowNew = ScoreImportCandidate(
            url: URL(fileURLWithPath: "/tmp/So What.mscz"),
            destinationFileName: "So What.mscz",
            disposition: .new
        )
        let review = ScoreImportReview(
            candidates: [replacement, firstNew, duplicateNew, overflowNew],
            availableNewSlots: 1,
            hasUnlimitedScores: false
        )

        #expect(review.replacementCount == 1)
        #expect(review.newCandidateCount == 3)
        #expect(review.hasDuplicateDestinations)
        #expect(review.exceedsFreeCapacity)
    }

    @Test
    func replacementMatchingUsesTheFinalManagedFilename() {
        let library = ManagedScoreLibrary()
        #expect(
            library.preferredStoredFileName(
                for: URL(fileURLWithPath: "/tmp/Autumn Leaves.mscz")
            ) == "Autumn Leaves.mscz"
        )
        #expect(
            library.preferredStoredFileName(
                for: URL(fileURLWithPath: "/tmp/Blue Bossa.musicxml")
            ) == "Blue Bossa.mscz"
        )
    }

    @Test
    func lyricInputRecognizesAdvanceAndMelismaCommands() {
        #expect(ScoreReaderLyricsTextInputField.inputCommand(for: " ") == .advance)
        #expect(ScoreReaderLyricsTextInputField.inputCommand(for: "_") == .melisma)
        #expect(ScoreReaderLyricsTextInputField.inputCommand(for: "word") == nil)
    }

    @Test @MainActor
    func batchImportContinuesAfterAnIndividualFailure() async {
        let urls = ["First.mscz", "Broken.mscz", "Last.musicxml"].map {
            URL(fileURLWithPath: "/tmp/\($0)")
        }
        var attemptedFileNames: [String] = []
        var reportedProgress: [ScoreImportProgress] = []

        let outcome = await ScoreImportBatchRunner.run(
            urls: urls,
            progress: { reportedProgress.append($0) },
            importDocument: { url in
                attemptedFileNames.append(url.lastPathComponent)
                if url.lastPathComponent == "Broken.mscz" {
                    throw BatchImportTestError.unreadable
                }
            }
        )

        #expect(attemptedFileNames == ["First.mscz", "Broken.mscz", "Last.musicxml"])
        #expect(reportedProgress.map(\.itemNumber) == [1, 2, 3])
        #expect(reportedProgress.allSatisfy { $0.totalCount == 3 })
        #expect(outcome.totalCount == 3)
        #expect(outcome.importedCount == 2)
        #expect(outcome.failures == [
            ScoreImportFailure(fileName: "Broken.mscz", message: "The score is unreadable.")
        ])
        #expect(outcome.alert.title == "Import Partially Complete")
        #expect(outcome.alert.message.contains("2 of 3 scores were imported"))
        #expect(outcome.alert.message.contains("Broken.mscz: The score is unreadable."))
    }

    @Test
    func importProgressDescribesSingleAndBatchImports() {
        #expect(ScoreImportProgress(itemNumber: 1, totalCount: 1).message == "Importing score…")
        #expect(ScoreImportProgress(itemNumber: 2, totalCount: 5).message == "Importing score 2 of 5…")
    }

    @Test
    func commandNumberShortcutsSelectMuseScoreVoices() {
        for (input, expectedVoice) in [("1", 0), ("2", 1), ("3", 2), ("4", 3)] {
            let shortcut = KeyboardShortcutHostingView.resolveShortcut(input: input, modifiers: .command)

            guard case .selectVoice(let voice) = shortcut else {
                Issue.record("Command-\(input) did not resolve to a voice shortcut")
                continue
            }

            #expect(voice == expectedVoice)
        }

        #expect(KeyboardShortcutHostingView.resolveShortcut(input: "1", modifiers: []) == nil)
    }

    @Test
    func parserPrefersStyledMetadata() {
        let parser = ScoreMetadataParser()
        let xml = """
        <museScore version="4.6">
          <Score>
            <metaTag name="workTitle">Meta Title</metaTag>
            <metaTag name="composer">Meta Composer</metaTag>
            <Staff>
              <VBox>
                <Text><style>Title</style><text>Styled Title</text></Text>
                <Text><style>Composer</style><text>Styled Composer</text></Text>
              </VBox>
            </Staff>
            <Part />
          </Score>
        </museScore>
        """

        let metadata = parser.parse(xml: xml)

        #expect(metadata.title == "Styled Title")
        #expect(metadata.composer == "Styled Composer")
        #expect(metadata.partsCount == 1)
        #expect(metadata.museScoreVersion == "4.6")
    }

    @Test
    func parserScopesMuseScoreMetadataToMasterScore() {
        let parser = ScoreMetadataParser()
        let xml = """
        <museScore version="3.6">
          <Score>
            <metaTag name="workTitle">Master Meta</metaTag>
            <Staff>
              <VBox>
                <Text><subStyle>2</subStyle><html-data>&lt;b&gt;Master Title&lt;/b&gt;</html-data></Text>
                <Text><style>3</style><text>Master Subtitle</text></Text>
                <Text><style>4</style><html-data>&lt;i&gt;Master Composer&lt;/i&gt;</html-data></Text>
                <Text><style>5</style><text>Master Lyricist</text></Text>
              </VBox>
            </Staff>
            <Part><trackName>Flute</trackName></Part>
            <Part><trackName>Cello</trackName></Part>
          </Score>
          <Score>
            <Staff>
              <VBox>
                <Text><style>Title</style><text>Excerpt Title</text></Text>
                <Text><style>Composer</style><text>Excerpt Composer</text></Text>
              </VBox>
            </Staff>
            <Part><trackName>Flute</trackName></Part>
          </Score>
        </museScore>
        """

        let metadata = parser.parse(xml: xml)

        #expect(metadata.title == "Master Title")
        #expect(metadata.subtitle == "Master Subtitle")
        #expect(metadata.composer == "Master Composer")
        #expect(metadata.lyricist == "Master Lyricist")
        #expect(metadata.parts.map(\.name) == ["Flute", "Cello"])
        #expect(metadata.partsCount == 2)
    }

    @Test
    func opensMSCXFixture() throws {
        let service = MuseScoreDocumentService()
        let document = try service.inspectDocument(at: fixtureURL("test/slur1.mscx"))

        #expect(document.format == .mscx)
        #expect(document.title == "Slur-Test")
        #expect(document.rootFilePath == "slur1.mscx")
        #expect(document.packageEntries.isEmpty)
    }

    @Test
    func opensMSCZFixtureWithThumbnail() throws {
        let service = MuseScoreDocumentService()
        let document = try service.inspectDocument(at: fixtureURL("share/autobotscripts/data/Big_Score.mscz"))

        #expect(document.format == .mscz)
        #expect(document.rootFilePath == "Big_Score.mscx")
        #expect(document.packageEntries.contains("Thumbnails/thumbnail.png"))
        #expect(document.previewImageData != nil)
        #expect(document.scoreExcerpt.contains("<museScore"))
    }

    @Test
    func parserReadsMusicXMLPartListMetadata() {
        let parser = ScoreMetadataParser()
        let xml = Self.musicXML(title: "MusicXML Title", rootElement: "score-partwise")

        let metadata = parser.parse(xml: xml)

        #expect(metadata.title == "MusicXML Title")
        #expect(metadata.composer == "MusicXML Composer")
        #expect(metadata.partsCount == 2)
        #expect(metadata.parts.map(\.name) == ["Piano", "Violoncello"])
        #expect(metadata.parts.last?.clef == .bass)
    }

    @Test
    func opensPlainMusicXMLDocument() throws {
        let url = try writeTemporaryFile(
            named: "plain.musicxml",
            contents: Self.musicXML(title: "Plain MusicXML", rootElement: "score-partwise")
        )
        let service = MuseScoreDocumentService()
        let document = try service.inspectDocument(at: url)

        #expect(document.format == .musicxml)
        #expect(document.title == "Plain MusicXML")
        #expect(document.rootFilePath == "plain.musicxml")
        #expect(document.parts.map(\.name) == ["Piano", "Violoncello"])
    }

    @Test
    func opensPlainXMLScoreTimewiseDocument() throws {
        let url = try writeTemporaryFile(
            named: "timewise.xml",
            contents: Self.musicXML(title: "Timewise MusicXML", rootElement: "score-timewise")
        )
        let service = MuseScoreDocumentService()
        let document = try service.inspectDocument(at: url)

        #expect(document.format == .musicxml)
        #expect(document.title == "Timewise MusicXML")
        #expect(document.rootFilePath == "timewise.xml")
    }

    @Test
    func opensMXLContainerRootfile() throws {
        let scoreXML = Self.musicXML(title: "Compressed MusicXML", rootElement: "score-partwise")
        let containerXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
          <rootfiles>
            <rootfile full-path="scores/root.musicxml" media-type="application/vnd.recordare.musicxml+xml"/>
          </rootfiles>
        </container>
        """
        let zipData = makeStoredZip(entries: [
            ("META-INF/container.xml", Data(containerXML.utf8)),
            ("scores/root.musicxml", Data(scoreXML.utf8))
        ])
        let url = try writeTemporaryFile(named: "compressed.mxl", data: zipData)
        let service = MuseScoreDocumentService()
        let document = try service.inspectDocument(at: url)

        #expect(document.format == .mxl)
        #expect(document.title == "Compressed MusicXML")
        #expect(document.rootFilePath == "scores/root.musicxml")
        #expect(document.packageEntries.contains("META-INF/container.xml"))
        #expect(document.partCount == 2)
    }

    @Test
    func preservesEmbeddedPreviewAssets() throws {
        let service = MuseScoreDocumentService()
        let inspection = try service.inspectPackage(at: fixtureURL("share/autobotscripts/data/Big_Score.mscz"))

        #expect(inspection.embeddedPreviews.count == 1)
        #expect(inspection.embeddedPreviews.first?.path == "Thumbnails/thumbnail.png")
        #expect(inspection.embeddedPreviews.first?.imageData.isEmpty == false)
    }

    @Test
    func liveSavePreservesKnownMSCZPackageResources() async throws {
        let sourceURL = fixtureURL("share/autobotscripts/data/Big_Score.mscz")
        let savedURL = try writeTemporaryFile(
            named: "Big_Score.mscz",
            data: Data(contentsOf: sourceURL)
        )
        let documentService = MuseScoreDocumentService()
        let originalInspection = try documentService.inspectPackage(at: savedURL)
        let session = try await MuseScoreSessionService().openSession(at: savedURL)
        let liveRenderSession = try #require(session.liveRenderSession)

        try await liveRenderSession.save(to: savedURL)

        let savedInspection = try documentService.inspectPackage(at: savedURL)
        for resourcePath in ["Thumbnails/thumbnail.png", "audiosettings.json", "viewsettings.json"] {
            #expect(savedInspection.document.packageEntries.contains(resourcePath))
        }
        #expect(savedInspection.embeddedPreviews.first?.imageData == originalInspection.embeddedPreviews.first?.imageData)
    }

    @Test
    func packagedSaveRefusesNonAtomicDirectWriteFallback() async throws {
        let sourceURL = fixtureURL("test/mmrest.mscz")
        let originalData = try Data(contentsOf: sourceURL)
        let savedURL = try writeTemporaryFile(named: "Atomic Save.mscz", data: originalData)
        let containingDirectoryURL = savedURL.deletingLastPathComponent()
        let session = try await MuseScoreSessionService().openSession(at: savedURL)
        let liveRenderSession = try #require(session.liveRenderSession)

        try FileManager.default.setAttributes(
            [.posixPermissions: 0o500],
            ofItemAtPath: containingDirectoryURL.path
        )
        defer {
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o700],
                ofItemAtPath: containingDirectoryURL.path
            )
        }

        var saveFailed = false
        do {
            try await liveRenderSession.save(to: savedURL)
        } catch {
            saveFailed = true
        }

        #expect(saveFailed)
        let retainedData = try Data(contentsOf: savedURL)
        #expect(retainedData == originalData)
    }

    @Test
    func liveSaveAtomicallyReplacesUnpackedMSCXDirectory() async throws {
        let sourceURL = fixtureURL("test/slur1.mscx")
        let savedURL = try writeTemporaryFile(
            named: "Atomic Directory.mscx",
            data: Data(contentsOf: sourceURL)
        )
        let containerURL = savedURL.deletingLastPathComponent()
        let preparedDirectoryURL = containerURL
            .deletingLastPathComponent()
            .appendingPathComponent(".\(containerURL.lastPathComponent).aria-saving", isDirectory: true)
        let session = try await MuseScoreSessionService().openSession(at: savedURL)
        let liveRenderSession = try #require(session.liveRenderSession)

        try await liveRenderSession.save(to: savedURL)

        let reopenedSession = try await MuseScoreSessionService().openSession(at: savedURL)
        #expect(reopenedSession.document.format == .mscx)
        #expect(reopenedSession.document.museScoreVersion == "4.70")
        #expect(reopenedSession.capabilities.supportsEditing)
        #expect(!FileManager.default.fileExists(atPath: preparedDirectoryURL.path))
    }

    @Test
    func opensMSCZWithLegacyRootThumbnail() throws {
        let scoreXML = """
        <museScore version="3.6">
          <Score>
            <metaTag name="workTitle">Legacy Thumbnail</metaTag>
            <Part><trackName>Piano</trackName></Part>
          </Score>
        </museScore>
        """
        let thumbnailData = Data([0x89, 0x50, 0x4e, 0x47])
        let zipData = makeStoredZip(entries: [
            ("META-INF/container.xml", Data(#"<container><rootfiles><rootfile full-path="score.mscx"/></rootfiles></container>"#.utf8)),
            ("score.mscx", Data(scoreXML.utf8)),
            ("thumbnail.png", thumbnailData)
        ])
        let url = try writeTemporaryFile(named: "legacy-thumbnail.mscz", data: zipData)
        let service = MuseScoreDocumentService()
        let inspection = try service.inspectPackage(at: url)

        #expect(inspection.embeddedPreviews.first?.path == "thumbnail.png")
        #expect(inspection.document.previewImageData == thumbnailData)
    }

    @Test
    func opensMSCZWithAmpersandInRootFileName() throws {
        // Desktop MuseScore names the inner file after the score and escapes it in container.xml.
        let scoreXML = """
        <museScore version="4.70">
          <Score>
            <metaTag name="workTitle">Salt &amp; Pepper</metaTag>
            <Part><trackName>Piano</trackName></Part>
          </Score>
        </museScore>
        """
        let containerXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <container>
          <rootfiles>
            <rootfile full-path="score_style.mss"/>
            <rootfile full-path="Salt &amp; Pepper.mscx"/>
          </rootfiles>
        </container>
        """
        let zipData = makeStoredZip(entries: [
            ("META-INF/container.xml", Data(containerXML.utf8)),
            ("score_style.mss", Data("<museScore version=\"4.70\"/>".utf8)),
            ("Salt & Pepper.mscx", Data(scoreXML.utf8))
        ])
        let url = try writeTemporaryFile(named: "Salt & Pepper.mscz", data: zipData)
        let document = try MuseScoreDocumentService().inspectDocument(at: url)

        #expect(document.rootFilePath == "Salt & Pepper.mscx")
        #expect(document.title == "Salt & Pepper")
    }

    @Test
    func opensRenamedMSCZLikeTheEngine() throws {
        // A duplicated or renamed score keeps its old inner name; like MuseScore, take the
        // first .mscx at the top of the zip, never a part under Excerpts/.
        func scoreXML(_ title: String) -> Data {
            Data("<museScore version=\"4.70\"><Score><metaTag name=\"workTitle\">\(title)</metaTag></Score></museScore>".utf8)
        }
        let zipData = makeStoredZip(entries: [
            ("META-INF/container.xml", Data(#"<container><rootfiles><rootfile full-path="Excerpts/Flute/Flute.mscx"/></rootfiles></container>"#.utf8)),
            ("Excerpts/Flute/Flute.mscx", scoreXML("Flute part")),
            ("Tom & Jerry.mscx", scoreXML("Tom &amp; Jerry"))
        ])
        let url = try writeTemporaryFile(named: "Tom & Jerry 2.mscz", data: zipData)
        let document = try MuseScoreDocumentService().inspectDocument(at: url)

        #expect(document.rootFilePath == "Tom & Jerry.mscx")
        #expect(document.title == "Tom & Jerry")
    }

    @Test
    func opensReaderSession() async throws {
        let service = MuseScoreSessionService()
        let session = try await service.openSession(at: fixtureURL("share/autobotscripts/data/Big_Score.mscz"))

        #expect(session.previewPageCount > 0)
        #expect(session.capabilities.supportsPackageInspection)
        #expect(session.capabilities.supportsEmbeddedPreviews)

        if session.capabilities.supportsLivePageRendering {
            #expect(session.previewPages.first?.source == .liveMuseScoreRenderer)
            #expect(session.renderPipeline == .liveMuseScoreRenderer)
        } else {
            #expect(session.previewPages.first?.sourcePath == "Thumbnails/thumbnail.png")

            switch session.renderPipeline {
            case .embeddedPackagePreview(let reason):
                #expect(reason?.contains("render core") == true)
            default:
                Issue.record("Expected the session to fall back to embedded package previews.")
            }
        }
    }

    @Test
    func renderCoreBridgeRendersScorePagesWhenAvailable() throws {
        let bridge = MuseScoreRenderCoreBridge()
        let document = try bridge.renderDocument(at: fixtureURL("test/mmrest.mscz"), dpi: 144)

        #expect(document.totalPageCount > 0)
        #expect(document.pages.isEmpty == false)
        #expect(document.pages.first?.pageIndex == 0)
        #expect(document.pages.first?.imageData.isEmpty == false)
    }

    @Test
    func liveMusicXMLAndMXLCanNormalizeToEditableMSCZ() async throws {
        let scoreXML = Self.musicXML(title: "Normalized Import", rootElement: "score-partwise")
        let musicXMLURL = try writeTemporaryFile(named: "normalized.musicxml", contents: scoreXML)
        let containerXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
          <rootfiles>
            <rootfile full-path="score.musicxml" media-type="application/vnd.recordare.musicxml+xml"/>
          </rootfiles>
        </container>
        """
        let mxlURL = try writeTemporaryFile(
            named: "normalized.mxl",
            data: makeStoredZip(entries: [
                ("META-INF/container.xml", Data(containerXML.utf8)),
                ("score.musicxml", Data(scoreXML.utf8))
            ])
        )

        for sourceURL in [musicXMLURL, mxlURL] {
            let sourceSession = try await MuseScoreSessionService().openSession(at: sourceURL)
            let liveRenderSession = try #require(sourceSession.liveRenderSession)
            let destinationURL = sourceURL.deletingPathExtension().appendingPathExtension("mscz")

            try await liveRenderSession.save(to: destinationURL)

            let normalizedSession = try await MuseScoreSessionService().openSession(at: destinationURL)
            #expect(normalizedSession.document.format == .mscz)
            #expect(normalizedSession.document.museScoreVersion == "4.70")
            #expect(normalizedSession.capabilities.supportsEditing)
            #expect(FileManager.default.fileExists(atPath: sourceURL.path))
        }
    }

    @Test
    func recoveryStoreRecordsAndRemovesPrivateSnapshot() throws {
        let recoveryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AriaRecoveryTests-\(UUID().uuidString)", isDirectory: true)
        let sourceURL = recoveryDirectory
            .deletingLastPathComponent()
            .appendingPathComponent("Recovery Source.mscz", isDirectory: false)
        let store = ScoreRecoveryStore(rootURL: recoveryDirectory)

        let snapshotURL = try store.prepareSnapshot(for: sourceURL)
        try Data("recovery".utf8).write(to: snapshotURL)

        let pendingSnapshot = try #require(store.pendingSnapshots().first)
        #expect(pendingSnapshot.record.sourcePath == sourceURL.standardizedFileURL.path)
        #expect(pendingSnapshot.snapshotURL == snapshotURL)
        let snapshotData = try Data(contentsOf: pendingSnapshot.snapshotURL)
        #expect(snapshotData == Data("recovery".utf8))

        try store.removeSnapshot(for: sourceURL)
        let remainingSnapshots = try store.pendingSnapshots()
        #expect(remainingSnapshots.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: snapshotURL.path))
    }

    @Test
    @MainActor
    func localEditMutationCanGrowVisiblePageCount() {
        let session = ScoreSession(
            document: testDocument(),
            previewPages: [
                ScorePage(
                    index: 0,
                    title: "Page 1",
                    sourcePath: "preview://page-1",
                    source: .embeddedPackagePreview,
                    imageData: Data([0x89, 0x50, 0x4e, 0x47]),
                    layoutMarkers: []
                )
            ],
            renderPipeline: .embeddedPackagePreview(reason: nil),
            capabilities: ScoreSessionCapabilities(
                supportsPackageInspection: false,
                supportsEmbeddedPreviews: true,
                supportsLivePageRendering: false,
                supportsPlayback: false,
                supportsEditing: false
            ),
            liveRenderSession: nil,
            corruptionReport: .clean,
            totalPageCount: 1
        )
        let state = ScoreReaderState(session: session, initialPageIndex: 0)
        defer { state.shutdown() }

        let editState = ScoreEditingState(
            selection: selectedNote(pageIndex: 1),
            noteInputEnabled: true,
            noteInputInsertsRests: false,
            noteInputIsDotted: false,
            duration: .quarter,
            currentVoice: 0,
            canUndo: true,
            canRedo: false,
            activeStaffIsPercussion: false,
            createMultiMeasureRests: false,
            hideEmptyStaves: false,
            staffSpacingSpatium: ScorePageSettingsValue.a4.staffSpacingSpatium,
            pageSettings: .a4,
            refreshScope: .local,
            pageCount: 2,
            scoreParts: []
        )

        state.refreshAfterScoreMutation(with: editState, revealActiveNotation: true)

        #expect(state.pageCount == 2)
        #expect(state.pageIndices == [0, 1])
        #expect(state.selectedPageIndex == 1)
    }

    @Test
    func duplicateInstrumentRowsUseMuseScorePartIDs() {
        let parts = [
            ScorePart(id: "501", index: 0, name: "Flute", clef: .treble),
            ScorePart(id: "827", index: 1, name: "Flute", clef: .treble)
        ]

        let instruments = parts.map { NewScoreInstrumentCatalog.instrument(from: $0) }

        #expect(instruments.map(\.id) == ["501", "827"])
        #expect(instruments.map(\.name) == ["Flute", "Flute"])
        #expect(Set(instruments.map(\.id)).count == 2)
        #expect(NewScoreInstrumentCatalog.instrument(fromTemplateID: "flute", name: "Flute").id == "flute-Flute")
    }

    @Test
    @MainActor
    func readerStateKeepsAuthoritativePartSnapshot() {
        let state = ScoreReaderState(session: testSession(supportsEditing: false), initialPageIndex: 0)
        defer { state.shutdown() }
        let parts = [
            ScorePart(id: "19", index: 0, name: "Piano", clef: .treble),
            ScorePart(id: "23", index: 1, name: "Piano", clef: .treble)
        ]
        var editState = ScoreEditingState.inactive
        editState.scoreParts = parts

        state.applyEditingState(editState)
        state.applyEditingState(.inactive)

        #expect(state.scoreParts == parts)
    }

    @Test
    @MainActor
    func existingEditableScoreStartsProtectedInViewMode() {
        let state = ScoreReaderState(session: testSession(supportsEditing: true), initialPageIndex: 0)
        defer { state.shutdown() }

        #expect(state.interactionMode == .view)
        #expect(state.isEditingMode == false)
    }

    @Test
    @MainActor
    func newlyCreatedScoreCanStartInEditMode() {
        let state = ScoreReaderState(
            session: testSession(supportsEditing: true),
            initialPageIndex: 0,
            initialInteractionMode: .edit
        )
        defer { state.shutdown() }

        #expect(state.interactionMode == .edit)
        #expect(state.isEditingMode)
    }

    @Test
    @MainActor
    func noteEntryAccidentalsOnlyToggleThePendingNextNoteChoice() {
        let state = ScoreReaderState(
            session: testSession(supportsEditing: true),
            initialPageIndex: 0,
            initialInteractionMode: .edit
        )
        defer { state.shutdown() }

        var editState = ScoreEditingState.inactive
        editState.selection = selectedNote(pageIndex: 0, accidentalKind: .sharp)
        editState.noteInputEnabled = true
        state.applyEditingState(editState)
        state.hasContinuousNoteInputCursor = true
        state.noteInputWasActivatedByPencil = true

        // While note entry is active, accidental buttons control only the next
        // entered note, even when the current note is already a sharp.
        state.prepareAccidental(.sharp)
        #expect(state.pendingAccidentalKind == .sharp)
        state.prepareAccidental(.sharp)
        #expect(state.pendingAccidentalKind == nil)

        // A different accidental is still a one-shot choice for the next note,
        // and pressing that pending choice again cancels it.
        state.prepareAccidental(.flat)
        #expect(state.pendingAccidentalKind == .flat)
        state.prepareAccidental(.flat)
        #expect(state.pendingAccidentalKind == nil)

        // In Pencil point entry, Natural can be armed and canceled for the next
        // staff tap just like Sharp and Flat.
        state.prepareAccidental(.natural)
        #expect(state.pendingAccidentalKind == .natural)
        state.prepareAccidental(.natural)
        #expect(state.pendingAccidentalKind == nil)

        // Keyboard entry and Previous/Next selection history must not change
        // the rule: note-entry accidentals remain pending-only. Editing a
        // selected note is routed separately after leaving note entry.
        state.noteInputWasActivatedByPencil = false
        state.lastKeyboardInputCanReceiveAccidental = true
        state.shouldEditSelectedPitchBeforeContinuingKeyboardInput = true
        state.prepareAccidental(.natural)
        #expect(state.pendingAccidentalKind == .natural)
        state.prepareAccidental(.natural)
        #expect(state.pendingAccidentalKind == nil)
    }

    @Test
    @MainActor
    func noneditableScoreCannotStartInEditMode() {
        let state = ScoreReaderState(
            session: testSession(supportsEditing: false),
            initialPageIndex: 0,
            initialInteractionMode: .edit
        )
        defer { state.shutdown() }

        #expect(state.interactionMode == .view)
        #expect(state.isEditingMode == false)
    }

    @Test
    func readerPreferencesRoundTripPerScore() throws {
        let suiteName = "MuseReaderiOSTests.reader-preferences.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = ScoreReaderRememberedStateStore(userDefaults: defaults)
        let expected = ScoreReaderRememberedState(
            pageIndex: 4,
            selectedPartID: "part-0",
            zoomScale: 1.75,
            readingStyle: .continuousScroll,
            playbackFollowEnabled: false,
            viewTransposeKey: -3
        )

        store.save(expected, for: "score-a")

        #expect(store.state(for: "score-a") == expected)
        #expect(store.state(for: "score-b") == ScoreReaderRememberedState())
    }

    @Test
    func readerPreferencesWithoutViewKeyRemainDecodable() throws {
        let suiteName = "MuseReaderiOSTests.reader-preferences-legacy.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = ScoreReaderRememberedStateStore(userDefaults: defaults)
        let legacyJSON = """
        {"pageIndex":2,"selectedPartID":"full-score","zoomScale":1,"readingStyle":"pageTurn","playbackFollowEnabled":true}
        """
        defaults.set(try #require(legacyJSON.data(using: .utf8)), forKey: "ScoreReaderRememberedState.legacy")

        let state = store.state(for: "legacy")

        #expect(state.pageIndex == 2)
        #expect(state.viewTransposeKey == nil)
    }

    @Test
    func pageRenderSurfaceIdentityChangesWithViewportOrientation() {
        let portrait = ScorePageRenderSurfaceIdentity(
            pageIndex: 2,
            pageSize: CGSize(width: 768, height: 1024),
            displayScale: 2
        )
        let landscape = ScorePageRenderSurfaceIdentity(
            pageIndex: 2,
            pageSize: CGSize(width: 1024, height: 768),
            displayScale: 2
        )
        let equivalentPortrait = ScorePageRenderSurfaceIdentity(
            pageIndex: 2,
            pageSize: CGSize(width: 768.001, height: 1023.999),
            displayScale: 2
        )
        let portraitPageInLandscapeViewport = ScorePageRenderSurfaceIdentity(
            pageIndex: 2,
            pageSize: CGSize(width: 768, height: 1024),
            viewportSize: CGSize(width: 1024, height: 1024),
            displayScale: 2
        )

        #expect(portrait != landscape)
        #expect(portrait == equivalentPortrait)
        #expect(portrait != portraitPageInLandscapeViewport)
    }

    @Test
    func scoreReaderHeaderAdaptsBeforeTabletIslandsCanOverlap() {
        let regularLandscape = ScoreReaderHeaderLayoutPolicy(availableWidth: 1_366)
        let compactLandscape = ScoreReaderHeaderLayoutPolicy(availableWidth: 1_024)
        let compactPortrait = ScoreReaderHeaderLayoutPolicy(availableWidth: 834)

        #expect(regularLandscape.usesCompactTabletControls == false)
        #expect(regularLandscape.usesCondensedTabletPlayback == false)
        #expect(compactLandscape.usesCompactTabletControls == true)
        #expect(compactLandscape.usesCondensedTabletPlayback == false)
        #expect(compactPortrait.usesCompactTabletControls == true)
        #expect(compactPortrait.usesCondensedTabletPlayback == true)
    }

    @Test
    func tabletHeaderKeepsPlaybackClearOfTheRightHandButtons() {
        func layout(_ width: CGFloat, annotate: Bool = true, hasParts: Bool = true,
                    partsLabel: CGFloat = 38, editLabel: CGFloat = 38) -> ScoreReaderTabletHeaderLayoutPolicy {
            ScoreReaderTabletHeaderLayoutPolicy(
                availableWidth: width, hasParts: hasParts, showsAnnotate: annotate, supportsEditing: true,
                partsLabelWidth: partsLabel, editLabelWidth: editLabel, clockWidth: 68, timeWidth: 68)
        }

        // Full-screen iPads from 810 pt look as before.
        for width: CGFloat in [810, 820, 834, 1_024, 1_112, 1_180, 1_194, 1_366] {
            let iPad = layout(width)
            #expect(iPad.centersPlayback)
            #expect(iPad.partsShowsIconOnly == false)
            #expect(iPad.usesCondensedPlayback == (width < 900))
            #expect(iPad.condensedPlaybackShowsTime == false)
            #expect(iPad.leadingWidth == (width < 1_180 ? 220 : 340))
        }

        // While viewing, an upright iPad mini and a 960 dp tablet on its side drop the word "Parts"; at 900 dp playback
        // also gets smaller but keeps its time.
        #expect(layout(744).partsShowsIconOnly)
        #expect(layout(744).centersPlayback)
        #expect(layout(744, annotate: false).partsShowsIconOnly == false)
        #expect(layout(960).partsShowsIconOnly)
        #expect(layout(960).usesCondensedPlayback == false)
        #expect(layout(900).condensedPlaybackShowsTime)

        // Small Android tablets: playback moves left of the buttons, and back when Edit hides Annotate.
        #expect(layout(600).partsShowsIconOnly)
        #expect(layout(600).centersPlayback == false)
        #expect(layout(600).leadingWidth == 156)
        #expect(layout(600, annotate: false).centersPlayback)
        #expect(layout(600, annotate: false).partsShowsIconOnly)

        // Longer translations are counted.
        #expect(layout(820, partsLabel: 62, editLabel: 78).partsShowsIconOnly)
        #expect(layout(820, hasParts: false).partsShowsIconOnly == false)
    }

    @Test
    func phoneHeaderMovesPlaybackLeftOnlyWhenPartsWouldOverlapIt() {
        let withoutParts = ScoreReaderPhoneHeaderLayoutPolicy(
            availableWidth: 390,
            isLandscape: false,
            hasParts: false
        )
        let portraitWithParts = ScoreReaderPhoneHeaderLayoutPolicy(
            availableWidth: 390,
            isLandscape: false,
            hasParts: true
        )
        let wideLandscapeWithParts = ScoreReaderPhoneHeaderLayoutPolicy(
            availableWidth: 844,
            isLandscape: true,
            hasParts: true
        )

        #expect(withoutParts.playbackHorizontalOffset == 0)
        #expect(portraitWithParts.playbackHorizontalOffset == -56)
        #expect(wideLandscapeWithParts.playbackHorizontalOffset == 0)
    }

    @Test
    func phoneHeaderMakesRoomForALongEditWord() {
        // "Bearbeiten" is about 70 pt; the English "Edit" fits the 40 pt minimum.
        let english = ScoreReaderPhoneHeaderLayoutPolicy(availableWidth: 402, isLandscape: false, hasParts: false, editLabelWidth: 28)
        let german = ScoreReaderPhoneHeaderLayoutPolicy(availableWidth: 402, isLandscape: false, hasParts: false, editLabelWidth: 70)
        let germanWithParts = ScoreReaderPhoneHeaderLayoutPolicy(availableWidth: 402, isLandscape: false, hasParts: true, editLabelWidth: 70)

        #expect(english.playbackHorizontalOffset == 0)
        #expect(english.editShowsIcon == false)
        #expect(german.playbackHorizontalOffset == -22)
        #expect(german.editShowsIcon == false)
        #expect(germanWithParts.editShowsIcon == true)
        #expect(germanWithParts.playbackHorizontalOffset == -50)
    }

    @Test
    func scoreReaderCannotZoomOutPastTheFittedPage() {
        #expect(ScoreReaderZoomLimits.minimumScale == 1)
    }

    @Test
    func scoreReaderZoomUsesTheCanvasGuttersAtLargerScales() {
        let fittedInsets = ScoreReaderZoomLayout.contentInsets(
            viewportSize: CGSize(width: 1_024, height: 768),
            pageSize: CGSize(width: 700, height: 768),
            zoomScale: 1,
            horizontalAlignment: .center,
            centersVertically: true
        )
        let zoomedInsets = ScoreReaderZoomLayout.contentInsets(
            viewportSize: CGSize(width: 1_024, height: 768),
            pageSize: CGSize(width: 700, height: 768),
            zoomScale: 2,
            horizontalAlignment: .center,
            centersVertically: true
        )
        let paletteAlignedInsets = ScoreReaderZoomLayout.contentInsets(
            viewportSize: CGSize(width: 1_024, height: 768),
            pageSize: CGSize(width: 932, height: 768),
            zoomScale: 1,
            horizontalAlignment: .trailing,
            centersVertically: false
        )
        let editRestingInsets = ScoreReaderZoomLayout.contentInsets(
            viewportSize: CGSize(width: 1_024, height: 768),
            pageSize: CGSize(width: 884, height: 1_140),
            zoomScale: 1,
            horizontalAlignment: .trailing,
            centersVertically: false,
            restingHorizontalEdgePadding: 24,
            restingTopInset: 194
        )
        let editZoomedInsets = ScoreReaderZoomLayout.contentInsets(
            viewportSize: CGSize(width: 1_024, height: 768),
            pageSize: CGSize(width: 884, height: 1_140),
            zoomScale: 2,
            horizontalAlignment: .trailing,
            centersVertically: false,
            restingHorizontalEdgePadding: 24,
            restingTopInset: 194
        )

        #expect(fittedInsets.left == 162)
        #expect(fittedInsets.right == 162)
        #expect(zoomedInsets.left == 0)
        #expect(zoomedInsets.right == 0)
        #expect(paletteAlignedInsets.left == 92)
        #expect(paletteAlignedInsets.right == 0)
        #expect(editRestingInsets.left == 116)
        #expect(editRestingInsets.right == 24)
        #expect(editRestingInsets.top == 194)
        #expect(editZoomedInsets.left == 0)
        #expect(editZoomedInsets.right == 0)
        #expect(editZoomedInsets.top == 0)

        let recenteredOffset = ScoreReaderZoomLayout.clampedContentOffset(
            .zero,
            contentSize: CGSize(width: 800, height: 768),
            viewportSize: CGSize(width: 1_200, height: 768),
            contentInset: UIEdgeInsets(top: 0, left: 200, bottom: 0, right: 200)
        )
        #expect(recenteredOffset.x == -200)
        #expect(recenteredOffset.y == 0)
    }

    @Test
    func viewModeCentersPagesWithoutReservingTheEditPaletteGutter() {
        let viewContinuous = ScoreReaderPageLayoutPolicy(
            isEditing: false,
            fitsPageToViewport: false,
            isPortrait: true,
            isCompactPhoneLayout: false,
            floatingPaletteDockedLeft: true
        )
        let editContinuous = ScoreReaderPageLayoutPolicy(
            isEditing: true,
            fitsPageToViewport: false,
            isPortrait: true,
            isCompactPhoneLayout: false,
            floatingPaletteDockedLeft: true
        )
        let pageTurn = ScoreReaderPageLayoutPolicy(
            isEditing: false,
            fitsPageToViewport: true,
            isPortrait: true,
            isCompactPhoneLayout: false,
            floatingPaletteDockedLeft: true
        )

        #expect(viewContinuous.reservedPaletteGutter == 0)
        #expect(viewContinuous.horizontalAlignment == .center)
        #expect(viewContinuous.usesFullCanvasZoom == true)
        #expect(viewContinuous.topPagePadding == 0)
        #expect(viewContinuous.viewportEdgePadding == 0)
        #expect(viewContinuous.restingTopInset == 0)
        #expect(editContinuous.reservedPaletteGutter == 92)
        #expect(editContinuous.horizontalAlignment == .trailing)
        #expect(editContinuous.usesFullCanvasZoom == true)
        #expect(editContinuous.topPagePadding == 0)
        #expect(editContinuous.viewportEdgePadding == 24)
        #expect(editContinuous.restingTopInset == 194)
        #expect(pageTurn.reservedPaletteGutter == 0)
        #expect(pageTurn.horizontalAlignment == .center)
        #expect(pageTurn.usesFullCanvasZoom == true)
        #expect(pageTurn.topPagePadding == 0)
    }

    @Test
    func phoneEditZoomPolicyRestoresTheOrientationSpecificScale() {
        #expect(ScoreReaderPhoneZoomPolicy.preferredEditScale(for: CGSize(width: 390, height: 844)) == 2.2)
        #expect(ScoreReaderPhoneZoomPolicy.preferredEditScale(for: CGSize(width: 844, height: 390)) == 1.2)
    }

    @Test
    func pageTurnPlanKeepsOnlyAdjacentDisplaySurfacesResident() {
        #expect(ScorePageTurnPlan.residentIndices(focusedPageIndex: 0, pageCount: 5) == [0, 1])
        #expect(ScorePageTurnPlan.residentIndices(focusedPageIndex: 2, pageCount: 5) == [1, 2, 3])
        #expect(ScorePageTurnPlan.residentIndices(focusedPageIndex: 4, pageCount: 5) == [3, 4])
        #expect(ScorePageTurnPlan.residentIndices(focusedPageIndex: 0, pageCount: 0).isEmpty)
    }

    @Test
    func pageTurnPlanLoadsCurrentPageThenFavorsNavigationDirection() {
        #expect(
            ScorePageTurnPlan.loadOrder(
                focusedPageIndex: 2,
                direction: .forward,
                pageCount: 5,
                prefetchDistance: 1
            ) == [2, 3, 1]
        )
        #expect(
            ScorePageTurnPlan.loadOrder(
                focusedPageIndex: 2,
                direction: .backward,
                pageCount: 5,
                prefetchDistance: 1
            ) == [2, 1, 3]
        )
        #expect(
            ScorePageTurnPlan.loadOrder(
                focusedPageIndex: 4,
                direction: .forward,
                pageCount: 5,
                prefetchDistance: 1
            ) == [4, 3]
        )
    }

    @Test
    func viewModeReadingDisablesDoubleTapZoom() {
        #expect(!ScoreReaderReadingGesturePolicy.allowsDoubleTapZoom)
    }

    private func fixtureURL(_ relativePath: String) -> URL {
        repositoryRoot.appendingPathComponent(relativePath)
    }

    private var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func testDocument() -> ScoreDocument {
        ScoreDocument(
            id: "page-count-test",
            fileReference: "page-count-test.mscz",
            url: FileManager.default.temporaryDirectory.appendingPathComponent("page-count-test.mscz"),
            displayName: "Page Count Test",
            format: .mscz,
            title: "Page Count Test",
            subtitle: nil,
            composer: nil,
            lyricist: nil,
            arranger: nil,
            rootFilePath: "score.mscx",
            museScoreVersion: "4.7",
            partCount: 1,
            parts: [ScorePart(id: "part-0", index: 0, name: "Piano", clef: .treble)],
            packageEntries: [],
            previewImageData: nil,
            scoreExcerpt: "",
            fileSize: nil,
            modificationDate: nil
        )
    }

    private func testRecentDocument(
        id: String,
        title: String,
        libraryRelativePath: String,
        lastOpened: Date = .now
    ) -> ReaderRecentDocument {
        let document = ScoreDocument(
            id: id,
            fileReference: "legacy-\(id).mscz",
            url: FileManager.default.temporaryDirectory.appendingPathComponent("\(id).mscz"),
            displayName: title,
            format: .mscz,
            title: title,
            subtitle: nil,
            composer: nil,
            lyricist: nil,
            arranger: nil,
            rootFilePath: "score.mscx",
            museScoreVersion: "4.7",
            partCount: 1,
            parts: [ScorePart(id: "part-0", index: 0, name: "Piano", clef: .treble)],
            packageEntries: [],
            previewImageData: nil,
            scoreExcerpt: "",
            fileSize: nil,
            modificationDate: nil
        )
        return ReaderRecentDocument(
            document: document,
            libraryRelativePath: libraryRelativePath,
            importedAt: lastOpened,
            lastOpened: lastOpened
        )
    }

    private func testSession(supportsEditing: Bool) -> ScoreSession {
        ScoreSession(
            document: testDocument(),
            previewPages: [],
            renderPipeline: .embeddedPackagePreview(reason: nil),
            capabilities: ScoreSessionCapabilities(
                supportsPackageInspection: false,
                supportsEmbeddedPreviews: false,
                supportsLivePageRendering: false,
                supportsPlayback: false,
                supportsEditing: supportsEditing
            ),
            liveRenderSession: nil,
            corruptionReport: .clean,
            totalPageCount: 1
        )
    }

    private func selectedNote(
        pageIndex: Int,
        accidentalKind: ScoreAccidentalKind? = nil
    ) -> ScoreSelectedElement {
        let rect = ScoreNormalizedRect(x: 0.2, y: 0.3, width: 0.05, height: 0.04)
        return ScoreSelectedElement(
            pageIndex: pageIndex,
            kind: .note,
            canDragMovableElement: false,
            isSingleMeasure: false,
            isFirstMeasure: false,
            isPickupMeasure: false,
            pickupNominalNumerator: 0,
            pickupNominalDenominator: 0,
            supportsBowingArticulations: false,
            canChangePitch: true,
            canFillWithSlashes: false,
            isDotted: false,
            isTiedForward: false,
            textContent: nil,
            textKind: nil,
            partID: nil,
            instrumentID: nil,
            instrumentName: nil,
            measureIndex: nil,
            tick: nil,
            midiPitch: 60,
            chordMidiPitches: [60],
            playbackBank: 0,
            playbackProgram: 0,
            playbackSetupData: "",
            duration: .quarter,
            accidentalKind: accidentalKind,
            diatonicStep: 0,
            currentKey: 0,
            currentTimeSignatureNumerator: 4,
            currentTimeSignatureDenominator: 4,
            layoutBreakKind: nil,
            normalizedRect: rect,
            actionRect: rect,
            startHandlePoint: nil,
            endHandlePoint: nil,
            attachmentPoint: nil,
            attachmentTargets: [],
            highlightRects: [rect],
            overlayNormalizedRect: nil,
            overlayImageData: nil,
            overlayPDFData: nil
        )
    }

    private static func musicXML(title: String, rootElement: String) -> String {
        let scoreBody = rootElement == "score-partwise" ? """
          <part id="P1">
            <measure number="1">
              <attributes>
                <divisions>1</divisions>
                <key><fifths>0</fifths></key>
                <time><beats>4</beats><beat-type>4</beat-type></time>
                <clef><sign>G</sign><line>2</line></clef>
              </attributes>
              <note>
                <pitch><step>C</step><octave>4</octave></pitch>
                <duration>4</duration>
                <type>whole</type>
              </note>
            </measure>
          </part>
          <part id="P2">
            <measure number="1">
              <attributes>
                <divisions>1</divisions>
                <key><fifths>0</fifths></key>
                <time><beats>4</beats><beat-type>4</beat-type></time>
                <clef><sign>F</sign><line>4</line></clef>
              </attributes>
              <note>
                <rest/>
                <duration>4</duration>
                <type>whole</type>
              </note>
            </measure>
          </part>
        """ : ""
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <\(rootElement) version="4.0">
          <work>
            <work-title>\(title)</work-title>
          </work>
          <identification>
            <creator type="composer">MusicXML Composer</creator>
          </identification>
          <part-list>
            <score-part id="P1">
              <part-name>Piano</part-name>
            </score-part>
            <score-part id="P2">
              <part-name>Violoncello</part-name>
            </score-part>
          </part-list>
        \(scoreBody)
        </\(rootElement)>
        """
    }

    private func writeTemporaryFile(named fileName: String, contents: String) throws -> URL {
        try writeTemporaryFile(named: fileName, data: Data(contents.utf8))
    }

    private func writeTemporaryFile(named fileName: String, data: Data) throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("MuseReaderiOSTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(fileName, isDirectory: false)
        try data.write(to: url)
        return url
    }

    private func makeStoredZip(entries: [(String, Data)]) -> Data {
        var output = Data()
        var centralDirectory = Data()

        for (path, data) in entries {
            let localHeaderOffset = UInt32(output.count)
            let pathData = Data(path.utf8)
            let checksum = crc32(data)

            output.appendLittleEndianUInt32(0x04034b50)
            output.appendLittleEndianUInt16(20)
            output.appendLittleEndianUInt16(0)
            output.appendLittleEndianUInt16(0)
            output.appendLittleEndianUInt16(0)
            output.appendLittleEndianUInt16(0)
            output.appendLittleEndianUInt32(checksum)
            output.appendLittleEndianUInt32(UInt32(data.count))
            output.appendLittleEndianUInt32(UInt32(data.count))
            output.appendLittleEndianUInt16(UInt16(pathData.count))
            output.appendLittleEndianUInt16(0)
            output.append(pathData)
            output.append(data)

            centralDirectory.appendLittleEndianUInt32(0x02014b50)
            centralDirectory.appendLittleEndianUInt16(20)
            centralDirectory.appendLittleEndianUInt16(20)
            centralDirectory.appendLittleEndianUInt16(0)
            centralDirectory.appendLittleEndianUInt16(0)
            centralDirectory.appendLittleEndianUInt16(0)
            centralDirectory.appendLittleEndianUInt16(0)
            centralDirectory.appendLittleEndianUInt32(checksum)
            centralDirectory.appendLittleEndianUInt32(UInt32(data.count))
            centralDirectory.appendLittleEndianUInt32(UInt32(data.count))
            centralDirectory.appendLittleEndianUInt16(UInt16(pathData.count))
            centralDirectory.appendLittleEndianUInt16(0)
            centralDirectory.appendLittleEndianUInt16(0)
            centralDirectory.appendLittleEndianUInt16(0)
            centralDirectory.appendLittleEndianUInt16(0)
            centralDirectory.appendLittleEndianUInt32(0)
            centralDirectory.appendLittleEndianUInt32(localHeaderOffset)
            centralDirectory.append(pathData)
        }

        let centralDirectoryOffset = UInt32(output.count)
        output.append(centralDirectory)
        output.appendLittleEndianUInt32(0x06054b50)
        output.appendLittleEndianUInt16(0)
        output.appendLittleEndianUInt16(0)
        output.appendLittleEndianUInt16(UInt16(entries.count))
        output.appendLittleEndianUInt16(UInt16(entries.count))
        output.appendLittleEndianUInt32(UInt32(centralDirectory.count))
        output.appendLittleEndianUInt32(centralDirectoryOffset)
        output.appendLittleEndianUInt16(0)
        return output
    }

    private func crc32(_ data: Data) -> UInt32 {
        var checksum: UInt32 = 0xffff_ffff
        for byte in data {
            checksum ^= UInt32(byte)
            for _ in 0..<8 {
                let mask = UInt32(bitPattern: -Int32(checksum & 1))
                checksum = (checksum >> 1) ^ (0xedb8_8320 & mask)
            }
        }
        return checksum ^ 0xffff_ffff
    }
}

private extension Data {
    mutating func appendLittleEndianUInt16(_ value: UInt16) {
        append(UInt8(value & 0xff))
        append(UInt8((value >> 8) & 0xff))
    }

    mutating func appendLittleEndianUInt32(_ value: UInt32) {
        append(UInt8(value & 0xff))
        append(UInt8((value >> 8) & 0xff))
        append(UInt8((value >> 16) & 0xff))
        append(UInt8((value >> 24) & 0xff))
    }
}
