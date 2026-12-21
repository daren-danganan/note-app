import XCTest
import SwiftData
import NoteCore
import NoteCoreTestSupport
import MarkdownFiles

@MainActor
final class MarkdownFilesPerformanceTests: XCTestCase {
    private static let noteCount = 1_000

    func testExportingAThousandNotes() throws {
        let source = try SeededNoteStore.make(noteCount: Self.noteCount)
        let notes = try source.mainContext.fetch(FetchDescriptor<Note>())
        var folders: [URL] = []
        defer { folders.forEach { try? FileManager.default.removeItem(at: $0) } }

        measure(metrics: [XCTClockMetric()], options: PerformanceFixture.options) {
            runToCompletion {
                let writer = try FolderFileWriter.freshExportFolder()
                folders.append(writer.folder)
                _ = try await MarkdownExporter(writer: writer).export(notes)
            }
        }
    }

    func testImportingAThousandFiles() throws {
        let source = try SeededNoteStore.make(noteCount: Self.noteCount)
        let writer = try FolderFileWriter.freshExportFolder()
        defer { try? FileManager.default.removeItem(at: writer.folder) }
        var urls: [URL] = []
        runToCompletion {
            urls = try await MarkdownExporter(writer: writer).export(try source.mainContext.fetch(FetchDescriptor<Note>()))
        }

        measure(metrics: [XCTClockMetric()], options: PerformanceFixture.options) {
            runToCompletion {
                let target = try NoteStore.makeInMemoryContainer()
                _ = await MarkdownImporter(reader: LocalFileReader()).importFiles(urls, into: target.mainContext)
            }
        }
    }
}
