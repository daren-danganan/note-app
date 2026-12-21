import Foundation
import NoteCore

public typealias StyleProvider = @MainActor (String, NSRange) -> [StyleSpan]
public typealias CheckboxTapHandler = (TextEditState, Int) -> TextEditState?
public typealias TableProvider = (String) -> [TableBlock]
public typealias TableEditHandler = (TextEditState, Int, TableEdit) -> TextEditState?

#if os(iOS)
import UIKit

extension NSAttributedString.Key {
    public static let markdownHidden = NSAttributedString.Key("NoteAppMarkdownHidden")
    public static let markdownCheckbox = NSAttributedString.Key("NoteAppMarkdownCheckbox")
    public static let markdownTable = NSAttributedString.Key("NoteAppMarkdownTable")
    public static let markdownLineHeight = NSAttributedString.Key("NoteAppMarkdownLineHeight")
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

    public static func applyTables(_ tables: [TableBlock], to storage: NSTextStorage, rowHeight: CGFloat) {
        let text = storage.string as NSString
        storage.beginEditing()
        for (index, table) in tables.enumerated() where NSMaxRange(table.range) <= storage.length {
            storage.addAttributes([.markdownHidden: true, .markdownTable: index], range: table.range)
            var lineNumber = 0
            text.enumerateSubstrings(in: table.range, options: [.byLines, .substringNotRequired]) { _, _, enclosing, _ in
                let style = NSMutableParagraphStyle()
                let height: CGFloat = lineNumber == 1 ? 1 : rowHeight
                style.minimumLineHeight = height
                style.maximumLineHeight = height
                storage.addAttributes([.paragraphStyle: style, .markdownLineHeight: height], range: enclosing)
                lineNumber += 1
            }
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
        case .checkbox(let checked):
            storage.addAttributes([.markdownCheckbox: checked, .foregroundColor: UIColor.clear], range: range)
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

final class MarkdownLayoutManager: NSLayoutManager {
    override func drawGlyphs(forGlyphRange glyphsToShow: NSRange, at origin: CGPoint) {
        super.drawGlyphs(forGlyphRange: glyphsToShow, at: origin)
        guard let storage = textStorage, let container = textContainers.first else { return }
        let characters = characterRange(forGlyphRange: glyphsToShow, actualGlyphRange: nil)
        storage.enumerateAttribute(.markdownCheckbox, in: characters) { value, range, _ in
            guard let checked = value as? Bool else { return }
            let box = checkboxRect(for: range, in: container).offsetBy(dx: origin.x, dy: origin.y)
            CheckboxIcon.image(checked: checked, side: box.height).draw(in: box)
        }
    }

    func checkboxRect(for range: NSRange, in container: NSTextContainer) -> CGRect {
        let glyphs = glyphRange(forCharacterRange: NSRange(location: range.location, length: max(range.length - 1, 1)), actualCharacterRange: nil)
        let bounds = boundingRect(forGlyphRange: glyphs, in: container)
        let side = min(bounds.height * 0.95, max(bounds.width, bounds.height))
        return CGRect(x: bounds.minX, y: bounds.midY - side / 2, width: side, height: side)
    }
}

enum CheckboxIcon {
    static func image(checked: Bool, side: CGFloat) -> UIImage {
        let configuration = UIImage.SymbolConfiguration(pointSize: side * 0.8, weight: .regular)
        let name = checked ? "checkmark.circle.fill" : "circle"
        let color: UIColor = checked ? .tintColor : .secondaryLabel
        let image = UIImage(systemName: name, withConfiguration: configuration) ?? UIImage()
        return image.withTintColor(color, renderingMode: .alwaysOriginal)
    }
}

final class HiddenMarkerLayoutDelegate: NSObject, NSLayoutManagerDelegate {
    func layoutManager(
        _ layoutManager: NSLayoutManager,
        shouldSetLineFragmentRect lineFragmentRect: UnsafeMutablePointer<CGRect>,
        lineFragmentUsedRect: UnsafeMutablePointer<CGRect>,
        baselineOffset: UnsafeMutablePointer<CGFloat>,
        in textContainer: NSTextContainer,
        forGlyphRange glyphRange: NSRange
    ) -> Bool {
        guard let storage = layoutManager.textStorage, glyphRange.length > 0 else { return false }
        let character = layoutManager.characterIndexForGlyph(at: glyphRange.location)
        guard character < storage.length,
              let height = storage.attribute(.markdownLineHeight, at: character, effectiveRange: nil) as? CGFloat else { return false }
        lineFragmentRect.pointee.size.height = height
        lineFragmentUsedRect.pointee.size.height = height
        baselineOffset.pointee = min(baselineOffset.pointee, height)
        return true
    }

    func layoutManager(
        _ layoutManager: NSLayoutManager,
        shouldGenerateGlyphs glyphs: UnsafePointer<CGGlyph>,
        properties: UnsafePointer<NSLayoutManager.GlyphProperty>,
        characterIndexes: UnsafePointer<Int>,
        font: UIFont,
        forGlyphRange glyphRange: NSRange
    ) -> Int {
        guard let storage = layoutManager.textStorage else { return 0 }
        let text = storage.string as NSString
        var changed = false
        var adjusted = [NSLayoutManager.GlyphProperty](repeating: [], count: glyphRange.length)
        for index in 0..<glyphRange.length {
            adjusted[index] = properties[index]
            let character = characterIndexes[index]
            if character < storage.length, text.character(at: character) != 10,
               storage.attribute(.markdownHidden, at: character, effectiveRange: nil) != nil {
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
