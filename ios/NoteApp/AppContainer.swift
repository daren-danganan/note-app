import Foundation
import SwiftData
import NoteCore
import NoteCoreTestSupport
import Sync

enum AppContainer {
    static func make(arguments: [String]) -> (container: ModelContainer, mode: SyncMode) {
        let isUITesting = arguments.contains("-uiTesting")
        let url = storeURL(isUITesting: isUITesting)
        if arguments.contains("-resetStore") {
            removeStore(at: url)
        }
        do {
            let result: (container: ModelContainer, mode: SyncMode)
            if isUITesting && !arguments.contains("-liveSync") {
                result = (try ModelContainerFactory.makeLocal(storeURL: url), .localOnly)
            } else {
                result = ModelContainerFactory.makeLive(storeURL: url, cloudKitCapable: isCloudKitCapable)
            }
            if let count = seedCount(in: arguments) {
                try MainActor.assumeIsolated {
                    try SeededNoteStore.seed(into: result.container.mainContext, noteCount: count)
                }
            }
            return result
        } catch {
            fatalError("Could not open the note store: \(error)")
        }
    }

    private static var isCloudKitCapable: Bool {
        #if CLOUDKIT_SYNC
        true
        #else
        false
        #endif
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
