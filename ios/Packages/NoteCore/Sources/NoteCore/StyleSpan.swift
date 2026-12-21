import Foundation

public struct StyleSpan: Equatable, Sendable {
    public enum Style: Equatable, Sendable {
        case heading(level: Int)
        case bold
        case italic
        case code
        case codeBlock
        case listMarker
        case checkbox(checked: Bool)
        case checkedItem
        case quote
        case link
        case hashtag
        case marker(hidden: Bool)
    }

    public let range: NSRange
    public let style: Style

    public init(_ style: Style, _ range: NSRange) {
        self.style = style
        self.range = range
    }
}
