//
//  RecentDocumentsStore.swift
//  MuseReaderiOS
//
//

import Foundation

@MainActor
final class RecentDocumentsStore {
    private enum Constants {
        static let legacyStorageKey = "MuseReaderiOS.recentDocuments"
    }

    private let fileManager: FileManager
    private let userDefaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(fileManager: FileManager = .default, userDefaults: UserDefaults = .standard) {
        self.fileManager = fileManager
        self.userDefaults = userDefaults
    }

    func load() -> [ReaderRecentDocument] {
        if let documents = loadFromDisk() {
            return documents.sorted(by: ReaderRecentDocument.isMoreRecent)
        }

        guard
            let data = userDefaults.data(forKey: Constants.legacyStorageKey),
            let documents = try? decoder.decode([ReaderRecentDocument].self, from: data)
        else {
            return []
        }

        let sortedDocuments = documents.sorted(by: ReaderRecentDocument.isMoreRecent)
        save(sortedDocuments)
        userDefaults.removeObject(forKey: Constants.legacyStorageKey)
        return sortedDocuments
    }

    func save(_ documents: [ReaderRecentDocument]) {
        guard
            let data = try? encoder.encode(documents),
            let storageURL = try? ManagedScoreLibraryPaths.indexURL(fileManager: fileManager)
        else {
            return
        }

        do {
            try fileManager.createDirectory(
                at: storageURL.deletingLastPathComponent(),
                withIntermediateDirectories: true,
                attributes: nil
            )
            try data.write(to: storageURL, options: .atomic)
        } catch {
            return
        }
    }

    /// Adds or updates a score's entry. Pass `marksOpened: false` for background
    /// updates (thumbnail renders) so they keep the score's place in Recently Opened.
    func record(document: ScoreDocument,
                bookmarkData: Data? = nil,
                libraryRelativePath: String? = nil,
                previewImageData: Data? = nil,
                replacingFileReference: String? = nil,
                marksOpened: Bool = true,
                in existingDocuments: [ReaderRecentDocument]) -> [ReaderRecentDocument]
    {
        let existingDocument = existingDocuments.first(where: {
            $0.fileReference == document.fileReference
                || (libraryRelativePath != nil && $0.libraryRelativePath == libraryRelativePath)
                || (replacingFileReference != nil && $0.fileReference == replacingFileReference)
        })
        let existingImportedAt = existingDocument?.importedAt ?? .now
        let resolvedPreviewImageData = previewImageData
            ?? existingDocument?.previewImageData
            ?? document.previewImageData

        let recent = ReaderRecentDocument(
            document: document,
            bookmarkData: bookmarkData,
            libraryRelativePath: libraryRelativePath,
            previewImageData: resolvedPreviewImageData,
            importedAt: existingImportedAt,
            lastOpened: marksOpened ? .now : (existingDocument?.lastOpened ?? .now)
        )
        var updated = existingDocuments.filter { existing in
            let matchesLibraryPath = libraryRelativePath != nil && existing.libraryRelativePath == libraryRelativePath
            return existing.fileReference != recent.fileReference
                && existing.fileReference != replacingFileReference
                && !matchesLibraryPath
        }
        updated.append(recent)
        updated.sort(by: ReaderRecentDocument.isMoreRecent)

        save(updated)
        return updated
    }

    private func loadFromDisk() -> [ReaderRecentDocument]? {
        guard
            let storageURL = try? ManagedScoreLibraryPaths.indexURL(fileManager: fileManager),
            fileManager.fileExists(atPath: storageURL.path),
            let data = try? Data(contentsOf: storageURL),
            let documents = try? decoder.decode([ReaderRecentDocument].self, from: data)
        else {
            return nil
        }

        return documents
    }
}
