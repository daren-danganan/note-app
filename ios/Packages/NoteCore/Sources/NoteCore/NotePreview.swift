import Foundation

public enum NotePreview {
    public static let maximumLength = 100

    public static func from(body: String) -> String {
        String(bodyText(from: body).prefix(maximumLength))
    }

    private static func isTitleLine(_ line: String) -> Bool {
        line.hasPrefix("# ") && isNonBlank(String(line.dropFirst(2)))
    }

    private static func isNonBlank(_ line: String) -> Bool {
        !line.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private static func strippedMarkers(_ line: String) -> String {
        var rest = line.drop(while: { $0 == " " || $0 == "\t" })
        if rest.first == "#" {
            let hashes = rest.prefix(while: { $0 == "#" })
            if hashes.count <= 6, rest.dropFirst(hashes.count).first == " " {
                rest = rest.dropFirst(hashes.count + 1)
            }
        } else if let first = rest.first, "-*+".contains(first), rest.dropFirst().first == " " {
            rest = rest.dropFirst(2)
            if rest.count >= 4, rest.first == "[", rest.dropFirst(2).first == "]", rest.dropFirst(3).first == " ",
               let mark = rest.dropFirst().first, " xX".contains(mark) {
                rest = rest.dropFirst(4)
            }
        } else if rest.first == ">" {
            rest = rest.dropFirst()
        } else {
            let digits = rest.prefix(while: \.isNumber)
            let after = rest.dropFirst(digits.count)
            if !digits.isEmpty, let marker = after.first, ".)".contains(marker), after.dropFirst().first == " " {
                rest = after.dropFirst(2)
            }
        }
        return rest.trimmingCharacters(in: .whitespaces)
    }

    public static func bodyText(from body: String) -> String {
        let lines = body.components(separatedBy: .newlines)
        guard let titleIndex = lines.firstIndex(where: isTitleLine) ?? lines.firstIndex(where: isNonBlank) else {
            return ""
        }
        return lines.enumerated()
            .filter { $0.offset != titleIndex }
            .map { strippedMarkers($0.element) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}
