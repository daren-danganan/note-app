import Foundation
import Observation
import SwiftData
import NoteCore

@MainActor
@Observable
public final class NoteEditorViewModel {
    public static let autosaveDelay: Duration = .seconds(1)

    public private(set) var openNote: Note?
    public private(set) var text = ""
    public private(set) var selection = NSRange(location: 0, length: 0)
    public private(set) var programmaticEditCount = 0
    public var wantsKeyboardFocus = false

    public var title: String {
        NoteTitle.from(body: text)
    }

    private let context: ModelContext
    private let saver: any NoteSaving
    private let saveScheduler: any SaveScheduling
    private let clock: () -> Date
    private var pendingSave: SaveCancellation?
    private var pendingWrite: Task<Void, Never>?
    private var lastEditedAt: Date?

    public init(
        context: ModelContext,
        saver: any NoteSaving,
        saveScheduler: any SaveScheduling = TaskSaveScheduler(),
        clock: @escaping () -> Date = { .now }
    ) {
        self.context = context
        self.saver = saver
        self.saveScheduler = saveScheduler
        self.clock = clock
    }

    public func createNewNote() {
        let note = Note(now: clock())
        context.insert(note)
        try? context.save()
        openNote = note
        text = ""
        selection = NSRange(location: 0, length: 0)
        wantsKeyboardFocus = true
    }

    public func open(_ note: Note) {
        openNote = note
        text = latestBody(of: note)
        selection = NSRange(location: (text as NSString).length, length: 0)
        wantsKeyboardFocus = false
    }

    public func bodyChanged(to body: String) {
        guard openNote != nil, text != body else { return }
        text = body
        lastEditedAt = clock()
        scheduleSave()
    }

    public func selectionChanged(to range: NSRange) {
        selection = range
    }

    public func apply(_ transform: (TextEditState) -> TextEditState) {
        let result = transform(TextEditState(text: text, selection: selection))
        bodyChanged(to: result.text)
        selection = result.selection
        programmaticEditCount += 1
    }

    public func flushPendingSave() async {
        if pendingSave != nil {
            startWrite()
        }
        await waitForPendingWrites()
    }

    public func waitForPendingWrites() async {
        await pendingWrite?.value
    }

    public func closeNote() async {
        guard let note = openNote else { return }
        openNote = nil
        wantsKeyboardFocus = false
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            cancelScheduledSave()
            await waitForPendingWrites()
            context.delete(note)
            try? context.save()
        } else {
            if pendingSave != nil {
                startWrite(for: note)
            }
            await waitForPendingWrites()
        }
    }

    private func scheduleSave() {
        cancelScheduledSave()
        pendingSave = saveScheduler.schedule(after: Self.autosaveDelay) { [weak self] in
            self?.startWrite()
        }
    }

    private func cancelScheduledSave() {
        pendingSave?.cancel()
        pendingSave = nil
    }

    private func startWrite(for note: Note? = nil) {
        cancelScheduledSave()
        guard let target = note ?? openNote else { return }
        let id = target.persistentModelID
        let body = text
        let editedAt = lastEditedAt ?? clock()
        let previous = pendingWrite
        let saver = saver
        pendingWrite = Task {
            await previous?.value
            try? await saver.save(id, body: body, editedAt: editedAt)
        }
    }

    private func latestBody(of note: Note) -> String {
        let fresh = ModelContext(context.container)
        return (fresh.model(for: note.persistentModelID) as? Note)?.body ?? note.body
    }
}
