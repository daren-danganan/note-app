import XCTest
import NoteCore
import MarkdownToolbar

final class MarkdownToolbarPerformanceTests: XCTestCase {
    func testEveryToolbarTapOnATenThousandWordNote() {
        let text = PerformanceFixture.tenThousandWordNote
        let middle = (text as NSString).length / 2
        let note = TextEditState(text: text, selection: NSRange(location: middle, length: 40))

        measure(metrics: [XCTClockMetric()], options: PerformanceFixture.options) {
            for _ in 0..<10 {
                for element in MarkdownElement.allCases {
                    _ = MarkdownInserter.apply(element, to: note)
                }
            }
        }
    }
}
