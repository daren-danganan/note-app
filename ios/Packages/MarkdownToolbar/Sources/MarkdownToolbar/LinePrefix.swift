import Foundation

enum LinePrefix {
    case heading, bullet, numbered, checkbox, quote

    static func element(_ element: MarkdownElement) -> LinePrefix? {
        switch element {
        case .heading: .heading
        case .bulletList: .bullet
        case .numberedList: .numbered
        case .checkbox: .checkbox
        case .quote: .quote
        default: nil
        }
    }

    nonisolated(unsafe) private static let checkboxPattern = /^- \[[ xX]\][ ]/
    nonisolated(unsafe) private static let bulletPattern = /^[-*+][ ]/
    nonisolated(unsafe) private static let numberedPattern = /^\d+[.)][ ]/
    nonisolated(unsafe) private static let headingPattern = /^#{1,6}[ ]/
    nonisolated(unsafe) private static let quotePattern = /^>[ ]/

    static func detect(in line: String) -> (prefix: LinePrefix, length: Int)? {
        if let match = line.prefixMatch(of: checkboxPattern) { return (.checkbox, match.output.utf16.count) }
        if let match = line.prefixMatch(of: bulletPattern) { return (.bullet, match.output.utf16.count) }
        if let match = line.prefixMatch(of: numberedPattern) { return (.numbered, match.output.utf16.count) }
        if let match = line.prefixMatch(of: headingPattern) { return (.heading, match.output.utf16.count) }
        if let match = line.prefixMatch(of: quotePattern) { return (.quote, match.output.utf16.count) }
        return nil
    }

    func text(number: Int) -> String {
        switch self {
        case .heading: "# "
        case .bullet: "- "
        case .numbered: "\(number). "
        case .checkbox: "- [ ] "
        case .quote: "> "
        }
    }
}
