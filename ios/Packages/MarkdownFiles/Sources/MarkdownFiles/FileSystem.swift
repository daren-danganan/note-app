import Foundation

public protocol MarkdownFileReading: Sendable {
    func data(at url: URL) throws -> Data
}

public protocol MarkdownFileWriting: Sendable {
    func write(_ contents: String, named fileName: String) throws -> URL
}

public struct LocalFileReader: MarkdownFileReading {
    public init() {}

    public func data(at url: URL) throws -> Data {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        return try Data(contentsOf: url)
    }
}

public struct FolderFileWriter: MarkdownFileWriting {
    public let folder: URL

    public init(folder: URL) {
        self.folder = folder
    }

    public static func freshExportFolder() throws -> FolderFileWriter {
        let folder = FileManager.default.temporaryDirectory.appending(path: "Export-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return FolderFileWriter(folder: folder)
    }

    public func write(_ contents: String, named fileName: String) throws -> URL {
        let url = folder.appending(path: fileName)
        try Data(contents.utf8).write(to: url, options: .atomic)
        return url
    }
}
