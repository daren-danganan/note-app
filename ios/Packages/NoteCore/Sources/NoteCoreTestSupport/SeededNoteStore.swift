import Foundation
import SwiftData
import NoteCore

@MainActor
public enum SeededNoteStore {
    public static let standardNoteCount = 10_000

    public static func make(noteCount: Int = standardNoteCount) throws -> ModelContainer {
        let container = try NoteStore.makeInMemoryContainer()
        try seed(into: container.mainContext, noteCount: noteCount)
        return container
    }

    public static func seed(into context: ModelContext, noteCount: Int = standardNoteCount) throws {
        let tags = tagNames.map { Tag(name: $0) }
        tags.forEach { context.insert($0) }
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        for index in 0..<noteCount {
            let note = Note(body: body(for: index), now: start.addingTimeInterval(Double(index) * 60))
            note.tags = [tags[index % tags.count], tags[(index * 7) % tags.count]]
            context.insert(note)
        }
        try context.save()
    }

    static func body(for index: Int) -> String {
        let topic = topics[index % topics.count]
        let paragraph = paragraphs[index % paragraphs.count]
        return """
        # \(topic) \(index)
        \(paragraph)

        - [ ] Follow up on \(topic.lowercased())
        - [x] Draft outline
        **Next:** review with the team on day \(index % 28 + 1).
        """
    }

    static let tagNames = ["work", "ideas", "personal", "travel", "reading", "café", "meetings", "health"]

    static let topics = [
        "Weekly planning", "Grocery list", "Book notes", "Trip to Lisbon", "Project kickoff",
        "Recipe ideas", "Workout log", "Café visits", "Gift ideas", "Bug triage"
    ]

    static let paragraphs = [
        "Captured a few thoughts after the morning meeting about priorities for the quarter and what to drop.",
        "Things to remember: renew the passport, book the dentist, call the bank about the card.",
        "Key idea from chapter three: small habits compound, so make the next step obvious and easy.",
        "Draft agenda with timings, owners and open questions that still need an answer before Friday.",
        "Résumé tweaks, naïve first pass at the cover letter, and a list of companies worth a look."
    ]
}
