import Foundation
import NoteCore

public enum HashtagParser {
    nonisolated(unsafe) private static let fencedCode = /```[\s\S]*?(```|$)/
    nonisolated(unsafe) private static let inlineCode = /`[^`\n]*`/
    nonisolated(unsafe) private static let hashtag = /(?:^|[^\p{L}\p{N}_\/#&])#([\p{L}\p{N}_\-]*\p{L}[\p{L}\p{N}_\-]*)/

    public static func tags(in body: String) -> [String] {
        let withoutCode = body
            .replacing(fencedCode, with: " ")
            .replacing(inlineCode, with: " ")
        var seen = Set<String>()
        return withoutCode
            .split(whereSeparator: \.isWhitespace)
            .filter { !isURL($0) }
            .flatMap { token in token.matches(of: hashtag).map { TagName.normalized(String($0.output.1)) } }
            .filter { seen.insert($0).inserted }
    }

    private static func isURL(_ token: Substring) -> Bool {
        token.contains("://") || token.hasPrefix("www.") || token.contains("/")
    }
}
