import Foundation

public enum NoteTitle {
    public static let placeholder = "New Note"

    public static func from(body: String) -> String {
        let lines = body.components(separatedBy: .newlines)
        if let heading = lines.lazy.compactMap(headingText).first {
            return heading
        }
        if let firstLine = lines.lazy.map(trimmed).first(where: { !$0.isEmpty }) {
            return firstLine
        }
        return placeholder
    }

    private static func headingText(_ line: String) -> String? {
        guard line.hasPrefix("# ") else { return nil }
        let text = trimmed(String(line.dropFirst(2)))
        return text.isEmpty ? nil : text
    }

    private static func trimmed(_ line: String) -> String {
        line.trimmingCharacters(in: .whitespaces)
    }
}
