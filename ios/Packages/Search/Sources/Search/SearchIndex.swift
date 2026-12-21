import Foundation
import SwiftData
import NoteCore

public struct SearchIndex: Sendable {
    struct Entry: Sendable {
        let id: PersistentIdentifier
        let title: String
        let body: String
        let tags: Set<String>
        let lastEditedAt: Date
        let foldedTitle: FoldedText
        let foldedBody: FoldedText
        let foldedTags: [FoldedText]
    }

    let entries: [Entry]

    @MainActor
    public init(context: ModelContext) throws {
        let notes = try context.fetch(FetchDescriptor<Note>(sortBy: [SortDescriptor(\.lastEditedAt, order: .reverse)]))
        entries = notes.map { note in
            let title = note.title
            let tags = Set((note.tags ?? []).map(\.name))
            return Entry(
                id: note.persistentModelID,
                title: title,
                body: note.body,
                tags: tags,
                lastEditedAt: note.lastEditedAt,
                foldedTitle: FoldedText(title),
                foldedBody: FoldedText(note.body),
                foldedTags: tags.map(FoldedText.init)
            )
        }
    }

    public var count: Int { entries.count }
}
