import XCTest
import Tags

final class TagsPerformanceTests: XCTestCase {
    func testHashtagParsingOnATenThousandWordNote() {
        let note = PerformanceFixture.tenThousandWordNote

        measure(metrics: [XCTClockMetric()], options: PerformanceFixture.options) {
            for _ in 0..<5 {
                _ = HashtagParser.tags(in: note)
            }
        }
    }
}
