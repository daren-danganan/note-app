import Foundation
import SwiftData
import NoteCore

public enum SyncMode: Equatable, Sendable {
    case iCloud
    case localOnly
}

public enum ModelContainerFactory {
    public static let cloudKitContainerIdentifier = "iCloud.com.darendanganan.NoteApp"

    public typealias Builder = (ModelConfiguration) throws -> ModelContainer

    public static func liveConfiguration(storeURL: URL) -> ModelConfiguration {
        ModelConfiguration(url: storeURL, cloudKitDatabase: .private(cloudKitContainerIdentifier))
    }

    public static func localConfiguration(storeURL: URL) -> ModelConfiguration {
        ModelConfiguration(url: storeURL, cloudKitDatabase: .none)
    }

    public static func makeLive(
        storeURL: URL,
        cloudKitCapable: Bool = true,
        build: Builder = defaultBuilder
    ) -> (container: ModelContainer, mode: SyncMode) {
        if cloudKitCapable, let container = try? build(liveConfiguration(storeURL: storeURL)) {
            return (container, .iCloud)
        }
        do {
            return (try build(localConfiguration(storeURL: storeURL)), .localOnly)
        } catch {
            fatalError("Could not open the note store: \(error)")
        }
    }

    public static func isCloudKitBacked(_ configuration: ModelConfiguration) -> Bool {
        !String(describing: configuration.cloudKitDatabase).contains("_none: true")
    }

    public static func makeLocal(storeURL: URL) throws -> ModelContainer {
        try defaultBuilder(localConfiguration(storeURL: storeURL))
    }

    public static func defaultBuilder(_ configuration: ModelConfiguration) throws -> ModelContainer {
        try ModelContainer(for: Schema(NoteStore.models), configurations: configuration)
    }
}
