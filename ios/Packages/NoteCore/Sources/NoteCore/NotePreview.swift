import Foundation

public enum NotePreview {
    public static let maximumLength = 100

    public static func from(body: String) -> String {
        let lines = body.components(separatedBy: .newlines)
        guard let titleIndex = lines.firstIndex(where: isTitleLine) ?? lines.firstIndex(where: isNonBlank) else {
            return ""
        }
        let words = lines.enumerated()
            .filter { $0.offset != titleIndex }
            .map { strippedMarkers($0.element) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return String(words.prefix(maximumLength))
    }

    private static func isTitleLine(_ line: String) -> Bool {
        line.hasPrefix("# ") && isNonBlank(String(line.dropFirst(2)))
    }

    private static func isNonBlank(_ line: String) -> Bool {
        !line.trimmingCharacters(in: .whitespaces).isEmpty
    }

    nonisolated(unsafe) private static let markerPattern = /^\s*(#{1,6}\s+|[-*+]\s+\[[ xX]\]\s+|[-*+]\s+|\d+[.)]\s+|>\s*)/

    private static func strippedMarkers(_ line: String) -> String {
        line.replacing(markerPattern, with: "", maxReplacements: 1)
            .trimmingCharacters(in: .whitespaces)
    }
}
