import Foundation

public enum MarkdownElement: String, CaseIterable, Sendable {
    case heading, bold, italic, bulletList, numberedList, checkbox, quote, code, link

    public var title: String {
        switch self {
        case .heading: "Heading"
        case .bold: "Bold"
        case .italic: "Italic"
        case .bulletList: "Bullet list"
        case .numberedList: "Numbered list"
        case .checkbox: "Checkbox"
        case .quote: "Quote"
        case .code: "Code"
        case .link: "Link"
        }
    }

    public var systemImage: String {
        switch self {
        case .heading: "number"
        case .bold: "bold"
        case .italic: "italic"
        case .bulletList: "list.bullet"
        case .numberedList: "list.number"
        case .checkbox: "checklist"
        case .quote: "text.quote"
        case .code: "chevron.left.forwardslash.chevron.right"
        case .link: "link"
        }
    }

    var inlineMarker: String? {
        switch self {
        case .bold: "**"
        case .italic: "*"
        case .code: "`"
        default: nil
        }
    }

    var isLineElement: Bool {
        LinePrefix.element(self) != nil
    }
}
