import XCTest
import NoteCore
import MarkdownStyling

final class MarkdownStylingPerformanceTests: XCTestCase {
    func testRestylingATenThousandWordNote() {
        let text = PerformanceFixture.tenThousandWordNote
        let length = (text as NSString).length

        measure(metrics: [XCTClockMetric()], options: PerformanceFixture.options) {
            for step in 0..<20 {
                _ = MarkdownStyler.spans(in: text, selection: NSRange(location: length * step / 20, length: 0))
            }
        }
    }
}
