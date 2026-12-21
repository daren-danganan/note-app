import Foundation
import SwiftData
import Testing
import NoteCore
@testable import MarkdownFiles

@MainActor
@Suite struct MarkdownExporterTests {
    let container: ModelContainer
    let context: ModelContext
    let files = FakeFileSystem()

    init() throws {
        container = try NoteStore.makeInMemoryContainer()
        context = container.mainContext
    }

    private func insert(_ body: String, tags: [String] = []) throws -> Note {
        let note = Note(body: body)
        context.insert(note)
        note.tags = try tags.map { try TagLookup.findOrInsert(named: $0, in: context) }
        return note
    }

    @Test func exportingANoteWithTagsWritesFrontMatter() async throws {
        let note = try insert("# Plan\nship it", tags: ["work", "ideas"])

        #expect(MarkdownExporter.markdown(for: note) == "---\ntags: [ideas, work]\n---\n# Plan\nship it")
    }

    @Test func exportingANoteWithoutTagsHasNoFrontMatter() async throws {
        let note = try insert("# Plan\nship it")

        #expect(MarkdownExporter.markdown(for: note) == "# Plan\nship it")
    }

    @Test func fileNameComesFromTheTitle() {
        #expect(FileNameSanitizer.fileName(for: "Weekly planning") == "Weekly planning.md")
    }

    @Test func fileNamesAreSafeOnAnyFileSystem() {
        #expect(FileNameSanitizer.fileName(for: "a/b\\c:d*e?f\"g<h>i|j") == "a-b-c-d-e-f-g-h-i-j.md")
        #expect(FileNameSanitizer.fileName(for: "  .hidden trailing.  ") == "hidden trailing.md")
        #expect(FileNameSanitizer.fileName(for: String(repeating: "x", count: 300)).count == 100 + 3)
    }

    @Test func reservedAndEmptyNamesGetSafeFallbacks() {
        #expect(FileNameSanitizer.fileName(for: "CON") == "CON_.md")
        #expect(FileNameSanitizer.fileName(for: "///") == "Untitled.md")
    }

    @Test func notesWithTheSameTitleGetUniqueFileNames() {
        var names = UniqueFileNames()

        #expect(names.claim("Title.md") == "Title.md")
        #expect(names.claim("Title.md") == "Title 2.md")
        #expect(names.claim("title.md") == "title 3.md")
    }

    @Test func exportingAllNotesWritesOneFilePerNote() async throws {
        let notes = [try insert("# Same\none"), try insert("# Same\ntwo"), try insert("# Other")]
        var progress: [Double] = []

        let urls = try await MarkdownExporter(writer: files).export(notes) { progress.append($0) }

        #expect(urls.count == 3)
        #expect(Set(files.written.keys) == ["Same.md", "Same 2.md", "Other.md"])
        #expect(progress.last == 1)
    }

    @Test func exportingOneNoteWritesOneFile() async throws {
        let note = try insert("# Solo", tags: ["work"])

        _ = try await MarkdownExporter(writer: files).export([note])

        #expect(files.written == ["Solo.md": "---\ntags: [work]\n---\n# Solo"])
    }

    @Test func exportThenImportGivesBackTheSameBodyAndTags() async throws {
        let note = try insert("# Trip\n- [ ] pack\nSee #later", tags: ["travel", "café"])
        let exported = MarkdownExporter.markdown(for: note)
        let url = files.add(exported, named: "Trip.md")
        let targetContainer = try NoteStore.makeInMemoryContainer()
        let target = targetContainer.mainContext

        _ = await MarkdownImporter(reader: files).importFiles([url], into: target)

        let imported = try #require(try target.fetch(FetchDescriptor<Note>()).first)
        #expect(imported.body == note.body)
        #expect(Set(imported.tags?.map(\.name) ?? []) == ["travel", "café"])
    }

    @Test func importThenExportKeepsTheFileContent() async throws {
        let original = "---\ntags: [ideas, work]\n---\n# Draft\n\nSome *text*.\n"
        let url = files.add(original, named: "Draft.md")

        _ = await MarkdownImporter(reader: files).importFiles([url], into: context)
        let note = try #require(try context.fetch(FetchDescriptor<Note>()).first)

        #expect(MarkdownExporter.markdown(for: note) == original)
    }
}
