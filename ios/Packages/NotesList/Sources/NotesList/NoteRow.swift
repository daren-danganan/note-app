import Foundation
import NoteCore

public struct NoteRow: Equatable {
    public let title: String
    public let preview: String
    public let lastEditedAt: Date

    public init(note: Note) {
        title = note.title
        preview = NotePreview.from(body: note.body)
        lastEditedAt = note.lastEditedAt
    }
}
