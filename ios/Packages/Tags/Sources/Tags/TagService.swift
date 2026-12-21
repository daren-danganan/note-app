import Foundation
import SwiftData
import NoteCore

public struct TagCount: Equatable, Hashable, Sendable {
    public let name: String
    public let noteCount: Int

    public init(name: String, noteCount: Int) {
        self.name = name
        self.noteCount = noteCount
    }
}

public struct TagService {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func add(_ name: String, to note: Note) throws {
        let normalized = TagName.normalized(name)
        guard !normalized.isEmpty else { return }
        if note.tags?.contains(where: { $0.name == normalized }) == true { return }
        let tag = try existingTag(named: normalized) ?? insertTag(named: normalized)
        note.tags = (note.tags ?? []) + [tag]
        try context.save()
    }

    public func remove(_ name: String, from note: Note) throws {
        let normalized = TagName.normalized(name)
        note.tags = note.tags?.filter { $0.name != normalized }
        try context.save()
        try removeUnusedTags()
    }

    public func syncHashtags(of note: Note) throws {
        for name in HashtagParser.tags(in: note.body) {
            try add(name, to: note)
        }
    }

    public func allTagsWithCounts() throws -> [TagCount] {
        try context.fetch(FetchDescriptor<Tag>(sortBy: [SortDescriptor(\.name)]))
            .map { TagCount(name: $0.name, noteCount: $0.notes?.count ?? 0) }
            .filter { $0.noteCount > 0 }
    }

    public func notes(taggedWith name: String) throws -> [Note] {
        guard let tag = try existingTag(named: TagName.normalized(name)) else { return [] }
        return (tag.notes ?? []).sorted { $0.lastEditedAt > $1.lastEditedAt }
    }

    public func removeUnusedTags() throws {
        let unused = try context.fetch(FetchDescriptor<Tag>()).filter { ($0.notes ?? []).isEmpty }
        guard !unused.isEmpty else { return }
        unused.forEach(context.delete)
        try context.save()
    }

    private func existingTag(named name: String) throws -> Tag? {
        var descriptor = FetchDescriptor<Tag>(predicate: #Predicate { $0.name == name })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func insertTag(named name: String) -> Tag {
        let tag = Tag(name: name)
        context.insert(tag)
        return tag
    }
}
