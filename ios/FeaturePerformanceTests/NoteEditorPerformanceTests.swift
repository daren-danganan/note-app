import XCTest
import SwiftData
import NoteCore
import NoteEditor

@MainActor
final class NoteEditorPerformanceTests: XCTestCase {
    private func makeEditor() -> NoteEditorViewModel {
        let container = PerformanceFixture.tenThousandNotes
        return NoteEditorViewModel(context: container.mainContext, saver: BackgroundNoteSaver(modelContainer: container))
    }

    func testTypingAThousandKeystrokesWithTenThousandNotes() {
        let editor = makeEditor()
        editor.createNewNote()
        var round = 0

        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()], options: PerformanceFixture.options) {
            round += 1
            var typed = "Round \(round) "
            for character in String(repeating: "The quick brown fox jumps. ", count: 37) {
                typed.append(character)
                editor.bodyChanged(to: typed)
            }
        }
        runToCompletion { await editor.closeNote() }
    }

    func testOpeningAHundredNotesWithTenThousandNotes() throws {
        let editor = makeEditor()
        let notes = try PerformanceFixture.tenThousandNotes.mainContext.fetch(
            FetchDescriptor<Note>(sortBy: [SortDescriptor(\.lastEditedAt, order: .reverse)])
        ).prefix(100)

        measure(metrics: [XCTClockMetric()], options: PerformanceFixture.options) {
            for note in notes {
                editor.open(note)
            }
        }
    }

    func testCreatingFiftyNotesWithTenThousandNotes() {
        let container = PerformanceFixture.tenThousandNotes
        var created: [NoteEditorViewModel] = []

        measure(metrics: [XCTClockMetric()], options: PerformanceFixture.options) {
            for _ in 0..<50 {
                let editor = NoteEditorViewModel(context: container.mainContext, saver: BackgroundNoteSaver(modelContainer: container))
                editor.createNewNote()
                created.append(editor)
            }
        }
        runToCompletion {
            for editor in created {
                await editor.closeNote()
            }
        }
    }
}
