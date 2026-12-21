import Foundation
@testable import MarkdownFiles

final class FakeFileSystem: MarkdownFileReading, MarkdownFileWriting, @unchecked Sendable {
    var files: [URL: Data] = [:]
    var unreadable: Set<URL> = []
    private(set) var written: [String: String] = [:]

    func data(at url: URL) throws -> Data {
        if unreadable.contains(url) { throw CocoaError(.fileReadNoPermission) }
        guard let data = files[url] else { throw CocoaError(.fileNoSuchFile) }
        return data
    }

    func write(_ contents: String, named fileName: String) throws -> URL {
        written[fileName] = contents
        return URL(filePath: "/export/\(fileName)")
    }

    func add(_ text: String, named name: String) -> URL {
        let url = URL(filePath: "/import/\(name)")
        files[url] = Data(text.utf8)
        return url
    }
}
