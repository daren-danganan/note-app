import Foundation
import Observation
import SwiftData
import NoteCore

@MainActor
@Observable
public final class NoteEditorViewModel {
    public private(set) var openNote: Note?
    public var wantsKeyboardFocus = false

    private let context: ModelContext
    private let clock: () -> Date

    public init(context: ModelContext, clock: @escaping () -> Date = { .now }) {
        self.context = context
        self.clock = clock
    }

    public func createNewNote() {
        let note = Note(now: clock())
        context.insert(note)
        openNote = note
        wantsKeyboardFocus = true
    }

    public func open(_ note: Note) {
        openNote = note
        wantsKeyboardFocus = false
    }

    public func bodyChanged(to body: String) {
        guard let note = openNote, note.body != body else { return }
        note.updateBody(body, at: clock())
        save()
    }

    public func closeNote() {
        guard let note = openNote else { return }
        if note.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            context.delete(note)
        }
        save()
        openNote = nil
        wantsKeyboardFocus = false
    }

    private func save() {
        try? context.save()
    }
}
