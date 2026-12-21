import Testing
@testable import Tags

@Suite struct HashtagParserTests {
    @Test func hashtagInBodyAddsThatTag() {
        #expect(HashtagParser.tags(in: "Plan the #Work week, then #ideas.") == ["work", "ideas"])
    }

    @Test func hashtagsInsideCodeAreIgnored() {
        let body = """
        Real #tag here and `#notInline` there
        ```
        #notInBlock
        ```
        """
        #expect(HashtagParser.tags(in: body) == ["tag"])
    }

    @Test func hashtagsInsideURLsAreIgnored() {
        let body = "See https://example.com/page#section and example.org/a#b plus #kept"
        #expect(HashtagParser.tags(in: body) == ["kept"])
    }

    @Test func headingsAndNumbersAreNotHashtags() {
        let body = "# Heading\n## Sub heading\nIssue #123 and #café"
        #expect(HashtagParser.tags(in: body) == ["café"])
    }
}
