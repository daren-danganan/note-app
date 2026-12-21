import Foundation
import SwiftData

@Model
public final class Note {
    public var body: String = ""
    public var createdAt: Date = Date.distantPast
    public var lastEditedAt: Date = Date.distantPast
    @Relationship(inverse: \Tag.notes) public var tags: [Tag]? = []

    public init(body: String = "", now: Date = .now) {
        self.body = body
        self.createdAt = now
        self.lastEditedAt = now
    }

    public var title: String {
        NoteTitle.from(body: body)
    }

    public func updateBody(_ newBody: String, at date: Date = .now) {
        body = newBody
        lastEditedAt = date
    }
}
