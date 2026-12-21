import XCTest
import NoteCore
@testable import Dictation

@MainActor
final class DictationPerformanceTests: XCTestCase {
    private static let frameBudget: Duration = .milliseconds(16)

    func testDictationUpdateOnALongNoteStaysUnderOneFrame() {
        let line = "A fairly long line of meeting notes with several details to remember\n"
        var state = DictationText(text: String(repeating: line, count: 2_000), selection: NSRange(location: 70_000, length: 0))
        var inserter = DictationInserter()
        let words = "so the plan for next quarter is to ship the notes app with dictation and search".split(separator: " ")
        let clock = ContinuousClock()
        var slowest: Duration = .zero
        var spoken = ""

        for word in words {
            spoken += spoken.isEmpty ? String(word) : " \(word)"
            let partial = spoken
            let elapsed = clock.measure { state = inserter.insert(partial, into: state) }
            slowest = max(slowest, elapsed)
        }

        XCTAssertTrue(state.text.contains(spoken))
        XCTAssertLessThan(slowest, Self.frameBudget, "Slowest dictation update took \(slowest)")
    }
}
