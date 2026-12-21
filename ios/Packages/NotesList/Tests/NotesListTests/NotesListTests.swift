import Foundation
import SwiftData
import Testing
import NoteCore
@testable import NotesList

@MainActor
@Suite struct NotesListTests {
    let container: ModelContainer
    let context: ModelContext

    init() throws {
        container = try NoteStore.makeInMemoryContainer()
        context = container.mainContext
    }

    @discardableResult
    private func insert(_ body: String, editedAt seconds: TimeInterval) -> Note {
        let note = Note(body: body, now: Date(timeIntervalSince1970: seconds))
        context.insert(note)
        return note
    }

    @Test func notesAreSortedByLastEditedNewestFirst() throws {
        insert("old", editedAt: 100)
        insert("newest", editedAt: 300)
        insert("middle", editedAt: 200)
        let list = NotesListViewModel(context: context)

        #expect(try list.fetchNotes().map(\.body) == ["newest", "middle", "old"])
    }

    @Test func rowShowsTitlePreviewAndLastEditedDate() {
        let note = insert("# Groceries\nmilk\neggs", editedAt: 1_000)

        let row = NoteRow(note: note)

        #expect(row.title == "Groceries")
        #expect(row.preview == "milk eggs")
        #expect(row.lastEditedAt == Date(timeIntervalSince1970: 1_000))
    }

    @Test func previewSkipsTheTitleLineAndIsCutToOneHundredCharacters() {
        let long = String(repeating: "word ", count: 40)
        let note = insert("Shopping\n\n- [ ] \(long)", editedAt: 0)

        let preview = NoteRow(note: note).preview

        #expect(!preview.contains("Shopping"))
        #expect(!preview.hasPrefix("-"))
        #expect(preview.count <= 100)
        #expect(preview.hasPrefix("word word"))
    }

    @Test func swipeToDeleteRemovesTheNote() throws {
        let keep = insert("keep", editedAt: 1)
        let remove = insert("remove", editedAt: 2)
        let list = NotesListViewModel(context: context)

        list.delete(remove)

        let fresh = try ModelContext(container).fetch(FetchDescriptor<Note>())
        #expect(fresh.map(\.persistentModelID) == [keep.persistentModelID])
    }

    @Test func editingANoteMovesItToTheTop() throws {
        let first = insert("first", editedAt: 100)
        insert("second", editedAt: 200)
        let list = NotesListViewModel(context: context)

        first.updateBody("first, edited", at: Date(timeIntervalSince1970: 300))

        #expect(try list.fetchNotes().first?.body == "first, edited")
    }
}
