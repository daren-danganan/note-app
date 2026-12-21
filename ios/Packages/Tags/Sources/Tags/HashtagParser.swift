import Foundation
import NoteCore

public enum HashtagParser {
    public static func tags(in body: String) -> [String] {
        var scanner = HashtagScanner(Array(body.unicodeScalars))
        scanner.run()
        return scanner.tags
    }
}

private struct HashtagScanner {
    private let scalars: [Unicode.Scalar]
    private var seen = Set<String>()
    private(set) var tags: [String] = []

    init(_ scalars: [Unicode.Scalar]) {
        self.scalars = scalars
    }

    mutating func run() {
        var index = 0
        var tokenStart: Int?
        while index < scalars.count {
            let scalar = scalars[index]
            if scalar == "`" {
                if let end = codeEnd(from: index) {
                    if let start = tokenStart { scanToken(start..<index) }
                    tokenStart = nil
                    index = end
                    continue
                }
            }
            if scalar.properties.isWhitespace {
                if let start = tokenStart { scanToken(start..<index) }
                tokenStart = nil
            } else if tokenStart == nil {
                tokenStart = index
            }
            index += 1
        }
        if let start = tokenStart { scanToken(start..<scalars.count) }
    }

    private func codeEnd(from start: Int) -> Int? {
        if isFence(at: start) {
            var index = start + 3
            while index < scalars.count {
                if isFence(at: index) { return index + 3 }
                index += 1
            }
            return scalars.count
        }
        var index = start + 1
        while index < scalars.count {
            let scalar = scalars[index]
            if scalar == "`" { return index + 1 }
            if scalar == "\n" { return nil }
            index += 1
        }
        return nil
    }

    private func isFence(at index: Int) -> Bool {
        index + 2 < scalars.count && scalars[index] == "`" && scalars[index + 1] == "`" && scalars[index + 2] == "`"
    }

    private mutating func scanToken(_ range: Range<Int>) {
        guard !looksLikeURL(range) else { return }
        var index = range.lowerBound
        var lastMatchEnd = -1
        while index < range.upperBound {
            guard scalars[index] == "#", canStartTag(at: index, in: range, lastMatchEnd: lastMatchEnd) else {
                index += 1
                continue
            }
            var end = index + 1
            var hasLetter = false
            while end < range.upperBound, let kind = TagCharacter.kind(of: scalars[end]) {
                if kind == .letter { hasLetter = true }
                end += 1
            }
            guard hasLetter else {
                index += 1
                continue
            }
            add(index + 1..<end)
            lastMatchEnd = end
            index = end
        }
    }

    private func canStartTag(at index: Int, in range: Range<Int>, lastMatchEnd: Int) -> Bool {
        if index == range.lowerBound { return true }
        if index == lastMatchEnd { return false }
        let previous = scalars[index - 1]
        if previous == "/" || previous == "#" || previous == "&" || previous == "_" { return false }
        if let kind = TagCharacter.kind(of: previous), kind != .joiner { return false }
        return true
    }

    private func looksLikeURL(_ range: Range<Int>) -> Bool {
        if range.count >= 4, scalars[range.lowerBound] == "w", scalars[range.lowerBound + 1] == "w",
           scalars[range.lowerBound + 2] == "w", scalars[range.lowerBound + 3] == "." {
            return true
        }
        return scalars[range].contains("/")
    }

    private mutating func add(_ range: Range<Int>) {
        var name = String.UnicodeScalarView()
        name.append(contentsOf: scalars[range])
        let tag = TagName.normalized(String(name))
        if seen.insert(tag).inserted {
            tags.append(tag)
        }
    }
}

private enum TagCharacter {
    enum Kind { case letter, other, joiner }

    static func kind(of scalar: Unicode.Scalar) -> Kind? {
        if scalar.isASCII {
            switch scalar.value {
            case 0x61...0x7A, 0x41...0x5A: return .letter
            case 0x30...0x39, 0x5F: return .other
            case 0x2D: return .joiner
            default: return nil
            }
        }
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter:
            return .letter
        case .decimalNumber, .letterNumber, .otherNumber, .nonspacingMark, .spacingMark, .enclosingMark:
            return .other
        default:
            return nil
        }
    }
}
