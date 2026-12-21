import Foundation
import SwiftData
import NoteCore

@MainActor
public final class NotesListViewModel {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public static var newestFirst: FetchDescriptor<Note> {
        FetchDescriptor(sortBy: [SortDescriptor(\.lastEditedAt, order: .reverse)])
    }

    public func fetchNotes() throws -> [Note] {
        try context.fetch(Self.newestFirst)
    }

    public func delete(_ note: Note) {
        context.delete(note)
        try? context.save()
    }
}
