import Foundation
import SwiftData
import NoteCore

public struct ImportReport: Equatable, Sendable {
    public struct Skipped: Equatable, Sendable {
        public let fileName: String
        public let reason: String
    }

    public var importedCount = 0
    public var skipped: [Skipped] = []
}

public struct MarkdownImporter {
    private let reader: any MarkdownFileReading
    private let clock: () -> Date

    public init(reader: any MarkdownFileReading, clock: @escaping () -> Date = { .now }) {
        self.reader = reader
        self.clock = clock
    }

    @MainActor @discardableResult
    public func importFiles(_ urls: [URL], into context: ModelContext, progress: (Double) -> Void = { _ in }) async -> ImportReport {
        var report = ImportReport()
        var tagCache: [String: NoteCore.Tag] = [:]
        for (index, url) in urls.enumerated() {
            progress(Double(index) / Double(urls.count))
            if index % 50 == 49 { await Task.yield() }
            let data: Data
            do {
                data = try reader.data(at: url)
            } catch {
                report.skipped.append(.init(fileName: url.lastPathComponent, reason: "Couldn't be read"))
                continue
            }
            guard let text = String(data: data, encoding: .utf8) else {
                report.skipped.append(.init(fileName: url.lastPathComponent, reason: "Not UTF-8 text"))
                continue
            }
            let parsed = FrontMatterParser.parse(text)
            let note = Note(body: parsed.body, now: clock())
            context.insert(note)
            note.tags = parsed.tags.compactMap { name in
                if let cached = tagCache[name] { return cached }
                let tag = try? TagLookup.findOrInsert(named: name, in: context)
                tagCache[name] = tag
                return tag
            }
            report.importedCount += 1
        }
        try? context.save()
        progress(1)
        return report
    }
}
