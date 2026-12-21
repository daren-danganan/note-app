import Foundation
import SwiftData
import NoteCore

public protocol NoteSaving: Sendable {
    func save(_ id: PersistentIdentifier, body: String, editedAt: Date) async throws
}

public actor BackgroundNoteSaver: NoteSaving {
    public typealias AfterSave = @Sendable (Note, ModelContext) throws -> Void

    private let modelContainer: ModelContainer
    private let afterSave: AfterSave?
    private var context: ModelContext?
    private(set) var lastSaveRanOnMainThread: Bool?

    public init(modelContainer: ModelContainer, afterSave: AfterSave? = nil) {
        self.modelContainer = modelContainer
        self.afterSave = afterSave
    }

    public func save(_ id: PersistentIdentifier, body: String, editedAt: Date) async throws {
        lastSaveRanOnMainThread = Self.isMainThread()
        let context = backgroundContext()
        guard let note = context.model(for: id) as? Note else { return }
        note.updateBody(body, at: editedAt)
        try context.save()
        try afterSave?(note, context)
    }

    private func backgroundContext() -> ModelContext {
        if let context { return context }
        let created = ModelContext(modelContainer)
        created.autosaveEnabled = false
        context = created
        return created
    }

    private nonisolated static func isMainThread() -> Bool {
        Thread.isMainThread
    }
}
