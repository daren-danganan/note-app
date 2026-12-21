import Foundation
import SwiftData
import Testing
import NoteCore
@testable import MarkdownFiles

@MainActor
@Suite struct MarkdownImporterTests {
    let container: ModelContainer
    let context: ModelContext
    let files = FakeFileSystem()

    init() throws {
        container = try NoteStore.makeInMemoryContainer()
        context = container.mainContext
    }

    private func notes() throws -> [Note] {
        try context.fetch(FetchDescriptor<Note>(sortBy: [SortDescriptor(\.body)]))
    }

    @Test func frontMatterTagsAreReadAndRemovedFromTheBody() {
        let parsed = FrontMatterParser.parse("---\ntags: [Work, ideas]\n---\n# Plan")

        #expect(parsed.tags == ["work", "ideas"])
        #expect(parsed.body == "# Plan")
    }

    @Test func frontMatterTagsCanBeAYAMLList() {
        let parsed = FrontMatterParser.parse("---\ntags:\n  - work\n  - \"big ideas\"\n---\nBody")

        #expect(parsed.tags == ["work", "big ideas"])
        #expect(parsed.body == "Body")
    }

    @Test func fileWithoutFrontMatterImportsItsWholeContent() {
        let text = "# Plain\n---\nnot front matter"

        let parsed = FrontMatterParser.parse(text)

        #expect(parsed.tags.isEmpty)
        #expect(parsed.body == text)
    }

    @Test func importingSeveralFilesCreatesOneNotePerFile() async throws {
        let urls = [files.add("# One", named: "one.md"), files.add("# Two", named: "two.md")]
        var progress: [Double] = []

        let report = await MarkdownImporter(reader: files).importFiles(urls, into: context) { progress.append($0) }

        #expect(report.importedCount == 2)
        #expect(try notes().map(\.body) == ["# One", "# Two"])
        #expect(progress == [0, 0.5, 1])
    }

    @Test func importedTagsReuseExistingTags() async throws {
        let existing = Note(body: "existing")
        context.insert(existing)
        existing.tags = [try TagLookup.findOrInsert(named: "work", in: context)]
        let url = files.add("---\ntags: [WORK]\n---\nnew", named: "new.md")

        _ = await MarkdownImporter(reader: files).importFiles([url], into: context)

        #expect(try context.fetch(FetchDescriptor<NoteCore.Tag>()).count == 1)
    }

    @Test func unreadableFilesAreSkippedAndReported() async throws {
        let good = files.add("# Good", named: "good.md")
        let bad = files.add("# Bad", named: "bad.md")
        files.unreadable.insert(bad)

        let report = await MarkdownImporter(reader: files).importFiles([bad, good], into: context)

        #expect(report.importedCount == 1)
        #expect(report.skipped.map(\.fileName) == ["bad.md"])
        #expect(try notes().map(\.body) == ["# Good"])
    }

    @Test func nonUTF8FilesAreSkippedAndReported() async throws {
        let url = URL(filePath: "/import/latin1.md")
        files.files[url] = Data([0x43, 0x61, 0x66, 0xE9, 0xFF, 0xFE])

        let report = await MarkdownImporter(reader: files).importFiles([url], into: context)

        #expect(report.importedCount == 0)
        #expect(report.skipped.map(\.fileName) == ["latin1.md"])
    }
}
