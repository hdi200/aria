//
//  LibrarySetlistFolder.swift
//  MuseReaderiOS
//
//

import Foundation

struct LibrarySetlistFolder: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var name: String
    var scoreKeys: [String]
    /// The View-mode key each tune opens in within this setlist (core key, as
    /// `ScoreReaderRememberedState.viewTransposeKey`), keyed by the same string
    /// as in `scoreKeys`. Missing = the score's library key. Only on screen and
    /// in setlist shares: the score file is never changed. Optional so setlists
    /// saved before this field (IOS-078) load unchanged.
    var viewKeys: [String: Int]?

    init(id: UUID = UUID(), name: String, scoreKeys: [String] = [], viewKeys: [String: Int]? = nil) {
        self.id = id
        self.name = name
        self.scoreKeys = scoreKeys
        self.viewKeys = viewKeys
    }
}

extension LibrarySetlistFolder {
    /// The stored entry that names this score, accepting the same legacy
    /// aliases as `orderedScores(from:)`.
    func scoreKey(for score: ReaderRecentDocument) -> String? {
        let aliases = [score.setlistKey, score.fileReference, score.libraryRelativePath].compactMap { $0 }
        return scoreKeys.first { aliases.contains($0) }
    }

    func viewKey(for score: ReaderRecentDocument) -> Int? {
        guard let key = scoreKey(for: score) else {
            return nil
        }
        return viewKeys?[key]
    }

    /// Sets or (with nil) clears the tune's setlist key. Returns whether it changed.
    @discardableResult
    mutating func setViewKey(_ viewKey: Int?, for score: ReaderRecentDocument) -> Bool {
        guard let key = scoreKey(for: score), viewKeys?[key] != viewKey else {
            return false
        }
        var keys = viewKeys ?? [:]
        keys[key] = viewKey
        viewKeys = keys.isEmpty ? nil : keys
        return true
    }

    /// Drops keys whose entry left `scoreKeys`.
    mutating func pruneViewKeys() {
        guard let viewKeys else {
            return
        }
        let entries = Set(scoreKeys)
        let kept = viewKeys.filter { entries.contains($0.key) }
        self.viewKeys = kept.isEmpty ? nil : kept
    }

    @discardableResult
    mutating func appendScoreKeyIfNeeded(_ scoreKey: String) -> Bool {
        guard !scoreKeys.contains(scoreKey) else {
            return false
        }
        scoreKeys.append(scoreKey)
        return true
    }

    /// Resolves the persisted keys without letting the recent-items order change
    /// the performance order of a setlist. Legacy aliases are intentionally
    /// accepted so existing setlists survive document normalization/replacement.
    func orderedScores(from libraryScores: [ReaderRecentDocument]) -> [ReaderRecentDocument] {
        var scoresByKey: [String: ReaderRecentDocument] = [:]
        for score in libraryScores {
            scoresByKey[score.setlistKey] = score
            scoresByKey[score.fileReference] = score
            if let libraryRelativePath = score.libraryRelativePath {
                scoresByKey[libraryRelativePath] = score
            }
        }

        var includedScoreIDs: Set<ReaderRecentDocument.ID> = []
        return scoreKeys.compactMap { key in
            guard let score = scoresByKey[key], includedScoreIDs.insert(score.id).inserted else {
                return nil
            }
            return score
        }
    }

    @discardableResult
    mutating func reorderScores(
        using orderedScoreIDs: [ReaderRecentDocument.ID],
        from libraryScores: [ReaderRecentDocument]
    ) -> Bool {
        let currentScores = orderedScores(from: libraryScores)
        guard orderedScoreIDs.count == currentScores.count,
              Set(orderedScoreIDs) == Set(currentScores.map(\.id))
        else {
            return false
        }

        let scoresByID = Dictionary(uniqueKeysWithValues: currentScores.map { ($0.id, $0) })
        // Entries move to each score's current key; their setlist keys go with them.
        let keptViewKeys = currentScores.compactMap { score in
            viewKey(for: score).map { (score.setlistKey, $0) }
        }
        scoreKeys = orderedScoreIDs.compactMap { scoresByID[$0]?.setlistKey }
        viewKeys = keptViewKeys.isEmpty ? nil : Dictionary(keptViewKeys, uniquingKeysWith: { first, _ in first })
        return true
    }
}
