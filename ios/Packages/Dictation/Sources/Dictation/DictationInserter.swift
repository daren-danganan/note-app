import Foundation
import NoteCore

struct DictationInserter {
    private(set) var anchor: Int?
    private(set) var insertedLength = 0

    mutating func insert(_ recognized: String, into state: DictationText) -> DictationText {
        let text = state.text as NSString
        let start = anchor ?? state.selection.location
        if anchor == nil {
            anchor = start
        }
        let replaced = NSRange(location: start, length: min(insertedLength, text.length - start))
        let needsSpace = start > 0 && !recognized.isEmpty && !Self.isWhitespace(text.character(at: start - 1))
        let insertion = (needsSpace ? " " : "") + recognized
        let updated = text.replacingCharacters(in: replaced, with: insertion)
        insertedLength = (insertion as NSString).length
        return DictationText(text: updated, selection: NSRange(location: start + insertedLength, length: 0))
    }

    private static func isWhitespace(_ unit: unichar) -> Bool {
        guard let scalar = Unicode.Scalar(unit) else { return false }
        return CharacterSet.whitespacesAndNewlines.contains(scalar)
    }
}
