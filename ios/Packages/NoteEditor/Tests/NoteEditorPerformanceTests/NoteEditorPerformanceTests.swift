import XCTest
import SwiftData
import NoteCore
import NoteCoreTestSupport
@testable import NoteEditor

@MainActor
final class NoteEditorPerformanceTests: XCTestCase {
    private static let frameBudget: Duration = .milliseconds(16)
    private static var seeded: ModelContainer?
    private var container: ModelContainer!

    override func setUp() async throws {
        if Self.seeded == nil {
            Self.seeded = try SeededNoteStore.make()
        }
        container = Self.seeded
    }

    func testTypingStaysUnderOneFrameWithTenThousandNotes() async throws {
        let editor = NoteEditorViewModel(
            context: container.mainContext,
            saver: BackgroundNoteSaver(modelContainer: container)
        )
        editor.createNewNote()
        let sentence = "The quick brown fox jumps over the lazy dog. "
        var typed = ""
        var slowest: Duration = .zero
        let clock = ContinuousClock()

        for character in String(repeating: sentence, count: 6) {
            typed.append(character)
            let elapsed = clock.measure { editor.bodyChanged(to: typed) }
            slowest = max(slowest, elapsed)
        }

        XCTAssertLessThan(slowest, Self.frameBudget, "Slowest keystroke took \(slowest)")
        await editor.flushPendingSave()
    }

    func testOpeningANoteStaysUnderOneFrameWithTenThousandNotes() throws {
        let editor = NoteEditorViewModel(
            context: container.mainContext,
            saver: BackgroundNoteSaver(modelContainer: container)
        )
        let note = try XCTUnwrap(container.mainContext.fetch(FetchDescriptor<Note>(sortBy: [SortDescriptor(\.lastEditedAt, order: .reverse)])).first)
        let clock = ContinuousClock()

        let elapsed = clock.measure { editor.open(note) }

        XCTAssertLessThan(elapsed, Self.frameBudget, "Opening took \(elapsed)")
    }

    func testCreatingANewNoteStaysUnderOneFrameWithTenThousandNotes() {
        let editor = NoteEditorViewModel(
            context: container.mainContext,
            saver: BackgroundNoteSaver(modelContainer: container)
        )
        let clock = ContinuousClock()

        let elapsed = clock.measure { editor.createNewNote() }

        XCTAssertLessThan(elapsed, Self.frameBudget, "Creating took \(elapsed)")
    }

    func testMeasureTypingAHundredKeystrokes() {
        let editor = NoteEditorViewModel(
            context: container.mainContext,
            saver: BackgroundNoteSaver(modelContainer: container)
        )
        editor.createNewNote()
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        var round = 0

        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()], options: options) {
            round += 1
            var typed = "round \(round) "
            for character in String(repeating: "abcdefghij", count: 10) {
                typed.append(character)
                editor.bodyChanged(to: typed)
            }
        }
    }
}
