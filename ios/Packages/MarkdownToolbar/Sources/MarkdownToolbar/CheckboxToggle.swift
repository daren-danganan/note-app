import Foundation
import NoteCore

public enum CheckboxToggle {
    nonisolated(unsafe) private static let checkbox = #/^(\s*)- \[([ xX])\][ ]/#

    public static func toggle(in state: TextEditState, atCharacter location: Int) -> TextEditState? {
        let text = state.text as NSString
        guard location >= 0, location < text.length else { return nil }
        let lineRange = text.lineRange(for: NSRange(location: location, length: 0))
        let line = text.substring(with: lineRange)
        guard let match = line.prefixMatch(of: checkbox) else { return nil }
        let prefixLength = (String(match.output.0) as NSString).length
        guard location - lineRange.location < prefixLength else { return nil }
        let markLocation = lineRange.location + (String(match.output.1) as NSString).length + 3
        let replacement = match.output.2 == " " ? "x" : " "
        let updated = text.replacingCharacters(in: NSRange(location: markLocation, length: 1), with: replacement)
        return TextEditState(text: updated, selection: state.selection)
    }
}
