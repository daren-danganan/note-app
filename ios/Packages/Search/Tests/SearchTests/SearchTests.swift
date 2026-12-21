import Foundation
import SwiftData
import Testing
import NoteCore
@testable import Search

@MainActor
@Suite struct SearchTests {
    let container: ModelContainer
    let context: ModelContext

    init() throws {
        container = try NoteStore.makeInMemoryContainer()
        context = container.mainContext
    }

    @discardableResult
    private func insert(_ body: String, editedAt seconds: TimeInterval = 0, tags: [String] = []) -> Note {
        let note = Note(body: body, now: Date(timeIntervalSince1970: seconds))
        context.insert(note)
        note.tags = tags.map { name in
            let existing = try? context.fetch(FetchDescriptor<NoteCore.Tag>(predicate: #Predicate { $0.name == name })).first
            if let existing { return existing }
            let tag = NoteCore.Tag(name: name)
            context.insert(tag)
            return tag
        }
        return note
    }

    private func titles(_ query: SearchQuery) throws -> [String] {
        let searcher = try NoteSearcher(index: SearchIndex(context: context))
        return searcher.results(for: query).map(\.title)
    }

    @Test func searchMatchesTitles() throws {
        insert("# Groceries\nmilk")
        insert("# Travel\nbook flights")

        #expect(try titles(SearchQuery(text: "groc")) == ["Groceries"])
    }

    @Test func searchMatchesBodyText() throws {
        insert("# Groceries\nmilk and eggs")
        insert("# Travel\nbook flights")

        #expect(try titles(SearchQuery(text: "flights")) == ["Travel"])
    }

    @Test func searchMatchesTags() throws {
        insert("# Standup", tags: ["work"])
        insert("# Groceries", tags: ["home"])

        #expect(try titles(SearchQuery(text: "work")) == ["Standup"])
    }

    @Test func matchingIgnoresCaseAndAccents() throws {
        insert("# Café visits\nThe CRÈME brûlée was great")

        #expect(try titles(SearchQuery(text: "cafe")) == ["Café visits"])
        #expect(try titles(SearchQuery(text: "creme BRULEE")) == ["Café visits"])
    }

    @Test func everyWordInTheQueryMustMatch() throws {
        insert("# Trip\nLisbon in May")
        insert("# Trip\nPorto in June")

        #expect(try titles(SearchQuery(text: "trip may")).count == 1)
    }

    @Test func resultsUpdateAsYouType() throws {
        insert("# Groceries")
        insert("# Gross receipts")
        let search = SearchViewModel()
        search.rebuildIndex(context: context)

        search.text = "gro"
        #expect(search.results.count == 2)

        search.text = "groc"
        #expect(search.results.map(\.title) == ["Groceries"])
    }

    @Test func matchingTextIsHighlightedInTitleAndSnippet() throws {
        insert("# Groceries\nRemember the cafe on the corner")
        let searcher = try NoteSearcher(index: SearchIndex(context: context))

        let titleResult = try #require(searcher.results(for: SearchQuery(text: "groc")).first)
        #expect(titleResult.titleHighlights.map { String(titleResult.title[$0]) } == ["Groc"])

        let bodyResult = try #require(searcher.results(for: SearchQuery(text: "CAFÉ")).first)
        #expect(bodyResult.snippetHighlights.map { String(bodyResult.snippet[$0]) } == ["cafe"])
    }

    @Test func tagFiltersNarrowToNotesWithAllChosenTags() throws {
        insert("# Both", tags: ["work", "ideas"])
        insert("# Work only", tags: ["work"])
        insert("# Neither")

        #expect(try titles(SearchQuery(text: "", tags: ["work", "ideas"])) == ["Both"])
    }

    @Test func textSearchAndTagFiltersWorkTogether() throws {
        insert("# Plan A\nlaunch", tags: ["work"])
        insert("# Plan B\nlaunch", tags: ["home"])
        insert("# Plan C\nretro", tags: ["work"])

        #expect(try titles(SearchQuery(text: "launch", tags: ["work"])) == ["Plan A"])
    }

    @Test func titleMatchesRankAboveBodyOnlyMatchesThenByLastEdited() throws {
        insert("# Notes\nabout the budget", editedAt: 300)
        insert("# Budget old", editedAt: 100)
        insert("# Budget new", editedAt: 200)
        insert("# Misc\nbudget again", editedAt: 400)

        #expect(try titles(SearchQuery(text: "budget")) == ["Budget new", "Budget old", "Misc", "Notes"])
    }
}
