import Foundation
import SwiftData
import Testing
@testable import NoteCore

@MainActor
@Suite struct NoteModelTests {
    let container: ModelContainer
    let context: ModelContext

    init() throws {
        container = try NoteStore.makeInMemoryContainer()
        context = container.mainContext
    }

    @Test func newNoteHasEmptyBodyAndCreatedAndEditedDates() {
        let now = Date(timeIntervalSince1970: 1_000)
        let note = Note(now: now)

        #expect(note.body == "")
        #expect(note.createdAt == now)
        #expect(note.lastEditedAt == now)
    }

    @Test func titleComesFromFirstHeading() {
        let note = Note(body: "intro line\n# Groceries\n# Later heading")

        #expect(note.title == "Groceries")
    }

    @Test func titleFallsBackToFirstLineWhenThereIsNoHeading() {
        let note = Note(body: "\n  Call the bank  \nsecond line")

        #expect(note.title == "Call the bank")
    }

    @Test func titleIsNewNoteWhenBodyIsEmpty() {
        #expect(Note(body: "").title == "New Note")
        #expect(Note(body: "  \n\n ").title == "New Note")
    }

    @Test func editingBodyUpdatesLastEditedDate() {
        let created = Date(timeIntervalSince1970: 1_000)
        let edited = Date(timeIntervalSince1970: 2_000)
        let note = Note(now: created)

        note.updateBody("hello", at: edited)

        #expect(note.body == "hello")
        #expect(note.createdAt == created)
        #expect(note.lastEditedAt == edited)
    }

    @Test func addingTagToNoteAddsNoteToTag() throws {
        let note = Note(body: "a")
        let tag = Tag(name: "work")
        context.insert(note)
        context.insert(tag)

        note.tags = [tag]
        try context.save()

        #expect(tag.notes?.contains(note) == true)
    }

    @Test func noteCanHaveManyTagsAndTagCanHaveManyNotes() throws {
        let first = Note(body: "first")
        let second = Note(body: "second")
        let work = Tag(name: "work")
        let ideas = Tag(name: "ideas")
        [first, second].forEach { context.insert($0) }
        [work, ideas].forEach { context.insert($0) }

        first.tags = [work, ideas]
        second.tags = [work]
        try context.save()

        #expect(Set(first.tags?.map(\.name) ?? []) == ["work", "ideas"])
        #expect(work.notes?.count == 2)
        #expect(ideas.notes?.count == 1)
    }

    @Test func everyAttributeIsOptionalOrHasDefaultAndNoneAreUnique() {
        let schema = Schema(NoteStore.models)

        for entity in schema.entities {
            for attribute in entity.attributes {
                #expect(!attribute.isUnique, "\(entity.name).\(attribute.name) is unique")
                #expect(attribute.isOptional || attribute.defaultValue != nil,
                        "\(entity.name).\(attribute.name) needs a default")
            }
        }
    }

    @Test func everyRelationshipIsOptionalWithAnInverse() {
        let schema = Schema(NoteStore.models)

        for entity in schema.entities {
            for relationship in entity.relationships {
                #expect(relationship.isOptional, "\(entity.name).\(relationship.name) must be optional")
                #expect(relationship.inverseKeyPath != nil || relationship.inverseName != nil,
                        "\(entity.name).\(relationship.name) needs an inverse")
            }
        }
    }

    @Test func inMemoryStoreDoesNotUseCloudKit() {
        let configuration = NoteStore.inMemoryConfiguration()

        #expect(configuration.isStoredInMemoryOnly)
        #expect(String(describing: configuration.cloudKitDatabase) == String(describing: ModelConfiguration.CloudKitDatabase.none))
    }
}
