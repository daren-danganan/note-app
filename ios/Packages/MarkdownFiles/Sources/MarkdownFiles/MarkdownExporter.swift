import Foundation
import NoteCore

public struct MarkdownExporter {
    private let writer: any MarkdownFileWriting

    public init(writer: any MarkdownFileWriting) {
        self.writer = writer
    }

    public static func markdown(for note: Note) -> String {
        let tags = (note.tags ?? []).map(\.name).sorted()
        return FrontMatterParser.frontMatter(for: tags) + note.body
    }

    @MainActor
    public func export(_ notes: [Note], progress: (Double) -> Void = { _ in }) async throws -> [URL] {
        var names = UniqueFileNames()
        var urls: [URL] = []
        urls.reserveCapacity(notes.count)
        for (index, note) in notes.enumerated() {
            let name = names.claim(FileNameSanitizer.fileName(for: note.title))
            urls.append(try writer.write(Self.markdown(for: note), named: name))
            progress(Double(index + 1) / Double(notes.count))
            if index % 50 == 49 { await Task.yield() }
        }
        return urls
    }
}
