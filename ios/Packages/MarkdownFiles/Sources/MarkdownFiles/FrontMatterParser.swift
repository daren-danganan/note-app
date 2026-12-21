import Foundation
import NoteCore

public enum FrontMatterParser {
    public struct Parsed: Equatable {
        public let tags: [String]
        public let body: String
    }

    public static func parse(_ text: String) -> Parsed {
        guard text.hasPrefix("---\n"),
              let close = text.range(of: "\n---\n", range: text.index(text.startIndex, offsetBy: 3)..<text.endIndex)
                ?? closingAtEnd(of: text) else {
            return Parsed(tags: [], body: text)
        }
        let yamlStart = text.index(text.startIndex, offsetBy: 4)
        let yaml = yamlStart <= close.lowerBound ? String(text[yamlStart..<close.lowerBound]) : ""
        guard let tags = tagsIfOnlyTagsKey(in: yaml) else {
            return Parsed(tags: [], body: text)
        }
        return Parsed(tags: tags, body: String(text[close.upperBound...]))
    }

    static func frontMatter(for tags: [String]) -> String {
        guard !tags.isEmpty else { return "" }
        return "---\ntags: [\(tags.map(quotedIfNeeded).joined(separator: ", "))]\n---\n"
    }

    private static func closingAtEnd(of text: String) -> Range<String.Index>? {
        guard text.hasSuffix("\n---") else { return nil }
        let start = text.index(text.endIndex, offsetBy: -4)
        return start..<text.endIndex
    }

    private static func tagsIfOnlyTagsKey(in yaml: String) -> [String]? {
        let lines = yaml.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
        guard let first = lines.first, first.hasPrefix("tags:") else { return nil }
        let inline = first.dropFirst("tags:".count).trimmingCharacters(in: .whitespaces)
        let rest = lines.dropFirst()
        if inline.hasPrefix("[") && inline.hasSuffix("]") && rest.isEmpty {
            return splitInlineList(String(inline.dropFirst().dropLast()))
        }
        guard inline.isEmpty, rest.allSatisfy({ $0.trimmingCharacters(in: .whitespaces).hasPrefix("- ") }) else {
            return nil
        }
        return rest
            .map { $0.trimmingCharacters(in: .whitespaces).dropFirst(2) }
            .map { TagName.normalized(unquoted(String($0))) }
            .filter { !$0.isEmpty }
    }

    private static func splitInlineList(_ list: String) -> [String] {
        var items: [String] = []
        var current = ""
        var quote: Character?
        for character in list {
            if let open = quote {
                if character == open { quote = nil } else { current.append(character) }
            } else if character == "\"" || character == "'" {
                quote = character
            } else if character == "," {
                items.append(current)
                current = ""
            } else {
                current.append(character)
            }
        }
        items.append(current)
        return items.map { TagName.normalized($0) }.filter { !$0.isEmpty }
    }

    private static func unquoted(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        for mark in ["\"", "'"] where trimmed.hasPrefix(mark) && trimmed.hasSuffix(mark) && trimmed.count >= 2 {
            return String(trimmed.dropFirst().dropLast())
        }
        return trimmed
    }

    private static func quotedIfNeeded(_ tag: String) -> String {
        tag.contains(where: { ",[]:#\"'".contains($0) }) ? "\"\(tag.replacingOccurrences(of: "\"", with: "'"))\"" : tag
    }
}
