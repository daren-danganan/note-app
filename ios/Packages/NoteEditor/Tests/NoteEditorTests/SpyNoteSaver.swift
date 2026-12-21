import Foundation
import SwiftData
@testable import NoteEditor

actor SpyNoteSaver: NoteSaving {
    private let wrapped: any NoteSaving
    private(set) var savedBodies: [String] = []

    init(wrapping wrapped: any NoteSaving) {
        self.wrapped = wrapped
    }

    func save(_ id: PersistentIdentifier, body: String, editedAt: Date) async throws {
        savedBodies.append(body)
        try await wrapped.save(id, body: body, editedAt: editedAt)
    }
}
