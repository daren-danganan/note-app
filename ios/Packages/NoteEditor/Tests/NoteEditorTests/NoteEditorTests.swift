import Foundation
import SwiftData
import Testing
import NoteCore
@testable import NoteEditor

@MainActor
@Suite struct NoteEditorTests {
    let container: ModelContainer
    let context: ModelContext

    init() throws {
        container = try NoteStore.makeInMemoryContainer()
        context = container.mainContext
    }

    private func savedNotes() throws -> [Note] {
        try ModelContext(container).fetch(FetchDescriptor<Note>())
    }

    @Test func tappingNewNoteCreatesNoteAndOpensIt() throws {
        let editor = NoteEditorViewModel(context: context)

        editor.createNewNote()

        let opened = try #require(editor.openNote)
        #expect(try context.fetch(FetchDescriptor<Note>()).map(\.persistentModelID) == [opened.persistentModelID])
    }

    @Test func newNoteEditorRequestsKeyboardFocus() {
        let editor = NoteEditorViewModel(context: context)

        editor.createNewNote()

        #expect(editor.wantsKeyboardFocus)
    }

    @Test func typingSavesTheNoteWithoutASaveAction() throws {
        let editor = NoteEditorViewModel(context: context)
        editor.createNewNote()

        editor.bodyChanged(to: "# Groceries\nmilk")

        #expect(try savedNotes().map(\.body) == ["# Groceries\nmilk"])
    }

    @Test func leavingAnEmptyNoteDeletesIt() throws {
        let editor = NoteEditorViewModel(context: context)
        editor.createNewNote()

        editor.closeNote()

        #expect(editor.openNote == nil)
        #expect(try savedNotes().isEmpty)
    }

    @Test func leavingANoteWithOnlyWhitespaceDeletesIt() throws {
        let editor = NoteEditorViewModel(context: context)
        editor.createNewNote()
        editor.bodyChanged(to: "  \n\t ")

        editor.closeNote()

        #expect(try savedNotes().isEmpty)
    }

    @Test func leavingANoteWithTextKeepsIt() throws {
        let editor = NoteEditorViewModel(context: context)
        editor.createNewNote()
        editor.bodyChanged(to: "keep me")

        editor.closeNote()

        #expect(try savedNotes().map(\.body) == ["keep me"])
    }
}
