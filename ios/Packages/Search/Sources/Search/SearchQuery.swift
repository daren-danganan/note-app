import Foundation

public struct SearchQuery: Equatable, Sendable {
    public var text: String
    public var tags: Set<String>

    public init(text: String, tags: Set<String> = []) {
        self.text = text
        self.tags = tags
    }

    var terms: [String] {
        text.split(whereSeparator: \.isWhitespace).map { SearchFolding.fold(String($0)) }
    }

    var isEmpty: Bool {
        terms.isEmpty && tags.isEmpty
    }
}

enum SearchFolding {
    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    static func ranges(of terms: [String], in text: String) -> [Range<String.Index>] {
        terms.flatMap { term in
            var found: [Range<String.Index>] = []
            var start = text.startIndex
            while start < text.endIndex,
                  let range = text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], range: start..<text.endIndex) {
                found.append(range)
                start = range.upperBound
            }
            return found
        }
        .sorted { $0.lowerBound < $1.lowerBound }
    }
}
