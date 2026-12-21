import Foundation
import NoteCore

public enum MarkdownInserter {
    public static func apply(_ element: MarkdownElement, to state: TextEditState) -> TextEditState {
        if let marker = element.inlineMarker {
            return wrap(state, opening: marker, closing: marker, cursorOffsetAfterSelection: nil)
        }
        if element == .link {
            return wrap(state, opening: "[", closing: "]()", cursorOffsetAfterSelection: 2)
        }
        guard let prefix = LinePrefix.element(element) else { return state }
        return toggleLinePrefix(prefix, in: state)
    }

    public static func returnPressed(in state: TextEditState) -> TextEditState? {
        guard state.selection.length == 0 else { return nil }
        let text = state.text as NSString
        let lineRange = text.lineRange(for: NSRange(location: state.selection.location, length: 0))
        let line = lineContent(text.substring(with: lineRange))
        guard let continuation = ListContinuation.after(line) else { return nil }
        if continuation.itemIsEmpty {
            let contentRange = NSRange(location: lineRange.location, length: (line as NSString).length)
            let updated = text.replacingCharacters(in: contentRange, with: "")
            return TextEditState(text: updated, selection: NSRange(location: lineRange.location, length: 0))
        }
        let insertion = "\n" + continuation.prefix
        let updated = text.replacingCharacters(in: state.selection, with: insertion)
        let cursor = state.selection.location + (insertion as NSString).length
        return TextEditState(text: updated, selection: NSRange(location: cursor, length: 0))
    }

    private static func wrap(
        _ state: TextEditState,
        opening: String,
        closing: String,
        cursorOffsetAfterSelection: Int?
    ) -> TextEditState {
        let text = state.text as NSString
        let selected = text.substring(with: state.selection)
        let updated = text.replacingCharacters(in: state.selection, with: opening + selected + closing)
        let openingLength = (opening as NSString).length
        if let offset = cursorOffsetAfterSelection, state.selection.length > 0 {
            let cursor = state.selection.location + openingLength + state.selection.length + offset
            return TextEditState(text: updated, selection: NSRange(location: cursor, length: 0))
        }
        return TextEditState(
            text: updated,
            selection: NSRange(location: state.selection.location + openingLength, length: state.selection.length)
        )
    }

    private struct LineEdit {
        let start: Int
        let removedLength: Int
        let inserted: String

        var delta: Int { (inserted as NSString).length - removedLength }
    }

    private static func toggleLinePrefix(_ prefix: LinePrefix, in state: TextEditState) -> TextEditState {
        let text = state.text as NSString
        let lines = lineRanges(in: text, covering: state.selection)
        let existing = lines.map { LinePrefix.detect(in: lineContent(text.substring(with: $0))) }
        let removing = existing.allSatisfy { $0?.prefix == prefix }
        let edits = lines.enumerated().map { index, range in
            LineEdit(
                start: range.location,
                removedLength: existing[index]?.length ?? 0,
                inserted: removing ? "" : prefix.text(number: index + 1)
            )
        }
        let updated = NSMutableString(string: state.text)
        for edit in edits.reversed() {
            updated.replaceCharacters(in: NSRange(location: edit.start, length: edit.removedLength), with: edit.inserted)
        }
        let start = map(state.selection.location, through: edits)
        let end = map(NSMaxRange(state.selection), through: edits)
        return TextEditState(text: updated as String, selection: NSRange(location: start, length: max(0, end - start)))
    }

    private static func map(_ position: Int, through edits: [LineEdit]) -> Int {
        var shift = 0
        for edit in edits where edit.start <= position {
            let prefixEnd = edit.start + edit.removedLength
            if position >= prefixEnd {
                shift += edit.delta
            } else {
                return edit.start + shift + (edit.inserted as NSString).length
            }
        }
        return position + shift
    }

    private static func lineRanges(in text: NSString, covering selection: NSRange) -> [NSRange] {
        var ranges: [NSRange] = []
        var location = text.lineRange(for: NSRange(location: selection.location, length: 0)).location
        let end = NSMaxRange(selection)
        repeat {
            let range = text.lineRange(for: NSRange(location: location, length: 0))
            ranges.append(range)
            location = NSMaxRange(range)
        } while location < end && location < text.length
        return ranges
    }

    private static func lineContent(_ line: String) -> String {
        line.hasSuffix("\n") ? String(line.dropLast()) : line
    }
}

enum ListContinuation {
    nonisolated(unsafe) private static let checkbox = /^(\s*)- \[[ xX]\] (.*)$/
    nonisolated(unsafe) private static let bullet = /^(\s*)([-*+]) (.*)$/
    nonisolated(unsafe) private static let numbered = /^(\s*)(\d+)([.)]) (.*)$/

    static func after(_ line: String) -> (prefix: String, itemIsEmpty: Bool)? {
        if let match = line.wholeMatch(of: checkbox) {
            return ("\(match.output.1)- [ ] ", match.output.2.isEmpty)
        }
        if let match = line.wholeMatch(of: numbered), let number = Int(match.output.2) {
            return ("\(match.output.1)\(number + 1)\(match.output.3) ", match.output.4.isEmpty)
        }
        if let match = line.wholeMatch(of: bullet) {
            return ("\(match.output.1)\(match.output.2) ", match.output.3.isEmpty)
        }
        return nil
    }
}
