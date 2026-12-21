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

    @Test func hashtagsJoinedToAWordOrEntityAreNotTags() {
        #expect(HashtagParser.tags(in: "a#b &#39; ##double x#y") == [])
    }

    @Test func hashtagsMayContainDigitsDashesAndUnderscoresButNeedALetter() {
        #expect(HashtagParser.tags(in: "#a-b_c #2024plan #123 #1-2") == ["a-b_c", "2024plan"])
    }

    @Test func punctuationAroundAHashtagIsNotPartOfIt() {
        #expect(HashtagParser.tags(in: "(#one), #two. \"#three\"!") == ["one", "two", "three"])
    }

    @Test func aHashtagRightAfterAnotherIsNotATag() {
        #expect(HashtagParser.tags(in: "#a#b #c-#d #e.#f") == ["a", "c-", "e", "f"])
    }

    @Test func repeatedHashtagsAreListedOnceInFirstSeenOrder() {
        #expect(HashtagParser.tags(in: "#B #a #b #A") == ["b", "a"])
    }

    @Test func anUnclosedCodeFenceHidesTheRestOfTheNote() {
        #expect(HashtagParser.tags(in: "#before\n```\n#inside\n#stillInside") == ["before"])
    }

    @Test func hashtagsWithAccentsOrNonLatinLettersAreTags() {
        #expect(HashtagParser.tags(in: "#cafe\u{301} #日本 #Ελλάδα") == ["cafe\u{301}", "日本", "ελλάδα"])
    }

    @Test func hashtagsOnEveryLineAreFound() {
        #expect(HashtagParser.tags(in: "#one\ntext #two\n\t#three") == ["one", "two", "three"])
    }
}
