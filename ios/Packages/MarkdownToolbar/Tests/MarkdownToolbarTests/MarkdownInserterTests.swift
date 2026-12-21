import Foundation
import Testing
import NoteCore
@testable import MarkdownToolbar

private func state(_ marked: String) -> TextEditState {
    let ns = marked as NSString
    let start = ns.range(of: "[").location
    let end = ns.range(of: "]").location
    let text = marked.replacingOccurrences(of: "[", with: "").replacingOccurrences(of: "]", with: "")
    return TextEditState(text: text, selection: NSRange(location: start, length: end - start - 1))
}

private func marked(_ state: TextEditState) -> String {
    let ns = state.text as NSString
    let before = ns.substring(to: state.selection.location)
    let selected = ns.substring(with: state.selection)
    let after = ns.substring(from: NSMaxRange(state.selection))
    return before + "[" + selected + "]" + after
}

@Suite struct MarkdownInserterTests {
    @Test func toolbarOffersAllTenElements() {
        #expect(MarkdownElement.allCases == [.heading, .bold, .italic, .bulletList, .numberedList, .checkbox, .quote, .code, .link, .table])
        #expect(MarkdownElement.table.title == "Table")
    }

    @Test(arguments: [
        (MarkdownElement.bold, "say **[hello]** now"),
        (.italic, "say *[hello]* now"),
        (.code, "say `[hello]` now"),
    ])
    func inlineElementWrapsSelectedText(_ element: MarkdownElement, expected: String) {
        let result = MarkdownInserter.apply(element, to: state("say [hello] now"))
        #expect(marked(result) == expected)
    }

    @Test(arguments: [
        (MarkdownElement.bold, "say **[]** now"),
        (.italic, "say *[]* now"),
        (.code, "say `[]` now"),
    ])
    func inlineElementWithNothingSelectedPutsCursorInside(_ element: MarkdownElement, expected: String) {
        let result = MarkdownInserter.apply(element, to: state("say [] now"))
        #expect(marked(result) == expected)
    }

    @Test func linkWrapsSelectionAndPutsCursorInURL() {
        let result = MarkdownInserter.apply(.link, to: state("see [docs] here"))
        #expect(result.text == "see [docs]() here")
        #expect(result.selection == NSRange(location: 11, length: 0))
    }

    @Test func linkWithNothingSelectedPutsCursorInsideBrackets() {
        let result = MarkdownInserter.apply(.link, to: state("see [] here"))
        #expect(result.text == "see []() here")
        #expect(result.selection == NSRange(location: 5, length: 0))
    }

    @Test(arguments: [
        (MarkdownElement.heading, "# "),
        (.bulletList, "- "),
        (.numberedList, "1. "),
        (.checkbox, "- [ ] "),
        (.quote, "> "),
    ])
    func lineElementAddsPrefixToStartOfCurrentLine(_ element: MarkdownElement, prefix: String) {
        let input = TextEditState(text: "first\nsecond line\nthird", selection: NSRange(location: 9, length: 0))

        let result = MarkdownInserter.apply(element, to: input)

        #expect(result.text == "first\n\(prefix)second line\nthird")
        #expect(result.selection == NSRange(location: 9 + (prefix as NSString).length, length: 0))
    }

    @Test(arguments: [MarkdownElement.heading, .bulletList, .numberedList, .checkbox, .quote])
    func pressingSameLineElementAgainRemovesPrefix(_ element: MarkdownElement) {
        let original = TextEditState(text: "first\nsecond line", selection: NSRange(location: 10, length: 0))

        let once = MarkdownInserter.apply(element, to: original)
        let twice = MarkdownInserter.apply(element, to: once)

        #expect(twice == original)
    }

    @Test func switchingLineElementReplacesThePrefix() {
        let input = TextEditState(text: "- buy milk", selection: NSRange(location: 5, length: 0))

        let result = MarkdownInserter.apply(.checkbox, to: input)

        #expect(result.text == "- [ ] buy milk")
        #expect(result.selection == NSRange(location: 9, length: 0))
    }

    @Test func lineElementAppliesToEverySelectedLine() {
        let input = TextEditState(text: "one\ntwo\nthree", selection: NSRange(location: 1, length: 6))

        let result = MarkdownInserter.apply(.bulletList, to: input)

        #expect(result.text == "- one\n- two\nthree")
    }

    @Test func returnOnBulletLineContinuesTheList() {
        let input = TextEditState(text: "- milk", selection: NSRange(location: 6, length: 0))

        let result = MarkdownInserter.returnPressed(in: input)

        #expect(result == TextEditState(text: "- milk\n- ", selection: NSRange(location: 9, length: 0)))
    }

    @Test func returnOnNumberedLineIncrementsTheNumber() {
        let input = TextEditState(text: "9. step", selection: NSRange(location: 7, length: 0))

        let result = MarkdownInserter.returnPressed(in: input)

        #expect(result?.text == "9. step\n10. ")
    }

    @Test func returnOnCheckboxLineAddsAnUncheckedBox() {
        let input = TextEditState(text: "- [x] done", selection: NSRange(location: 10, length: 0))

        let result = MarkdownInserter.returnPressed(in: input)

        #expect(result?.text == "- [x] done\n- [ ] ")
    }

    @Test func returnOnEmptyListItemEndsTheList() {
        let input = TextEditState(text: "- milk\n- ", selection: NSRange(location: 9, length: 0))

        let result = MarkdownInserter.returnPressed(in: input)

        #expect(result == TextEditState(text: "- milk\n", selection: NSRange(location: 7, length: 0)))
    }

    @Test func returnOnPlainLineIsLeftAlone() {
        let input = TextEditState(text: "plain", selection: NSRange(location: 5, length: 0))

        #expect(MarkdownInserter.returnPressed(in: input) == nil)
    }
}
