import Foundation
import NoteCore

public typealias StyleProvider = @MainActor (String, NSRange) -> [StyleSpan]

#if os(iOS)
import UIKit

extension NSAttributedString.Key {
    public static let markdownHidden = NSAttributedString.Key("NoteAppMarkdownHidden")
}

@MainActor
public enum MarkdownStyleApplier {
    public static let dimmedColor = UIColor.tertiaryLabel
    static let headingScale: [CGFloat] = [1.6, 1.4, 1.25, 1.15, 1.08, 1.0]

    public static var bodyFont: UIFont { .preferredFont(forTextStyle: .body) }

    public static var baseAttributes: [NSAttributedString.Key: Any] {
        [.font: bodyFont, .foregroundColor: UIColor.label]
    }

    public static func apply(_ spans: [StyleSpan], to storage: NSTextStorage) {
        let whole = NSRange(location: 0, length: storage.length)
        let body = bodyFont
        storage.beginEditing()
        storage.setAttributes(baseAttributes, range: whole)
        for span in spans where NSMaxRange(span.range) <= storage.length {
            apply(span, to: storage, body: body)
        }
        storage.endEditing()
    }

    private static func apply(_ span: StyleSpan, to storage: NSTextStorage, body: UIFont) {
        let range = span.range
        switch span.style {
        case .heading(let level):
            let size = body.pointSize * headingScale[min(max(level, 1), 6) - 1]
            storage.addAttribute(.font, value: UIFont.systemFont(ofSize: size, weight: .bold), range: range)
        case .bold:
            addTraits(.traitBold, to: storage, in: range)
        case .italic:
            addTraits(.traitItalic, to: storage, in: range)
        case .code, .codeBlock:
            storage.addAttributes([
                .font: UIFont.monospacedSystemFont(ofSize: body.pointSize * 0.92, weight: .regular),
                .backgroundColor: UIColor.secondarySystemFill
            ], range: range)
        case .listMarker:
            storage.addAttribute(.foregroundColor, value: UIColor.tintColor, range: range)
        case .checkedItem:
            storage.addAttributes([
                .strikethroughStyle: NSUnderlineStyle.single.rawValue,
                .foregroundColor: UIColor.secondaryLabel
            ], range: range)
        case .quote:
            addTraits(.traitItalic, to: storage, in: range)
            storage.addAttribute(.foregroundColor, value: UIColor.secondaryLabel, range: range)
        case .link:
            storage.addAttribute(.foregroundColor, value: UIColor.link, range: range)
        case .hashtag:
            storage.addAttribute(.foregroundColor, value: UIColor.tintColor, range: range)
        case .marker(let hidden):
            if hidden {
                storage.addAttributes([.markdownHidden: true, .foregroundColor: UIColor.clear], range: range)
            } else {
                storage.addAttribute(.foregroundColor, value: dimmedColor, range: range)
            }
        }
    }

    private static func addTraits(_ trait: UIFontDescriptor.SymbolicTraits, to storage: NSTextStorage, in range: NSRange) {
        storage.enumerateAttribute(.font, in: range) { value, subrange, _ in
            let font = (value as? UIFont) ?? bodyFont
            let traits = font.fontDescriptor.symbolicTraits.union(trait)
            guard let descriptor = font.fontDescriptor.withSymbolicTraits(traits) else { return }
            storage.addAttribute(.font, value: UIFont(descriptor: descriptor, size: font.pointSize), range: subrange)
        }
    }
}

final class HiddenMarkerLayoutDelegate: NSObject, NSLayoutManagerDelegate {
    func layoutManager(
        _ layoutManager: NSLayoutManager,
        shouldGenerateGlyphs glyphs: UnsafePointer<CGGlyph>,
        properties: UnsafePointer<NSLayoutManager.GlyphProperty>,
        characterIndexes: UnsafePointer<Int>,
        font: UIFont,
        forGlyphRange glyphRange: NSRange
    ) -> Int {
        guard let storage = layoutManager.textStorage else { return 0 }
        var changed = false
        var adjusted = [NSLayoutManager.GlyphProperty](repeating: [], count: glyphRange.length)
        for index in 0..<glyphRange.length {
            adjusted[index] = properties[index]
            let character = characterIndexes[index]
            if character < storage.length, storage.attribute(.markdownHidden, at: character, effectiveRange: nil) != nil {
                adjusted[index].insert(.null)
                changed = true
            }
        }
        guard changed else { return 0 }
        adjusted.withUnsafeBufferPointer { buffer in
            layoutManager.setGlyphs(glyphs, properties: buffer.baseAddress!, characterIndexes: characterIndexes, font: font, forGlyphRange: glyphRange)
        }
        return glyphRange.length
    }
}
#endif
