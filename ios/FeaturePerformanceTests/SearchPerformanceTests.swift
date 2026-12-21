import XCTest
import Search

@MainActor
final class SearchPerformanceTests: XCTestCase {
    func testTypingASearchWithTenThousandNotes() throws {
        let searcher = NoteSearcher(index: try SearchIndex(context: PerformanceFixture.tenThousandNotes.mainContext))

        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()], options: PerformanceFixture.options) {
            var typed = ""
            for character in "weekly cafe plan" {
                typed.append(character)
                _ = searcher.results(for: SearchQuery(text: typed))
            }
            _ = searcher.results(for: SearchQuery(text: "plan", tags: ["work", "ideas"]))
        }
    }
}
