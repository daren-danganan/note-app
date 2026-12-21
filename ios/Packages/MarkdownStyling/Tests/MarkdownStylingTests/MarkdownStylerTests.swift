import Foundation
import Testing
import NoteCore
import MarkdownStyling

@Suite struct MarkdownStylerTests {
    private func range(of piece: String, in text: String, occurrence: Int = 1) -> NSRange {
        let ns = text as NSString
        var searchFrom = 0
        var found = NSRange(location: NSNotFound, length: 0)
        for _ in 0..<occurrence {
            found = ns.range(of: piece, range: NSRange(location: searchFrom, length: ns.length - searchFrom))
            searchFrom = found.location + found.length
        }
        return found
    }

    private func cursor(atEndOf text: String) -> NSRange {
        NSRange(location: (text as NSString).length, length: 0)
    }

    private func spans(_ text: String, cursor: NSRange? = nil) -> [StyleSpan] {
        MarkdownStyler.spans(in: text, selection: cursor ?? self.cursor(atEndOf: text))
    }

    @Test func headingsAreBoldAndSizedByLevel() {
        let text = "# One\nplain\n### Three\n"
        let result = spans(text)

        #expect(result.contains(StyleSpan(.heading(level: 1), range(of: "# One", in: text))))
        #expect(result.contains(StyleSpan(.heading(level: 3), range(of: "### Three", in: text))))
        #expect(!result.contains { $0.range.location == range(of: "plain", in: text).location })
    }

    @Test func boldAndItalicAreStyled() {
        let text = "a **b** and *c*\n"
        let result = spans(text)

        #expect(result.contains(StyleSpan(.bold, range(of: "b", in: text, occurrence: 1))))
        #expect(result.contains(StyleSpan(.italic, range(of: "c", in: text))))
    }

    @Test func boldItalicUsesBothTraits() {
        let text = "***x***\n"
        let result = spans(text)

        #expect(result.contains(StyleSpan(.bold, range(of: "x", in: text))))
        #expect(result.contains(StyleSpan(.italic, range(of: "x", in: text))))
    }

    @Test func inlineCodeIsMonospaced() {
        let text = "use `a*b*` now\n"
        let result = spans(text)

        #expect(result.contains(StyleSpan(.code, range(of: "a*b*", in: text))))
        #expect(!result.contains { $0.style == .italic })
    }

    @Test func fencedCodeBlockIsMonospacedAndNotStyledInside() {
        let text = "```\n# not a heading\n**not bold**\n```\nafter\n"
        let result = spans(text)

        #expect(result.contains(StyleSpan(.codeBlock, range(of: "```\n# not a heading\n**not bold**\n```", in: text))))
        #expect(!result.contains { if case .heading = $0.style { return true } else { return false } })
        #expect(!result.contains { $0.style == .bold })
    }

    @Test func listMarkersAreTintedAndAlwaysVisible() {
        let text = "- a\n1. b\n- [ ] c\nend"
        let result = spans(text)

        #expect(result.contains(StyleSpan(.listMarker, range(of: "- ", in: text))))
        #expect(result.contains(StyleSpan(.listMarker, range(of: "1. ", in: text))))
        #expect(!result.contains { $0.style == .marker(hidden: true) })
    }

    @Test func checkedItemsAreStruckThrough() {
        let text = "- [x] done\n- [ ] todo\n"
        let result = spans(text)

        #expect(result.contains(StyleSpan(.checkedItem, range(of: "done", in: text))))
        #expect(!result.contains(StyleSpan(.checkedItem, range(of: "todo", in: text))))
    }

    @Test func quotesAreItalicAndTinted() {
        let text = "> wise words\nend"
        let result = spans(text)

        #expect(result.contains(StyleSpan(.quote, range(of: "wise words", in: text))))
        #expect(result.contains(StyleSpan(.marker(hidden: true), range(of: "> ", in: text))))
    }

    @Test func linkShowsOnlyItsTextInTheLinkColour() {
        let text = "see [site](https://x.com) ok\nend"
        let result = spans(text)

        #expect(result.contains(StyleSpan(.link, range(of: "site", in: text))))
        #expect(result.contains(StyleSpan(.marker(hidden: true), range(of: "[", in: text))))
        #expect(result.contains(StyleSpan(.marker(hidden: true), range(of: "](https://x.com)", in: text))))
    }

    @Test func hashtagsAreTinted() {
        let text = "plan #work and a#b\n# Heading\n"
        let result = spans(text)

        #expect(result.contains(StyleSpan(.hashtag, range(of: "#work", in: text))))
        #expect(result.filter { $0.style == .hashtag }.count == 1)
    }

    @Test func markersAreHiddenAwayFromTheCursor() {
        let text = "# Title\nbody **b**"
        let result = spans(text, cursor: NSRange(location: 2, length: 0))

        #expect(result.contains(StyleSpan(.marker(hidden: true), range(of: "**", in: text, occurrence: 1))))
        #expect(result.contains(StyleSpan(.marker(hidden: true), range(of: "**", in: text, occurrence: 2))))
    }

    @Test func markersShowDimmedOnTheCursorLine() {
        let text = "# Title\nbody **b**"
        let result = spans(text, cursor: NSRange(location: 2, length: 0))

        #expect(result.contains(StyleSpan(.marker(hidden: false), range(of: "# ", in: text))))
    }

    @Test func selectionRevealsMarkersOnEveryLineItTouches() {
        let text = "# One\n**two**\n*three*"
        let selection = NSRange(location: 2, length: 6)
        let result = spans(text, cursor: selection)

        #expect(result.contains(StyleSpan(.marker(hidden: false), range(of: "# ", in: text))))
        #expect(result.contains(StyleSpan(.marker(hidden: false), range(of: "**", in: text))))
        #expect(result.contains(StyleSpan(.marker(hidden: true), range(of: "*", in: text, occurrence: 5))))
    }

    @Test func movingTheCursorMovesWhichMarkersShow() {
        let text = "# One\n## Two"
        let onFirst = spans(text, cursor: NSRange(location: 1, length: 0))
        let onSecond = spans(text, cursor: NSRange(location: 8, length: 0))

        #expect(onFirst.contains(StyleSpan(.marker(hidden: false), range(of: "# ", in: text))))
        #expect(onFirst.contains(StyleSpan(.marker(hidden: true), range(of: "## ", in: text))))
        #expect(onSecond.contains(StyleSpan(.marker(hidden: true), range(of: "# ", in: text))))
        #expect(onSecond.contains(StyleSpan(.marker(hidden: false), range(of: "## ", in: text))))
    }

    @Test func stylingKeepsTextUnchanged() {
        let text = "# Title\n- [x] **done** `code` [l](u) #tag\n```\nraw\n```\n> q"
        let length = (text as NSString).length
        let first = spans(text)

        #expect(first.allSatisfy { $0.range.location >= 0 && NSMaxRange($0.range) <= length && $0.range.length > 0 })
        #expect(spans(text) == first)
    }

    @Test func checkboxesAwayFromTheCursorAreDrawnAsCheckboxes() {
        let text = "- [ ] milk\n- [x] eggs\n- [X] jam\nend"
        let result = spans(text)

        #expect(result.contains(StyleSpan(.checkbox(checked: false), range(of: "- [ ] ", in: text))))
        #expect(result.contains(StyleSpan(.checkbox(checked: true), range(of: "- [x] ", in: text))))
        #expect(result.contains(StyleSpan(.checkbox(checked: true), range(of: "- [X] ", in: text))))
        #expect(!result.contains { $0.style == .listMarker })
    }

    @Test func checkboxOnTheCursorLineStaysRawText() {
        let text = "- [ ] milk\nend"
        let result = spans(text, cursor: NSRange(location: 3, length: 0))

        #expect(result.contains(StyleSpan(.listMarker, range(of: "- [ ] ", in: text))))
        #expect(!result.contains { if case .checkbox = $0.style { return true } else { return false } })
    }
}
