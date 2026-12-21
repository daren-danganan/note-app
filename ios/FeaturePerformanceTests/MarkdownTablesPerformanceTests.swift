import XCTest
import NoteCore
import MarkdownTables

final class MarkdownTablesPerformanceTests: XCTestCase {
    func testEditingACellInAFiftyRowTable() {
        let rows = (1...50).map { "| Item \($0) | \($0) | note about item \($0) |" }
        let table = (["| Item | Qty | Notes |", "| --- | ---: | --- |"] + rows).joined(separator: "\n")
        let text = PerformanceFixture.tenThousandWordNote + "\n" + table + "\n"
        let state = TextEditState(text: text, selection: NSRange(location: 0, length: 0))
        let location = MarkdownTable.blocks(in: text)[0].range.location

        measure(metrics: [XCTClockMetric()], options: PerformanceFixture.options) {
            for step in 0..<20 {
                let edited = MarkdownTable.apply(.setCell(row: 25, column: 2, text: "edit \(step)"), toTableAt: location, in: state)
                _ = MarkdownTable.blocks(in: edited?.text ?? text)
            }
        }
    }
}
