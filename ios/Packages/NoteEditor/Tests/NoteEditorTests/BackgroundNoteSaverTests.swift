import Foundation
import SwiftData
import Testing
import NoteCore
@testable import NoteEditor

@MainActor
@Suite struct BackgroundNoteSaverTests {
    let container: ModelContainer

    init() throws {
        container = try NoteStore.makeInMemoryContainer()
    }

    private func insertSavedNote() throws -> PersistentIdentifier {
        let note = Note(now: Date(timeIntervalSince1970: 0))
        container.mainContext.insert(note)
        try container.mainContext.save()
        return note.persistentModelID
    }

    @Test func savingWritesBodyAndEditedDate() async throws {
        let id = try insertSavedNote()
        let saver = BackgroundNoteSaver(modelContainer: container)
        let edited = Date(timeIntervalSince1970: 500)

        try await saver.save(id, body: "saved in background", editedAt: edited)

        let stored = try #require(try ModelContext(container).fetch(FetchDescriptor<Note>()).first)
        #expect(stored.body == "saved in background")
        #expect(stored.lastEditedAt == edited)
    }

    @Test func savingRunsOffTheMainThread() async throws {
        let id = try insertSavedNote()
        let saver = BackgroundNoteSaver(modelContainer: container)

        try await saver.save(id, body: "x", editedAt: .now)

        #expect(await saver.lastSaveRanOnMainThread == false)
    }

    @Test func savingRunsTheAfterSaveHookWithTheSavedNote() async throws {
        let id = try insertSavedNote()
        let seen = SeenBodies()
        let saver = BackgroundNoteSaver(modelContainer: container) { note, _ in
            seen.append(note.body)
        }

        try await saver.save(id, body: "hooked #tag", editedAt: .now)

        #expect(seen.values == ["hooked #tag"])
    }
}

final class SeenBodies: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [String] = []

    func append(_ value: String) {
        lock.withLock { stored.append(value) }
    }

    var values: [String] {
        lock.withLock { stored }
    }
}
