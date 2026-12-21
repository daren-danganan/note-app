import Foundation
import Observation
import SwiftData
import NoteCore

@MainActor
@Observable
public final class NoteEditorViewModel {
    public static let autosaveDelay: Duration = .seconds(1)

    public private(set) var openNote: Note?
    public var wantsKeyboardFocus = false

    private let context: ModelContext
    private let clock: () -> Date
    private let saveScheduler: any SaveScheduling
    private var pendingSave: SaveCancellation?

    public init(
        context: ModelContext,
        saveScheduler: any SaveScheduling = TaskSaveScheduler(),
        clock: @escaping () -> Date = { .now }
    ) {
        self.context = context
        self.saveScheduler = saveScheduler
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
        scheduleSave()
    }

    public func flushPendingSave() {
        guard pendingSave != nil else { return }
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

    private func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = saveScheduler.schedule(after: Self.autosaveDelay) { [weak self] in
            self?.save()
        }
    }

    private func save() {
        pendingSave?.cancel()
        pendingSave = nil
        try? context.save()
    }
}
