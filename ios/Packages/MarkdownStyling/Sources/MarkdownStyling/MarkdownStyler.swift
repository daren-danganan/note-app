import Foundation
import NoteCore

public enum MarkdownStyler {
    public static func spans(in text: String, selection: NSRange) -> [StyleSpan] {
        var parser = Parser(text: text, selection: selection)
        parser.run()
        return parser.spans
    }
}

private enum Char {
    static let newline = UInt16(UInt8(ascii: "\n"))
    static let space = UInt16(UInt8(ascii: " "))
    static let tab = UInt16(UInt8(ascii: "\t"))
    static let hash = UInt16(UInt8(ascii: "#"))
    static let star = UInt16(UInt8(ascii: "*"))
    static let backtick = UInt16(UInt8(ascii: "`"))
    static let openBracket = UInt16(UInt8(ascii: "["))
    static let closeBracket = UInt16(UInt8(ascii: "]"))
    static let openParen = UInt16(UInt8(ascii: "("))
    static let closeParen = UInt16(UInt8(ascii: ")"))
    static let greater = UInt16(UInt8(ascii: ">"))
    static let dash = UInt16(UInt8(ascii: "-"))
    static let plus = UInt16(UInt8(ascii: "+"))
    static let dot = UInt16(UInt8(ascii: "."))
    static let underscore = UInt16(UInt8(ascii: "_"))
    static let x = UInt16(UInt8(ascii: "x"))
    static let upperX = UInt16(UInt8(ascii: "X"))

    static func isDigit(_ c: UInt16) -> Bool { c >= 48 && c <= 57 }
    static func isLetter(_ c: UInt16) -> Bool {
        guard let scalar = Unicode.Scalar(c) else { return false }
        return CharacterSet.letters.contains(scalar)
    }
    static func isTagCharacter(_ c: UInt16) -> Bool { isLetter(c) || isDigit(c) || c == underscore || c == dash }
}

private struct Parser {
    let chars: [UInt16]
    let activeRange: NSRange
    var spans: [StyleSpan] = []

    init(text: String, selection: NSRange) {
        let ns = text as NSString
        var buffer = [UInt16](repeating: 0, count: ns.length)
        ns.getCharacters(&buffer, range: NSRange(location: 0, length: ns.length))
        chars = buffer
        let start = min(max(selection.location, 0), ns.length)
        let end = min(NSMaxRange(selection), ns.length)
        let firstLine = ns.lineRange(for: NSRange(location: start, length: 0))
        let lastLine = ns.lineRange(for: NSRange(location: end, length: 0))
        activeRange = NSRange(location: firstLine.location, length: max(NSMaxRange(lastLine), NSMaxRange(firstLine)) - firstLine.location)
    }

    mutating func run() {
        var lineStart = 0
        var fenceStart: Int?
        while lineStart <= chars.count {
            var lineEnd = lineStart
            while lineEnd < chars.count && chars[lineEnd] != Char.newline { lineEnd += 1 }
            let hidden = !isActive(lineStart: lineStart, lineEnd: lineEnd)
            if isFence(lineStart, lineEnd) {
                add(.marker(hidden: hidden), lineStart, lineEnd)
                if let open = fenceStart {
                    add(.codeBlock, open, lineEnd)
                    fenceStart = nil
                } else {
                    fenceStart = lineStart
                }
            } else if fenceStart == nil {
                styleLine(lineStart, lineEnd, hidden: hidden)
            }
            if lineEnd >= chars.count { break }
            lineStart = lineEnd + 1
        }
        if let open = fenceStart {
            add(.codeBlock, open, chars.count)
        }
    }

    private func isActive(lineStart: Int, lineEnd: Int) -> Bool {
        let activeEnd = NSMaxRange(activeRange)
        if lineStart == activeRange.location { return true }
        return lineStart > activeRange.location && lineStart < activeEnd
    }

    private func isFence(_ start: Int, _ end: Int) -> Bool {
        end - start >= 3 && chars[start] == Char.backtick && chars[start + 1] == Char.backtick && chars[start + 2] == Char.backtick
    }

    private mutating func add(_ style: StyleSpan.Style, _ start: Int, _ end: Int) {
        guard end > start else { return }
        spans.append(StyleSpan(style, NSRange(location: start, length: end - start)))
    }

    private mutating func styleLine(_ start: Int, _ end: Int, hidden: Bool) {
        if let level = headingLevel(start, end) {
            add(.heading(level: level), start, end)
            add(.marker(hidden: hidden), start, start + level + 1)
            styleInline(start + level + 1, end, hidden: hidden)
        } else if end - start >= 2 && chars[start] == Char.greater && chars[start + 1] == Char.space {
            add(.marker(hidden: hidden), start, start + 2)
            add(.quote, start + 2, end)
            styleInline(start + 2, end, hidden: hidden)
        } else if let (length, checked) = checkboxPrefix(start, end) {
            add(hidden ? .checkbox(checked: checked) : .listMarker, start, start + length)
            if checked { add(.checkedItem, start + length, end) }
            styleInline(start + length, end, hidden: hidden)
        } else if let length = listPrefix(start, end) {
            add(.listMarker, start, start + length)
            styleInline(start + length, end, hidden: hidden)
        } else {
            styleInline(start, end, hidden: hidden)
        }
    }

    private func headingLevel(_ start: Int, _ end: Int) -> Int? {
        var level = 0
        while start + level < end && chars[start + level] == Char.hash && level < 7 { level += 1 }
        guard (1...6).contains(level), start + level < end, chars[start + level] == Char.space else { return nil }
        return level
    }

    private func checkboxPrefix(_ start: Int, _ end: Int) -> (Int, Bool)? {
        guard end - start >= 6, chars[start] == Char.dash, chars[start + 1] == Char.space,
              chars[start + 2] == Char.openBracket, chars[start + 4] == Char.closeBracket, chars[start + 5] == Char.space else { return nil }
        let mark = chars[start + 3]
        guard mark == Char.space || mark == Char.x || mark == Char.upperX else { return nil }
        return (6, mark != Char.space)
    }

    private func listPrefix(_ start: Int, _ end: Int) -> Int? {
        guard end - start >= 2 else { return nil }
        let first = chars[start]
        if (first == Char.dash || first == Char.star || first == Char.plus) && chars[start + 1] == Char.space {
            return 2
        }
        var i = start
        while i < end && Char.isDigit(chars[i]) { i += 1 }
        guard i > start, i + 1 < end, chars[i] == Char.dot || chars[i] == Char.closeParen, chars[i + 1] == Char.space else { return nil }
        return i + 2 - start
    }

    private mutating func styleInline(_ start: Int, _ end: Int, hidden: Bool) {
        var i = start
        while i < end {
            let c = chars[i]
            if c == Char.backtick, let close = find(Char.backtick, from: i + 1, to: end), close > i + 1 {
                add(.marker(hidden: hidden), i, i + 1)
                add(.code, i + 1, close)
                add(.marker(hidden: hidden), close, close + 1)
                i = close + 1
            } else if c == Char.openBracket, let link = linkEnd(i, end) {
                add(.marker(hidden: hidden), i, i + 1)
                add(.link, i + 1, link.textEnd)
                add(.marker(hidden: hidden), link.textEnd, link.end)
                i = link.end
            } else if c == Char.star, let emphasis = emphasisEnd(i, end) {
                let run = emphasis.run
                add(.marker(hidden: hidden), i, i + run)
                if run >= 2 { add(.bold, i + run, emphasis.close) }
                if run != 2 { add(.italic, i + run, emphasis.close) }
                add(.marker(hidden: hidden), emphasis.close, emphasis.close + run)
                i = emphasis.close + run
            } else if c == Char.hash, i == start || chars[i - 1] == Char.space || chars[i - 1] == Char.tab, let tagEnd = hashtagEnd(i, end) {
                add(.hashtag, i, tagEnd)
                i = tagEnd
            } else {
                i += 1
            }
        }
    }

    private func find(_ target: UInt16, from: Int, to end: Int) -> Int? {
        var i = from
        while i < end {
            if chars[i] == target { return i }
            i += 1
        }
        return nil
    }

    private func linkEnd(_ open: Int, _ end: Int) -> (textEnd: Int, end: Int)? {
        guard let close = find(Char.closeBracket, from: open + 1, to: end), close > open + 1,
              close + 1 < end, chars[close + 1] == Char.openParen,
              let paren = find(Char.closeParen, from: close + 2, to: end) else { return nil }
        return (close, paren + 1)
    }

    private func emphasisEnd(_ open: Int, _ end: Int) -> (run: Int, close: Int)? {
        var run = 0
        while open + run < end && chars[open + run] == Char.star && run < 3 { run += 1 }
        let contentStart = open + run
        guard contentStart < end, chars[contentStart] != Char.space else { return nil }
        var i = contentStart + 1
        while i + run <= end {
            if (0..<run).allSatisfy({ chars[i + $0] == Char.star }) && chars[i - 1] != Char.space {
                return (run, i)
            }
            i += 1
        }
        return nil
    }

    private func hashtagEnd(_ hash: Int, _ end: Int) -> Int? {
        var i = hash + 1
        var hasLetter = false
        while i < end && Char.isTagCharacter(chars[i]) {
            if Char.isLetter(chars[i]) { hasLetter = true }
            i += 1
        }
        return hasLetter ? i : nil
    }
}
