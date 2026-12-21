import Foundation
import SwiftData
import NoteCore
import NoteCoreTestSupport

enum AppContainer {
    static func make(arguments: [String]) -> ModelContainer {
        let url = storeURL(isUITesting: arguments.contains("-uiTesting"))
        if arguments.contains("-resetStore") {
            removeStore(at: url)
        }
        let configuration = ModelConfiguration(url: url, cloudKitDatabase: .none)
        do {
            let container = try ModelContainer(for: Schema(NoteStore.models), configurations: configuration)
            if let count = seedCount(in: arguments) {
                try MainActor.assumeIsolated {
                    try SeededNoteStore.seed(into: container.mainContext, noteCount: count)
                }
            }
            return container
        } catch {
            fatalError("Could not open the note store: \(error)")
        }
    }

    private static func seedCount(in arguments: [String]) -> Int? {
        guard let index = arguments.firstIndex(of: "-seedNotes"), arguments.indices.contains(index + 1) else {
            return nil
        }
        return Int(arguments[index + 1])
    }

    private static func storeURL(isUITesting: Bool) -> URL {
        let name = isUITesting ? "UITestNotes.store" : "Notes.store"
        return URL.applicationSupportDirectory.appending(path: name)
    }

    private static func removeStore(at url: URL) {
        for suffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(at: URL(filePath: url.path(percentEncoded: false) + suffix))
        }
    }
}
