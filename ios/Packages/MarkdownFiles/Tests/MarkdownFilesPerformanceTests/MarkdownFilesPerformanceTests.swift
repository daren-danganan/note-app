import XCTest
import SwiftData
import NoteCore
import NoteCoreTestSupport
@testable import MarkdownFiles

@MainActor
final class MarkdownFilesPerformanceTests: XCTestCase {
    private static let budget: Duration = .seconds(5)
    private static let noteCount = 1_000

    func testExportingAThousandNotesTakesUnderFiveSecondsWithProgress() async throws {
        let container = try SeededNoteStore.make(noteCount: Self.noteCount)
        let notes = try container.mainContext.fetch(FetchDescriptor<Note>())
        let writer = try FolderFileWriter.freshExportFolder()
        defer { try? FileManager.default.removeItem(at: writer.folder) }
        var progress: [Double] = []

        let start = ContinuousClock.now
        let urls = try await MarkdownExporter(writer: writer).export(notes) { progress.append($0) }
        let elapsed = ContinuousClock.now - start
        XCTAssertEqual(urls.count, Self.noteCount)

        XCTAssertLessThan(elapsed, Self.budget, "Exporting took \(elapsed)")
        XCTAssertEqual(progress.count, Self.noteCount)
        XCTAssertEqual(progress.last, 1)
    }

    func testImportingAThousandFilesTakesUnderFiveSecondsWithProgress() async throws {
        let source = try SeededNoteStore.make(noteCount: Self.noteCount)
        let writer = try FolderFileWriter.freshExportFolder()
        defer { try? FileManager.default.removeItem(at: writer.folder) }
        let urls = try await MarkdownExporter(writer: writer).export(try source.mainContext.fetch(FetchDescriptor<Note>()))
        let target = try NoteStore.makeInMemoryContainer()
        var progress: [Double] = []

        let start = ContinuousClock.now
        let report = await MarkdownImporter(reader: LocalFileReader()).importFiles(urls, into: target.mainContext) { progress.append($0) }
        let elapsed = ContinuousClock.now - start
        XCTAssertEqual(report.importedCount, Self.noteCount)

        XCTAssertLessThan(elapsed, Self.budget, "Importing took \(elapsed)")
        XCTAssertEqual(progress.last, 1)
    }
}
