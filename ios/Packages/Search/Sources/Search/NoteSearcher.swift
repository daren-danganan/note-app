import Foundation
import SwiftData
import NoteCore

public struct SearchResult: Identifiable, Sendable {
    public let id: PersistentIdentifier
    public let title: String
    public let snippet: String
    public let titleHighlights: [Range<String.Index>]
    public let snippetHighlights: [Range<String.Index>]
    public let lastEditedAt: Date
}

public struct NoteSearcher: Sendable {
    public static let defaultLimit = 100
    static let snippetLength = 120
    static let snippetLeadIn = 30

    private let index: SearchIndex

    public init(index: SearchIndex) {
        self.index = index
    }

    public func results(for query: SearchQuery, limit: Int = defaultLimit) -> [SearchResult] {
        guard !query.isEmpty else { return [] }
        let terms = query.terms
        let foldedTerms = terms.map(FoldedTerm.init)
        var titleMatches: [Int] = []
        var bodyMatches: [Int] = []
        for (position, entry) in index.entries.enumerated() {
            guard query.tags.isSubset(of: entry.tags) else { continue }
            var titleMatched = false
            var allTermsMatch = true
            for term in foldedTerms {
                let inTitle = entry.foldedTitle.contains(term)
                guard inTitle || entry.foldedBody.contains(term) || entry.foldedTags.contains(where: { $0.contains(term) }) else {
                    allTermsMatch = false
                    break
                }
                titleMatched = titleMatched || inTitle
            }
            guard allTermsMatch else { continue }
            if titleMatched {
                titleMatches.append(position)
            } else {
                bodyMatches.append(position)
            }
        }
        return (titleMatches + bodyMatches)
            .prefix(limit)
            .map { result(for: index.entries[$0], terms: terms) }
    }

    private func result(for entry: SearchIndex.Entry, terms: [String]) -> SearchResult {
        let snippet = Self.snippet(of: entry.body, around: terms)
        return SearchResult(
            id: entry.id,
            title: entry.title,
            snippet: snippet,
            titleHighlights: SearchFolding.ranges(of: terms, in: entry.title),
            snippetHighlights: SearchFolding.ranges(of: terms, in: snippet),
            lastEditedAt: entry.lastEditedAt
        )
    }

    static func snippet(of body: String, around terms: [String]) -> String {
        let source = NotePreview.bodyText(from: body)
        guard let first = SearchFolding.ranges(of: terms, in: source).first else {
            return String(source.prefix(snippetLength))
        }
        let start = source.index(first.lowerBound, offsetBy: -snippetLeadIn, limitedBy: source.startIndex) ?? source.startIndex
        let end = source.index(start, offsetBy: snippetLength, limitedBy: source.endIndex) ?? source.endIndex
        let prefix = start > source.startIndex ? "…" : ""
        return prefix + String(source[start..<end])
    }
}
