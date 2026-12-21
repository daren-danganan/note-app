import Foundation
import SwiftData
import Testing
import NoteCore
@testable import Tags

@MainActor
@Suite struct TagTests {
    let container: ModelContainer
    let context: ModelContext
    let service: TagService

    init() throws {
        container = try NoteStore.makeInMemoryContainer()
        context = container.mainContext
        service = TagService(context: context)
    }

    private func insert(_ body: String, editedAt seconds: TimeInterval = 0) -> Note {
        let note = Note(body: body, now: Date(timeIntervalSince1970: seconds))
        context.insert(note)
        return note
    }

    private func allTagNames() throws -> [String] {
        try context.fetch(FetchDescriptor<NoteCore.Tag>(sortBy: [SortDescriptor(\.name)])).map(\.name)
    }

    @Test func addingATagLinksNoteAndTag() throws {
        let note = insert("a")

        try service.add("work", to: note)

        #expect(note.tags?.map(\.name) == ["work"])
        #expect(try context.fetch(FetchDescriptor<NoteCore.Tag>()).first?.notes?.count == 1)
    }

    @Test func removingATagUnlinksIt() throws {
        let note = insert("a")
        try service.add("work", to: note)
        try service.add("ideas", to: note)

        try service.remove("work", from: note)

        #expect(note.tags?.map(\.name) == ["ideas"])
    }

    @Test func tagNamesAreStoredLowercaseAndTrimmed() throws {
        let note = insert("a")

        try service.add("  #Work Stuff  ", to: note)

        #expect(try allTagNames() == ["work stuff"])
    }

    @Test func sameTagInDifferentCaseIsOneTag() throws {
        let first = insert("a")
        let second = insert("b")

        try service.add("Work", to: first)
        try service.add("WORK", to: second)
        try service.add("work", to: first)

        #expect(try allTagNames() == ["work"])
        #expect(first.tags?.count == 1)
    }

    @Test func tagBrowserListsEveryTagWithItsNoteCount() throws {
        let first = insert("a")
        let second = insert("b")
        try service.add("work", to: first)
        try service.add("work", to: second)
        try service.add("ideas", to: second)

        let counts = try service.allTagsWithCounts()

        #expect(counts == [TagCount(name: "ideas", noteCount: 1), TagCount(name: "work", noteCount: 2)])
    }

    @Test func tappingATagShowsEveryNoteThatHasIt() throws {
        let older = insert("older", editedAt: 1)
        let newer = insert("newer", editedAt: 2)
        _ = insert("untagged", editedAt: 3)
        try service.add("work", to: older)
        try service.add("work", to: newer)

        #expect(try service.notes(taggedWith: "Work").map(\.body) == ["newer", "older"])
    }

    @Test func tagThatNoNoteUsesIsRemoved() throws {
        let note = insert("a")
        try service.add("work", to: note)
        try service.add("ideas", to: note)

        try service.remove("work", from: note)

        #expect(try allTagNames() == ["ideas"])
    }

    @Test func savingANoteAddsItsHashtags() throws {
        let note = insert("Meeting notes #Work and #ideas")
        try service.add("manual", to: note)

        try service.syncHashtags(of: note)

        #expect(Set(note.tags?.map(\.name) ?? []) == ["work", "ideas", "manual"])
    }
}
