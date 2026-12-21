import Foundation
import SwiftData
import NoteCore

enum AppContainer {
    static func make(arguments: [String]) -> ModelContainer {
        let url = storeURL(isUITesting: arguments.contains("-uiTesting"))
        if arguments.contains("-resetStore") {
            removeStore(at: url)
        }
        let configuration = ModelConfiguration(url: url, cloudKitDatabase: .none)
        do {
            return try ModelContainer(for: Schema(NoteStore.models), configurations: configuration)
        } catch {
            fatalError("Could not open the note store: \(error)")
        }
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
