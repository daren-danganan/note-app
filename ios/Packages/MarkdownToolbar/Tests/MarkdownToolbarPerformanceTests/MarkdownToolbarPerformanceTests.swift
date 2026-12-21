import XCTest
import NoteCore
@testable import MarkdownToolbar

final class MarkdownToolbarPerformanceTests: XCTestCase {
    private static let frameBudget: Duration = .milliseconds(16)

    private let longNote: TextEditState = {
        let paragraph = "- [ ] A fairly long line of notes about the quarterly plan and its many details\n"
        let text = String(repeating: paragraph, count: 2_000)
        let middle = (text as NSString).length / 2
        return TextEditState(text: text, selection: NSRange(location: middle, length: 40))
    }()

    func testToolbarTapOnALongNoteStaysUnderOneFrame() {
        let clock = ContinuousClock()
        var slowest: Duration = .zero

        for element in MarkdownElement.allCases {
            let elapsed = clock.measure { _ = MarkdownInserter.apply(element, to: longNote) }
            slowest = max(slowest, elapsed)
        }

        XCTAssertLessThan(slowest, Self.frameBudget, "Slowest toolbar tap took \(slowest)")
    }

    func testMeasureToolbarTapsOnALongNote() {
        measure(metrics: [XCTClockMetric()]) {
            for element in MarkdownElement.allCases {
                _ = MarkdownInserter.apply(element, to: longNote)
            }
        }
    }
}
