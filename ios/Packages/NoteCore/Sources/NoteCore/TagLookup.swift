import Foundation
import SwiftData

public enum TagName {
    public static func normalized(_ name: String) -> String {
        var trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasPrefix("#") {
            trimmed.removeFirst()
        }
        return trimmed.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

public enum TagLookup {
    public static func existing(named name: String, in context: ModelContext) throws -> Tag? {
        let normalized = TagName.normalized(name)
        var descriptor = FetchDescriptor<Tag>(predicate: #Predicate { $0.name == normalized })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    public static func findOrInsert(named name: String, in context: ModelContext) throws -> Tag {
        if let tag = try existing(named: name, in: context) {
            return tag
        }
        let tag = Tag(name: TagName.normalized(name))
        context.insert(tag)
        return tag
    }
}
