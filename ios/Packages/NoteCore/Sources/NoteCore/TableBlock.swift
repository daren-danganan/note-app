import Foundation

public struct TableBlock: Equatable, Sendable {
    public let range: NSRange
    public let rows: [[String]]

    public init(range: NSRange, rows: [[String]]) {
        self.range = range
        self.rows = rows
    }

    public var columnCount: Int {
        rows.map(\.count).max() ?? 0
    }
}

public enum TableEdit: Equatable, Sendable {
    case setCell(row: Int, column: Int, text: String)
    case insertRow(at: Int)
    case insertColumn(at: Int)
    case deleteRow(at: Int)
    case deleteColumn(at: Int)
}
