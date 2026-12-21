#if os(iOS)
import Foundation
import Testing
import UIKit
import NoteCore
@testable import NoteEditor

@MainActor
@Suite struct MarkdownStyleApplierTests {
    private let text = "# Title\nsome **bold** words"

    private func storage(with spans: [StyleSpan]) -> NSTextStorage {
        let storage = NSTextStorage(string: text)
        MarkdownStyleApplier.apply(spans, to: storage)
        return storage
    }

    private func font(in storage: NSTextStorage, at location: Int) -> UIFont? {
        storage.attribute(.font, at: location, effectiveRange: nil) as? UIFont
    }

    @Test func applyingStylesNeverChangesTheText() {
        let spans = [StyleSpan(.heading(level: 1), NSRange(location: 0, length: 7)), StyleSpan(.marker(hidden: true), NSRange(location: 0, length: 2))]

        #expect(storage(with: spans).string == text)
    }

    @Test func headingIsBoldAndLargerThanBody() {
        let result = storage(with: [StyleSpan(.heading(level: 1), NSRange(location: 0, length: 7))])
        let heading = font(in: result, at: 3)
        let body = font(in: result, at: 10)

        #expect(heading?.fontDescriptor.symbolicTraits.contains(.traitBold) == true)
        #expect((heading?.pointSize ?? 0) > (body?.pointSize ?? 0))
    }

    @Test func hiddenMarkersAreMarkedHiddenAndVisibleMarkersAreDimmed() {
        let result = storage(with: [
            StyleSpan(.marker(hidden: true), NSRange(location: 0, length: 2)),
            StyleSpan(.marker(hidden: false), NSRange(location: 13, length: 2))
        ])

        #expect(result.attribute(.markdownHidden, at: 0, effectiveRange: nil) as? Bool == true)
        #expect(result.attribute(.markdownHidden, at: 13, effectiveRange: nil) == nil)
        #expect(result.attribute(.foregroundColor, at: 13, effectiveRange: nil) as? UIColor == MarkdownStyleApplier.dimmedColor)
    }

    @Test func restylingClearsStylesThatNoLongerApply() {
        let result = storage(with: [StyleSpan(.marker(hidden: true), NSRange(location: 0, length: 2)), StyleSpan(.bold, NSRange(location: 15, length: 4))])

        MarkdownStyleApplier.apply([], to: result)

        #expect(result.attribute(.markdownHidden, at: 0, effectiveRange: nil) == nil)
        #expect(font(in: result, at: 16)?.fontDescriptor.symbolicTraits.contains(.traitBold) == false)
    }

    @Test func checkboxesAreMarkedForDrawingWithTheirTextHidden() {
        let result = storage(with: [StyleSpan(.checkbox(checked: true), NSRange(location: 8, length: 4))])

        #expect(result.attribute(.markdownCheckbox, at: 9, effectiveRange: nil) as? Bool == true)
        #expect(result.attribute(.foregroundColor, at: 9, effectiveRange: nil) as? UIColor == .clear)
        #expect(result.attribute(.markdownCheckbox, at: 13, effectiveRange: nil) == nil)
    }

    @Test func tableLinesAreHiddenAndSizedToTheGridRows() {
        let table = "| a | b |\n| --- | --- |\n| 1 | 2 |"
        let storage = NSTextStorage(string: "intro\n" + table + "\nend")
        let block = TableBlock(range: NSRange(location: 6, length: (table as NSString).length), rows: [["a", "b"], ["1", "2"]])

        MarkdownStyleApplier.applyTables([block], to: storage, rowHeight: 40)

        let header = storage.attribute(.paragraphStyle, at: 7, effectiveRange: nil) as? NSParagraphStyle
        let divider = storage.attribute(.paragraphStyle, at: 17, effectiveRange: nil) as? NSParagraphStyle
        #expect(storage.attribute(.markdownHidden, at: 7, effectiveRange: nil) as? Bool == true)
        #expect(storage.attribute(.markdownTable, at: 7, effectiveRange: nil) as? Int == 0)
        #expect(header?.minimumLineHeight == 40 && header?.maximumLineHeight == 40)
        #expect(divider?.maximumLineHeight == 1)
        #expect(storage.attribute(.markdownLineHeight, at: 7, effectiveRange: nil) as? CGFloat == 40)
        #expect(storage.attribute(.markdownHidden, at: 2, effectiveRange: nil) == nil)
        #expect(storage.string == "intro\n" + table + "\nend")
    }

    @Test func textAfterATableStartsBelowTheGrid() {
        let table = "| a | b |\n| --- | --- |\n| 1 | 2 |"
        let text = table + "\nafter"
        let storage = NSTextStorage(string: text)
        let layout = MarkdownLayoutManager()
        let delegate = HiddenMarkerLayoutDelegate()
        layout.delegate = delegate
        storage.addLayoutManager(layout)
        let container = NSTextContainer(size: CGSize(width: 300, height: 10_000))
        layout.addTextContainer(container)
        MarkdownStyleApplier.apply([], to: storage)
        MarkdownStyleApplier.applyTables([TableBlock(range: NSRange(location: 0, length: (table as NSString).length), rows: [["a", "b"], ["1", "2"]])], to: storage, rowHeight: 40)

        let afterGlyph = layout.glyphIndexForCharacter(at: (text as NSString).range(of: "after").location)
        let top = layout.lineFragmentRect(forGlyphAt: afterGlyph, effectiveRange: nil).minY

        #expect(top >= 81 && top < 84)
    }
}
#endif
