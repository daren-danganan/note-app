import Foundation
import NoteCore

public enum MarkdownTable {
    public static func blocks(in text: String) -> [TableBlock] {
        parsedTables(in: text).map(\.block)
    }

    public static func apply(_ edit: TableEdit, toTableAt location: Int, in state: TextEditState) -> TextEditState? {
        guard let table = parsedTables(in: state.text).first(where: { $0.block.range.location == location }) else { return nil }
        var grid = TableGrid(rows: table.block.rows, alignments: table.alignments)
        guard grid.apply(edit) else { return nil }
        let text = state.text as NSString
        var range = table.block.range
        var replacement = grid.markdown
        if grid.isEmpty {
            replacement = ""
            if NSMaxRange(range) < text.length {
                range.length += 1
            } else if range.location > 0 {
                range = NSRange(location: range.location - 1, length: range.length + 1)
            }
        }
        let updated = text.replacingCharacters(in: range, with: replacement)
        let delta = (replacement as NSString).length - range.length
        var selection = state.selection
        if selection.location >= NSMaxRange(range) {
            selection.location += delta
        } else if selection.location > range.location {
            selection = NSRange(location: range.location, length: 0)
        }
        return TextEditState(text: updated, selection: selection)
    }

    public static func insertEmptyTable(in state: TextEditState) -> TextEditState {
        let text = state.text as NSString
        let start = state.selection.location
        let end = NSMaxRange(state.selection)
        let lineStart = text.lineRange(for: NSRange(location: start, length: 0)).location
        let needsLineBefore = start > lineStart
        let needsLineAfter = end >= text.length || text.character(at: end) != 10
        let template = TableGrid(rows: [["", ""], ["", ""]], alignments: []).markdown
        let insertion = (needsLineBefore ? "\n" : "") + template + (needsLineAfter ? "\n" : "")
        let updated = text.replacingCharacters(in: state.selection, with: insertion)
        let cursor = start + (needsLineBefore ? 1 : 0) + 2
        return TextEditState(text: updated, selection: NSRange(location: cursor, length: 0))
    }

    private struct ParsedTable {
        let block: TableBlock
        let alignments: [String]
    }

    private static func parsedTables(in text: String) -> [ParsedTable] {
        let ns = text as NSString
        var lines: [NSRange] = []
        ns.enumerateSubstrings(in: NSRange(location: 0, length: ns.length), options: [.byLines, .substringNotRequired]) { _, range, _, _ in
            lines.append(range)
        }
        var tables: [ParsedTable] = []
        var index = 0
        var inFence = false
        while index < lines.count {
            let line = ns.substring(with: lines[index])
            if line.trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                inFence.toggle()
                index += 1
                continue
            }
            guard !inFence, index + 1 < lines.count, line.contains("|"),
                  let alignments = dividerAlignments(ns.substring(with: lines[index + 1])) else {
                index += 1
                continue
            }
            var rows = [cells(of: line)]
            var last = index + 1
            while last + 1 < lines.count {
                let next = ns.substring(with: lines[last + 1])
                guard next.contains("|"), !next.trimmingCharacters(in: .whitespaces).isEmpty,
                      !next.trimmingCharacters(in: .whitespaces).hasPrefix("```") else { break }
                rows.append(cells(of: next))
                last += 1
            }
            let width = max(rows.map(\.count).max() ?? 0, alignments.count)
            let padded = rows.map { $0 + Array(repeating: "", count: width - $0.count) }
            let range = NSRange(location: lines[index].location, length: NSMaxRange(lines[last]) - lines[index].location)
            tables.append(ParsedTable(block: TableBlock(range: range, rows: padded), alignments: alignments))
            index = last + 1
        }
        return tables
    }

    private static func dividerAlignments(_ line: String) -> [String]? {
        guard line.contains("|"), line.contains("-") else { return nil }
        let parts = cells(of: line)
        guard !parts.isEmpty, parts.allSatisfy({ $0.wholeMatch(of: /:?-+:?/) != nil }) else { return nil }
        return parts.map { part in
            switch (part.hasPrefix(":"), part.hasSuffix(":")) {
            case (true, true): ":---:"
            case (true, false): ":---"
            case (false, true): "---:"
            case (false, false): "---"
            }
        }
    }

    static func cells(of line: String) -> [String] {
        var content = Substring(line.trimmingCharacters(in: .whitespaces))
        if content.hasPrefix("|") { content.removeFirst() }
        if content.hasSuffix("|") && !content.hasSuffix("\\|") { content.removeLast() }
        var cells: [String] = []
        var current = ""
        var escaped = false
        for character in content {
            if escaped {
                current.append(character == "|" ? "|" : "\\\(character)")
                escaped = false
            } else if character == "\\" {
                escaped = true
            } else if character == "|" {
                cells.append(current.trimmingCharacters(in: .whitespaces))
                current = ""
            } else {
                current.append(character)
            }
        }
        if escaped { current.append("\\") }
        cells.append(current.trimmingCharacters(in: .whitespaces))
        return cells
    }
}

private struct TableGrid {
    var rows: [[String]]
    var alignments: [String]

    init(rows: [[String]], alignments: [String]) {
        self.rows = rows
        let width = rows.map(\.count).max() ?? 0
        self.alignments = Array((alignments + Array(repeating: "---", count: max(0, width - alignments.count))).prefix(width))
    }

    var width: Int { alignments.count }
    var isEmpty: Bool { width == 0 }

    mutating func apply(_ edit: TableEdit) -> Bool {
        switch edit {
        case .setCell(let row, let column, let text):
            guard rows.indices.contains(row), (0..<width).contains(column) else { return false }
            rows[row][column] = text.replacingOccurrences(of: "\n", with: " ")
        case .insertRow(let at):
            guard (1...rows.count).contains(at) else { return false }
            rows.insert(Array(repeating: "", count: width), at: at)
        case .insertColumn(let at):
            guard (0...width).contains(at) else { return false }
            for index in rows.indices { rows[index].insert("", at: at) }
            alignments.insert("---", at: at)
        case .deleteRow(let at):
            guard at >= 1, rows.indices.contains(at) else { return false }
            rows.remove(at: at)
        case .deleteColumn(let at):
            guard (0..<width).contains(at) else { return false }
            for index in rows.indices { rows[index].remove(at: at) }
            alignments.remove(at: at)
        }
        return true
    }

    var markdown: String {
        let header = line(rows[0])
        let divider = "| " + alignments.joined(separator: " | ") + " |"
        return ([header, divider] + rows.dropFirst().map(line)).joined(separator: "\n")
    }

    private func line(_ cells: [String]) -> String {
        "| " + cells.map { $0.replacingOccurrences(of: "|", with: "\\|") }.joined(separator: " | ") + " |"
    }
}
