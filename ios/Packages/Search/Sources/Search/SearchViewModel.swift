import Foundation
import Observation
import SwiftData
import NoteCore

@MainActor
@Observable
public final class SearchViewModel {
    public var text = "" {
        didSet { refresh() }
    }

    public var selectedTags: Set<String> = [] {
        didSet { refresh() }
    }

    public private(set) var results: [SearchResult] = []

    public var isActive: Bool {
        !SearchQuery(text: text, tags: selectedTags).isEmpty
    }

    private var searcher: NoteSearcher?

    public init() {}

    public func rebuildIndex(context: ModelContext) {
        searcher = (try? SearchIndex(context: context)).map(NoteSearcher.init)
        refresh()
    }

    public func toggle(tag: String) {
        if selectedTags.contains(tag) {
            selectedTags.remove(tag)
        } else {
            selectedTags.insert(tag)
        }
    }

    private func refresh() {
        results = searcher?.results(for: SearchQuery(text: text, tags: selectedTags)) ?? []
    }
}
