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
    let saver: SpyNoteSaver

    init() throws {
        container = try NoteStore.makeInMemoryContainer()
        context = container.mainContext
        saver = SpyNoteSaver(wrapping: BackgroundNoteSaver(modelContainer: container))
    }

    private func makeEditor() -> NoteEditorViewModel {
        NoteEditorViewModel(context: context, saver: saver, saveScheduler: scheduler)
    }

    private func savedBodies() throws -> [String] {
        try ModelContext(container).fetch(FetchDescriptor<Note>()).map(\.body)
    }

    private func type(_ text: String, into editor: NoteEditorViewModel) async {
        editor.bodyChanged(to: text)
        scheduler.advance(by: NoteEditorViewModel.autosaveDelay)
        await editor.waitForPendingWrites()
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

    @Test func typingSavesTheNoteWithoutASaveAction() async throws {
        let editor = makeEditor()
        editor.createNewNote()

        await type("# Groceries\nmilk", into: editor)

        #expect(try savedBodies() == ["# Groceries\nmilk"])
    }

    @Test func autosaveWaitsForOneSecondWithoutTyping() {
        #expect(NoteEditorViewModel.autosaveDelay == .seconds(1))
    }

    @Test func typingDoesNotSaveBeforeOneSecondPause() async throws {
        let editor = makeEditor()
        editor.createNewNote()

        editor.bodyChanged(to: "draft")
        scheduler.advance(by: .milliseconds(999))
        await editor.waitForPendingWrites()

        #expect(try savedBodies() == [""])
    }

    @Test func eachKeystrokeRestartsTheOneSecondWait() async throws {
        let editor = makeEditor()
        editor.createNewNote()

        editor.bodyChanged(to: "a")
        scheduler.advance(by: .milliseconds(600))
        editor.bodyChanged(to: "ab")
        scheduler.advance(by: .milliseconds(600))
        await editor.waitForPendingWrites()
        #expect(try savedBodies() == [""])

        scheduler.advance(by: .milliseconds(400))
        await editor.waitForPendingWrites()
        #expect(try savedBodies() == ["ab"])
        #expect(await saver.savedBodies == ["ab"])
    }

    @Test func flushingWritesPendingTextImmediately() async throws {
        let editor = makeEditor()
        editor.createNewNote()
        editor.bodyChanged(to: "before backgrounding")

        await editor.flushPendingSave()

        #expect(try savedBodies() == ["before backgrounding"])
        #expect(scheduler.pendingCount == 0)
    }

    @Test func typingNeverSavesOnTheMainContext() async {
        let editor = makeEditor()
        editor.createNewNote()

        await type("typed fast", into: editor)

        #expect(!context.hasChanges)
        #expect(await saver.savedBodies == ["typed fast"])
    }

    @Test func reopeningANoteShowsTheLastSavedText() async throws {
        let editor = makeEditor()
        editor.createNewNote()
        let note = try #require(editor.openNote)
        await type("# Plan\nstep one", into: editor)
        await editor.closeNote()

        editor.open(note)

        #expect(editor.text == "# Plan\nstep one")
        #expect(editor.title == "Plan")
    }

    @Test func leavingAnEmptyNoteDeletesIt() async throws {
        let editor = makeEditor()
        editor.createNewNote()

        await editor.closeNote()

        #expect(editor.openNote == nil)
        #expect(try savedBodies().isEmpty)
    }

    @Test func leavingANoteWithOnlyWhitespaceDeletesIt() async throws {
        let editor = makeEditor()
        editor.createNewNote()
        editor.bodyChanged(to: "  \n\t ")

        await editor.closeNote()

        #expect(try savedBodies().isEmpty)
    }

    @Test func leavingANoteWithTextKeepsIt() async throws {
        let editor = makeEditor()
        editor.createNewNote()
        editor.bodyChanged(to: "keep me")

        await editor.closeNote()

        #expect(try savedBodies() == ["keep me"])
    }

    @Test func applyingAnEditUpdatesTextAndSelectionAndSchedulesSave() async throws {
        let editor = makeEditor()
        editor.createNewNote()
        editor.bodyChanged(to: "hello")
        editor.selectionChanged(to: NSRange(location: 0, length: 5))

        editor.apply { state in
            TextEditState(text: "**\(state.text)**", selection: NSRange(location: 2, length: 5))
        }
        scheduler.advance(by: NoteEditorViewModel.autosaveDelay)
        await editor.waitForPendingWrites()

        #expect(editor.text == "**hello**")
        #expect(editor.selection == NSRange(location: 2, length: 5))
        #expect(try savedBodies() == ["**hello**"])
    }
}
