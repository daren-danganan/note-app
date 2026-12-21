import Foundation
import SwiftData
import Testing
import NoteCore
@testable import NoteEditor

@MainActor
@Suite struct NoteEditorTests {
    let container: ModelContainer
    let context: ModelContext

    let scheduler = FakeSaveScheduler()

    init() throws {
        container = try NoteStore.makeInMemoryContainer()
        context = container.mainContext
    }

    private func makeEditor() -> NoteEditorViewModel {
        NoteEditorViewModel(context: context, saveScheduler: scheduler)
    }

    private func savedNotes() throws -> [Note] {
        try ModelContext(container).fetch(FetchDescriptor<Note>())
    }

    @Test func tappingNewNoteCreatesNoteAndOpensIt() throws {
        let editor = makeEditor()

        editor.createNewNote()

        let opened = try #require(editor.openNote)
        #expect(try context.fetch(FetchDescriptor<Note>()).map(\.persistentModelID) == [opened.persistentModelID])
    }

    @Test func newNoteEditorRequestsKeyboardFocus() {
        let editor = makeEditor()

        editor.createNewNote()

        #expect(editor.wantsKeyboardFocus)
    }

    @Test func typingSavesTheNoteWithoutASaveAction() throws {
        let editor = makeEditor()
        editor.createNewNote()

        editor.bodyChanged(to: "# Groceries\nmilk")
        scheduler.advance(by: .seconds(1))

        #expect(try savedNotes().map(\.body) == ["# Groceries\nmilk"])
    }

    @Test func autosaveWaitsForOneSecondWithoutTyping() {
        #expect(NoteEditorViewModel.autosaveDelay == .seconds(1))
    }

    @Test func typingDoesNotSaveBeforeOneSecondPause() throws {
        let editor = makeEditor()
        editor.createNewNote()

        editor.bodyChanged(to: "draft")
        scheduler.advance(by: .milliseconds(999))

        #expect(try savedNotes().isEmpty)
    }

    @Test func eachKeystrokeRestartsTheOneSecondWait() throws {
        let editor = makeEditor()
        editor.createNewNote()

        editor.bodyChanged(to: "a")
        scheduler.advance(by: .milliseconds(600))
        editor.bodyChanged(to: "ab")
        scheduler.advance(by: .milliseconds(600))
        #expect(try savedNotes().isEmpty)

        scheduler.advance(by: .milliseconds(400))
        #expect(try savedNotes().map(\.body) == ["ab"])
        #expect(scheduler.firedCount == 1)
    }

    @Test func flushingWritesPendingTextImmediately() throws {
        let editor = makeEditor()
        editor.createNewNote()
        editor.bodyChanged(to: "before backgrounding")

        editor.flushPendingSave()

        #expect(try savedNotes().map(\.body) == ["before backgrounding"])
        #expect(scheduler.pendingCount == 0)
    }

    @Test func leavingAnEmptyNoteDeletesIt() throws {
        let editor = makeEditor()
        editor.createNewNote()

        editor.closeNote()

        #expect(editor.openNote == nil)
        #expect(try savedNotes().isEmpty)
    }

    @Test func leavingANoteWithOnlyWhitespaceDeletesIt() throws {
        let editor = makeEditor()
        editor.createNewNote()
        editor.bodyChanged(to: "  \n\t ")

        editor.closeNote()

        #expect(try savedNotes().isEmpty)
    }

    @Test func leavingANoteWithTextKeepsIt() throws {
        let editor = makeEditor()
        editor.createNewNote()
        editor.bodyChanged(to: "keep me")

        editor.closeNote()

        #expect(try savedNotes().map(\.body) == ["keep me"])
    }
}
