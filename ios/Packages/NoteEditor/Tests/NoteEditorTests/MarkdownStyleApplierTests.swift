#if os(iOS)
import Foundation
import Testing
import UIKit
import NoteCore
import NoteEditor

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
}
#endif
