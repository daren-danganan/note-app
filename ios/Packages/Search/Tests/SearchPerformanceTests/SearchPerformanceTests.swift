import XCTest
import SwiftData
import NoteCore
import NoteCoreTestSupport
@testable import Search

@MainActor
final class SearchPerformanceTests: XCTestCase {
    private static let keystrokeBudget: Duration = .milliseconds(50)
    private static var searcher: NoteSearcher?

    override func setUp() async throws {
        if Self.searcher == nil {
            let container = try SeededNoteStore.make()
            Self.searcher = NoteSearcher(index: try SearchIndex(context: container.mainContext))
        }
    }

    func testSearchUpdatesWithin50MillisecondsWithTenThousandNotes() throws {
        let searcher = try XCTUnwrap(Self.searcher)
        let clock = ContinuousClock()
        var slowest: Duration = .zero
        var typed = ""

        for character in "weekly cafe plan" {
            typed.append(character)
            let query = SearchQuery(text: typed)
            let elapsed = clock.measure { _ = searcher.results(for: query) }
            slowest = max(slowest, elapsed)
        }
        let tagged = clock.measure { _ = searcher.results(for: SearchQuery(text: "plan", tags: ["work", "ideas"])) }
        slowest = max(slowest, tagged)

        XCTAssertLessThan(slowest, Self.keystrokeBudget, "Slowest search keystroke took \(slowest)")
    }

    func testMeasureSearchKeystrokeWithTenThousandNotes() throws {
        let searcher = try XCTUnwrap(Self.searcher)
        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()]) {
            _ = searcher.results(for: SearchQuery(text: "re"))
        }
    }
}
