import Foundation
import Testing
import NoteCore
import MarkdownTables

@Suite struct MarkdownTableTests {
    private let note = "Intro\n| Item | Qty |\n| --- | ---: |\n| Milk | 2 |\n| Eggs | 12 |\nOutro"

    private func onlyTable(in text: String) -> TableBlock? {
        let tables = MarkdownTable.blocks(in: text)
        return tables.count == 1 ? tables[0] : nil
    }

    private func edit(_ text: String, _ edit: TableEdit) -> String? {
        guard let table = onlyTable(in: text) else { return nil }
        let state = TextEditState(text: text, selection: NSRange(location: 0, length: 0))
        return MarkdownTable.apply(edit, toTableAt: table.range.location, in: state)?.text
    }

    @Test func readsAHeaderAndBodyRows() {
        let table = onlyTable(in: note)

        #expect(table?.rows == [["Item", "Qty"], ["Milk", "2"], ["Eggs", "12"]])
        #expect(table?.range == (note as NSString).range(of: "| Item | Qty |\n| --- | ---: |\n| Milk | 2 |\n| Eggs | 12 |"))
    }

    @Test func raggedRowsKeepEveryCell() {
        let table = onlyTable(in: "| a | b |\n|---|---|\n| 1 |\n| 1 | 2 | 3 |")

        #expect(table?.rows == [["a", "b", ""], ["1", "", ""], ["1", "2", "3"]])
    }

    @Test func escapedPipesStayInTheirCell() {
        let text = "| a |\n|---|\n| x \\| y |"
        #expect(onlyTable(in: text)?.rows == [["a"], ["x | y"]])

        #expect(edit(text, .setCell(row: 1, column: 0, text: "p | q")) == "| a |\n| --- |\n| p \\| q |")
    }

    @Test func editingACellRewritesOnlyThatTable() {
        let result = edit(note, .setCell(row: 1, column: 0, text: "Oat milk"))

        #expect(result == "Intro\n| Item | Qty |\n| --- | ---: |\n| Oat milk | 2 |\n| Eggs | 12 |\nOutro")
    }

    @Test func addingARowAppendsEmptyCells() {
        #expect(edit(note, .insertRow(at: 3)) == "Intro\n| Item | Qty |\n| --- | ---: |\n| Milk | 2 |\n| Eggs | 12 |\n|  |  |\nOutro")
    }

    @Test func addingAColumnAfterInsertsIt() {
        #expect(edit(note, .insertColumn(at: 1)) == "Intro\n| Item |  | Qty |\n| --- | --- | ---: |\n| Milk |  | 2 |\n| Eggs |  | 12 |\nOutro")
    }

    @Test func deletingARowRemovesIt() {
        #expect(edit(note, .deleteRow(at: 1)) == "Intro\n| Item | Qty |\n| --- | ---: |\n| Eggs | 12 |\nOutro")
        #expect(edit(note, .deleteRow(at: 0)) == nil)
    }

    @Test func deletingAColumnRemovesIt() {
        #expect(edit(note, .deleteColumn(at: 0)) == "Intro\n| Qty |\n| ---: |\n| 2 |\n| 12 |\nOutro")
    }

    @Test func deletingEverythingRemovesTheTable() {
        let single = "Intro\n| a |\n|---|\n| 1 |\nOutro"

        #expect(edit(single, .deleteColumn(at: 0)) == "Intro\nOutro")
    }

    @Test func untouchedTablesRoundTripExactly() {
        let messy = "|Item|  Qty|\n|:-|-:|\n|Milk|2|"
        let other = messy + "\n\n| b |\n|---|\n| 1 |"
        let state = TextEditState(text: other, selection: NSRange(location: 0, length: 0))
        let second = MarkdownTable.blocks(in: other)[1]

        let result = MarkdownTable.apply(.setCell(row: 1, column: 0, text: "2"), toTableAt: second.range.location, in: state)

        #expect(result?.text.hasPrefix(messy + "\n\n") == true)
    }

    @Test func tableButtonInsertsATwoByTwoTable() {
        let state = TextEditState(text: "Shopping", selection: NSRange(location: 8, length: 0))
        let result = MarkdownTable.insertEmptyTable(in: state)

        #expect(result.text == "Shopping\n|  |  |\n| --- | --- |\n|  |  |\n")
        #expect(result.selection == NSRange(location: 11, length: 0))
        #expect(onlyTable(in: result.text)?.rows == [["", ""], ["", ""]])
    }

    @Test func pipesWithoutADividerAreNotATable() {
        #expect(MarkdownTable.blocks(in: "a | b\nc | d\n| x | y |").isEmpty)
    }

    @Test func tablesInsideCodeBlocksAreIgnored() {
        #expect(MarkdownTable.blocks(in: "```\n| a |\n|---|\n| 1 |\n```").isEmpty)
    }
}
